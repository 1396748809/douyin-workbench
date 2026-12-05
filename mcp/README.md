# 连接器：把抖音 CLI 挂成 MCP 工具

技能本身不联网，它靠 `mcp/server.ps1` 这个 stdio MCP Server 去调本机的 `douyin-open-cli`。**新用户装完技能后第一件事就是把线接上**，否则 `dy_*` 工具一个都不存在，技能看起来像坏的。

完整安装步骤见 [`../references/install.md`](../references/install.md)，这里只记连接器本身。

## 当前版本：server.ps1（PowerShell）

用 **Windows 自带的 PowerShell 5.1** 写，不依赖 Node。Win10/11 机子上双击安装包就能跑，不需要装任何运行时。

暴露 7 个工具：

| 工具 | 参数 | 背后命令 |
|---|---|---|
| `dy_help` | `path?: string[]` | `help ...`，读真实命令树与参数 |
| `dy_run` | `args: string[]`（必填）、`timeout_ms?`（默认 180000） | argv 原样交给 CLI |
| `dy_auth` | `action: status \| begin \| complete \| logout`、`force?` | `auth ...` |
| `dy_works` | `count?`(1-30)、`min_time?`、`max_time?`（毫秒）、`type?` | `video list` |
| `dy_text` | `video_id: number`（必填）、`mode?: text \| parse` | `video text` / `video parse` |
| `dy_favorites` | `count?`、`min_time?`、`max_time?` | `user favorites` |
| `dy_self` | `action: version \| check` | `--version` / `self update --check` |

服务端自报 `serverInfo.name = douyin-ai-toolbox`、`version = 1.1.0`、`protocolVersion = 2024-11-05`。

## 设计取舍

- **不给每条 CLI 命令单独包工具。** CLI 只有 4 个命令组，参数还会随版本变；高频的 6 件事各给一个专用工具，剩下的全走 `dy_run` 兜底。工具表不会随版本膨胀，也不会因为猜参数猜错。
- **argv 数组直传，不经 shell。** 用 `& $exe @args` 调用，不做字符串拼接，杜绝注入。
- **输出截断 60,000 字符。** 防止整页 JSON 塞爆上下文。
- **CLI 路径三级兜底。** `DOUYIN_CLI` 环境变量 → 安装目录 `%LOCALAPPDATA%\douyin-ai-toolbox\cli\` → `%LOCALAPPDATA%\douyin-open-cli\bin\` → PATH。
- **不做写操作。** 这个 CLI 本身没有写接口，服务端也不代它做任何受理。

## 起不来的四种情况

| 现象 | 原因 | 做法 |
|---|---|---|
| 工具列表里没有 `dy_*` | 宿主没读到 mcp.json，或没重启 | 核对路径、重启宿主 |
| `dy_help` 报「CLI 不存在」 | CLI 没装，或装在别处 | 设 `DOUYIN_CLI` 指向 exe 绝对路径 |
| 连接器名为 `douyin.cli` | 名字里的点被当路径分隔符 | 名字只能是 `douyin` |
| 报「无法加载文件，因为在此系统上禁止运行脚本」 | PowerShell 执行策略 | 命令行加 `-ExecutionPolicy Bypass`（安装脚本已自带） |

## 已废弃：server.mjs（Node 版）

旧版用 `server.mjs`，暴露 5 个工具（含 `dy_search` / `dy_publish`）。这两个在 CLI 1.0.12 里**根本没有对应命令**——搜索接口已下线、投稿接口不存在。它们只会返回错误，留着纯属误导。

`server.mjs` 保留在仓库里只为兼容还挂着它的老配置；**新装一律用 `server.ps1`**。老配置怎么换：把 `mcp.json` 里那条的 `command` 从 `node` 改成 `powershell.exe`，`args` 指向 `server.ps1`，重启宿主。

## 许可

连接器源码随本仓库以 MIT 发布，见根目录 `LICENSE`。`douyin-open-cli` 是抖音官方发布的独立程序，按它自己的许可使用。
