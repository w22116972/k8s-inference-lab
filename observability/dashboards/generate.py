#!/usr/bin/env python3
"""Generate the three Grafana dashboards (GPU infrastructure, inference, cost) as JSON.

Edit this file, not the JSON: `python3 observability/dashboards/generate.py` rewrites the JSON files,
and CI fails if they are out of date. Metric names: DCGM exporter defaults and vLLM v0.35.x.
"""
import json
from pathlib import Path

HERE = Path(__file__).parent
DS = {"type": "prometheus", "uid": "${datasource}"}


def panel(pid, title, exprs, x, y, w=12, h=8, unit="short", kind="timeseries", desc="", legend=None):
    targets = [
        {"refId": chr(65 + i), "datasource": DS, "expr": e, "legendFormat": (legend[i] if legend else "__auto")}
        for i, e in enumerate(exprs)
    ]
    p = {
        "id": pid, "type": kind, "title": title, "description": desc, "datasource": DS,
        "gridPos": {"x": x, "y": y, "w": w, "h": h},
        "fieldConfig": {"defaults": {"unit": unit}, "overrides": []},
        "targets": targets,
    }
    if kind == "timeseries":
        p["options"] = {"legend": {"displayMode": "list", "placement": "bottom"}, "tooltip": {"mode": "multi"}}
    if kind == "stat":
        p["options"] = {"reduceOptions": {"calcs": ["lastNotNull"]}, "colorMode": "none"}
    return p


def dashboard(uid, title, panels, desc, model_var=False):
    templating = [{
        "name": "datasource", "type": "datasource", "query": "prometheus", "label": "Prometheus",
        "current": {}, "hide": 0,
    }]
    if model_var:
        templating.append({
            "name": "model", "type": "query", "datasource": DS, "label": "Model",
            "query": {"query": "label_values(vllm:num_requests_running, model_name)", "refId": "model"},
            "includeAll": True, "multi": True, "current": {}, "refresh": 2, "hide": 0,
        })
    return {
        "uid": uid, "title": title, "description": desc, "tags": ["k8s-inference-lab"],
        "schemaVersion": 39, "version": 1, "editable": True, "refresh": "30s",
        "time": {"from": "now-1h", "to": "now"},
        "templating": {"list": templating}, "panels": panels,
    }


M = 'model_name=~"$model"'
q = lambda p, metric: (  # noqa: E731 - p-quantile of a vLLM histogram, per model
    f"histogram_quantile({p}, sum by (le, model_name) (rate({metric}_bucket{{{M}}}[5m])))"
)

gpu = dashboard("k8s-inference-gpu", "K8s Inference · GPU infrastructure", [
    panel(1, "GPU nodes", ["count(kube_node_labels{label_karpenter_k8s_aws_instance_gpu_name!=\"\"})"], 0, 0, 6, 4, kind="stat"),
    panel(2, "Allocatable GPUs", ["sum(kube_node_status_allocatable{resource=\"nvidia_com_gpu\"})"], 6, 0, 6, 4, kind="stat"),
    panel(3, "Requested GPUs", ["sum(kube_pod_container_resource_requests{resource=\"nvidia_com_gpu\"})"], 12, 0, 6, 4, kind="stat"),
    panel(4, "Pending GPU pods", ["count((kube_pod_status_phase{phase=\"Pending\"} == 1) and on (namespace, pod) kube_pod_container_resource_requests{resource=\"nvidia_com_gpu\"} > 0) or vector(0)"], 18, 0, 6, 4, kind="stat"),
    panel(5, "GPU utilization (kernel active time, not efficiency)", ["DCGM_FI_DEV_GPU_UTIL"], 0, 4, unit="percent",
          desc="Fraction of time a kernel was running. High during decode even with small batches; compare with SM active.", legend=["{{Hostname}} gpu{{gpu}}"]),
    panel(6, "SM active / DRAM active (profiling)", ["DCGM_FI_PROF_SM_ACTIVE", "DCGM_FI_PROF_DRAM_ACTIVE"], 12, 4, unit="percentunit",
          desc="Needs profiling metrics enabled in dcgm-exporter; empty if unsupported.", legend=["SM {{Hostname}} gpu{{gpu}}", "DRAM {{Hostname}} gpu{{gpu}}"]),
    panel(7, "Framebuffer used (vLLM pre-allocates KV cache, so this stays high)", ["DCGM_FI_DEV_FB_USED"], 0, 12, unit="decmbytes", legend=["{{Hostname}} gpu{{gpu}}"]),
    panel(8, "Temperature", ["DCGM_FI_DEV_GPU_TEMP"], 12, 12, 6, unit="celsius", legend=["{{Hostname}} gpu{{gpu}}"]),
    panel(9, "Power", ["DCGM_FI_DEV_POWER_USAGE"], 18, 12, 6, unit="watt", legend=["{{Hostname}} gpu{{gpu}}"]),
    panel(10, "Last XID error (0 = none)", ["max by (Hostname, gpu) (DCGM_FI_DEV_XID_ERRORS)"], 0, 20, 24, 6, legend=["{{Hostname}} gpu{{gpu}}"]),
], "Hardware and capacity: DCGM exporter + kube-state-metrics.")

inference = dashboard("k8s-inference-inference", "K8s Inference · Inference performance", [
    panel(1, "p50 / p95 TTFT", [q(0.5, "vllm:time_to_first_token_seconds"), q(0.95, "vllm:time_to_first_token_seconds")], 0, 0, unit="s",
          desc="Sum buckets across pods, then histogram_quantile. Never average per-pod quantiles.", legend=["p50 {{model_name}}", "p95 {{model_name}}"]),
    panel(2, "p50 / p95 inter-token latency", [q(0.5, "vllm:inter_token_latency_seconds"), q(0.95, "vllm:inter_token_latency_seconds")], 12, 0, unit="s",
          legend=["p50 {{model_name}}", "p95 {{model_name}}"]),
    panel(3, "p95 end-to-end latency", [q(0.95, "vllm:e2e_request_latency_seconds")], 0, 8, unit="s", legend=["{{model_name}}"]),
    panel(4, "p95 queue time inside vLLM", [q(0.95, "vllm:request_queue_time_seconds")], 12, 8, unit="s", legend=["{{model_name}}"]),
    panel(5, "Running / waiting requests (scaling signal)", [f"sum by (model_name) (vllm:num_requests_running{{{M}}})", f"sum by (model_name) (vllm:num_requests_waiting{{{M}}})"], 0, 16,
          legend=["running {{model_name}}", "waiting {{model_name}}"]),
    panel(6, "KV cache usage", [f"max by (model_name) (vllm:kv_cache_usage_perc{{{M}}})"], 12, 16, unit="percentunit", legend=["{{model_name}}"]),
    panel(7, "Output tokens/s", [f"sum by (model_name) (rate(vllm:generation_tokens_total{{{M}}}[5m]))"], 0, 24, legend=["{{model_name}}"]),
    panel(8, "Preemptions/s", [f"sum by (model_name) (rate(vllm:num_preemptions_total{{{M}}}[5m]))"], 12, 24, 6, legend=["{{model_name}}"]),
    panel(9, "Replicas (ready)", ["sum by (deployment) (kube_deployment_status_replicas_ready{namespace=\"models\"})"], 18, 24, 6, legend=["{{deployment}}"]),
    panel(10, "Prefix cache hit rate", [f"sum by (model_name) (rate(vllm:prefix_cache_hits_total{{{M}}}[5m])) / sum by (model_name) (rate(vllm:prefix_cache_queries_total{{{M}}}[5m]))"], 0, 32,
          unit="percentunit", desc="Share of prompt tokens served from cached KV blocks. Prefix-aware routing (lab 13) should raise it.", legend=["{{model_name}}"]),
    panel(11, "Speculative decoding acceptance rate", [f"sum by (model_name) (rate(vllm:spec_decode_num_accepted_tokens_total{{{M}}}[5m])) / sum by (model_name) (rate(vllm:spec_decode_num_draft_tokens_total{{{M}}}[5m]))"], 12, 32,
          unit="percentunit", desc="Accepted / proposed draft tokens. Empty unless a model runs with --speculative-config (lab 18).", legend=["{{model_name}}"]),
], "Serving: vLLM /metrics (v0.35.x names).", model_var=True)

cost = dashboard("k8s-inference-cost", "K8s Inference · Cost (GPU-only estimate)", [
    panel(1, "GPU cost per hour (USD, set prices in observability/rules/cost.yaml)", ["ai_infra:gpu_cost_usd_per_hour"], 0, 0, 8, 5, unit="currencyUSD", kind="stat",
          desc="No data means prices are still 0 (unset) in the recording rules."),
    panel(2, "Output tokens/s", ["ai_infra:output_tokens_per_second"], 8, 0, 8, 5, kind="stat"),
    panel(3, "Cost per 1M output tokens (last hour, idle included)", ["ai_infra:gpu_cost_usd_per_million_output_tokens"], 16, 0, 8, 5, unit="currencyUSD", kind="stat",
          desc="GPU-only. Excludes control plane, system nodes, storage, network. Compare configurations only at loads that meet the SLO."),
    panel(4, "GPU nodes by instance type", ["ai_infra:gpu_nodes:count_by_type"], 0, 5, legend=["{{instance_type}}"]),
    panel(5, "Cost per 1M output tokens over time", ["ai_infra:gpu_cost_usd_per_million_output_tokens"], 12, 5, unit="currencyUSD"),
], "GPU-only cost estimate from recording rules. Prices are configuration, not live data.")

for name, d in [("gpu-infrastructure", gpu), ("inference", inference), ("cost", cost)]:
    (HERE / f"{name}.json").write_text(json.dumps(d, indent=2, ensure_ascii=False) + "\n")
print("wrote 3 dashboards")
