#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="$ROOT_DIR/.env"

set_env() {
  local key="$1"
  local value="$2"
  local tmp
  tmp="$(mktemp)"
  awk -v key="$key" -v value="$value" '
    BEGIN { found = 0 }
    $0 ~ "^" key "=" { print key "=" value; found = 1; next }
    { print }
    END { if (!found) print key "=" value }
  ' "$ENV_FILE" > "$tmp"
  mv "$tmp" "$ENV_FILE"
}

if ! command -v docker >/dev/null 2>&1; then
  echo "Docker is required. Install Docker first or use scripts/install-host.sh." >&2
  exit 1
fi

if docker compose version >/dev/null 2>&1; then
  COMPOSE=(docker compose)
elif command -v docker-compose >/dev/null 2>&1; then
  COMPOSE=(docker-compose)
else
  echo "Docker Compose is required." >&2
  exit 1
fi

cd "$ROOT_DIR"

if [[ ! -f "$ENV_FILE" ]]; then
  cp .env.example .env
fi

set -a
# shellcheck disable=SC1090
. "$ENV_FILE"
set +a

if [[ -z "${HYSTERIA_CERT_PATH:-}" && -f "$ROOT_DIR/certs/fullchain.pem" && -f "$ROOT_DIR/certs/privkey.pem" ]]; then
  set_env HYSTERIA_CERT_PATH /etc/proxy-accelerator/certs/fullchain.pem
  set_env HYSTERIA_KEY_PATH /etc/proxy-accelerator/certs/privkey.pem
fi

docker pull ghcr.io/xtls/xray-core:latest
docker pull tobyxdd/hysteria:latest
bash scripts/generate-configs.sh
"${COMPOSE[@]}" up -d

echo "Docker install complete."
echo "Client configs:"
echo "  $ROOT_DIR/generated/client/mihomo.yaml"
echo "  $ROOT_DIR/generated/client/sing-box.json"
echo "  $ROOT_DIR/generated/client/share-links.txt"
