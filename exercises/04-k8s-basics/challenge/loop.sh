#!/bin/sh
# Runs inside a Pod. Requests http://vote every 0.1 s until /tmp/stop exists.
# One line per request: time, HTTP status (000 = no connection), curl exit code,
# and the version in the page.
while [ ! -f /tmp/stop ]; do
  body=$(curl -s --max-time 2 -w '\n%{http_code}' http://vote)
  code=$?
  status=$(echo "$body" | tail -1)
  version=$(echo "$body" | sed -n 's/.*Version \([0-9.]*\),.*/\1/p')
  echo "$(date +%T) $status exit=$code version=${version:--}"
  sleep 0.1
done
