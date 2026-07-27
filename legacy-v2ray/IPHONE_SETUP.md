# iPhone Setup Guide

## Your Proxy Server Details

- Server Address: 35.78.222.128
- Port: 443
- UUID: bb900cea-bf63-4118-8737-dc1532569cb8
- Protocol: VMess
- Network: WebSocket (ws)
- Path: /api/v1/stream
- TLS: Enabled
- Allow Insecure: YES (using self-signed certificate)
- Server Name (SNI): 35.78.222.128

## Step 1: Install V2Ray Client

Download one of these apps from App Store:
- **Shadowrocket** (paid, ~$3, best option)
- **V2Box** (free alternative)

## Step 2: Configure Connection

### For Shadowrocket:

1. Open Shadowrocket
2. Tap the "+" button (top right)
3. Select "Type" → "VMess"
4. Fill in the details:
   - Address: p.peakx.dpdns.org
   - Port: 443
   - UUID: bb900cea-bf63-4118-8737-dc1532569cb8
   - AlterID: 0
   - Security: auto
   - Network: ws
   - Path: /api/v1/stream
   - TLS: ON
   - Allow Insecure: OFF
5. Tap "Done"
6. Toggle the switch at the top to connect

### For V2Box:

1. Open V2Box
2. Tap "+" to add server
3. Select "VMess"
4. Enter the same details as above
5. Save and connect

## Step 3: Test Connection

1. Once connected, open Safari
2. Visit: https://www.google.com
3. If it loads, you're connected!

## Important Notes

- ✓ Real SSL certificate installed (Let's Encrypt)
- ✓ Certificate auto-renews every 90 days
- The fake website at http://p.peakx.dpdns.org shows a simple page
- Your traffic looks exactly like normal HTTPS website traffic

## Troubleshooting

If connection fails:
1. Check iPhone is not using VPN already
2. Verify server is running: `ssh 52.68.93.136 "sudo docker ps"`
3. Check logs: `ssh 52.68.93.136 "sudo docker logs v2ray-proxy"`
4. Test website loads: visit http://p.peakx.dpdns.org in Safari
