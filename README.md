# Backend application on Kubernetes

Kubernetes setup for a typical backend application. Application Source: [AIDesk Mini](https://github.com/YahorDubrouski/aidesk-mini).

This repository implements:

- Deployment for the API and Horizon worker
- HTTPS through Gateway and HTTPRoute
- HPA by CPU
- MySQL and Redis on StatefulSet and PVC
- NetworkPolicy between namespaces
- Logs and metrics in Grafana
- Cluster UI in Headlamp

![AIDesk Mini on Minikube: Gateway HTTPS, API, worker, MySQL, Redis, and observability](docs/diagrams/architecture.png)

![Headlamp: three api replicas, worker, mysql, and redis pods in namespace aidesk](docs/screenshots/headlamp-aidesk-pods.png)

![Grafana AIDesk dashboard: CPU, memory, and restarts](docs/screenshots/grafana-aidesk.png)

![Grafana Logs Drilldown: api logs for sentry-demo, with container, pod, and service labels](docs/screenshots/grafana-logs-services.png)

## Docs

- [Install](docs/install.md)
- [Application image](docs/image.md)
- [Observability](docs/observability.md)
- [Headlamp](docs/headlamp.md)
- [Checks](docs/checks.md)
- [Repository layout](docs/layout.md)
