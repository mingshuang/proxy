#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="$ROOT_DIR/.env"

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Run as root: sudo bash scripts/install-web-frontends.sh" >&2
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
WEB_FRONTEND_PORT="${WEB_FRONTEND_PORT:-443}"
WEB_TLS_INTERNAL_PORT="${WEB_TLS_INTERNAL_PORT:-2443}"
XRAY_INTERNAL_PORT="${XRAY_INTERNAL_PORT:-1443}"
MCP_DOMAIN="${MCP_DOMAIN:-mcp.peakx.dpdns.org}"
MCP_BACKEND_PORT="${MCP_BACKEND_PORT:-8001}"
PT_DOMAIN="${PT_DOMAIN:-pt.peakx.dpdns.org}"
PT_BACKEND_PORT="${PT_BACKEND_PORT:-8002}"
WEBROOT="${WEBROOT:-/usr/share/nginx/html}"
WEB_CERT_NAME="${WEB_CERT_NAME:-$MCP_DOMAIN}"
WEB_CERT_DIR="/etc/letsencrypt/live/$WEB_CERT_NAME"
XRAY_CERT_PATH="${GRPC_CERT_PATH:-/etc/proxy-accelerator/certs/fullchain.pem}"
XRAY_KEY_PATH="${GRPC_KEY_PATH:-/etc/proxy-accelerator/certs/privkey.pem}"
BACKUP_DIR="/root/proxy-frontend-backup-$(date +%Y%m%d-%H%M%S)"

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

install_packages() {
  local packages=()
  command -v nginx >/dev/null 2>&1 || packages+=(nginx)
  command -v certbot >/dev/null 2>&1 || packages+=(certbot)
  command -v haproxy >/dev/null 2>&1 || packages+=(haproxy)
  if [[ "${#packages[@]}" -eq 0 ]]; then
    return
  fi

  local temp_swap=""
  if [[ -r /proc/meminfo ]] && ! swapon --show --noheadings | grep -q .; then
    local mem_total_kb
    mem_total_kb="$(awk '/MemTotal:/ {print $2}' /proc/meminfo)"
    if [[ "${mem_total_kb:-0}" -lt 1572864 ]]; then
      temp_swap="/tmp/proxy-install.swap"
      if [[ ! -f "$temp_swap" ]]; then
        fallocate -l 1024M "$temp_swap" 2>/dev/null || dd if=/dev/zero of="$temp_swap" bs=1M count=1024
        chmod 600 "$temp_swap"
        mkswap "$temp_swap" >/dev/null
      fi
      swapon "$temp_swap" || temp_swap=""
    fi
  fi

  if [[ -f /etc/debian_version ]]; then
    apt-get update
    DEBIAN_FRONTEND=noninteractive apt-get install -y ca-certificates "${packages[@]}"
  elif [[ -f /etc/redhat-release || -f /etc/system-release ]]; then
    if command -v dnf >/dev/null 2>&1; then
      dnf install -y ca-certificates "${packages[@]}"
    else
      yum install -y ca-certificates "${packages[@]}"
    fi
  else
    echo "Unsupported Linux distribution. Use Debian/Ubuntu/Amazon Linux/RHEL compatible systems." >&2
    exit 1
  fi

  if [[ -n "$temp_swap" ]]; then
    swapoff "$temp_swap" >/dev/null 2>&1 || true
    rm -f "$temp_swap"
  fi
}

backup_existing() {
  install -d -m 0700 "$BACKUP_DIR"
  cp -a "$ENV_FILE" "$BACKUP_DIR/.env" 2>/dev/null || true
  cp -a /usr/local/etc/xray/config.json "$BACKUP_DIR/xray.json" 2>/dev/null || true
  cp -a /etc/nginx/conf.d/peakx-webapps.conf "$BACKUP_DIR/peakx-webapps.conf" 2>/dev/null || true
  cp -a /etc/haproxy/haproxy.cfg "$BACKUP_DIR/haproxy.cfg" 2>/dev/null || true
  cp -a /etc/letsencrypt/renewal-hooks/deploy/restart-hysteria.sh "$BACKUP_DIR/restart-hysteria.sh" 2>/dev/null || true
}

configure_firewall() {
  if command -v ufw >/dev/null 2>&1; then
    ufw allow 80/tcp || true
    ufw allow "$WEB_FRONTEND_PORT/tcp" || true
  fi

  if command -v firewall-cmd >/dev/null 2>&1 && systemctl is-active --quiet firewalld; then
    firewall-cmd --permanent --add-service=http >/dev/null || true
    firewall-cmd --permanent --add-port="$WEB_FRONTEND_PORT/tcp" >/dev/null || true
    firewall-cmd --reload >/dev/null || true
  fi
}

issue_cert() {
  install -d -m 0755 "$WEBROOT/.well-known/acme-challenge"
  systemctl enable --now nginx.service >/dev/null 2>&1 || systemctl enable --now nginx >/dev/null 2>&1 || true

  certbot certonly --webroot \
    --webroot-path "$WEBROOT" \
    --non-interactive \
    --agree-tos \
    --email "admin@$PROXY_DOMAIN" \
    --cert-name "$WEB_CERT_NAME" \
    --expand \
    -d "$MCP_DOMAIN" \
    -d "$PT_DOMAIN"
}

configure_nginx() {
  cat > /etc/nginx/conf.d/peakx-webapps.conf <<EOF
map \$http_upgrade \$connection_upgrade {
    default upgrade;
    '' close;
}

server {
    listen 127.0.0.1:$WEB_TLS_INTERNAL_PORT ssl http2;
    server_name $MCP_DOMAIN;

    ssl_certificate $WEB_CERT_DIR/fullchain.pem;
    ssl_certificate_key $WEB_CERT_DIR/privkey.pem;
    ssl_session_cache shared:peakx_mcp_ssl:10m;
    ssl_session_timeout 1d;

    location / {
        proxy_pass http://127.0.0.1:$MCP_BACKEND_PORT;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto https;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection \$connection_upgrade;
        proxy_buffering off;
        proxy_request_buffering off;
        proxy_read_timeout 3600s;
        proxy_send_timeout 3600s;
        client_max_body_size 100m;
    }
}

server {
    listen 127.0.0.1:$WEB_TLS_INTERNAL_PORT ssl http2;
    server_name $PT_DOMAIN;

    ssl_certificate $WEB_CERT_DIR/fullchain.pem;
    ssl_certificate_key $WEB_CERT_DIR/privkey.pem;
    ssl_session_cache shared:peakx_pt_ssl:10m;
    ssl_session_timeout 1d;

    location / {
        proxy_pass http://127.0.0.1:$PT_BACKEND_PORT;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto https;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection \$connection_upgrade;
        proxy_buffering off;
        proxy_request_buffering off;
        proxy_read_timeout 3600s;
        proxy_send_timeout 3600s;
        client_max_body_size 100m;
    }
}
EOF

  nginx -t
  systemctl reload nginx.service >/dev/null 2>&1 || systemctl restart nginx.service
}

configure_haproxy() {
  cat > /etc/haproxy/haproxy.cfg <<EOF
global
    log /dev/log local0
    log /dev/log local1 notice
    chroot /var/lib/haproxy
    pidfile /run/haproxy.pid
    maxconn 4096
    user haproxy
    group haproxy
    daemon

defaults
    log global
    mode tcp
    option tcplog
    option dontlognull
    timeout connect 10s
    timeout client 1h
    timeout server 1h

frontend peakx_tls_443
    bind *:$WEB_FRONTEND_PORT
    mode tcp
    tcp-request inspect-delay 5s
    tcp-request content accept if { req_ssl_hello_type 1 }
    use_backend peakx_web_tls if { req.ssl_sni -i $MCP_DOMAIN $PT_DOMAIN }
    default_backend peakx_xray_reality

backend peakx_web_tls
    mode tcp
    server nginx_tls 127.0.0.1:$WEB_TLS_INTERNAL_PORT check

backend peakx_xray_reality
    mode tcp
    server xray_reality 127.0.0.1:$XRAY_INTERNAL_PORT check
EOF

  haproxy -c -f /etc/haproxy/haproxy.cfg
}

configure_renew_hook() {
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

configure_xray_internal() {
  set_env XRAY_PORT "$XRAY_INTERNAL_PORT"
  set_env XRAY_LISTEN "127.0.0.1"
  set_env XRAY_PUBLIC_PORT "$WEB_FRONTEND_PORT"

  bash "$ROOT_DIR/scripts/generate-configs.sh"
  install -d -m 0755 "$(dirname "$XRAY_CERT_PATH")"
  install -m 0644 "/etc/letsencrypt/live/$PROXY_DOMAIN/fullchain.pem" "$XRAY_CERT_PATH"
  install -m 0600 "/etc/letsencrypt/live/$PROXY_DOMAIN/privkey.pem" "$XRAY_KEY_PATH"
  chown nobody:nobody "$XRAY_KEY_PATH" 2>/dev/null || true

  if command -v xray >/dev/null 2>&1; then
    xray run -test -config "$ROOT_DIR/generated/server/xray.json"
  fi

  install -Dm644 "$ROOT_DIR/generated/server/xray.json" /usr/local/etc/xray/config.json
}

activate_services() {
  if ! systemctl restart xray.service; then
    echo "xray restart failed; restoring previous xray config." >&2
    cp -a "$BACKUP_DIR/xray.json" /usr/local/etc/xray/config.json 2>/dev/null || true
    systemctl restart xray.service >/dev/null 2>&1 || true
    exit 1
  fi

  if ! systemctl enable --now haproxy.service; then
    echo "haproxy start failed; restoring previous xray config." >&2
    cp -a "$BACKUP_DIR/xray.json" /usr/local/etc/xray/config.json 2>/dev/null || true
    systemctl restart xray.service >/dev/null 2>&1 || true
    exit 1
  fi

  systemctl reload nginx.service >/dev/null 2>&1 || systemctl restart nginx.service
}

install_packages
backup_existing
configure_firewall
issue_cert
configure_nginx
configure_haproxy
configure_renew_hook
configure_xray_internal
activate_services

echo "Web frontends installed."
echo "  https://$MCP_DOMAIN -> http://127.0.0.1:$MCP_BACKEND_PORT"
echo "  https://$PT_DOMAIN -> http://127.0.0.1:$PT_BACKEND_PORT"
echo "  Xray REALITY internal: 127.0.0.1:$XRAY_INTERNAL_PORT, public: $WEB_FRONTEND_PORT"
echo "Backup: $BACKUP_DIR"
