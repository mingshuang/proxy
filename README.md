# PeakX Proxy Accelerator

这个目录现在实现的是一套双协议网络加速部署：

- `Xray VLESS + REALITY + Vision`：主通道，走 `TCP 443`，稳定优先。
- `Xray VLESS + gRPC + TLS`：TCP 测试通道，走 `TCP 8443`，用于对比 HTTP/2 长连接体验。
- `Xray VLESS + XHTTP + TLS/H2`：TCP 测试通道，走 `TCP 3000`，用于对比 XHTTP/XMUX 体验。
- `Hysteria2`：高速通道，走 `UDP 443`，适合 GitHub clone、下载和弱网高丢包场景。
- `mihomo` 订阅和 `sing-box` 客户端配置：给 iPhone、macOS、Windows 导入用，规则是国内直连、国外代理。

旧的 VMess/WebSocket/TLS 实现已经归档到 `legacy-v2ray/`。

## 回答两个关键问题

`Hysteria2` 是一条协议线路，不是另一台服务器。它可以和 Xray 一起跑在同一台 `p.peakx.dpdns.org` 上：Xray 占用 `443/tcp`，Hysteria2 占用 `443/udp`，端口号相同但协议不同，不冲突。

`mihomo 订阅` 是客户端配置文件，不是服务器组件。Clash Verge Rev、Mihomo Party、Stash 等客户端导入这个 YAML 后，会看到 `PeakX-Reality`、`PeakX-gRPC`、`PeakX-XHTTP`、`PeakX-Hysteria2` 这些节点，并自动使用规则分流。

## 默认加速场景

规则默认是“中国大陆直连，非中国流量代理”。同时显式覆盖这些常用国外场景：

- AI/LLM：ChatGPT、OpenAI API、Claude、Gemini、Google AI Studio、Perplexity、OpenRouter、Poe、Grok、Mistral、Groq、Cohere、Replicate、Midjourney、Stable Diffusion 相关站点。
- AI 编程：GitHub Copilot、Cursor、Windsurf、Codeium、Tabnine、Replit、Lovable、Bolt、StackBlitz。
- 模型和数据：Hugging Face、HF CDN、Kaggle、Google Colab。
- 代码和依赖：GitHub、GitLab、Bitbucket、Docker Hub、GHCR、Quay、npm、PyPI、Crates、Go proxy、Maven、Gradle、RubyGems、Packagist、NuGet、Anaconda。
- 云和开发服务：AWS、Azure、Cloudflare、Vercel、Netlify、Supabase、Firebase、Heroku、JetBrains、VS Code Marketplace。
- 搜索、文档、视频和社交：Google、YouTube、Reddit、Medium、Notion、Telegram、X/Twitter、Facebook、Instagram、WhatsApp。

即使某个国外站点没有显式列出，最后的 `MATCH,PROXY` 也会让它走代理；显式规则主要用于可读性和后续精细调优。

## 文件结构

- `scripts/generate-configs.sh`：生成服务端配置、客户端配置和分享链接。
- `scripts/install-host.sh`：小内存 VPS 推荐，直接安装到主机 systemd。
- `scripts/install-web-frontends.sh`：可选，把 `mcp/pt` 等 HTTPS 应用通过同一个公网 `443/tcp` 做 SNI 分流。
- `scripts/install-docker.sh`：Docker 部署入口。
- `docker-compose.yml`：容器部署。
- `docs/CLIENTS.md`：iPhone、macOS、Windows 客户端导入说明。
- `legacy-v2ray/`：旧 VMess 方案备份。

## 主机部署

适合当前 `root@p.peakx.dpdns.org` 这种小内存服务器：

```bash
cp .env.example .env
vim .env
sudo bash scripts/install-host.sh
```

默认会清理旧的 V2Ray 部署，包括旧 Docker 容器、`v2ray.service`、旧配置目录和旧二进制。如果只想保留旧服务，把 `.env` 里的 `STOP_LEGACY_DOCKER` 和 `PURGE_LEGACY_V2RAY` 改成 `false`。

如果 DNS 记录临时失效，可以设置：

```bash
CLIENT_SERVER=47.79.39.222
```

这只改变客户端实际连接地址；`PROXY_DOMAIN=p.peakx.dpdns.org` 仍用于 TLS SNI 和证书校验。

安装完成后，客户端配置在：

```text
generated/client/mihomo.yaml
generated/client/sing-box.json
generated/client/share-links.txt
```

## Docker 部署

适合内存较大的服务器或本地测试：

```bash
cp .env.example .env
vim .env
bash scripts/install-docker.sh
```

Docker 方式同样使用同一台服务器和同一个域名。

如果当前目录已有 `certs/fullchain.pem` 和 `certs/privkey.pem`，Docker 脚本会自动让 Hysteria2 使用这组证书。否则请先在服务器上签发 Let's Encrypt 证书，或在 `.env` 里手动设置 `HYSTERIA_CERT_PATH` 和 `HYSTERIA_KEY_PATH`。

## 必须开放的端口

- `443/tcp`：Xray REALITY
- `8443/tcp`：Xray gRPC TLS 测试节点
- `3000/tcp`：Xray XHTTP TLS/H2 测试节点
- `443/udp`：Hysteria2
- `80/tcp`：只用于 Let's Encrypt 证书签发和续期
- `22/tcp`：SSH

## 可选 Web 应用共用 443

如果需要把 Web 应用也挂到同一台服务器的 `443/tcp`，使用：

```bash
sudo bash scripts/install-web-frontends.sh
```

默认会配置：

- `https://mcp.peakx.dpdns.org` -> `http://127.0.0.1:8001`
- `https://pt.peakx.dpdns.org` -> `http://127.0.0.1:8002`
- 公网 `443/tcp` 由 HAProxy 监听并按 SNI 分流。
- Xray REALITY 改为内部监听 `127.0.0.1:1443`，客户端仍连接 `p.peakx.dpdns.org:443`。

MCP 这类能连接大模型和工具的应用不建议裸奔公开；后端应用应自行启用鉴权，或在 Nginx 上额外加 Basic Auth、OAuth、IP allowlist。

## 客户端选择

- iPhone：`Shadowrocket`、`Stash`、`Loon`、`Surge`。
- macOS：`Clash Verge Rev`、`Mihomo Party`、`Surge`、`sing-box`。
- Windows：`Clash Verge Rev`、`Mihomo Party`、`v2rayN`、`Hiddify Next`。

推荐优先导入 `generated/client/mihomo.yaml`。需要完整 TUN 全局接管时，再用 `generated/client/sing-box.json`。

`mihomo.yaml` 默认把 `PROXY` 指向 `AUTO`，由 `url-test` 在 `PeakX-XHTTP`、`PeakX-gRPC`、`PeakX-Reality` 之间自动选择低延迟节点。`PeakX-Hysteria2` 因 UDP 443 在部分网络不稳定，只保留手动选择，不参与自动测速。
