# Headlamp

[Back to README](../README.md)

Headlamp is the cluster UI. It runs in `observability` and stays outside `aidesk-stack`.

`manifests/observability/headlamp-values.yaml` keeps the Service as `ClusterIP` and binds the Headlamp ServiceAccount to `cluster-admin`. That is enough for this local Minikube cluster.

```bash
helm repo add headlamp https://kubernetes-sigs.github.io/headlamp/
helm repo update headlamp

helm upgrade --install headlamp headlamp/headlamp \
  --version 0.47.0 \
  -n observability \
  -f manifests/observability/headlamp-values.yaml
```

The chart creates ServiceAccount `headlamp` and ClusterRoleBinding `headlamp-admin`. Create a login token from that ServiceAccount:

```bash
kubectl -n observability create token headlamp --duration=24h
kubectl -n observability port-forward svc/headlamp 4466:80
```

Open `http://127.0.0.1:4466` and paste the token. Keep the port-forward running while Headlamp is open.

Check: in namespace `aidesk`, Pods show `api`, `worker`, `mysql`, and `redis`. After CPU load, HPA can keep three `api` replicas. Deployments show `api` and `worker`. Stateful Sets show `mysql` and `redis`.

![Headlamp pods in aidesk](screenshots/headlamp-aidesk-pods.png)

![Headlamp deployments in aidesk](screenshots/headlamp-aidesk-deployments.png)

![Headlamp stateful sets in aidesk](screenshots/headlamp-aidesk-statefulsets.png)
