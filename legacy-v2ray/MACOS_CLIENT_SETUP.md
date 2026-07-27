# macOS Client Setup for V2Ray Proxy

## What is V2Ray?

V2Ray is a platform for building proxies to bypass network restrictions. The VMess protocol uses:
- Strong encryption
- WebSocket transport (looks like normal web traffic)
- TLS encryption (looks like HTTPS)
- Traffic obfuscation to avoid detection

## Installation on macOS

### Method 1: Using Homebrew (Recommended)

```bash
# Install Homebrew if not installed
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Install V2Ray
brew install v2ray

# Verify installation
v2ray version
```

### Method 2: Manual Download

```bash
# Download latest V2Ray release
wget https://github.com/v2fly/v2ray-core/releases/latest/download/v2ray-macos-64.zip

# Unzip
unzip v2ray-macos-64.zip -d ~/v2ray

# Add to PATH (optional)
export PATH="$PATH:$HOME/v2ray"
```

### Method 3: Using GUI Applications (Easiest)

**Option A: V2RayN (Recommended)**
- Download from: https://github.com/2dust/v2rayN/releases
- Available for both Windows and macOS
- Most popular V2Ray client with excellent UI
- Built-in core, easy one-click setup
- Support for multiple protocols (VMess, Vless, Shadowsocks, etc.)

**Option B: V2rayU**
- Download from: https://github.com/yanue/V2rayU/releases
- More user-friendly with system tray integration
- Automatic subscription management

**Option C: ClashX**
- Download from: https://github.com/yichengchen/clashX/releases
- GUI-based with easy configuration

**Option D: Qv2ray**
- Download from: https://github.com/Qv2ray/Qv2ray/releases
- Cross-platform Qt-based client

## Quick Start with V2RayN

If you're using V2RayN (recommended), here's the quickest path:

1. **Download:** https://github.com/2dust/v2rayN/releases → Download macOS version
2. **Extract:** Unzip to Applications folder
3. **Launch:** Open V2RayN
4. **Add Server:**
   - Menu → "Add [VMess] Server"
   - Copy these details:
     - Address: `p.peakx.dpdns.org`
     - Port: `443`
     - ID: `bb900cea-bf63-4118-8737-dc1532569cb8`
     - Network: `ws` (WebSocket)
     - TLS: `tls`
     - Path: `/api/v1/stream`
5. **Enable:** Right-click server → "Set as active server"
6. **Connect:** Menu → "HTTP proxy" or enable system proxy
7. **Test:** Open browser and visit https://ifconfig.me

Done! You're connected.

---

## Installation on macOS

### 1. Create Config Directory

```bash
mkdir -p ~/.v2ray
```

### 2. Create Configuration File

```bash
nano ~/.v2ray/config.json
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

### 3. Run V2Ray

**Option A: Manual Start**
```bash
# Run in foreground (see logs in real-time)
v2ray -c ~/.v2ray/config.json

# Or run in background
v2ray -c ~/.v2ray/config.json > /dev/null 2>&1 &
```

**Option B: Using LaunchAgent (Automatic Start)**

Create `~/Library/LaunchAgents/com.v2ray.plist`:

```bash
nano ~/Library/LaunchAgents/com.v2ray.plist
```

Paste this:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.v2ray.agent</string>
    <key>ProgramArguments</key>
    <array>
        <string>/usr/local/bin/v2ray</string>
        <string>-c</string>
        <string>/Users/YOUR_USERNAME/.v2ray/config.json</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>StandardErrorPath</key>
    <string>/tmp/v2ray.err</string>
    <key>StandardOutPath</key>
    <string>/tmp/v2ray.log</string>
</dict>
</plist>
```

Replace `YOUR_USERNAME` with your actual macOS username.

Load the agent:

```bash
launchctl load ~/Library/LaunchAgents/com.v2ray.plist
```

## Using the Proxy

V2Ray creates two local proxies:
- **SOCKS5 proxy:** 127.0.0.1:1080
- **HTTP proxy:** 127.0.0.1:1081

### Option 1: System-wide Proxy (GUI)

**macOS Ventura/Sonoma:**
1. Apple Menu → System Settings → Network
2. Select your active network connection
3. Click "Details"
4. Select "Proxies" tab
5. Enable "SOCKS Proxy" and set:
   - SOCKS Proxy Server: 127.0.0.1
   - Port: 1080
6. Also enable "Web Proxy (HTTP)" and set:
   - Server: 127.0.0.1
   - Port: 1081

**macOS Monterey and earlier:**
1. Apple Menu → System Preferences → Network
2. Select your connection and click "Advanced"
3. Go to "Proxies" tab
4. Enable SOCKS Proxy:
   - SOCKS Proxy Server: 127.0.0.1
   - Port: 1080

### Option 2: Terminal/Command Line

```bash
# Set proxy for current terminal session
export http_proxy="http://127.0.0.1:1081"
export https_proxy="http://127.0.0.1:1081"
export all_proxy="socks5://127.0.0.1:1080"

# Add to ~/.zshrc for permanent use (macOS default shell)
echo 'export http_proxy="http://127.0.0.1:1081"' >> ~/.zshrc
echo 'export https_proxy="http://127.0.0.1:1081"' >> ~/.zshrc
echo 'export all_proxy="socks5://127.0.0.1:1080"' >> ~/.zshrc
source ~/.zshrc
```

### Option 3: Per-Application

**Safari:**
- Uses system proxy settings automatically

**Firefox:**
1. Firefox → Preferences → Network Settings
2. Select "Manual proxy configuration"
3. SOCKS Host: 127.0.0.1, Port: 1080
4. Select "SOCKS v5"
5. Check "Proxy DNS when using SOCKS v5"

**Chrome/Chromium:**
```bash
# Launch with proxy
/Applications/Google\ Chrome.app/Contents/MacOS/Google\ Chrome \
  --proxy-server="socks5://127.0.0.1:1080"
```

**Homebrew/Package Manager:**
```bash
# Set proxy for Homebrew
export http_proxy="http://127.0.0.1:1081"
export https_proxy="http://127.0.0.1:1081"
brew install package_name
```

**curl:**
```bash
curl --proxy socks5://127.0.0.1:1080 https://www.google.com
```

**wget/aria2:**
```bash
wget --proxy=http -e http_proxy=127.0.0.1:1081 https://example.com
```

**git:**
```bash
git config --global http.proxy http://127.0.0.1:1081
git config --global https.proxy http://127.0.0.1:1081
```

**npm/yarn:**
```bash
npm config set proxy http://127.0.0.1:1081
npm config set https-proxy http://127.0.0.1:1081
```

## Test Connection

```bash
# Test with curl
curl --proxy socks5://127.0.0.1:1080 https://www.google.com

# Check your IP (should show AWS server IP: 52.68.93.136)
curl --proxy socks5://127.0.0.1:1080 https://ifconfig.me

# Test HTTP proxy
curl -x http://127.0.0.1:1081 https://httpbin.org/ip
```

## Troubleshooting

**Check if V2Ray is running:**
```bash
ps aux | grep v2ray

# Or check port
lsof -i :1080
```

**View logs:**
```bash
# If running in background
tail -f /tmp/v2ray.log

# Or if running in foreground, you'll see logs in terminal
```

**Test local proxy:**
```bash
curl -I -x http://127.0.0.1:1081 http://example.com
```

**Stop V2Ray:**
```bash
# If running in background
killall v2ray

# If using LaunchAgent
launchctl unload ~/Library/LaunchAgents/com.v2ray.plist
```

**Restart service (LaunchAgent):**
```bash
launchctl unload ~/Library/LaunchAgents/com.v2ray.plist
launchctl load ~/Library/LaunchAgents/com.v2ray.plist
```

## Advanced: GUI Clients

### Using V2RayN on macOS (Most Popular)

V2RayN is the most popular V2Ray client with excellent cross-platform support:
- Clean, intuitive UI
- One-click server import
- Built-in V2Ray core (no separate installation needed)
- Support for VMess, Vless, Shadowsocks, and more

**Installation:**
```bash
# Download from releases (choose macOS version)
# https://github.com/2dust/v2rayN/releases
# Download v2rayN-core-macos.zip or v2rayN-macos.zip

# Or use Homebrew (if available)
brew install --cask v2rayn
```

**Setup:**
1. Download and extract `v2rayN-core-macos.zip`
2. Move `v2rayN` to Applications folder
3. Open V2RayN from Applications (may need to allow in System Preferences)
4. Click menu icon (top-right area) for V2RayN
5. Select "Add [VMess] Server" or "Add Server"
6. Fill in server details:
   ```
   Alias: My Proxy Server
   Address: p.peakx.dpdns.org
   Port: 443
   User ID: bb900cea-bf63-4118-8737-dc1532569cb8
   Alter ID: 0
   Security: auto
   Network: ws
   TLS: tls
   ServerName: p.peakx.dpdns.org
   Path: /api/v1/stream
   ```
7. Click "Confirm"
8. Right-click server → "Set as active server"
9. V2RayN menu → "HTTP proxy" or "PAC auto-proxy"

**Key Features:**
- Real-time traffic statistics
- Subscription management
- Export config to clipboard
- Multiple protocol support
- Regular updates

### Using V2rayU on macOS

## macOS-Specific Tips

1. **M1/M2 Macs:** Ensure you download the correct architecture (Apple Silicon vs Intel)
   ```bash
   uname -m  # Shows if you have Apple Silicon
   ```

2. **Firewall:** macOS may ask for permission - click "Allow"

3. **Proxy Auto-Config (PAC):** For selective proxying, create a PAC file:
   ```bash
   # See advanced PAC files in documentation
   ```

4. **VPN Conflict:** If using VPN, proxy configuration may need adjustment
   - Route specific apps through proxy while others use VPN

5. **Spotlight/iCloud:** Ensure proxy is configured correctly for system updates

## Comparison with Other Proxies

| Type | Detection Risk | Speed | Compatibility |
|------|---------------|-------|---------------|
| HTTP Proxy | High | Fast | Good |
| SOCKS5 | High | Fast | Good |
| Shadowsocks | Medium | Fast | Good |
| V2Ray VMess+TLS+WS | Very Low | Good | Excellent |

Your setup (VMess over WebSocket with TLS) is the most secure option for bypassing restrictions.

## macOS vs Linux vs Windows

| Feature | Linux | macOS | Windows |
|---------|-------|-------|---------|
| CLI Setup | Easy | Easy | Moderate |
| GUI Clients | Good | Excellent | Excellent |
| Auto-start | systemd | LaunchAgent | Task Scheduler |
| System Proxy | System Settings | System Settings | System Settings |
| Terminal Proxy | Environment vars | Environment vars | netsh/Registry |

macOS provides the best balance of ease and functionality for V2Ray users.
