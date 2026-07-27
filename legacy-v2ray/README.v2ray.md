# V2Ray Proxy Server with SSL Certificate

Advanced proxy server that disguises traffic as normal HTTPS website traffic, making it extremely difficult to detect or block.

## Features

- V2Ray VMess proxy with WebSocket + TLS
- Automatic Let's Encrypt SSL certificate
- Nginx camouflage website
- Auto-renewal of certificates
- Traffic obfuscation to bypass restrictions
- Support for Ubuntu/Debian and Amazon Linux

## Quick Deployment

### One-Command Setup

```bash
# Clone repository
git clone <your-repo> v2ray-proxy
cd v2ray-proxy

# Run automated setup
chmod +x setup.sh
./setup.sh
```

The setup script will:

1. Install Docker and dependencies
2. Prompt for your domain name
3. Automatically obtain SSL certificate
4. Generate unique UUID
5. Start the proxy server

### Manual Setup

See `DEPLOYMENT_GUIDE.md` for detailed instructions.

## Current Server Configuration

- Domain: `p.peakx.dpdns.org`
- IP Address: `35.78.222.128`
- Port: `443`
- Protocol: VMess over WebSocket with TLS
- SSL: Valid Let's Encrypt certificate

## Files Overview

- `setup.sh` - Automated deployment script
- `docker-compose.yml` - Container orchestration
- `v2ray-config.json` - V2Ray server configuration
- `nginx.conf` - Nginx reverse proxy configuration
- `DEPLOYMENT_GUIDE.md` - Detailed deployment instructions
- `CURRENT_SERVER_INFO.md` - Current server details and client configs

## Maintenance

```bash
sudo docker ps
sudo docker logs v2ray-proxy --tail 20
sudo docker-compose restart
sudo certbot renew
```

