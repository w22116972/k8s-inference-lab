#!/usr/bin/env bash
# Lab 09: break one pod's cold start into stages from Kubernetes timestamps (read-only).
#   scripts/cold-start-timeline.sh <namespace> <pod>
# Run it soon after the pod becomes Ready: events (image pull) expire after about an hour.
# Stages that cannot be derived are printed as "n/a" instead of guessed.
# jq programs use jq variables ($t, $r) inside single quotes on purpose.
# shellcheck disable=SC2016
set -euo pipefail
NS=${1:?namespace}
POD=${2:?pod}
command -v jq >/dev/null || { echo "needs jq" >&2; exit 1; }

pod=$(kubectl -n "$NS" get pod "$POD" -o json)
node=$(jq -r '.spec.nodeName // empty' <<<"$pod")
cond() { jq -r --arg t "$1" '.status.conditions[]? | select(.type==$t and .status=="True") | .lastTransitionTime' <<<"$pod"; }

created=$(jq -r '.metadata.creationTimestamp' <<<"$pod")
scheduled=$(cond PodScheduled)
started=$(jq -r '.status.containerStatuses[0].state.running.startedAt // empty' <<<"$pod")
ready=$(cond Ready)

node_created=n/a; node_ready=n/a; dp_ready=n/a
if [ -n "$node" ]; then
  n=$(kubectl get node "$node" -o json)
  node_created=$(jq -r '.metadata.creationTimestamp' <<<"$n")
  node_ready=$(jq -r '.status.conditions[] | select(.type=="Ready" and .status=="True") | .lastTransitionTime' <<<"$n")
  dp_ready=$(kubectl get pods -n gpu-operator -l app=nvidia-device-plugin-daemonset \
    --field-selector spec.nodeName="$node" -o json \
    | jq -r '[.items[].status.conditions[]? | select(.type=="Ready" and .status=="True") | .lastTransitionTime][0] // "n/a"')
fi

events=$(kubectl -n "$NS" get events --field-selector involvedObject.name="$POD" -o json)
ev() { jq -r --arg r "$1" '[.items[] | select(.reason==$r) | (.eventTime // .firstTimestamp)] | sort | .[0] // "n/a"' <<<"$events"; }
pulling=$(ev Pulling)
pulled=$(ev Pulled)

ts() { case "$1" in "" | n/a) echo "" ;; *) jq -rn --arg t "$1" '$t | sub("\\.[0-9]+"; "") | fromdateiso8601' ;; esac; }
delta() {
  local a b
  a=$(ts "$1")
  b=$(ts "$2")
  if [ -n "$a" ] && [ -n "$b" ]; then echo "$((b - a))s"; else echo "n/a"; fi
}

printf '%-34s %s\n' "pod created" "$created" "node created (Karpenter launch)" "$node_created" \
  "node Ready" "$node_ready" "device plugin Ready on node" "$dp_ready" "pod scheduled" "${scheduled:-n/a}" \
  "image pull started" "$pulling" "image pulled" "$pulled" "container started" "${started:-n/a}" "pod Ready" "${ready:-n/a}"
echo
printf '%-34s %s\n' "pod created -> node created" "$(delta "$created" "$node_created")" \
  "node created -> node Ready" "$(delta "$node_created" "$node_ready")" \
  "node Ready -> device plugin Ready" "$(delta "$node_ready" "$dp_ready")" \
  "image pull" "$(delta "$pulling" "$pulled")" \
  "container start -> Ready (download + load)" "$(delta "${started:-n/a}" "${ready:-n/a}")" \
  "TOTAL pod created -> Ready" "$(delta "$created" "${ready:-n/a}")"
echo
echo "Note: if the node already existed, 'node created' is earlier than 'pod created' and those stages do not apply."
