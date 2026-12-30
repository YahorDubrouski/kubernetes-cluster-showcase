# Install

[Back to README](../README.md)

## Requirements

- Docker
- Minikube
- kubectl
- Helm

```bash
docker info
minikube version
kubectl version --client
helm version
```

Minikube does not install kubectl. Install kubectl separately.

On Linux, the official Minikube binary install is:

```bash
curl -LO https://github.com/kubernetes/minikube/releases/latest/download/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube
```

kubectl:

```bash
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
```

Helm: follow the current install page at https://helm.sh/docs/intro/install/.

Clone this repository and `cd` into it.

## Repository layout

```text
kubernetes-cluster-showcase/
  docker/
    aidesk/
      Dockerfile
      nginx.conf
      php-fpm.conf
      supervisord.conf
  manifests/
    namespaces.yaml
    storageclass-retain.yaml
    gatewayclass.yaml
    observability/
      fluent-bit-values.yaml
      loki-values.yaml
      kube-prometheus-stack-values.yaml
      headlamp-values.yaml
      values.secret.example.yaml
      grafana-dashboard-aidesk.yaml
      dashboards/
        aidesk.json
  charts/
    api/
    mysql/
    redis/
    worker/
    aidesk-stack/
  docs/
    install.md
    image.md
    observability.md
    headlamp.md
    checks.md
    screenshots/
  README.md
  topics.md
  iterations.md
```

Namespaces stay outside the Helm charts. `GatewayClass` is cluster-scoped and stays in `manifests/`. Fluent Bit, Loki, Prometheus, Grafana, and Headlamp stay in `manifests/observability/` because they install into `observability`. `charts/api` runs Laravel migrations on each Helm install or upgrade. `charts/worker` runs Horizon. `charts/aidesk-stack` installs the application stack, Gateway, and HTTPRoute into `aidesk`.

## Start the cluster

```bash
minikube start --driver=docker --cni=calico
minikube status
kubectl get nodes
```

The node should be `Ready`. `--cni=calico` is required for NetworkPolicy. The default Minikube CNI accepts NetworkPolicy objects and does not enforce them.

## Create namespaces

```bash
kubectl apply -f manifests/namespaces.yaml
kubectl get ns
```

This creates `aidesk` for the application and `observability` for logs, metrics, and the cluster UI.

## Image

Build or pull the application image: [Application image](image.md). The charts use `yahordubrouskipersonal/aidesk-mini:1.0.0`.

## Secrets

Create the local secret files from the examples. Do not commit `values.secret.yaml`.

```bash
cp charts/aidesk-stack/values.secret.example.yaml charts/aidesk-stack/values.secret.yaml
cp manifests/observability/values.secret.example.yaml manifests/observability/values.secret.yaml
```

Fill in:

```yaml
api:
  secret:
    APP_KEY: "base64:..."   # echo "base64:$(openssl rand -base64 32)"
    DB_PASSWORD: "..."

mysql:
  secret:
    MYSQL_PASSWORD: "..."       # must match api.secret.DB_PASSWORD
    MYSQL_ROOT_PASSWORD: "..."

worker:
  secret:
    APP_KEY: "..."              # must match api.secret.APP_KEY
    DB_PASSWORD: "..."          # must match api.secret.DB_PASSWORD

gateway:
  tls:
    crt: |
      -----BEGIN CERTIFICATE-----
      ...
    key: |
      -----BEGIN PRIVATE KEY-----
      ...
```

Create a local certificate for `aidesk.local` and copy the PEM files into `gateway.tls`:

```bash
mkdir -p certs
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout certs/tls.key -out certs/tls.crt \
  -subj "/CN=aidesk.local" \
  -addext "subjectAltName=DNS:aidesk.local"
```

`certs/` is gitignored. Do not commit the private key.

Fill `grafana.adminPassword` in `manifests/observability/values.secret.yaml`. Helm passes that password to Grafana.

## Gateway API

```bash
helm upgrade --install eg oci://docker.io/envoyproxy/gateway-helm \
  --version v1.10.1 \
  -n envoy-gateway-system \
  --create-namespace

kubectl wait --timeout=5m -n envoy-gateway-system \
  deployment/envoy-gateway --for=condition=Available

kubectl apply -f manifests/gatewayclass.yaml
kubectl get gatewayclass envoy-gateway
```

`ACCEPTED` should be `True`.

## Metrics Server

HPA reads CPU usage from Metrics Server. It runs in `kube-system`, not in the application chart.

```bash
minikube addons enable metrics-server
kubectl -n kube-system rollout status deploy/metrics-server --timeout=180s
```

Check `kubectl top pods -n aidesk` after the application stack is installed.

## Install the stack

Local Minikube:

```bash
kubectl apply -f manifests/storageclass-retain.yaml
helm dependency update charts/aidesk-stack
helm upgrade --install aidesk charts/aidesk-stack -n aidesk \
  -f charts/aidesk-stack/values.yaml \
  -f charts/aidesk-stack/values.local.yaml \
  -f charts/aidesk-stack/values.secret.yaml
```

Production uses the same charts. Replace `storageClass` in `values.production.yaml` with the class of the target cluster, then:

```bash
helm upgrade --install aidesk charts/aidesk-stack -n aidesk \
  -f charts/aidesk-stack/values.yaml \
  -f charts/aidesk-stack/values.production.yaml \
  -f charts/aidesk-stack/values.secret.yaml
```

Each install or upgrade runs Laravel migrations in a Job. API and worker pods wait until those migrations finish.

```bash
kubectl top pods -n aidesk
kubectl -n aidesk get gateway,httproute,sts,deploy,svc,pods,pvc,jobs
kubectl -n aidesk exec deploy/worker -- php artisan horizon:status
```

## Open the API

On Minikube, `minikube tunnel` gives the Gateway `LoadBalancer` an address. It needs a terminal that can run `sudo`.

```bash
sudo minikube tunnel
```

Map `aidesk.local` to the Gateway address:

```bash
GATEWAY_IP=$(kubectl -n aidesk get gateway aidesk -o jsonpath='{.status.addresses[0].value}')
echo "$GATEWAY_IP aidesk.local" | sudo tee -a /etc/hosts
curl -skS https://aidesk.local/api/health/ready
```

If the tunnel is not available, use the HTTPS NodePort of the Envoy Service:

```bash
MINIKUBE_IP=$(minikube ip)
NODE_HTTPS=$(kubectl -n envoy-gateway-system get svc -l gateway.networking.k8s.io/gateway-name=aidesk -o jsonpath='{.items[0].spec.ports[?(@.port==443)].nodePort}')
curl -skS --resolve aidesk.local:${NODE_HTTPS}:${MINIKUBE_IP} https://aidesk.local:${NODE_HTTPS}/api/health/ready
```

Then install [Observability](observability.md) and [Headlamp](headlamp.md). Repeat the scenarios in [Checks](checks.md).

## Stop

```bash
minikube stop
```

`minikube stop` keeps the cluster. `minikube delete` removes it.
