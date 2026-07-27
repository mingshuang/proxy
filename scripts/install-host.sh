#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="$ROOT_DIR/.env"

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Run as root: sudo bash scripts/install-host.sh" >&2
  exit 1
fi

if [[ ! -f "$ENV_FILE" ]]; then
  cp "$ROOT_DIR/.env.example" "$ENV_FILE"
fi

set -a
# shellcheck disable=SC1090
. "$ENV_FILE"
set +a

PROXY_DOMAIN="${PROXY_DOMAIN:-p.peakx.dpdns.org}"
STOP_LEGACY_DOCKER="${STOP_LEGACY_DOCKER:-true}"
PURGE_LEGACY_V2RAY="${PURGE_LEGACY_V2RAY:-true}"
HYSTERIA_CERT_PATH="${HYSTERIA_CERT_PATH:-/etc/letsencrypt/live/$PROXY_DOMAIN/fullchain.pem}"
HYSTERIA_KEY_PATH="${HYSTERIA_KEY_PATH:-/etc/letsencrypt/live/$PROXY_DOMAIN/privkey.pem}"
GRPC_CERT_PATH="${GRPC_CERT_PATH:-/etc/proxy-accelerator/certs/fullchain.pem}"
GRPC_KEY_PATH="${GRPC_KEY_PATH:-/etc/proxy-accelerator/certs/privkey.pem}"
XHTTP_CERT_PATH="${XHTTP_CERT_PATH:-/etc/proxy-accelerator/certs/fullchain.pem}"
XHTTP_KEY_PATH="${XHTTP_KEY_PATH:-/etc/proxy-accelerator/certs/privkey.pem}"

install_packages() {
  if [[ -f /etc/debian_version ]]; then
    apt-get update
    DEBIAN_FRONTEND=noninteractive apt-get install -y ca-certificates curl openssl certbot gawk
  elif [[ -f /etc/redhat-release || -f /etc/system-release ]]; then
    if command -v dnf >/dev/null 2>&1; then
      dnf install -y ca-certificates curl openssl certbot gawk
    else
      yum install -y ca-certificates curl openssl certbot gawk
    fi
  else
    echo "Unsupported Linux distribution. Use Debian/Ubuntu/Amazon Linux/RHEL compatible systems." >&2
    exit 1
  fi
}

stop_legacy_containers() {
  if [[ "$STOP_LEGACY_DOCKER" != "true" ]] || ! command -v docker >/dev/null 2>&1; then
    return
  fi

  docker stop v2ray-proxy v2ray nginx-camouflage >/dev/null 2>&1 || true
  docker rm v2ray-proxy v2ray nginx-camouflage >/dev/null 2>&1 || true
}

stop_proxy_services() {
  systemctl stop xray.service >/dev/null 2>&1 || true
  systemctl stop hysteria-server.service >/dev/null 2>&1 || true
}

purge_legacy_v2ray() {
  if [[ "$PURGE_LEGACY_V2RAY" != "true" ]]; then
    return
  fi

  systemctl disable --now v2ray.service >/dev/null 2>&1 || true
  systemctl disable --now v2ray@.service >/dev/null 2>&1 || true
  rm -rf /usr/local/etc/v2ray /usr/local/share/v2ray /etc/v2ray /var/log/v2ray
  rm -f /usr/local/bin/v2ray /usr/local/bin/v2ctl /usr/bin/v2ray /usr/bin/v2ctl
  rm -f /etc/systemd/system/v2ray.service /etc/systemd/system/v2ray@.service
  systemctl daemon-reload
}

install_xray() {
  curl -fsSL https://github.com/XTLS/Xray-install/raw/main/install-release.sh -o /tmp/xray-install-release.sh
  bash /tmp/xray-install-release.sh install
  rm -f /tmp/xray-install-release.sh
}

install_hysteria() {
  curl -fsSL https://get.hy2.sh/ -o /tmp/get-hy2.sh
  HYSTERIA_USER=root bash /tmp/get-hy2.sh
  rm -f /tmp/get-hy2.sh
}

issue_certificate() {
  if [[ -f "$HYSTERIA_CERT_PATH" && -f "$HYSTERIA_KEY_PATH" ]]; then
    return
  fi

  certbot certonly --standalone \
    --non-interactive \
    --agree-tos \
    --email "admin@$PROXY_DOMAIN" \
    -d "$PROXY_DOMAIN"
}

install_configs() {
  bash "$ROOT_DIR/scripts/generate-configs.sh"
  install -d -m 0755 "$(dirname "$GRPC_CERT_PATH")"
  install -m 0644 "$HYSTERIA_CERT_PATH" "$GRPC_CERT_PATH"
  install -m 0600 "$HYSTERIA_KEY_PATH" "$GRPC_KEY_PATH"
  chown nobody:nobody "$GRPC_KEY_PATH" 2>/dev/null || true
  if [[ "$XHTTP_CERT_PATH" != "$GRPC_CERT_PATH" || "$XHTTP_KEY_PATH" != "$GRPC_KEY_PATH" ]]; then
    install -d -m 0755 "$(dirname "$XHTTP_CERT_PATH")"
    install -m 0644 "$HYSTERIA_CERT_PATH" "$XHTTP_CERT_PATH"
    install -m 0600 "$HYSTERIA_KEY_PATH" "$XHTTP_KEY_PATH"
    chown nobody:nobody "$XHTTP_KEY_PATH" 2>/dev/null || true
  fi
  install -Dm644 "$ROOT_DIR/generated/server/xray.json" /usr/local/etc/xray/config.json
  install -Dm644 "$ROOT_DIR/generated/server/hysteria.yaml" /etc/hysteria/config.yaml
}

tune_system() {
  cat > /etc/sysctl.d/99-proxy-accelerator.conf <<'EOF'
net.core.default_qdisc=fq
net.ipv4.tcp_congestion_control=bbr
net.core.rmem_max=16777216
net.core.wmem_max=16777216
net.ipv4.udp_rmem_min=8192
net.ipv4.udp_wmem_min=8192
net.ipv4.tcp_fastopen=3
EOF
  sysctl --system >/dev/null || true
}

configure_firewall() {
  if command -v ufw >/dev/null 2>&1; then
    ufw allow 22/tcp || true
    ufw allow 80/tcp || true
    ufw allow 443/tcp || true
    ufw allow 443/udp || true
    ufw allow 8443/tcp || true
    ufw allow 3000/tcp || true
  fi

  if command -v firewall-cmd >/dev/null 2>&1 && systemctl is-active --quiet firewalld; then
    firewall-cmd --permanent --add-service=ssh || true
    firewall-cmd --permanent --add-service=http || true
    firewall-cmd --permanent --add-port=443/tcp || true
    firewall-cmd --permanent --add-port=443/udp || true
    firewall-cmd --permanent --add-port=8443/tcp || true
    firewall-cmd --permanent --add-port=3000/tcp || true
    firewall-cmd --reload || true
  fi
}

install_renew_hook() {
  install -d /etc/letsencrypt/renewal-hooks/deploy
  cat > /etc/letsencrypt/renewal-hooks/deploy/restart-hysteria.sh <<EOF
#!/usr/bin/env bash
set -euo pipefail
domain="$PROXY_DOMAIN"
if [[ -n "\${domain:-}" && -d "/etc/letsencrypt/live/\$domain" ]]; then
  install -d -m 0755 /etc/proxy-accelerator/certs
  install -m 0644 "/etc/letsencrypt/live/\$domain/fullchain.pem" /etc/proxy-accelerator/certs/fullchain.pem
  install -m 0600 "/etc/letsencrypt/live/\$domain/privkey.pem" /etc/proxy-accelerator/certs/privkey.pem
  chown nobody:nobody /etc/proxy-accelerator/certs/privkey.pem 2>/dev/null || true
fi
systemctl restart xray.service >/dev/null 2>&1 || true
systemctl restart hysteria-server.service >/dev/null 2>&1 || true
systemctl reload nginx.service >/dev/null 2>&1 || systemctl restart nginx.service >/dev/null 2>&1 || true
systemctl reload haproxy.service >/dev/null 2>&1 || systemctl restart haproxy.service >/dev/null 2>&1 || true
EOF
  chmod +x /etc/letsencrypt/renewal-hooks/deploy/restart-hysteria.sh
}

install_packages
stop_legacy_containers
purge_legacy_v2ray
install_xray
install_hysteria
stop_proxy_services
configure_firewall
issue_certificate
install_configs
tune_system
install_renew_hook

systemctl enable --now xray.service
systemctl enable --now hysteria-server.service
systemctl restart xray.service
systemctl restart hysteria-server.service

echo "Host install complete."
echo "Client configs:"
echo "  $ROOT_DIR/generated/client/mihomo.yaml"
echo "  $ROOT_DIR/generated/client/sing-box.json"
echo "  $ROOT_DIR/generated/client/share-links.txt"
