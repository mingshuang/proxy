# Linux Client Setup for V2Ray Proxy

## What is V2Ray?

V2Ray is a platform for building proxies to bypass network restrictions. The VMess protocol uses:
- Strong encryption
- WebSocket transport (looks like normal web traffic)
- TLS encryption (looks like HTTPS)
- Traffic obfuscation to avoid detection

## Installation on Linux

### Method 1: Using Official Script (Recommended)

```bash
# Install V2Ray
bash <(curl -L https://raw.githubusercontent.com/v2fly/fhs-install-v2ray/master/install-release.sh)

# Install geoip and geosite data
bash <(curl -L https://raw.githubusercontent.com/v2fly/fhs-install-v2ray/master/install-dat-release.sh)
```

### Method 2: Using Package Manager

**Ubuntu/Debian:**
```bash
sudo apt update
sudo apt install v2ray
```

**Arch Linux:**
```bash
sudo pacman -S v2ray
```

## Configuration

Create the client config file:

```bash
sudo nano /usr/local/etc/v2ray/config.json
```

Paste this configuration:

```json
{
  "log": {
    "loglevel": "info"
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
```

## Start V2Ray

```bash
# Enable and start service
sudo systemctl enable v2ray
sudo systemctl start v2ray

# Check status
sudo systemctl status v2ray

# View logs
sudo journalctl -u v2ray -f
```

## Using the Proxy

V2Ray creates two local proxies:
- **SOCKS5 proxy:** 127.0.0.1:1080
- **HTTP proxy:** 127.0.0.1:1081

### Option 1: System-wide Proxy (GUI)

**GNOME/Ubuntu:**
1. Settings → Network → Network Proxy
2. Select "Manual"
3. HTTP Proxy: 127.0.0.1, Port: 1081
4. HTTPS Proxy: 127.0.0.1, Port: 1081
5. Socks Host: 127.0.0.1, Port: 1080

### Option 2: Terminal/Command Line

```bash
# Set proxy for current terminal session
export http_proxy="http://127.0.0.1:1081"
export https_proxy="http://127.0.0.1:1081"
export all_proxy="socks5://127.0.0.1:1080"

# Add to ~/.bashrc or ~/.zshrc for permanent use
echo 'export http_proxy="http://127.0.0.1:1081"' >> ~/.bashrc
echo 'export https_proxy="http://127.0.0.1:1081"' >> ~/.bashrc
echo 'export all_proxy="socks5://127.0.0.1:1080"' >> ~/.bashrc
```

### Option 3: Per-Application

**Firefox:**
1. Settings → Network Settings
2. Manual proxy configuration
3. SOCKS Host: 127.0.0.1, Port: 1080
4. SOCKS v5, Proxy DNS

**Chrome/Chromium:**
```bash
google-chrome --proxy-server="socks5://127.0.0.1:1080"
```

**curl:**
```bash
curl --proxy socks5://127.0.0.1:1080 https://www.google.com
```

**wget:**
```bash
wget -e use_proxy=yes -e http_proxy=127.0.0.1:1081 https://example.com
```

**git:**
```bash
git config --global http.proxy http://127.0.0.1:1081
git config --global https.proxy http://127.0.0.1:1081
```

## Test Connection

```bash
# Test with curl
curl --proxy socks5://127.0.0.1:1080 https://www.google.com

# Check your IP
curl --proxy socks5://127.0.0.1:1080 https://ifconfig.me

# Should show your AWS server IP: 52.68.93.136
```

## Troubleshooting

**Check if V2Ray is running:**
```bash
sudo systemctl status v2ray
```

**View logs:**
```bash
sudo journalctl -u v2ray -n 50
```

**Test local proxy:**
```bash
curl -I http://127.0.0.1:1081
```

**Restart service:**
```bash
sudo systemctl restart v2ray
```

## Advanced: Transparent Proxy (Optional)

For routing all traffic through V2Ray automatically, you can set up iptables rules or use tools like:
- **v2rayA** - Web GUI for V2Ray
- **Qv2ray** - Qt-based GUI client

### Install v2rayA (Web GUI):

```bash
# Download and install
wget https://github.com/v2rayA/v2rayA/releases/latest/download/installer_debian_x64_*.deb
sudo dpkg -i installer_debian_x64_*.deb

# Start service
sudo systemctl enable v2raya
sudo systemctl start v2raya

# Access at: http://localhost:2017
```

## Comparison with Other Proxies

| Type | Detection Risk | Speed | Compatibility |
|------|---------------|-------|---------------|
| HTTP Proxy | High | Fast | Good |
| SOCKS5 | High | Fast | Good |
| Shadowsocks | Medium | Fast | Good |
| V2Ray VMess+TLS+WS | Very Low | Good | Excellent |

Your setup (VMess over WebSocket with TLS) is the most secure option for bypassing restrictions.
