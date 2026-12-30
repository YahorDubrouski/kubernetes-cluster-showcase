# Observability

[Back to README](../README.md)

Fluent Bit, Loki, Prometheus, and Grafana run in `observability`. They stay outside `aidesk-stack`. Install them after the [application stack](install.md).

Loki stores application logs for 14 days. Install it before Fluent Bit, so the collector has a destination.

```bash
helm upgrade --install loki \
  oci://ghcr.io/grafana-community/helm-charts/loki \
  --version 22.8.1 \
  -n observability \
  -f manifests/observability/loki-values.yaml
```

Fluent Bit is a DaemonSet. It reads `/var/log/containers` on the node and sends logs tagged `kube.aidesk.*` to Loki.

```bash
helm upgrade --install fluent-bit-collector \
  oci://ghcr.io/fluent/helm-charts/fluent-bit-collector \
  --version 1.2.0 \
  -n observability \
  -f manifests/observability/fluent-bit-values.yaml
```

```bash
helm upgrade --install kube-prometheus-stack \
  oci://ghcr.io/prometheus-community/charts/kube-prometheus-stack \
  --version 96.13.1 \
  -n observability \
  -f manifests/observability/kube-prometheus-stack-values.yaml \
  -f manifests/observability/values.secret.yaml

kubectl apply -f manifests/observability/grafana-dashboard-aidesk.yaml
```

Prometheus keeps metrics for 14 days on a `retain` volume. Grafana loads the AIDesk dashboard from git: CPU, memory, restarts, and logs. Each log line starts with the container and pod, for example `[api] api-8657b4c797-ntkpb: ...`.

```bash
kubectl -n observability get ds,pods,pvc
kubectl -n observability port-forward svc/kube-prometheus-stack-grafana 3000:80
```

Open `http://127.0.0.1:3000`. Login is `admin` and the password from `manifests/observability/values.secret.yaml`. Open the **AIDesk** dashboard. Keep the port-forward running while Grafana is open.

![AIDesk dashboard: CPU, memory, and restarts](screenshots/grafana-aidesk.png)

In Grafana, open **Drilldown → Logs**. Filter by `service_name`: `api`, `horizon`, or `redis`. A line filter such as `sentry-demo` shows request logs. Click a line to see `container_name`, `pod_name`, `namespace_name`, and `service_name`.

![API logs for sentry-demo, with container, pod, and service labels](screenshots/grafana-logs-services.png)

Horizon jobs show as `RUNNING` and `DONE`:

![Horizon logs](screenshots/grafana-logs-horizon.png)
