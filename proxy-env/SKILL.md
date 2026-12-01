---
name: proxy-env
description: 检测本机代理（Clash/v2rayN/Surge 等），验证连通性，为终端、Node.js 与 DSH/Agent Harness 生成可用的代理环境变量与配置。当用户提到代理、VPN、翻墙、Clash、无法访问外网 API、generativelanguage/openai 端点连不上、需要给 dsh 配置 HTTPS_PROXY/NO_PROXY 时使用。
whenToUse: 用户说“帮我配代理”“dsh 连不上外网模型”“Clash 开着但还是连不上”“给终端/Node/DSH 设置代理”时加载本技能。
metadata:
  author: [YOUR_GITHUB_USERNAME]
  version: 1.0.0
  license: MIT
---

# proxy-env — 本机代理环境变量助手

你的任务是：把用户机器上"代理开着但程序不走代理"的问题，在 5 分钟内诊断并配置到位。全程只做只读探测，任何写入（`.env` / 环境变量）都必须先征得用户同意或按本技能给出的默认安全值执行。

## 第一步：探测本地代理端口

依次探测常见混合端口，找到真实存在的监听：

```powershell
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue |
  Where-Object { $_.LocalPort -in 7890,7891,7897,7899,1080,10808,10809,20171,33210,8888,8080 } |
  Select-Object LocalAddress,LocalPort,OwningProcess -Unique
```

```bash
# Linux / macOS
ss -tlnp 2>/dev/null | grep -E ':(7890|7891|7897|1080|10808|10809)' || netstat -tlnp 2>/dev/null | grep -E ':(7890|1080)'
```

同时读系统代理设置（Windows 注册表 `HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings` 的 `ProxyServer`），交叉确认端口归属。

## 第二步：验证代理可用性（不是端口在听就等于能用）

用真实外网端点做三层测试，并给用户报告每一层的结果：

```bash
# 1) 代理进程活着（HTTP 层）
curl -s -o NUL -w "%{http_code}" -x http://127.0.0.1:PORT --max-time 15 https://www.gstatic.com/generate_204

# 2) 目标业务端点可达（这才是用户真正关心的）
curl -s -o NUL -w "%{http_code}" -x http://127.0.0.1:PORT --max-time 20 https://generativelanguage.googleapis.com/v1beta/models

# 3) 直连对照（判断"要不要代理"而不是"代理好不好"）
curl -s -o NUL -w "%{http_code}" --max-time 10 https://generativelanguage.googleapis.com/v1beta/models
```

判定规则：
- 测试 1 = 204/200 且测试 2 = 401/403/400 → **链路完全可用**（4xx 说明请求已到达目标服务，只是没带密钥）
- 测试 1 = 000 → 代理端口假活（进程在但节点挂了/规则 REJECT），提示用户换节点
- 测试 2 = 000 而测试 3 = 200 → 该域名不需要代理，加进 NO_PROXY 反而更快

## 第三步：生成分场景配置

### 场景 A：终端会话（临时）

```powershell
# PowerShell（当前会话）
$env:HTTPS_PROXY="http://127.0.0.1:PORT"; $env:HTTP_PROXY="http://127.0.0.1:PORT"
$env:NO_PROXY="localhost,127.0.0.1,::1"
```

```bash
# bash / zsh
export https_proxy=http://127.0.0.1:PORT http_proxy=http://127.0.0.1:PORT no_proxy=localhost,127.0.0.1
```

### 场景 B：DSH / DeepSeek Harness（重点）

DSH **不读 Windows/macOS 系统代理**，只读环境变量（小写优先、大写兜底，空值视为未设置）与 `$DSH_HOME/.env`。所以正确的持久化方式是写 `~/.dsh/.env`：

```ini
# ~/.dsh/.env — 仅作用于 dsh 进程内的出站请求（LLM / web 搜索 / MCP）
HTTPS_PROXY=http://127.0.0.1:PORT
HTTP_PROXY=http://127.0.0.1:PORT
# NO_PROXY 支持主机名后缀匹配（含子域），把国内直连更快的服务排除掉
NO_PROXY=localhost,127.0.0.1,::1,api.deepseek.com,platform.deepseek.com,.cn
```

关键注意（来自 dsh `dsh-http-proxy` 包的实现文档，写给模型做判断用）：
1. **SOCKS 与 PAC 代理不受支持**——`socks5://` 会被报告并跳过、该协议回退直连。用户的 Clash 如果只开了 SOCKS 端口，要让用户改用 HTTP 混合端口。
2. **loopback 永远绕过**——`127.0.0.0/8`、`::1`、`localhost` 强制直连，不需要写进 NO_PROXY（写了也无害）。
3. **不读系统代理**——Clash 的"系统代理"开关只影响浏览器，对 dsh 无效，必须走 `.env` 或启动环境变量。
4. **写错的 `.env` 会让 dsh 拒绝启动**（项目自带 `.env` 场景），`~/.dsh/.env` 则宽松解析；改完用一次真实请求验证。

### 场景 C：Node.js 子进程

Node ≥ 24 用内置代理：启动前设 `NODE_USE_ENV_PROXY=1`（Node 读 HTTP_PROXY/HTTPS_PROXY 但不读 ALL_PROXY）。给 npm/pip 单独走代理：

```bash
npm config set proxy http://127.0.0.1:PORT
npm config set https-proxy http://127.0.0.1:PORT
pip config set global.proxy http://127.0.0.1:PORT
```

## 第四步：收尾验证与回滚

1. 配置完让用户跑一次真实业务请求（不是 generate_204），确认端到端。
2. 写入 `.env` 前先备份：`Copy-Item ~/.dsh/.env ~/.dsh/.env.bak`。
3. 告诉用户回滚方法：删掉 `.env` 里三行，或整个恢复备份文件。
4. 若用户走的是国内中转（无需代理），反向操作：把中转域名加进 `NO_PROXY`，避免代理绕路增加延迟。

## 排错速查

| 现象 | 原因 | 动作 |
|---|---|---|
| 端口在听但 curl 全 000 | 节点失效或规则 REJECT 该域名 | 让用户在 Clash 面板换节点/查规则 |
| 浏览器能翻墙，程序不行 | 程序不读系统代理 | 用场景 A/B 显式注入 |
| dsh 报 `UNSUPPORTED_PROXY` 或静默直连 | 填了 `socks5://` | 改成 `http://127.0.0.1:PORT` 混合端口 |
| 走代理后国内 API 变慢 | 全局代理兜底了国内域名 | NO_PROXY 加上该域名（支持后缀） |
| `npm install` 仍超时 | npm 不继承 shell 环境变量（部分版本） | 用场景 C 的 npm config |
