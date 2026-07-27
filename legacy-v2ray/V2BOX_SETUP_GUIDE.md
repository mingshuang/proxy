# V2Box Setup Guide for iPhone

## Step-by-Step Configuration

### 1. Open V2Box and Add Server

1. Open V2Box app
2. Tap the "+" button (usually top right)
3. Select "Manual Input" or "手动输入"

### 2. Select Protocol Type

- Select: **VMess**

### 3. Basic Configuration

Fill in these fields:

```
别名/Alias: PeakX Proxy (or any name you like)
地址/Address: p.peakx.dpdns.org
端口/Port: 443
用户ID/UUID: bb900cea-bf63-4118-8737-dc1532569cb8
额外ID/AlterID: 0
加密方式/Security: auto
```

### 4. Transport Settings (传输配置) - CRITICAL!

This is where most people make mistakes:

```
传输协议/Network: ws (WebSocket)
伪装类型/Type: none
伪装域名/Host: p.peakx.dpdns.org
路径/Path: /api/v1/stream
```

⚠️ **IMPORTANT:** 
- Path MUST be: `/api/v1/stream` (with leading slash `/`)
- Network MUST be: `ws` (not tcp, not kcp)

### 5. TLS Settings (TLS配置)

```
TLS: 开启/ON (toggle to enabled)
允许不安全/Allow Insecure: 关闭/OFF (toggle to disabled)
服务器名称/Server Name: p.peakx.dpdns.org
```

### 6. Save and Connect

1. Tap "完成/Done" or "保存/Save"
2. Tap on the server you just added to select it
3. Tap the connect button (usually a toggle switch)
4. iOS will ask for VPN permission - tap "Allow"
5. VPN icon should appear in status bar and STAY there

## Visual Checklist

Your configuration should look like this:

```
┌─────────────────────────────────┐
│ VMess Configuration             │
├─────────────────────────────────┤
│ Address: p.peakx.dpdns.org     │
│ Port: 443                       │
│ UUID: cdbdf986-adc0-...         │
│ AlterID: 0                      │
│ Security: auto                  │
│                                 │
│ ▼ Transport                     │
│   Network: ws                   │
│   Path: /api/v1/stream         │
│   Host: p.peakx.dpdns.org      │
│                                 │
│ ▼ TLS                          │
│   TLS: ✓ ON                    │
│   Allow Insecure: ✗ OFF        │
│   SNI: p.peakx.dpdns.org       │
└─────────────────────────────────┘
```

## Common V2Box Issues

### Issue 1: Can't Find "ws" Option

If you don't see "ws" in the Network dropdown:
- Look for "WebSocket" 
- Or look for Chinese: "WebSocket" or "ws"

### Issue 2: Path Field Not Visible

Some versions hide the path field:
- Scroll down in the configuration screen
- Look for "路径" or "Path" or "ws path"
- It might be under "Advanced Settings" or "高级设置"

### Issue 3: Connection Fails Immediately

Check these in order:
1. Is Network set to "ws"? (Not tcp)
2. Is Path exactly `/api/v1/stream`? (With leading slash)
3. Is TLS enabled?
4. Is Port 443?

## Testing Your Connection

### Test 1: Check VPN Status
- VPN icon should show in status bar
- Should NOT disappear after a few seconds

### Test 2: Check Your IP
1. Open Safari
2. Go to: https://ifconfig.me
3. Should show: **52.68.93.136** (your AWS server IP)
4. If it shows your real IP, the proxy isn't working

### Test 3: Access Blocked Sites
1. Try visiting Google: https://www.google.com
2. Should load normally

## Alternative: Import via Link

If manual configuration is too difficult, you can import via VMess link:

### Method 1: Copy Link
1. Copy this entire link:
```
vmess://eyJhZGQiOiJwLnBlYWt4LmRwZG5zLm9yZyIsImFpZCI6IjAiLCJob3N0IjoicC5wZWFreC5kcGRucy5vcmciLCJpZCI6ImNkYmRmOTg2LWFkYzAtNDg5NC1iZmYxLWI4NjVkZjkwZGM0MSIsIm5ldCI6IndzIiwicGF0aCI6Ii9hcGkvdjEvc3RyZWFtIiwicG9ydCI6IjQ0MyIsInBzIjoiUGVha1ggUHJveHkiLCJzY3kiOiJhdXRvIiwic25pIjoicC5wZWFreC5kcGRucy5vcmciLCJ0bHMiOiJ0bHMiLCJ0eXBlIjoibm9uZSIsInYiOiIyIn0=
```

2. In V2Box:
   - Tap "+" button
   - Select "Import from Clipboard" or "从剪贴板导入"
   - The configuration should auto-fill

### Method 2: QR Code
If V2Box supports QR code scanning, I can generate one for you.

## V2Box Specific Tips

### Enable Routing Rules (Optional)
V2Box has routing rules that can:
- Route Chinese sites directly (faster)
- Route international sites through proxy
- This is optional but can improve speed

To enable:
1. Settings → Routing
2. Select "Bypass CN" or "绕过中国"

### Connection Logs
To see why connection fails:
1. Settings → Logs or 日志
2. Try connecting
3. Check for error messages

## Still Having Issues?

### Quick Fixes:
1. **Force close V2Box** and reopen
2. **Delete the server** and add it again
3. **Restart iPhone**
4. **Try on cellular data** instead of WiFi

### Check Server Status:
Open Safari and visit: http://p.peakx.dpdns.org
- Should show a simple webpage
- If error, DNS or server issue

### Try Different App:
If V2Box keeps failing, try:
- **Streisand** (free, App Store)
- **Shadowrocket** ($2.99, most reliable)

## Need Help?

Tell me:
1. What happens when you tap connect?
2. Does VPN icon appear at all?
3. Any error messages?
4. Can you see http://p.peakx.dpdns.org in Safari?

I can help debug the specific issue!
