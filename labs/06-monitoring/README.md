# Lab 06 · Monitoring

**Deliverable:** Grafana dashboards and alerts.
**Hardware:** 1 GPU
**Concepts:** [guide](https://anderwang.com/k8s-inference-guide/chapters/f-observability/)

> Run only in your own lab or an authorized dev/staging cluster. GPU instances bill by the hour: scale
> GPU NodePools to zero or destroy the environment when you stop.

## Steps

1. Argo CD deploys kube-prometheus-stack and `observability/` (dashboards + PrometheusRules).
2. Open Grafana:
   ```bash
   kubectl -n monitoring port-forward svc/kube-prometheus-stack-grafana 3000:80
   kubectl -n monitoring get secret kube-prometheus-stack-grafana -o jsonpath='{.data.admin-password}' | base64 -d
   ```
3. Check that vLLM metric names match the dashboards: `kubectl -n models exec deploy/qwen2-5-1-5b -- curl -s localhost:8000/metrics | grep '^vllm:' | cut -d'{' -f1 | sort -u`. If names differ in your version, fix `observability/dashboards/generate.py` and regenerate.
4. Set prices in `observability/rules/cost.yaml` (source + date) so the cost dashboard shows data.
5. Make one alert fire on purpose (e.g. runbook 08's queueing) and capture it in Alertmanager.

## Evidence to keep

- [ ] Screenshots of the three dashboards under load
- [ ] Rules loaded (`kubectl -n monitoring get prometheusrules`)
- [ ] One alert that actually fired

Put results in `results/` (see [results/README.md](../../results/README.md)). Report only what you measured.
