# Client Setup

生成配置：

```bash
bash scripts/generate-configs.sh
```

输出目录：

```text
generated/client/mihomo.yaml
generated/client/sing-box.json
generated/client/share-links.txt
```

## 推荐导入顺序

1. 先导入 `mihomo.yaml`，适合 Clash Verge Rev、Mihomo Party、Stash。
2. 如果客户端不支持 mihomo 订阅，再使用 `share-links.txt` 里的单节点链接。
3. 如果要完整 TUN 全局接管，使用 `sing-box.json`。

## 规则分流逻辑

- 中国大陆域名和 IP：直连。
- GitHub、OpenAI、ChatGPT、Claude、Gemini、Hugging Face、Kaggle、Google、YouTube、Telegram 等：代理。
- 其他非中国流量：代理。

这等价于“国内不绕路，国外走加速”。客户端里如果需要临时全局代理，把策略组切到 `PROXY` 即可。

## 节点选择

- 默认使用 `AUTO`，它会在 `PeakX-XHTTP`、`PeakX-gRPC`、`PeakX-Reality` 之间按延迟自动选择。
- 手动优先级建议：`PeakX-XHTTP`、`PeakX-gRPC`、`PeakX-Reality`。
- `PeakX-Hysteria2` 只保留手动选择；当前 UDP 443 从部分网络不稳定，不参与自动测速。
- 当前客户端连接地址使用 `47.79.39.222`，TLS/SNI 仍使用 `p.peakx.dpdns.org`，用于规避 DNS 记录临时失效。

## 已显式覆盖的国外场景

- AI/LLM：OpenAI、ChatGPT、Claude、Gemini、Google AI Studio、Perplexity、OpenRouter、Poe、Grok、Mistral、Groq、Cohere、Replicate、Midjourney、Stability。
- AI 编程：GitHub Copilot、Cursor、Windsurf、Codeium、Tabnine、Replit、Lovable、Bolt、StackBlitz。
- 模型和数据：Hugging Face、HF CDN、Kaggle、Google Colab。
- 开发和依赖：GitHub、GitLab、Bitbucket、Docker Hub、GHCR、Quay、npm、PyPI、Crates、Go proxy、Maven、Gradle、RubyGems、Packagist、NuGet、Anaconda。
- 云和 SaaS：AWS、Azure、Cloudflare、Vercel、Netlify、Supabase、Firebase、Heroku、JetBrains、VS Code Marketplace。
- 搜索、文档、视频和社交：Google、YouTube、Reddit、Medium、Notion、Telegram、X/Twitter、Facebook、Instagram、WhatsApp。

## 节点含义

- `PeakX-Reality`：稳定通道，走 `TCP 443`。
- `PeakX-gRPC`：TCP 测试通道，走 `TCP 8443`。
- `PeakX-XHTTP`：TCP 测试通道，走 `TCP 3000`。
- `PeakX-Hysteria2`：高速通道，走 `UDP 443`。

如果当前网络 UDP 丢包严重，选择 `PeakX-Reality`。如果 `PeakX-gRPC` 或 `PeakX-XHTTP` 在你的客户端里测速更低，可以优先用更快的那条；如果不稳定，切回 `PeakX-Reality`。
