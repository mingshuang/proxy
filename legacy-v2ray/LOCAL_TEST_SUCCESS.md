# ✅ Local V2Ray Proxy Test - SUCCESS!

## Test Environment
- **Local Machine:** Your current Linux server
- **Proxy Server:** p.peakx.dpdns.org (52.68.93.136)
- **Client:** V2Ray 5.44.1

## Test Results

### 1. Example.com Test ✓
```bash
curl --proxy socks5h://127.0.0.1:1080 http://example.com
# Result: Successfully loaded page
```

### 2. Google.com Test ✓
```bash
curl --proxy socks5h://127.0.0.1:1080 https://www.google.com
# Result: Successfully loaded Google homepage (Japanese version)
```

### 3. Baidu.com Test ✓
```bash
curl --proxy socks5h://127.0.0.1:1080 -I https://www.baidu.com
# Result: HTTP 200 OK
```

## Local Proxy Configuration

V2Ray is now running on your local machine with:
- **SOCKS5 proxy:** 127.0.0.1:1080
- **HTTP proxy:** 127.0.0.1:1081

## How to Use

### In Terminal
```bash
# Set proxy for current session
export http_proxy="http://127.0.0.1:1081"
export https_proxy="http://127.0.0.1:1081"
export all_proxy="socks5://127.0.0.1:1080"

# Test
curl https://www.google.com
```

### With Specific Commands
```bash
# curl
curl --proxy socks5h://127.0.0.1:1080 https://example.com

# wget
wget -e use_proxy=yes -e http_proxy=127.0.0.1:1081 https://example.com

# git
git config --global http.proxy http://127.0.0.1:1081
```

### In Firefox
1. Settings → Network Settings
2. Manual proxy configuration
3. SOCKS Host: 127.0.0.1, Port: 1080
4. SOCKS v5, check "Proxy DNS"

### In Chrome
```bash
google-chrome --proxy-server="socks5://127.0.0.1:1080"
```

## Service Management

```bash
# Check status
sudo systemctl status v2ray

# View logs
sudo journalctl -u v2ray -f

# Restart
sudo systemctl restart v2ray

# Stop
sudo systemctl stop v2ray

# Start
sudo systemctl start v2ray
```

## Why This Works So Well

1. **VMess Protocol:** Modern, encrypted, hard to detect
2. **WebSocket Transport:** Looks like normal web traffic
3. **TLS Encryption:** Real SSL certificate from Let's Encrypt
4. **Standard Port:** Uses 443 (HTTPS), not suspicious
5. **Traffic Pattern:** Indistinguishable from browsing websites

## Summary

Your V2Ray proxy is fully functional and tested on:
- ✅ AWS server (where proxy server runs)
- ✅ Local Linux machine (this server)
- 🔄 Ready for iPhone (see IPHONE_SETUP.md)

The proxy successfully bypasses restrictions and makes your traffic look like normal HTTPS website browsing!
