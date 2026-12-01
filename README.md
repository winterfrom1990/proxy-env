# proxy-env

> 给 AI Agent 用的本机代理环境变量技能：自动探测 Clash/v2rayN 等本地代理端口、三层连通性验证、一键生成终端 / Node.js / **DSH（DeepSeek Harness）** 的代理配置，并附国内开发者最常踩的坑位排错表。

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Skill](https://img.shields.io/badge/format-SKILL.md-blue)](https://github.com/deepseek-ai/deepseek-harness)
[![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20macOS%20%7C%20Linux-lightgrey)](#安装)

## 为什么需要它

国内开发者每天都会遇到同一个问题：**Clash 明明开着，程序就是不走代理。** 原因几乎总是同一个——绝大多数工具（包括 DeepSeek Harness、Node.js、各类 CLI）**不读操作系统代理设置**，只认环境变量。而这个技能把这些散落的经验沉淀成了一条 Agent 可以直接执行的标准流程：

1. **探测**——扫描 11 个常见代理端口，交叉核对系统代理注册表，确定真实端口；
2. **验证**——三层连通性测试（代理进程 → 业务端点 → 直连对照），区分"端口假活 / 节点失效 / 不需要代理"三种情况；
3. **配置**——按场景输出正确写法：终端临时会话、`~/.dsh/.env` 持久化、npm/pip 独立配置；
4. **排错**——五张高频坑位表：SOCKS 不被支持、loopback 强制绕过、NO_PROXY 后缀匹配、npm 不继承环境变量……

## 这条 skill 特别的点

- **面向 DSH / OpenClaw 生态写深了**：基于 `dsh-http-proxy` 实现文档整理了四条硬约束（不读系统代理、不认 SOCKS/PAC、loopback 永远直连、`.env` 解析宽松但项目 `.env` 会拒绝启动），这不是网上抄来的通用代理教程。
- **判定逻辑写进了 skill 本体**：Agent 加载后不需要再猜"401 是不是坏了"——401/403/400 说明请求已经到达目标服务，只是没带密钥，链路本身是通的。
- **双向适配**：不只教"怎么走代理"，也教"哪些域名不该走代理"（国内中转 / `.cn` 服务加进 `NO_PROXY` 反而更快）。

## 安装

### 方式一：放进 DSH 用户技能根目录（推荐）

把整个 `proxy-env` 目录复制到 `$DSH_HOME/skills`（Windows 默认 `C:\Users\<你>\.dsh\skills`，macOS/Linux 默认 `~/.dsh/skills`）：

```powershell
# Windows PowerShell
git clone https://github.com/[YOUR_GITHUB_USERNAME]/proxy-env.git
Copy-Item -Recurse proxy-env\proxy-env "$env:USERPROFILE\.dsh\skills\"
```

```bash
# macOS / Linux
git clone https://github.com/[YOUR_GITHUB_USERNAME]/proxy-env.git
cp -r proxy-env/proxy-env ~/.dsh/skills/
```

无需重启——DSH 的文件系统技能提供方会监视技能根目录，下一次模型步骤即可发现 `proxy-env`。

也可以放进**项目级**目录 `<项目根>/.dsh/skills/`（仅对该项目生效，优先级更高），或 OpenClaw 兼容的 `~/.agents/skills/`。

### 方式二：任何支持 SKILL.md 规范的 Agent

本技能遵循通用 `SKILL.md` 目录 bundle 约定（YAML frontmatter：`name` / `description` / `whenToUse`），Claude Code、OpenClaw 系 Agent 等遵循同款规范的宿主均可直接使用：把 `proxy-env/` 目录放进对应宿主的技能根目录即可。

## 使用

安装后，在会话里直接说：

- 「帮我给 dsh 配代理」
- 「Clash 开着但连不上 Gemini，排查一下」
- 「把 crazyrouter.com 加进 NO_PROXY」

Agent 会自动加载本技能，按"探测 → 验证 → 配置 → 回滚说明"四步执行，并在写入任何配置文件前先征得确认。

## 目录结构

```
proxy-env/
├── SKILL.md          # 技能本体（frontmatter + Agent 执行指令）
├── README.md         # 本文件
├── LICENSE           # MIT
└── .gitignore
```

## 它解决不了什么

- 你的代理节点本身失效——技能能检测出来（三层测试第 1 层 000），但换节点只能你来。
- 企业 TLS 中间人代理——需要 `NODE_EXTRA_CA_CERTS`，超出本技能范围。
- 需要 SOCKS5 的场景——DSH 明确不支持 SOCKS 代理 URL，请让代理软件开 HTTP 混合端口。

## 贡献

欢迎 PR。添加新的代理端口、新的坑位、新的宿主适配（例如为其他 Agent Harness 补充配置路径）都算高质量贡献。提交前请跑一遍三层测试确认示例值仍然有效。

## License

[MIT](LICENSE)
