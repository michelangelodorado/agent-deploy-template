#!/usr/bin/env bash
# App tests, Docker build, then a smoke test of the running container.
# Env: HEALTH_PATH (default /healthz)
set -euo pipefail

health="${HEALTH_PATH:-/healthz}"

if [ -f scripts/test.sh ]; then
  bash scripts/test.sh
else
  echo "::warning::No scripts/test.sh found, skipping app tests"
fi

docker build -t app:verify .

trap 'docker logs smoke 2>&1 | tail -50; docker rm -f smoke >/dev/null 2>&1' EXIT
docker run -d --name smoke -e PORT=10000 -p 127.0.0.1:10000:10000 app:verify

for _ in $(seq 1 30); do
  if curl -fsS --max-time 3 "http://127.0.0.1:10000$health" >/dev/null 2>&1; then
    echo "Smoke test passed: $health"
    exit 0
  fi
  sleep 2
done

echo "::error::The container did not answer on port 10000 at $health"
exit 1
