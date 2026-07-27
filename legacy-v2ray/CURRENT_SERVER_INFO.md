# Current Active Proxy Server

## Server Details
- **Domain:** p.peakx.dpdns.org
- **IP Address:** 35.78.222.128
- **Port:** 443
- **UUID:** bb900cea-bf63-4118-8737-dc1532569cb8
- **Protocol:** VMess over WebSocket with TLS
- **Path:** /api/v1/stream
- **Certificate:** Let's Encrypt (Valid SSL)

## Quick Connection Settings

### For iPhone (Shadowrocket/V2Box):
```
Address: p.peakx.dpdns.org
Port: 443
UUID: bb900cea-bf63-4118-8737-dc1532569cb8
Network: ws
Path: /api/v1/stream
TLS: ON
Allow Insecure: OFF (secure certificate)
```

### For Windows (V2RayN):
```
Address: p.peakx.dpdns.org
Port: 443
User ID: bb900cea-bf63-4118-8737-dc1532569cb8
Network: ws
Path: /api/v1/stream
TLS: tls
Allow insecure: ✗ (not needed)
```

### For Linux:
```json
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
```

## VMess Import Link (SECURE)
```
vmess://eyJ2IjoiMiIsInBzIjoiUGVha1ggUHJveHkgKFNlY3VyZSkiLCJhZGQiOiJwLnBlYWt4LmRwZG5zLm9yZyIsInBvcnQiOiI0NDMiLCJpZCI6ImJiOTAwY2VhLWJmNjMtNDExOC04NzM3LWRjMTUzMjU2OWNiOCIsImFpZCI6IjAiLCJuZXQiOiJ3cyIsInR5cGUiOiJub25lIiwiaG9zdCI6InAucGVha3guZHBkbnMub3JnIiwicGF0aCI6Ii9hcGkvdjEvc3RyZWFtIiwidGxzIjoidGxzIiwic25pIjoicC5wZWFreC5kcGRucy5vcmciLCJhbGxvd0luc2VjdXJlIjpmYWxzZX0=
```

## Server Management
```bash
# Check server status
ssh 35.78.222.128 "sudo docker ps"

# View logs
ssh 35.78.222.128 "sudo docker logs v2ray-proxy --tail 50"

# Restart server
ssh 35.78.222.128 "cd ~/v2ray-proxy && sudo docker-compose restart"
```

## Test Connection
```bash
# Should return: 35.78.222.128
curl --proxy socks5h://127.0.0.1:1080 https://ifconfig.me
```

## Test SSL Certificate
```bash
# Should show valid Let's Encrypt certificate
curl -I https://p.peakx.dpdns.org
```

---
**Note:** Old server (52.68.93.136 / p.peakx.dpdns.org) is no longer in use.