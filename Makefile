# Local and CI validation. Nothing here talks to AWS or a cluster.
#   make validate   # needs terraform, helm, kubectl; kubeconform, promtool + yq, shellcheck are used when installed
SHELL := /bin/bash
ENVS := dev staging
CRD_SCHEMAS := https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json
KUBECONFORM := kubeconform -strict -summary -ignore-missing-schemas -schema-location default -schema-location '$(CRD_SCHEMAS)'

.PHONY: validate fmt helm manifests router observability test shell

validate: fmt helm manifests observability test shell

fmt:
	terraform fmt -check -recursive

# Render every chart with every environment (and every model) values; fail on lint or schema errors.
helm:
	@set -euo pipefail; for e in $(ENVS); do V=environments/$$e/values; \
	  for m in $$V/models/*.yaml; do \
	    echo "== $$e $$(basename $$m)"; \
	    helm lint charts/vllm-model -f $$V/vllm-common.yaml -f $$m --quiet; \
	    out=$$(helm template x charts/vllm-model -n models -f $$V/vllm-common.yaml -f $$m); \
	    if command -v kubeconform >/dev/null; then echo "$$out" | $(KUBECONFORM) -; fi; \
	  done; \
	  echo "== $$e gpu-nodepools / model-gateway / gitops"; \
	  helm lint charts/gpu-nodepools -f $$V/gpu-nodepools.yaml --quiet; \
	  helm lint charts/model-gateway -f $$V/model-gateway.yaml --quiet; \
	  if command -v kubeconform >/dev/null; then \
	    helm template x charts/gpu-nodepools -f $$V/gpu-nodepools.yaml | $(KUBECONFORM) -; \
	    helm template x charts/model-gateway -n models -f $$V/model-gateway.yaml | $(KUBECONFORM) -; \
	    $(KUBECONFORM) gitops/$$e/*.yaml; \
	  fi; \
	done

observability:
	@set -euo pipefail; kubectl kustomize observability > /dev/null; echo "kustomize ok"; \
	if command -v kubeconform >/dev/null; then kubectl kustomize observability | $(KUBECONFORM) -; fi; \
	if command -v promtool >/dev/null && command -v yq >/dev/null; then \
	  for f in observability/rules/*.yaml; do yq '.spec' $$f > /tmp/$$(basename $$f); promtool check rules /tmp/$$(basename $$f); done; \
	else echo "skip promtool (needs promtool and yq)"; fi; \
	python3 observability/dashboards/generate.py >/dev/null; \
	git diff --exit-code -- observability/dashboards || { echo "dashboards out of date: run python3 observability/dashboards/generate.py and commit"; exit 1; }

# Lab-only manifests applied with kubectl (labs 14, 17, 18). CRDs without a published schema are skipped.
manifests:
	@set -euo pipefail; kubectl kustomize disaggregation > /dev/null; echo "kustomize disaggregation ok"; \
	if command -v kubeconform >/dev/null; then \
	  kubectl kustomize disaggregation | $(KUBECONFORM) -; \
	  $(KUBECONFORM) scheduling/dra/resourceclaimtemplates.yaml scheduling/dra/gpu-claim-pod.yaml scheduling/kueue/*.yaml engines/*.yaml; \
	else echo "skip kubeconform (not installed)"; fi

# Render the llm-d router chart (pulled from ghcr.io) with the lab 13 and 14 values. Needs network; CI runs it.
ROUTER_CHART := oci://ghcr.io/llm-d/charts/llm-d-router-standalone
ROUTER_CHART_VERSION := v1.1.0
router:
	@set -euo pipefail; \
	helm template routing $(ROUTER_CHART) --version $(ROUTER_CHART_VERSION) -n models -f routing/router-values.yaml > /dev/null && echo "router values ok"; \
	helm template pd $(ROUTER_CHART) --version $(ROUTER_CHART_VERSION) -n models -f disaggregation/router-values.yaml > /dev/null && echo "pd router values ok"

test:
	python3 -m unittest discover -s benchmarks/tests

shell:
	@if command -v shellcheck >/dev/null; then shellcheck scripts/*.sh benchmarks/*.sh; else bash -n scripts/*.sh benchmarks/*.sh && echo "bash -n ok (install shellcheck for full checks)"; fi
