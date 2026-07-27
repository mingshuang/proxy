#!/bin/bash
# Monitor V2Ray logs in real-time

echo "=== V2Ray Debug Logs ==="
echo "Watching for connections from your iPhone..."
echo "Press Ctrl+C to stop"
echo ""

ssh 52.68.93.136 "sudo docker logs -f v2ray-proxy 2>&1"
