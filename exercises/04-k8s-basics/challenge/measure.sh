#!/usr/bin/env bash
# Updates vote from 1.0 to 2.0 with the given manifest while a Pod requests it.
#   ./measure.sh k8s/1-default.yaml [runs]
# CONTEXT and NAMESPACE choose where it runs (default: lab, ch04).
set -euo pipefail
cd "$(dirname "$0")"
manifest="$1"
runs="${2:-3}"
k() { kubectl --context "${CONTEXT:-lab}" -n "${NAMESPACE:-ch04}" "$@"; }

k delete pod loop --ignore-not-found --wait >/dev/null
k run loop --image=curlimages/curl:8.23.0 --image-pull-policy=IfNotPresent \
  --restart=Never --command -- sleep 3600 >/dev/null
k wait --for=condition=Ready pod/loop --timeout=60s >/dev/null

for run in $(seq "$runs"); do
  # A new Deployment each time, so that every run starts from three 1.0 Pods.
  k delete deployment vote --ignore-not-found --cascade=foreground >/dev/null
  k apply -f "$manifest" >/dev/null
  k rollout status deployment/vote --timeout=90s >/dev/null
  sleep 5 # without a probe, "rolled out" does not mean that uvicorn answers

  k exec loop -- rm -f /tmp/stop
  log="$(mktemp)"
  k exec -i loop -- sh -c 'cat > /tmp/loop.sh; sh /tmp/loop.sh' < loop.sh > "$log" &
  loop=$!
  sleep 2
  start=$(date +%s)
  k set image deployment/vote vote=vote:2.0 >/dev/null
  k rollout status deployment/vote --timeout=90s >/dev/null
  rollout=$(($(date +%s) - start))
  sleep 5 # catch what fails after the rollout is reported as finished
  k exec loop -- touch /tmp/stop
  wait "$loop"

  total=$(wc -l < "$log" | tr -d ' ')
  failed=$(grep -vc ' 200 ' "$log" || true)
  echo "$manifest run $run: $total requests, $failed failed, rollout ${rollout}s," \
    "by curl exit code: $(grep -v ' 200 ' "$log" | grep -o 'exit=[0-9]*' | sort | uniq -c | xargs)"
  rm -f "$log"
done
k delete pod loop --wait=false >/dev/null
