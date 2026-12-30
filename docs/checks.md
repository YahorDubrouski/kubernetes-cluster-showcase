# Checks

[Back to README](../README.md)

Run these after [Install](install.md), [Observability](observability.md), and [Headlamp](headlamp.md).

## API and worker

```bash
kubectl -n aidesk get deploy,sts,svc,pods
kubectl -n aidesk exec deploy/worker -- php artisan horizon:status
```

`api` and `worker` are Deployments. `mysql` and `redis` are StatefulSets. Each Service sends traffic to its pods.

Liveness is `/api/health/live`. Readiness is `/api/health/ready`. CPU and memory requests and limits are on the API container. Laravel settings come from ConfigMap `api` and Secret `api`.

## Gateway

```bash
curl -skS https://aidesk.local/api/health/ready
```

HTTP on port 80 redirects to HTTPS. If the tunnel is down, use the NodePort command in [Install](install.md).

## Data

MySQL keeps `/var/lib/mysql` on PersistentVolumeClaim `mysql-data-mysql-0`. Redis keeps its data on `redis-data-redis-0`.

```bash
kubectl -n aidesk exec mysql-0 -- sh -c 'mysql -uaidesk -p"$MYSQL_PASSWORD" aidesk -N -e "SELECT COUNT(*) FROM migrations;"'
kubectl -n aidesk delete pod mysql-0
kubectl -n aidesk wait --for=condition=Ready pod/mysql-0 --timeout=180s
kubectl -n aidesk exec mysql-0 -- sh -c 'mysql -uaidesk -p"$MYSQL_PASSWORD" aidesk -N -e "SELECT COUNT(*) FROM migrations;"'
```

The migration count stays the same after the MySQL pod is recreated.

## NetworkPolicy

MySQL accepts traffic from the API, the worker, and the migrate Job. From `observability`, MySQL should time out. The API should answer, so Prometheus can scrape metrics.

```bash
kubectl -n aidesk get networkpolicy
kubectl -n observability run mysql-probe --rm -i --restart=Never \
  --image=busybox:1.36 -- nc -zv -w 3 mysql.aidesk 3306
kubectl -n observability run api-probe --rm -i --restart=Never \
  --image=curlimages/curl -- curl -sS --max-time 5 http://api.aidesk/api/health/live
```

## HPA

```bash
kubectl -n aidesk get hpa api
kubectl top pods -n aidesk
```

To see HPA add API replicas, send load through the Gateway, then watch `kubectl -n aidesk get hpa,deploy api`. Stop the load with Ctrl+C.

```bash
for i in 1 2 3 4 5 6 7 8; do
  while true; do curl -skS https://aidesk.local/api/health/live >/dev/null; done &
done
```

## Rolling update and rollback

A Helm upgrade starts a rolling update of the API Deployment. Helm keeps the previous revision, so the release can roll back.

```bash
helm upgrade --install aidesk charts/aidesk-stack -n aidesk \
  -f charts/aidesk-stack/values.yaml \
  -f charts/aidesk-stack/values.local.yaml \
  -f charts/aidesk-stack/values.secret.yaml

helm -n aidesk history aidesk
helm -n aidesk rollback aidesk 1
kubectl -n aidesk rollout status deploy/api --timeout=180s
```

Use the revision that was deployed before the upgrade. After the first install that revision is `1`.
