# V2Ray Proxy Server Deployment Guide

## Quick Deployment

### Prerequisites
- AWS EC2 instance (Ubuntu 20.04+ or Amazon Linux 2023)
- Domain name pointing to your server IP
- Ports 80, 443, and 22 open in Security Groups

### One-Command Deployment
```bash
# Clone and run setup
git clone <your-repo> v2ray-proxy
cd v2ray-proxy
chmod +x setup.sh
./setup.sh
```

The setup script will:
1. Install Docker and Docker Compose
2. Install certbot for SSL certificates
3. Generate a unique UUID
4. Prompt for your domain name
5. Automatically obtain Let's Encrypt SSL certificate
6. Set up auto-renewal for certificates
7. Start the V2Ray proxy server

## Manual Deployment Steps

### 1. Server Preparation
```bash
# Update system (Ubuntu/Debian)
sudo apt-get update && sudo apt-get upgrade -y

# Update system (Amazon Linux)
sudo dnf update -y

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER
```

### 2. SSL Certificate Setup
```bash
# Install certbot
sudo apt-get install -y certbot  # Ubuntu/Debian
sudo dnf install -y certbot      # Amazon Linux

# Get SSL certificate (replace with your domain)
sudo certbot certonly --standalone -d p.peakx.dpdns.org \
  --email admin@peakx.dpdns.org \
  --agree-tos \
  --non-interactive

# Copy certificates
mkdir -p certs
sudo cp /etc/letsencrypt/live/p.peakx.dpdns.org/fullchain.pem certs/
sudo cp /etc/letsencrypt/live/p.peakx.dpdns.org/privkey.pem certs/
sudo chown -R $USER:$USER certs/
```

### 3. Configure V2Ray
```bash
# Generate UUID
UUID=$(cat /proc/sys/kernel/random/uuid)
echo $UUID > uuid.txt

# Update configuration
sed -i "s/GENERATE_UUID_HERE/$UUID/g" v2ray-config.json
```

### 4. Start Services
```bash
sudo docker-compose up -d
```

### 5. Set Up Auto-Renewal
```bash
# Add cron job for certificate renewal
(crontab -l 2>/dev/null; echo "0 12 * * * /usr/bin/certbot renew --quiet --deploy-hook 'cp /etc/letsencrypt/live/p.peakx.dpdns.org/*.pem ~/v2ray-proxy/certs/ && chown $USER:$USER ~/v2ray-proxy/certs/*.pem && cd ~/v2ray-proxy && docker-compose restart'") | crontab -
```

## Configuration Files

### docker-compose.yml
- Defines V2Ray and Nginx containers
- Maps SSL certificates from `./certs/` directory
- Exposes port 443 for HTTPS

### v2ray-config.json
- VMess protocol configuration
- WebSocket transport with path `/api/v1/stream`
- TLS encryption enabled

### nginx.conf
- Reverse proxy for traffic camouflage
- Serves static content on non-WebSocket requests
- SSL termination

## Client Configuration

### VMess Settings
```
Address: p.peakx.dpdns.org
Port: 443
UUID: [from uuid.txt]
Network: ws
Path: /api/v1/stream
TLS: enabled
Allow Insecure: OFF (with valid SSL)
```

### Import Link Generation
```bash
# Generate VMess import link
DOMAIN="p.peakx.dpdns.org"
UUID=$(cat uuid.txt)
CONFIG='{"v":"2","ps":"Secure Proxy","add":"'$DOMAIN'","port":"443","id":"'$UUID'","aid":"0","net":"ws","type":"none","host":"'$DOMAIN'","path":"/api/v1/stream","tls":"tls","sni":"'$DOMAIN'","allowInsecure":false}'
echo "vmess://$(echo $CONFIG | base64 -w 0)"
```

## Maintenance

### Check Status
```bash
sudo docker ps
sudo docker logs v2ray-proxy
sudo docker logs nginx-camouflage
```

### Restart Services
```bash
cd ~/v2ray-proxy
sudo docker-compose restart
```

### Update Certificates
```bash
sudo certbot renew --dry-run  # Test renewal
sudo certbot renew           # Force renewal if needed
```

### View Logs
```bash
# V2Ray logs
sudo docker logs v2ray-proxy --tail 50

# Nginx logs
sudo docker logs nginx-camouflage --tail 50

# Follow logs in real-time
sudo docker logs -f v2ray-proxy
```

## Troubleshooting

### Certificate Issues
```bash
# Check certificate validity
openssl x509 -in certs/fullchain.pem -text -noout

# Test HTTPS
curl -I https://p.peakx.dpdns.org
```

### Connection Issues
```bash
# Check if ports are open
sudo netstat -tlnp | grep :443
sudo netstat -tlnp | grep :80

# Test WebSocket connection
curl -H "Upgrade: websocket" -H "Connection: Upgrade" \
     -H "Sec-WebSocket-Key: test" -H "Sec-WebSocket-Version: 13" \
     https://p.peakx.dpdns.org/api/v1/stream
```

### Performance Optimization
```bash
# Enable BBR (already in setup.sh)
echo "net.core.default_qdisc=fq" | sudo tee -a /etc/sysctl.conf
echo "net.ipv4.tcp_congestion_control=bbr" | sudo tee -a /etc/sysctl.conf
sudo sysctl -p
```

## Security Notes

1. **Always use valid SSL certificates** - avoid "Allow Insecure" when possible
2. **Keep certificates updated** - auto-renewal is configured
3. **Use strong UUIDs** - generated automatically by setup script
4. **Monitor logs** - check for suspicious connection attempts
5. **Update regularly** - keep Docker images and system packages updated

## Backup and Recovery

### Backup Configuration
```bash
tar -czf v2ray-backup-$(date +%Y%m%d).tar.gz \
    docker-compose.yml v2ray-config.json nginx.conf \
    uuid.txt domain.txt certs/
```

### Restore Configuration
```bash
tar -xzf v2ray-backup-*.tar.gz
sudo docker-compose up -d
```