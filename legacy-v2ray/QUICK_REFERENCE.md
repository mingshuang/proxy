# Quick Reference Guide

## Server Configuration

### Connection Details
```
Server: p.peakx.dpdns.org
Port: 443
UUID: bb900cea-bf63-4118-8737-dc1532569cb8
Protocol: VMess
Network: ws (WebSocket)
Path: /api/v1/stream
TLS: Enabled
SNI: p.peakx.dpdns.org
```

### Server Management

**Check server status:**
```bash
ssh 52.68.93.136 "cd ~/v2ray-proxy && sudo docker-compose ps"
```

**View logs:**
```bash
ssh 52.68.93.136 "sudo docker logs v2ray-proxy --tail 50"
```

**Restart server:**
```bash
ssh 52.68.93.136 "cd ~/v2ray-proxy && sudo docker-compose restart"
```

**Stop server:**
```bash
ssh 52.68.93.136 "cd ~/v2ray-proxy && sudo docker-compose stop"
```

**Start server:**
```bash
ssh 52.68.93.136 "cd ~/v2ray-proxy && sudo docker-compose start"
```

### Certificate Renewal

Certificates auto-renew via certbot. To manually renew:

```bash
ssh 52.68.93.136
sudo certbot renew
sudo cp /etc/letsencrypt/live/p.peakx.dpdns.org/fullchain.pem ~/v2ray-proxy/certs/
sudo cp /etc/letsencrypt/live/p.peakx.dpdns.org/privkey.pem ~/v2ray-proxy/certs/
sudo chown -R xianms:xianms ~/v2ray-proxy/certs/
cd ~/v2ray-proxy && sudo docker-compose restart v2ray
```

## Client Setup

### iPhone (Shadowrocket)

**VMess Link (easiest):**
```
vmess://eyJ2IjoiMiIsInBzIjoiUGVha1ggUHJveHkiLCJhZGQiOiJwLnBlYWt4LmRwZG5zLm9yZyIsInBvcnQiOiI0NDMiLCJpZCI6ImNkYmRmOTg2LWFkYzAtNDg5NC1iZmYxLWI4NjVkZjkwZGM0MSIsImFpZCI6IjAiLCJuZXQiOiJ3cyIsInR5cGUiOiJub25lIiwiaG9zdCI6InAucGVha3guZHBkbnMub3JnIiwicGF0aCI6Ii9hcGkvdjEvc3RyZWFtIiwidGxzIjoidGxzIiwic25pIjoicC5wZWFreC5kcGRucy5vcmcifQ==
```

Copy the link above and import in Shadowrocket: Tap "+" → "Import from Clipboard"

### Linux Client

**Install V2Ray:**
```bash
sudo bash <(curl -L https://raw.githubusercontent.com/v2fly/fhs-install-v2ray/master/install-release.sh)
```

**Configure:**
```bash
sudo tee /usr/local/etc/v2ray/config.json > /dev/null << 'EOF'
{
  "log": {
    "loglevel": "warning"
  },
  "inbounds": [
    {
      "port": 1080,
      "listen": "127.0.0.1",
      "protocol": "socks",
      "settings": {
        "udp": true
      }
    },
    {
      "port": 1081,
      "listen": "127.0.0.1",
      "protocol": "http"
    }
  ],
  "outbounds": [
    {
      "protocol": "vmess",
      "settings": {
        "vnext": [
          {
            "address": "p.peakx.dpdns.org",
            "port": 443,
            "users": [
              {
                "id": "bb900cea-bf63-4118-8737-dc1532569cb8",
                "alterId": 0,
                "security": "auto"
              }
            ]
          }
        ]
      },
      "streamSettings": {
        "network": "ws",
        "security": "tls",
        "tlsSettings": {
          "serverName": "p.peakx.dpdns.org",
          "allowInsecure": false
        },
        "wsSettings": {
          "path": "/api/v1/stream"
        }
      }
    }
  ]
}
EOF
```

**Start service:**
```bash
sudo systemctl enable v2ray
sudo systemctl start v2ray
```

**Use proxy:**
```bash
# SOCKS5 proxy
curl --proxy socks5h://127.0.0.1:1080 https://www.google.com

# HTTP proxy
export http_proxy="http://127.0.0.1:1081"
export https_proxy="http://127.0.0.1:1081"
```

## Troubleshooting

### Server not responding
```bash
# Check if containers are running
ssh 52.68.93.136 "sudo docker ps"

# Check logs for errors
ssh 52.68.93.136 "sudo docker logs v2ray-proxy --tail 100"

# Restart services
ssh 52.68.93.136 "cd ~/v2ray-proxy && sudo docker-compose restart"
```

### Certificate expired
```bash
# Renew certificate
ssh 52.68.93.136 "sudo certbot renew --force-renewal"

# Copy to docker volume
ssh 52.68.93.136 "sudo cp /etc/letsencrypt/live/p.peakx.dpdns.org/*.pem ~/v2ray-proxy/certs/ && sudo chown -R xianms:xianms ~/v2ray-proxy/certs/"

# Restart V2Ray
ssh 52.68.93.136 "cd ~/v2ray-proxy && sudo docker-compose restart v2ray"
```

### Client connection fails

**Check DNS resolution:**
```bash
nslookup p.peakx.dpdns.org
# Should return: 52.68.93.136
```

**Test server accessibility:**
```bash
curl -I http://p.peakx.dpdns.org
# Should return: HTTP/1.1 200 OK
```

**Common mistakes:**
- Network not set to "ws" (WebSocket)
- Path missing leading slash (must be `/api/v1/stream`)
- TLS not enabled
- Wrong UUID

## Files Location

### On AWS Server (52.68.93.136)
```
~/v2ray-proxy/
├── docker-compose.yml       # Docker services configuration
├── v2ray-config.json        # V2Ray server config
├── nginx.conf               # Nginx camouflage config
├── certs/                   # SSL certificates
│   ├── fullchain.pem
│   └── privkey.pem
├── www/                     # Fake website files
│   └── index.html
└── uuid.txt                 # Your UUID (backup)
```

### On Local Machine
```
/usr/local/etc/v2ray/config.json  # V2Ray client config (Linux)
```

## Security Notes

- UUID is like a password - keep it secret
- SSL certificate auto-renews every 90 days
- Traffic is encrypted end-to-end
- Server logs are minimal (warning level only)
- Fake website provides plausible deniability

## Performance Tips

- Use cellular data if WiFi blocks VPN
- BBR TCP congestion control is enabled for better performance
- WebSocket + TLS mimics normal HTTPS traffic
- No suspicious ports (only 80/443)
