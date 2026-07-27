# Windows Server V2Ray Client Setup

## Method 1: V2RayN (Recommended - GUI)

### Download and Install

1. **Download V2RayN:**
   - Go to: https://github.com/2dust/v2rayN/releases
   - Download the latest `v2rayN-With-Core.zip`
   - Extract to a folder (e.g., `C:\v2rayN\`)

2. **Run V2RayN:**
   - Right-click `v2rayN.exe` → "Run as administrator"
   - The app will appear in the system tray

### Configure Server

1. **Add Server:**
   - Right-click V2RayN tray icon
   - Select "Add [VMess] server"

2. **Fill in Details:**
   ```
   Alias: AWS Proxy Server
   Address: 35.78.222.128
   Port: 443
   User ID: bb900cea-bf63-4118-8737-dc1532569cb8
   Alter ID: 0
   Security: auto
   Network: ws
   Path: /api/v1/stream
   TLS: tls
   ```

3. **Advanced Settings:**
   - Check "Allow insecure" (for self-signed certificate)
   - Host: 35.78.222.128

4. **Save and Connect:**
   - Click "OK" to save
   - Right-click tray icon → Select your server
   - Right-click tray icon → "Set as system proxy"

### Test Connection

Open Command Prompt and test:
```cmd
curl https://ifconfig.me
```
Should return: `35.78.222.128`

## Method 2: V2Ray Core (Command Line)

### Download V2Ray Core

1. **Download:**
   - Go to: https://github.com/v2fly/v2ray-core/releases
   - Download `v2ray-windows-64.zip`
   - Extract to `C:\v2ray\`

2. **Create Configuration:**
   Create `C:\v2ray\config.json`:
   ```json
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
               "address": "35.78.222.128",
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
             "allowInsecure": true
           },
           "wsSettings": {
             "path": "/api/v1/stream"
           }
         }
       }
     ]
   }
   ```

3. **Run V2Ray:**
   ```cmd
   cd C:\v2ray
   v2ray.exe run -config config.json
   ```

### Install as Windows Service

1. **Download NSSM:**
   - Download from: https://nssm.cc/download
   - Extract `nssm.exe` to `C:\v2ray\`

2. **Install Service:**
   ```cmd
   cd C:\v2ray
   nssm install V2Ray
   ```

3. **Configure Service:**
   - Application path: `C:\v2ray\v2ray.exe`
   - Startup directory: `C:\v2ray`
   - Arguments: `run -config config.json`
   - Click "Install service"

4. **Start Service:**
   ```cmd
   net start V2Ray
   ```

## Method 3: PowerShell Script (Automated)

Create `install-v2ray.ps1`:

```powershell
# V2Ray Windows Installation Script
$v2rayPath = "C:\v2ray"
$configContent = @"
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
            "address": "35.78.222.128",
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
          "allowInsecure": true
        },
        "wsSettings": {
          "path": "/api/v1/stream"
        }
      }
    }
  ]
}
"@

# Create directory
New-Item -ItemType Directory -Force -Path $v2rayPath

# Download V2Ray
$v2rayUrl = "https://github.com/v2fly/v2ray-core/releases/latest/download/v2ray-windows-64.zip"
$zipPath = "$v2rayPath\v2ray.zip"
Invoke-WebRequest -Uri $v2rayUrl -OutFile $zipPath

# Extract
Expand-Archive -Path $zipPath -DestinationPath $v2rayPath -Force
Remove-Item $zipPath

# Create config
$configContent | Out-File -FilePath "$v2rayPath\config.json" -Encoding UTF8

Write-Host "V2Ray installed to $v2rayPath"
Write-Host "To start: cd $v2rayPath && .\v2ray.exe run -config config.json"
```

Run in PowerShell as Administrator:
```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
.\install-v2ray.ps1
```

## Using the Proxy

### System-wide Proxy (Windows Settings)

1. **Windows Settings:**
   - Settings → Network & Internet → Proxy
   - Enable "Use a proxy server"
   - Address: `127.0.0.1`
   - Port: `1081` (HTTP proxy)

2. **Or use SOCKS5:**
   - Some applications support SOCKS5 directly
   - Address: `127.0.0.1`
   - Port: `1080`

### Application-specific

**PowerShell/CMD:**
```cmd
set http_proxy=http://127.0.0.1:1081
set https_proxy=http://127.0.0.1:1081
curl https://ifconfig.me
```

**Internet Explorer/Edge:**
- Internet Options → Connections → LAN Settings
- Check "Use a proxy server"
- Address: `127.0.0.1`, Port: `1081`

**Chrome:**
```cmd
chrome.exe --proxy-server="socks5://127.0.0.1:1080"
```

**Firefox:**
- Settings → Network Settings
- Manual proxy configuration
- SOCKS Host: `127.0.0.1`, Port: `1080`
- SOCKS v5, Proxy DNS

## Firewall Configuration

If Windows Firewall blocks connections:

```cmd
netsh advfirewall firewall add rule name="V2Ray Inbound" dir=in action=allow protocol=TCP localport=1080,1081
netsh advfirewall firewall add rule name="V2Ray Outbound" dir=out action=allow program="C:\v2ray\v2ray.exe"
```

## Testing

**Test IP:**
```cmd
curl --proxy socks5://127.0.0.1:1080 https://ifconfig.me
```
Should return: `35.78.222.128`

**Test Google:**
```cmd
curl --proxy socks5://127.0.0.1:1080 https://www.google.com
```

## Troubleshooting

### V2Ray won't start
- Check Windows Defender/Antivirus isn't blocking
- Run as Administrator
- Check config.json syntax

### Connection fails
- Verify server is running: `telnet 35.78.222.128 443`
- Check Windows Firewall
- Verify UUID matches server

### Slow performance
- Try different security methods (auto, aes-128-gcm, chacha20-poly1305)
- Check network latency to server

## Auto-start on Boot

**Method 1: Task Scheduler**
1. Open Task Scheduler
2. Create Basic Task
3. Name: "V2Ray Proxy"
4. Trigger: "When the computer starts"
5. Action: Start program `C:\v2ray\v2ray.exe`
6. Arguments: `run -config config.json`
7. Start in: `C:\v2ray`

**Method 2: Windows Service (using NSSM)**
```cmd
nssm install V2Ray "C:\v2ray\v2ray.exe" "run -config config.json"
nssm set V2Ray AppDirectory "C:\v2ray"
nssm start V2Ray
```

## Security Notes

- V2Ray runs on localhost only (127.0.0.1)
- Uses self-signed certificate (allowInsecure: true)
- Traffic is encrypted end-to-end
- Consider using a real domain with SSL certificate for production

## Performance Tips

- Close unnecessary applications
- Use wired connection if possible
- Consider changing DNS to 8.8.8.8 or 1.1.1.1
- Monitor CPU usage - V2Ray is lightweight but encryption uses some CPU

Your proxy server (35.78.222.128) is ready to accept Windows clients!