#!/usr/bin/env bash
# Requests the vote page through the Gateway and counts the answers of each version.
#   ./count.sh [requests] [address]
set -euo pipefail
requests="${1:-200}"
address="${2:-http://localhost:8080}"

for _ in $(seq "$requests"); do
  page="$(curl -s -m 5 -H 'Host: vote.localhost' "$address" || true)"
  grep -o 'Version [0-9.]*[0-9]' <<< "$page" || echo "no answer"
done | sort | uniq -c
