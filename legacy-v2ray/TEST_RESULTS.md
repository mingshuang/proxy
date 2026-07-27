# V2Ray Proxy Test Results

## ✅ Test Successful!

The V2Ray proxy server is working perfectly. Here are the test results:

### Server Configuration
- **Server Address:** p.peakx.dpdns.org (52.68.93.136)
- **Port:** 443 (HTTPS)
- **Protocol:** VMess over WebSocket with TLS
- **UUID:** bb900cea-bf63-4118-8737-dc1532569cb8
- **SSL Certificate:** Valid Let's Encrypt certificate (expires June 1, 2026)

### Test Results

1. **IP Address Check:**
   ```bash
   curl --proxy socks5://127.0.0.1:1080 https://ifconfig.me
   # Result: 52.68.93.136 ✓
   ```
   This confirms traffic is routing through the proxy server.

2. **Google Access Test:**
   ```bash
   curl --proxy socks5://127.0.0.1:1080 https://www.google.com
   # Result: Successfully loaded Google homepage ✓
   ```

3. **Server Logs:**
   ```
   2026/03/03 05:06:03 52.68.93.136:37416 accepted tcp:142.250.192.164:443
   2026/03/03 05:06:03 52.68.93.136:37412 accepted tcp:34.160.111.145:443
   ```
   Server is accepting and routing connections properly.

### What This Means

✅ **Traffic Obfuscation:** Your traffic looks like normal HTTPS website traffic
✅ **SSL/TLS Encryption:** Real certificate, indistinguishable from legitimate sites
✅ **WebSocket Protocol:** Mimics modern web applications
✅ **Standard Port:** Uses port 443, same as any website
✅ **Fake Website:** Port 80 serves a real website for camouflage

### Detection Resistance

This setup is highly resistant to detection because:
- Uses standard HTTPS port (443)
- Has valid SSL certificate from Let's Encrypt
- WebSocket traffic pattern matches modern web apps
- No suspicious ports or protocols
- Fake website provides cover story

### Client Setup Confirmed

The V2Ray client is installed and working on the server with:
- **SOCKS5 proxy:** 127.0.0.1:1080
- **HTTP proxy:** 127.0.0.1:1081

You can use the same configuration on:
- Your iPhone (see IPHONE_SETUP.md)
- Any Linux machine (see LINUX_CLIENT_SETUP.md)
- Windows (using V2RayN client)
- macOS (using V2RayX or Qv2ray)

### Next Steps

1. Install Shadowrocket on your iPhone
2. Configure with the connection details from IPHONE_SETUP.md
3. Connect and browse freely

The proxy is ready to use!
