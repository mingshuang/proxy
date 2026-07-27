# iPhone Connection Troubleshooting

## Common Issues and Solutions

### Issue 1: VPN Icon Flashes and Disappears

This usually means the connection is being attempted but failing. Here are the most common causes:

### ✅ Correct Configuration Checklist

Open your Shadowrocket/V2Box app and verify EVERY setting:

#### Server Settings
```
Type: VMess
Address: p.peakx.dpdns.org
Port: 443
UUID: bb900cea-bf63-4118-8737-dc1532569cb8
AlterID: 0
Security: auto (or chacha20-poly1305)
```

#### Transport Settings (CRITICAL!)
```
Network: ws (WebSocket)
Path: /api/v1/stream
```
⚠️ **IMPORTANT:** The path MUST be exactly `/api/v1/stream` (case-sensitive, with leading slash)

#### TLS Settings
```
TLS: ON (enabled)
Allow Insecure: OFF (we now have valid SSL!)
Server Name (SNI): p.peakx.dpdns.org
```

### Common Mistakes

1. **Wrong Path:** 
   - ❌ `api/v1/stream` (missing leading slash)
   - ❌ `/api/v1/` (missing "stream")
   - ✅ `/api/v1/stream` (correct)

2. **Wrong Network Type:**
   - ❌ TCP
   - ❌ KCP
   - ✅ ws (WebSocket)

3. **TLS Not Enabled:**
   - Must be ON/enabled

4. **Wrong Port:**
   - ❌ 80, 8388, or other ports
   - ✅ 443

### Step-by-Step Setup for Shadowrocket

1. **Add Server:**
   - Tap "+" button
   - Select "Type" → "VMess"

2. **Basic Settings:**
   - Address: `p.peakx.dpdns.org`
   - Port: `443`
   - UUID: `bb900cea-bf63-4118-8737-dc1532569cb8`
   - AlterID: `0`
   - Security: `auto`

3. **Transport Settings:**
   - Scroll down to "Transport"
   - Network: `ws`
   - Path: `/api/v1/stream` (copy this exactly!)

4. **TLS Settings:**
   - TLS: Toggle ON
   - Allow Insecure: Toggle OFF (we have valid SSL now!)
   - Server Name: `p.peakx.dpdns.org`

5. **Save and Test:**
   - Tap "Done"
   - Toggle the connection switch
   - VPN icon should appear and STAY

### Testing the Connection

Once connected:

1. **Check VPN Icon:**
   - Should show "VPN" in status bar
   - Should NOT disappear

2. **Test in Safari:**
   - Open Safari
   - Visit: https://ifconfig.me
   - Should show: 52.68.93.136 (your AWS server IP)

3. **Test Google:**
   - Visit: https://www.google.com
   - Should load normally

### Alternative: QR Code Setup

If manual entry keeps failing, you can generate a VMess link:

```
vmess://eyJ2IjoiMiIsInBzIjoiUGVha1ggUHJveHkgKFNlY3VyZSkiLCJhZGQiOiJwLnBlYWt4LmRwZG5zLm9yZyIsInBvcnQiOiI0NDMiLCJpZCI6ImJiOTAwY2VhLWJmNjMtNDExOC04NzM3LWRjMTUzMjU2OWNiOCIsImFpZCI6IjAiLCJuZXQiOiJ3cyIsInR5cGUiOiJub25lIiwiaG9zdCI6InAucGVha3guZHBkbnMub3JnIiwicGF0aCI6Ii9hcGkvdjEvc3RyZWFtIiwidGxzIjoidGxzIiwic25pIjoicC5wZWFreC5kcGRucy5vcmciLCJhbGxvd0luc2VjdXJlIjpmYWxzZX0=
```

To use:
1. Copy the link above
2. In Shadowrocket, tap "+" → "Paste from Clipboard"
3. Or scan QR code (I can generate one if needed)

### Still Not Working?

#### Check 1: DNS Resolution
On your iPhone, open Safari and visit:
- http://35.78.222.128

You should see a simple webpage. If you get an error, the server might be down.

#### Check 2: Server Status
The server might be down. Check by visiting:
- https://35.78.222.128

Should show a valid SSL certificate (though you'll get a warning due to self-signed cert).

#### Check 3: App Permissions
- Settings → Shadowrocket
- Ensure "VPN Configurations" is allowed

#### Check 4: Try Different App
If Shadowrocket doesn't work, try:
- V2Box (free)
- Quantumult X (paid)

### Debug Mode

In Shadowrocket:
1. Settings → Log Level → Debug
2. Try connecting
3. Check logs for specific error messages

### Server-Side Check

I can check if your iPhone is reaching the server. What's your current public IP? 
You can find it by visiting https://ifconfig.me in Safari (without VPN).

### Network Issues

If you're on:
- **Cellular:** Should work fine
- **WiFi:** Some networks block VPN, try cellular
- **Public WiFi:** Often blocks VPN ports

### Last Resort: Restart

1. Force close Shadowrocket
2. Restart iPhone
3. Try connecting again

## Need More Help?

Tell me:
1. Which app are you using? (Shadowrocket, V2Box, etc.)
2. What exact error message do you see?
3. Does the VPN icon stay or disappear immediately?
4. Can you access http://p.peakx.dpdns.org in Safari?
