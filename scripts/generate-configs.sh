#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="$ROOT_DIR/.env"
EXAMPLE_ENV="$ROOT_DIR/.env.example"
SERVER_DIR="$ROOT_DIR/generated/server"
CLIENT_DIR="$ROOT_DIR/generated/client"

if [[ ! -f "$ENV_FILE" ]]; then
  cp "$EXAMPLE_ENV" "$ENV_FILE"
  echo "Created .env from .env.example. Review it before deploying."
fi

set -a
# shellcheck disable=SC1090
. "$ENV_FILE"
set +a

PROXY_DOMAIN="${PROXY_DOMAIN:-p.peakx.dpdns.org}"
CLIENT_SERVER="${CLIENT_SERVER:-$PROXY_DOMAIN}"
PROXY_NAME="${PROXY_NAME:-PeakX}"
MCP_DOMAIN="${MCP_DOMAIN:-mcp.peakx.dpdns.org}"
PT_DOMAIN="${PT_DOMAIN:-pt.peakx.dpdns.org}"
XRAY_PORT="${XRAY_PORT:-443}"
XRAY_LISTEN="${XRAY_LISTEN:-0.0.0.0}"
XRAY_PUBLIC_PORT="${XRAY_PUBLIC_PORT:-$XRAY_PORT}"
REALITY_DEST="${REALITY_DEST:-www.cloudflare.com:443}"
REALITY_SERVER_NAME="${REALITY_SERVER_NAME:-www.cloudflare.com}"
GRPC_PORT="${GRPC_PORT:-8443}"
GRPC_SERVICE_NAME="${GRPC_SERVICE_NAME:-grpc}"
GRPC_CERT_PATH="${GRPC_CERT_PATH:-/etc/proxy-accelerator/certs/fullchain.pem}"
GRPC_KEY_PATH="${GRPC_KEY_PATH:-/etc/proxy-accelerator/certs/privkey.pem}"
XHTTP_PORT="${XHTTP_PORT:-3000}"
XHTTP_PATH="${XHTTP_PATH:-/xhttp}"
XHTTP_CERT_PATH="${XHTTP_CERT_PATH:-/etc/proxy-accelerator/certs/fullchain.pem}"
XHTTP_KEY_PATH="${XHTTP_KEY_PATH:-/etc/proxy-accelerator/certs/privkey.pem}"
HYSTERIA_PORT="${HYSTERIA_PORT:-443}"
HYSTERIA_UP_Mbps="${HYSTERIA_UP_Mbps:-30}"
HYSTERIA_DOWN_Mbps="${HYSTERIA_DOWN_Mbps:-100}"
HYSTERIA_CERT_PATH="${HYSTERIA_CERT_PATH:-/etc/letsencrypt/live/$PROXY_DOMAIN/fullchain.pem}"
HYSTERIA_KEY_PATH="${HYSTERIA_KEY_PATH:-/etc/letsencrypt/live/$PROXY_DOMAIN/privkey.pem}"
HYSTERIA_SKIP_CERT_VERIFY="${HYSTERIA_SKIP_CERT_VERIFY:-false}"

if [[ "$CLIENT_SERVER" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
  CLIENT_SERVER_DIRECT_RULE="  - IP-CIDR,$CLIENT_SERVER/32,DIRECT,no-resolve"
else
  CLIENT_SERVER_DIRECT_RULE="  - DOMAIN,$CLIENT_SERVER,DIRECT"
fi

mkdir -p "$SERVER_DIR" "$CLIENT_DIR"

random_urlsafe() {
  local length="${1:-32}"
  openssl rand -base64 48 | tr '+/' '-_' | tr -d '=' | cut -c "1-$length"
}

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

generate_reality_keys() {
  local output
  if command -v xray >/dev/null 2>&1; then
    output="$(xray x25519)"
  elif command -v docker >/dev/null 2>&1; then
    output="$(docker run --rm ghcr.io/xtls/xray-core:latest x25519)"
  else
    echo "xray or docker is required to generate REALITY keys." >&2
    exit 1
  fi

  XRAY_REALITY_PRIVATE_KEY="$(printf '%s\n' "$output" | awk -F': *' '/Private[[:space:]]*[Kk]ey|PrivateKey/ {print $2; exit}')"
  XRAY_REALITY_PUBLIC_KEY="$(printf '%s\n' "$output" | awk -F': *' '/Public[[:space:]]*[Kk]ey|PublicKey/ {print $2; exit}')"
  if [[ -z "$XRAY_REALITY_PRIVATE_KEY" || -z "$XRAY_REALITY_PUBLIC_KEY" ]]; then
    echo "Failed to parse REALITY keys from xray x25519 output:" >&2
    printf '%s\n' "$output" >&2
    exit 1
  fi
  set_env XRAY_REALITY_PRIVATE_KEY "$XRAY_REALITY_PRIVATE_KEY"
  set_env XRAY_REALITY_PUBLIC_KEY "$XRAY_REALITY_PUBLIC_KEY"
}

if [[ -z "${XRAY_UUID:-}" ]]; then
  if command -v uuidgen >/dev/null 2>&1; then
    XRAY_UUID="$(uuidgen)"
  else
    XRAY_UUID="$(cat /proc/sys/kernel/random/uuid)"
  fi
  set_env XRAY_UUID "$XRAY_UUID"
fi

if [[ -z "${XRAY_SHORT_ID:-}" ]]; then
  XRAY_SHORT_ID="$(openssl rand -hex 8)"
  set_env XRAY_SHORT_ID "$XRAY_SHORT_ID"
fi

if [[ -z "${XRAY_REALITY_PRIVATE_KEY:-}" || -z "${XRAY_REALITY_PUBLIC_KEY:-}" ]]; then
  generate_reality_keys
fi

if [[ -z "${HYSTERIA_PASSWORD:-}" ]]; then
  HYSTERIA_PASSWORD="$(random_urlsafe 32)"
  set_env HYSTERIA_PASSWORD "$HYSTERIA_PASSWORD"
fi

if [[ -z "${HYSTERIA_OBFS_PASSWORD:-}" ]]; then
  HYSTERIA_OBFS_PASSWORD="$(random_urlsafe 32)"
  set_env HYSTERIA_OBFS_PASSWORD "$HYSTERIA_OBFS_PASSWORD"
fi

cat > "$SERVER_DIR/xray.json" <<EOF
{
  "log": {
    "loglevel": "warning"
  },
  "inbounds": [
    {
      "tag": "vless-reality",
      "listen": "$XRAY_LISTEN",
      "port": $XRAY_PORT,
      "protocol": "vless",
      "settings": {
        "clients": [
          {
            "id": "$XRAY_UUID",
            "flow": "xtls-rprx-vision"
          }
        ],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "tcp",
        "security": "reality",
        "sockopt": {
          "tcpFastOpen": true
        },
        "realitySettings": {
          "show": false,
          "dest": "$REALITY_DEST",
          "xver": 0,
          "serverNames": ["$REALITY_SERVER_NAME"],
          "privateKey": "$XRAY_REALITY_PRIVATE_KEY",
          "shortIds": ["$XRAY_SHORT_ID"]
        }
      },
      "sniffing": {
        "enabled": true,
        "destOverride": ["http", "tls", "quic"]
      }
    },
    {
      "tag": "vless-xhttp-tls",
      "listen": "0.0.0.0",
      "port": $XHTTP_PORT,
      "protocol": "vless",
      "settings": {
        "clients": [
          {
            "id": "$XRAY_UUID"
          }
        ],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "xhttp",
        "security": "tls",
        "tlsSettings": {
          "alpn": ["h2"],
          "minVersion": "1.2",
          "certificates": [
            {
              "certificateFile": "$XHTTP_CERT_PATH",
              "keyFile": "$XHTTP_KEY_PATH"
            }
          ]
        },
        "xhttpSettings": {
          "path": "$XHTTP_PATH",
          "mode": "auto"
        }
      },
      "sniffing": {
        "enabled": true,
        "destOverride": ["http", "tls", "quic"]
      }
    },
    {
      "tag": "vless-grpc-tls",
      "listen": "0.0.0.0",
      "port": $GRPC_PORT,
      "protocol": "vless",
      "settings": {
        "clients": [
          {
            "id": "$XRAY_UUID"
          }
        ],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "grpc",
        "security": "tls",
        "tlsSettings": {
          "alpn": ["h2"],
          "minVersion": "1.2",
          "certificates": [
            {
              "certificateFile": "$GRPC_CERT_PATH",
              "keyFile": "$GRPC_KEY_PATH"
            }
          ]
        },
        "grpcSettings": {
          "serviceName": "$GRPC_SERVICE_NAME",
          "multiMode": false
        }
      },
      "sniffing": {
        "enabled": true,
        "destOverride": ["http", "tls", "quic"]
      }
    }
  ],
  "outbounds": [
    {
      "tag": "direct",
      "protocol": "freedom"
    },
    {
      "tag": "block",
      "protocol": "blackhole"
    }
  ]
}
EOF

cat > "$SERVER_DIR/hysteria.yaml" <<EOF
listen: :$HYSTERIA_PORT

tls:
  cert: $HYSTERIA_CERT_PATH
  key: $HYSTERIA_KEY_PATH
  sniGuard: dns-san

auth:
  type: password
  password: $HYSTERIA_PASSWORD

obfs:
  type: salamander
  salamander:
    password: $HYSTERIA_OBFS_PASSWORD

quic:
  initStreamReceiveWindow: 8388608
  maxStreamReceiveWindow: 8388608
  initConnReceiveWindow: 20971520
  maxConnReceiveWindow: 20971520

congestion:
  type: bbr

masquerade:
  type: proxy
  proxy:
    url: https://www.cloudflare.com/
    rewriteHost: true
EOF

cat > "$CLIENT_DIR/sing-box.json" <<EOF
{
  "log": {
    "level": "warn"
  },
  "dns": {
    "servers": [
      {
        "tag": "remote",
        "address": "https://1.1.1.1/dns-query",
        "detour": "proxy"
      },
      {
        "tag": "local",
        "address": "223.5.5.5",
        "detour": "direct"
      }
    ],
    "rules": [
      {
        "geosite": "cn",
        "server": "local"
      }
    ],
    "final": "remote"
  },
  "inbounds": [
    {
      "type": "tun",
      "tag": "tun-in",
      "address": ["172.19.0.1/30"],
      "auto_route": true,
      "strict_route": true,
      "sniff": true
    }
  ],
  "outbounds": [
    {
      "type": "selector",
      "tag": "proxy",
      "outbounds": ["$PROXY_NAME-Reality", "$PROXY_NAME-Hysteria2", "direct"],
      "default": "$PROXY_NAME-Reality"
    },
    {
      "type": "vless",
      "tag": "$PROXY_NAME-Reality",
      "server": "$CLIENT_SERVER",
      "server_port": $XRAY_PUBLIC_PORT,
      "uuid": "$XRAY_UUID",
      "flow": "xtls-rprx-vision",
      "tcp_fast_open": true,
      "tls": {
        "enabled": true,
        "server_name": "$REALITY_SERVER_NAME",
        "utls": {
          "enabled": true,
          "fingerprint": "chrome"
        },
        "reality": {
          "enabled": true,
          "public_key": "$XRAY_REALITY_PUBLIC_KEY",
          "short_id": "$XRAY_SHORT_ID"
        }
      },
      "packet_encoding": "xudp"
    },
    {
      "type": "vless",
      "tag": "$PROXY_NAME-gRPC",
      "server": "$CLIENT_SERVER",
      "server_port": $GRPC_PORT,
      "uuid": "$XRAY_UUID",
      "tls": {
        "enabled": true,
        "server_name": "$PROXY_DOMAIN",
        "utls": {
          "enabled": true,
          "fingerprint": "chrome"
        }
      },
      "transport": {
        "type": "grpc",
        "service_name": "$GRPC_SERVICE_NAME"
      }
    },
    {
      "type": "vless",
      "tag": "$PROXY_NAME-XHTTP",
      "server": "$CLIENT_SERVER",
      "server_port": $XHTTP_PORT,
      "uuid": "$XRAY_UUID",
      "tls": {
        "enabled": true,
        "server_name": "$PROXY_DOMAIN",
        "alpn": ["h2"],
        "utls": {
          "enabled": true,
          "fingerprint": "chrome"
        }
      },
      "transport": {
        "type": "xhttp",
        "path": "$XHTTP_PATH",
        "mode": "auto"
      }
    },
    {
      "type": "hysteria2",
      "tag": "$PROXY_NAME-Hysteria2",
      "server": "$CLIENT_SERVER",
      "server_port": $HYSTERIA_PORT,
      "password": "$HYSTERIA_PASSWORD",
      "up_mbps": $HYSTERIA_UP_Mbps,
      "down_mbps": $HYSTERIA_DOWN_Mbps,
      "obfs": {
        "type": "salamander",
        "password": "$HYSTERIA_OBFS_PASSWORD"
      },
      "tls": {
        "enabled": true,
        "server_name": "$PROXY_DOMAIN",
        "insecure": $HYSTERIA_SKIP_CERT_VERIFY
      }
    },
    {
      "type": "direct",
      "tag": "direct"
    },
    {
      "type": "block",
      "tag": "block"
    }
  ],
  "route": {
    "auto_detect_interface": true,
    "rules": [
      {
        "geoip": ["private", "cn"],
        "outbound": "direct"
      },
      {
        "geosite": ["cn"],
        "outbound": "direct"
      }
    ],
    "final": "proxy"
  }
}
EOF

cat > "$CLIENT_DIR/mihomo.yaml" <<EOF
mixed-port: 7890
allow-lan: false
mode: rule
log-level: warning
ipv6: true
unified-delay: true
tcp-concurrent: true

dns:
  enable: true
  enhanced-mode: fake-ip
  cache-algorithm: arc
  prefer-h3: false
  respect-rules: true
  use-hosts: true
  use-system-hosts: true

  default-nameserver:
    - 223.5.5.5
    - 119.29.29.29

  proxy-server-nameserver:
    - 223.5.5.5
    - 119.29.29.29
    - 1.1.1.1
    - 8.8.8.8

  nameserver:
    - 223.5.5.5
    - 119.29.29.29

  nameserver-policy:
    'geosite:cn':
      - 223.5.5.5
      - 119.29.29.29
    '+.uspine.cn':
      - 223.5.5.5
      - 119.29.29.29
    'geosite:geolocation-!cn':
      - https://1.1.1.1/dns-query#PROXY
      - https://8.8.8.8/dns-query#PROXY

  fallback:
    - https://1.1.1.1/dns-query#PROXY
    - https://8.8.8.8/dns-query#PROXY

  fallback-filter:
    geoip: true
    geoip-code: CN

  fake-ip-filter:
    - '*.lan'
    - '*.local'
    - '*.localdomain'
    - '*.home.arpa'
    - 'localhost'
    - '*.localhost'
    - '$PROXY_DOMAIN'
    - '$MCP_DOMAIN'
    - '$PT_DOMAIN'
    - 'uspine.cn'
    - '*.uspine.cn'

proxies:
  - name: "$PROXY_NAME-Reality"
    type: vless
    server: $CLIENT_SERVER
    port: $XRAY_PUBLIC_PORT
    ip-version: ipv4
    tfo: true
    uuid: $XRAY_UUID
    network: tcp
    tls: true
    udp: true
    flow: xtls-rprx-vision
    servername: $REALITY_SERVER_NAME
    client-fingerprint: chrome
    reality-opts:
      public-key: $XRAY_REALITY_PUBLIC_KEY
      short-id: $XRAY_SHORT_ID

  - name: "$PROXY_NAME-gRPC"
    type: vless
    server: $CLIENT_SERVER
    port: $GRPC_PORT
    ip-version: ipv4
    tfo: true
    uuid: $XRAY_UUID
    network: grpc
    tls: true
    udp: true
    servername: $PROXY_DOMAIN
    client-fingerprint: chrome
    grpc-opts:
      grpc-service-name: "$GRPC_SERVICE_NAME"

  - name: "$PROXY_NAME-XHTTP"
    type: vless
    server: $CLIENT_SERVER
    port: $XHTTP_PORT
    ip-version: ipv4
    tfo: true
    uuid: $XRAY_UUID
    network: xhttp
    tls: true
    udp: true
    alpn:
      - h2
    servername: $PROXY_DOMAIN
    client-fingerprint: chrome
    xhttp-opts:
      path: "$XHTTP_PATH"
      host: $PROXY_DOMAIN
      mode: "auto"
      reuse-settings:
        max-concurrency: "16-32"
        c-max-reuse-times: "0"
        h-max-request-times: "600-900"
        h-max-reusable-secs: "1800-3000"
        h-keep-alive-period: 0

  - name: "$PROXY_NAME-Hysteria2"
    type: hysteria2
    server: $CLIENT_SERVER
    port: $HYSTERIA_PORT
    password: $HYSTERIA_PASSWORD
    sni: $PROXY_DOMAIN
    skip-cert-verify: $HYSTERIA_SKIP_CERT_VERIFY
    obfs: salamander
    obfs-password: $HYSTERIA_OBFS_PASSWORD
    up: "$HYSTERIA_UP_Mbps Mbps"
    down: "$HYSTERIA_DOWN_Mbps Mbps"

proxy-groups:
  - name: AUTO
    type: url-test
    proxies:
      - "$PROXY_NAME-XHTTP"
      - "$PROXY_NAME-gRPC"
      - "$PROXY_NAME-Reality"
    url: https://www.google.com/generate_204
    interval: 300
    tolerance: 50
    lazy: true

  - name: PROXY
    type: select
    proxies:
      - AUTO
      - "$PROXY_NAME-XHTTP"
      - "$PROXY_NAME-gRPC"
      - "$PROXY_NAME-Reality"
      - "$PROXY_NAME-Hysteria2"
      - DIRECT

rules:
  # Highest priority direct rules. Keep proxy server and local networks out of the proxy tunnel.
  - DOMAIN,$PROXY_DOMAIN,DIRECT
  - DOMAIN,$MCP_DOMAIN,DIRECT
  - DOMAIN,$PT_DOMAIN,DIRECT
$CLIENT_SERVER_DIRECT_RULE
  - DOMAIN-SUFFIX,uspine.cn,DIRECT
  - DOMAIN,localhost,DIRECT
  - DOMAIN-SUFFIX,localhost,DIRECT
  - DOMAIN-SUFFIX,lan,DIRECT
  - DOMAIN-SUFFIX,local,DIRECT
  - DOMAIN-SUFFIX,localdomain,DIRECT
  - DOMAIN-SUFFIX,home.arpa,DIRECT
  - IP-CIDR,127.0.0.0/8,DIRECT,no-resolve
  - IP-CIDR,10.0.0.0/8,DIRECT,no-resolve
  - IP-CIDR,172.16.0.0/12,DIRECT,no-resolve
  - IP-CIDR,192.168.0.0/16,DIRECT,no-resolve
  - IP-CIDR,169.254.0.0/16,DIRECT,no-resolve
  - IP-CIDR,100.64.0.0/10,DIRECT,no-resolve
  - IP-CIDR6,::1/128,DIRECT,no-resolve
  - IP-CIDR6,fc00::/7,DIRECT,no-resolve
  - IP-CIDR6,fe80::/10,DIRECT,no-resolve

  # AI chat, LLM APIs, AI coding, and model platforms.
  - DOMAIN-SUFFIX,openai.com,PROXY
  - DOMAIN-SUFFIX,chatgpt.com,PROXY
  - DOMAIN-SUFFIX,oaistatic.com,PROXY
  - DOMAIN-SUFFIX,oaiusercontent.com,PROXY
  - DOMAIN-SUFFIX,anthropic.com,PROXY
  - DOMAIN-SUFFIX,claude.ai,PROXY
  - DOMAIN-SUFFIX,claudeusercontent.com,PROXY
  - DOMAIN,gemini.google.com,PROXY
  - DOMAIN,aistudio.google.com,PROXY
  - DOMAIN-SUFFIX,generativelanguage.googleapis.com,PROXY
  - DOMAIN-SUFFIX,deepmind.google,PROXY
  - DOMAIN-SUFFIX,deepmind.com,PROXY
  - DOMAIN-SUFFIX,meta.ai,PROXY
  - DOMAIN-SUFFIX,llama.com,PROXY
  - DOMAIN-SUFFIX,grok.com,PROXY
  - DOMAIN-SUFFIX,x.ai,PROXY
  - DOMAIN-SUFFIX,perplexity.ai,PROXY
  - DOMAIN-SUFFIX,pplx.ai,PROXY
  - DOMAIN-SUFFIX,openrouter.ai,PROXY
  - DOMAIN-SUFFIX,poe.com,PROXY
  - DOMAIN-SUFFIX,quora.com,PROXY
  - DOMAIN-SUFFIX,replicate.com,PROXY
  - DOMAIN-SUFFIX,replicate.delivery,PROXY
  - DOMAIN-SUFFIX,groq.com,PROXY
  - DOMAIN-SUFFIX,mistral.ai,PROXY
  - DOMAIN-SUFFIX,cohere.com,PROXY
  - DOMAIN-SUFFIX,stability.ai,PROXY
  - DOMAIN-SUFFIX,midjourney.com,PROXY
  - DOMAIN-SUFFIX,discord.com,PROXY
  - DOMAIN-SUFFIX,cursor.com,PROXY
  - DOMAIN-SUFFIX,cursor.sh,PROXY
  - DOMAIN-SUFFIX,windsurf.com,PROXY
  - DOMAIN-SUFFIX,codeium.com,PROXY
  - DOMAIN-SUFFIX,tabnine.com,PROXY
  - DOMAIN-SUFFIX,replit.com,PROXY
  - DOMAIN-SUFFIX,lovable.dev,PROXY
  - DOMAIN-SUFFIX,bolt.new,PROXY
  - DOMAIN-SUFFIX,stackblitz.com,PROXY
  - DOMAIN-SUFFIX,githubcopilot.com,PROXY
  - DOMAIN,copilot.microsoft.com,PROXY
  - DOMAIN-SUFFIX,huggingface.co,PROXY
  - DOMAIN-SUFFIX,hf.co,PROXY
  - DOMAIN-SUFFIX,huggingfaceusercontent.com,PROXY
  - DOMAIN-SUFFIX,cdn-lfs.huggingface.co,PROXY
  - DOMAIN-SUFFIX,kaggle.com,PROXY
  - DOMAIN-SUFFIX,kaggleusercontent.com,PROXY
  - DOMAIN-SUFFIX,colab.research.google.com,PROXY
  - DOMAIN-SUFFIX,ai.google.dev,PROXY
  - DOMAIN-SUFFIX,makersuite.google.com,PROXY

  # Code hosting, package registries, containers, and developer tools.
  - DOMAIN-SUFFIX,github.com,PROXY
  - DOMAIN-SUFFIX,githubusercontent.com,PROXY
  - DOMAIN-SUFFIX,githubassets.com,PROXY
  - DOMAIN-SUFFIX,github.io,PROXY
  - DOMAIN-SUFFIX,gitlab.com,PROXY
  - DOMAIN-SUFFIX,bitbucket.org,PROXY
  - DOMAIN-SUFFIX,stackoverflow.com,PROXY
  - DOMAIN-SUFFIX,stackexchange.com,PROXY
  - DOMAIN-SUFFIX,docker.com,PROXY
  - DOMAIN-SUFFIX,docker.io,PROXY
  - DOMAIN-SUFFIX,ghcr.io,PROXY
  - DOMAIN-SUFFIX,quay.io,PROXY
  - DOMAIN-SUFFIX,k8s.io,PROXY
  - DOMAIN-SUFFIX,kubernetes.io,PROXY
  - DOMAIN-SUFFIX,npmjs.com,PROXY
  - DOMAIN-SUFFIX,npmjs.org,PROXY
  - DOMAIN-SUFFIX,yarnpkg.com,PROXY
  - DOMAIN-SUFFIX,pypi.org,PROXY
  - DOMAIN-SUFFIX,pythonhosted.org,PROXY
  - DOMAIN-SUFFIX,files.pythonhosted.org,PROXY
  - DOMAIN-SUFFIX,rust-lang.org,PROXY
  - DOMAIN-SUFFIX,crates.io,PROXY
  - DOMAIN-SUFFIX,static.crates.io,PROXY
  - DOMAIN-SUFFIX,go.dev,PROXY
  - DOMAIN-SUFFIX,golang.org,PROXY
  - DOMAIN-SUFFIX,proxy.golang.org,PROXY
  - DOMAIN-SUFFIX,maven.org,PROXY
  - DOMAIN-SUFFIX,maven.apache.org,PROXY
  - DOMAIN-SUFFIX,mavenrepo.com,PROXY
  - DOMAIN-SUFFIX,gradle.org,PROXY
  - DOMAIN-SUFFIX,rubygems.org,PROXY
  - DOMAIN-SUFFIX,packagist.org,PROXY
  - DOMAIN-SUFFIX,nuget.org,PROXY
  - DOMAIN-SUFFIX,anaconda.org,PROXY
  - DOMAIN-SUFFIX,conda.io,PROXY
  - DOMAIN-SUFFIX,jetbrains.com,PROXY
  - DOMAIN-SUFFIX,visualstudio.com,PROXY
  - DOMAIN-SUFFIX,vscode.dev,PROXY
  - DOMAIN-SUFFIX,marketplace.visualstudio.com,PROXY
  - DOMAIN-SUFFIX,cloudflare.com,PROXY

  # Cloud, SaaS, docs, search, video, and social sites often used with dev/AI work.
  - DOMAIN-SUFFIX,aws.amazon.com,PROXY
  - DOMAIN-SUFFIX,amazonaws.com,PROXY
  - DOMAIN-SUFFIX,azure.com,PROXY
  - DOMAIN-SUFFIX,azureedge.net,PROXY
  - DOMAIN-SUFFIX,vercel.com,PROXY
  - DOMAIN-SUFFIX,vercel.app,PROXY
  - DOMAIN-SUFFIX,netlify.com,PROXY
  - DOMAIN-SUFFIX,netlify.app,PROXY
  - DOMAIN-SUFFIX,supabase.com,PROXY
  - DOMAIN-SUFFIX,firebaseapp.com,PROXY
  - DOMAIN-SUFFIX,heroku.com,PROXY
  - DOMAIN-SUFFIX,google.com,PROXY
  - DOMAIN-SUFFIX,gstatic.com,PROXY
  - DOMAIN-SUFFIX,googleapis.com,PROXY
  - DOMAIN-SUFFIX,googleusercontent.com,PROXY
  - DOMAIN-SUFFIX,googlevideo.com,PROXY
  - DOMAIN-SUFFIX,ggpht.com,PROXY
  - DOMAIN-SUFFIX,youtube.com,PROXY
  - DOMAIN-SUFFIX,ytimg.com,PROXY
  - DOMAIN-SUFFIX,facebook.com,PROXY
  - DOMAIN-SUFFIX,fbcdn.net,PROXY
  - DOMAIN-SUFFIX,instagram.com,PROXY
  - DOMAIN-SUFFIX,whatsapp.com,PROXY
  - DOMAIN-SUFFIX,x.com,PROXY
  - DOMAIN-SUFFIX,twitter.com,PROXY
  - DOMAIN-SUFFIX,twimg.com,PROXY
  - DOMAIN-SUFFIX,reddit.com,PROXY
  - DOMAIN-SUFFIX,redd.it,PROXY
  - DOMAIN-SUFFIX,medium.com,PROXY
  - DOMAIN-SUFFIX,notion.so,PROXY
  - DOMAIN-SUFFIX,notion.site,PROXY
  - DOMAIN-SUFFIX,telegram.org,PROXY
  - DOMAIN-SUFFIX,t.me,PROXY
  - DOMAIN-SUFFIX,tdesktop.com,PROXY
  - GEOSITE,cn,DIRECT
  - GEOIP,LAN,DIRECT,no-resolve
  - GEOIP,CN,DIRECT
  - MATCH,PROXY
EOF

cat > "$CLIENT_DIR/share-links.txt" <<EOF
VLESS REALITY:
vless://$XRAY_UUID@$CLIENT_SERVER:$XRAY_PUBLIC_PORT?encryption=none&security=reality&sni=$REALITY_SERVER_NAME&fp=chrome&pbk=$XRAY_REALITY_PUBLIC_KEY&sid=$XRAY_SHORT_ID&type=tcp&flow=xtls-rprx-vision#$PROXY_NAME-Reality

Hysteria2:
hysteria2://$HYSTERIA_PASSWORD@$CLIENT_SERVER:$HYSTERIA_PORT?sni=$PROXY_DOMAIN&insecure=$([[ "$HYSTERIA_SKIP_CERT_VERIFY" == "true" ]] && echo 1 || echo 0)&obfs=salamander&obfs-password=$HYSTERIA_OBFS_PASSWORD#$PROXY_NAME-Hysteria2

VLESS gRPC TLS:
vless://$XRAY_UUID@$CLIENT_SERVER:$GRPC_PORT?encryption=none&security=tls&sni=$PROXY_DOMAIN&fp=chrome&type=grpc&serviceName=$GRPC_SERVICE_NAME#$PROXY_NAME-gRPC

VLESS XHTTP TLS/H2:
vless://$XRAY_UUID@$CLIENT_SERVER:$XHTTP_PORT?encryption=none&security=tls&sni=$PROXY_DOMAIN&fp=chrome&type=xhttp&path=$XHTTP_PATH&mode=auto&alpn=h2#$PROXY_NAME-XHTTP
EOF

echo "Generated:"
echo "  $SERVER_DIR/xray.json"
echo "  $SERVER_DIR/hysteria.yaml"
echo "  $CLIENT_DIR/mihomo.yaml"
echo "  $CLIENT_DIR/sing-box.json"
echo "  $CLIENT_DIR/share-links.txt"
