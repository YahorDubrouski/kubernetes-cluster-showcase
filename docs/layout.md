# Repository layout

[Back to README](../README.md)

This repository holds the cluster setup: Helm charts, Kubernetes manifests, the application image build, and these docs. Application source stays in the [AIDesk Mini](https://github.com/YahorDubrouski/aidesk-mini) repo, not in this repo.

## charts/

Helm charts for the application stack.

- `charts/aidesk-stack`: umbrella chart. Installs the application stack, Gateway, and HTTPRoute into namespace `aidesk`. `values.local.yaml` is for Minikube. `values.production.yaml` is for another cluster. `values.secret.yaml` is local and gitignored.
- `charts/api`: Laravel API. Deployment, Service, HPA, NetworkPolicy, and a migration Job.
- `charts/worker`: Horizon worker. Deployment, ConfigMap, and Secret.
- `charts/mysql`: MySQL StatefulSet, PVC, Service, and NetworkPolicy.
- `charts/redis`: Redis StatefulSet, PVC, Service, and NetworkPolicy.

## manifests/

Cluster objects that stay outside Helm.

- `namespaces.yaml`: `aidesk` and `observability`.
- `gatewayclass.yaml`: cluster-scoped GatewayClass for Envoy Gateway.
- `storageclass-retain.yaml`: Retain storage class used on local Minikube.
- `manifests/observability`: Helm values for Loki, Fluent Bit, kube-prometheus-stack, and Headlamp, plus the Grafana dashboard.

## docker/aidesk/

Dockerfile, nginx, PHP-FPM, and Supervisor config for the application image. Build steps are in [Application image](image.md). The application code is copied from a clone of AIDesk Mini; it is not stored in this repository.

## docs/

Install, image, observability, Headlamp, and check pages.

- `docs/diagrams`: architecture diagram.
- `docs/screenshots`: Grafana and Headlamp screenshots.

`certs/` holds local TLS files for `aidesk.local`. It is gitignored. Copy the PEM contents into `charts/aidesk-stack/values.secret.yaml`.
