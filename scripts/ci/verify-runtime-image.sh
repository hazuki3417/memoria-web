#!/usr/bin/env bash
set -euo pipefail

image="${1:?Runtime image is required}"
export MEMORIA_WEB_IMAGE="$image"

compose=(docker compose --env-file .env.example -f docker-compose.yml)
cleanup() {
  local status=$?
  trap - EXIT
  if (( status != 0 )); then
    "${compose[@]}" logs --no-color web || true
  fi
  "${compose[@]}" down --remove-orphans || status=1
  exit "$status"
}
trap cleanup EXIT

"${compose[@]}" config --quiet
test "$(docker image inspect "$image" --format '{{.Os}}/{{.Architecture}}')" = linux/amd64
test "$(docker image inspect "$image" --format '{{.Config.User}}')" = node
"${compose[@]}" up -d --no-build --pull never --wait --wait-timeout 120 web
