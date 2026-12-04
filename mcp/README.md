# 连接器：把抖音 CLI 挂成 MCP 工具

技能本身不联网，它靠 `mcp/server.mjs` 这个 stdio MCP Server 去调本机的
`douyin-open-cli`。**新用户装完技能后，第一件事就是把这根线接上**，否则
`dy_help` / `dy_run` 全部不存在，技能看起来像坏的。

完整安装步骤见 [`../references/install.md`](../references/install.md)，这里只记连接器本身。

## 它做什么

一个通用执行器，不逐个包 CLI 命令——CLI 有 9 个命令组上百个参数，逐条包会
把工具表撑爆、版本一变就过期。暴露 5 个工具：

| 工具 | 作用 |
|---|---|
| `dy_help` | 读 CLI 真实的命令树与参数，改之前先问它 |
| `dy_run` | `args: string[]` 直传 CLI，覆盖全部子命令 |
| `dy_auth` | `status` / `begin` / `complete` / `logout` 扫码授权 |
| `dy_search` | `kind` + `keyword` 搜视频/图文/用户 |
| `dy_publish` | 投稿，默认 `--dry-run` |

## 设计取舍

- **argv 数组直传，不经 shell**：`spawn(execPath, argv)` + `shell:false`，不做字符串拼接，杜绝注入。
- **写操作默认干跑**：`publish` / `create` / `reply` / `deploy` / `upload` / `update` 没传
  `allow_write=true` 就自动补 `--dry-run`，宿主模型不会「顺手」把内容发出去。
- **CLI 路径三级兜底**：`DOUYIN_CLI` 环境变量 → `%LOCALAPPDATA%\douyin-open-cli\bin\`、
  `~/.douyin-open-cli/bin`、`~/.local/bin`、`/usr/local/bin`、`/opt/homebrew/bin` → 交给 PATH。
- **输出截断 60,000 字符**：防止整页 JSON 塞爆上下文。
- **只依赖 Node 内置模块**，无 npm 依赖，Node 18+ 即可。

## 起不来的三种情况

| 现象 | 原因 | 做法 |
|---|---|---|
| 工具列表里没有 `dy_*` | 宿主没读到 mcp.json，或没重启 | 核对路径、重启宿主 |
| `dy_help` 报「CLI 不存在」 | CLI 没装，或装在别处 | 设 `DOUYIN_CLI` 指向可执行文件绝对路径 |
| 连接器名为 `douyin.cli` | 名字里的点被当路径分隔符 | 名字只能是 `douyin` |

## 许可

连接器源码随本仓库以 MIT 发布，见根目录 `LICENSE`。
`douyin-open-cli` 是抖音官方发布的独立程序，按它自己的许可使用。
