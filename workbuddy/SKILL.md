---
name: douyin-workbench
version: 2.0.0
description: "Read-only access to the user's own Douyin account by running the `douyin-open-cli` binary from a local shell (no MCP connector needed). List the user's published videos, list the user's favorites, fetch caption text of one video by id, check or start QR-code authorization, and check the CLI version. Use when the host has a real terminal — DS Bot, WorkBuddy, Codex, Claude Code — and the user wants their own Douyin works, their saved videos, or the caption of one of their videos. Hard rules: every number comes from the CLI, never estimated; the CLI is read-only — no search, no comment reading, no publishing, no profile stats, no video download; an empty or filtered list is reported as empty."
description_zh: "在自带终端/本机 shell 的宿主里直接跑 `douyin-open-cli`（不需要 MCP 连接器）来只读访问用户自己的抖音账号：列自己发布的作品、列自己的收藏、按 video_id 取一条作品的文案、查/发起扫码授权、查 CLI 版本。当宿主有真实终端（DS Bot、WorkBuddy、Codex、Claude Code），用户要看自己的抖音作品、收藏或某条作品的文案时使用。硬规则：数字只从 CLI 返回值里取、不许估算；CLI 是只读的，没有搜索、评论、投稿、主页数据、视频下载；空或被过滤的结果就报空。"
---

# 抖音AI工具箱（shell 版）

给**自带终端**的宿主用：DS Bot、WorkBuddy、Codex、Claude Code。不需要 MCP 连接器，直接命令行调 `douyin-open-cli`。

> 千问办公这类没有 shell、只能挂连接器的宿主，请用根目录的 `SKILL.md`（MCP 版）。

## 一句话

它不自己算数，也不发帖。它只管**调哪个命令、拿到结果怎么解释**。

## 真实命令树（CLI 1.0.12）

只有 4 个命令组，背下来就不会编：

```
douyin-open-cli
├── auth        login | logout | status
├── video       list | text | parse
├── user        favorites
└── self        update
```

拿不准参数时先跑 `douyin-open-cli <命令> --help`，**不要凭记忆拼**。

## 能查什么、不能查什么

| 要做的事 | 能不能 | 命令 |
|---|---|---|
| 查**自己**发布的作品 | ✅ | `video list --count 20` |
| 查**自己**收藏的作品 | ✅ | `user favorites --count 20` |
| 按 id 取**自己**作品的文案 | ✅ | `video text --video-id <id>` |
| 扫码授权 / 查状态 / 退出 | ✅ | `auth login` / `auth status` / `auth logout` |
| 查版本 / 升级 | ✅ | `self update --check` |
| 看任意视频的评论 | ❌ | **没有 `comment` 命令** |
| 搜索视频 / 搜账号 | ❌ | **没有 `search` 命令** |
| 发图文 / 发视频 | ❌ | **没有 `publish` 命令**，本技能也不发帖 |
| 主页数据 / AI 分身 / 观看历史 | ❌ | 没有这些命令 |
| 下载原视频 | ❌ | 只给元数据与文案，不拉媒体流 |

用户问到 ❌ 的事，正确回应是「当前版本的命令行工具没有这个功能」，不要编命令、不要说「需要更高权限」。

## 常用命令

```powershell
# 列自己最近 10 条作品
douyin-open-cli video list --count 10

# 按时间段筛（毫秒，min 含 max 不含）
douyin-open-cli video list --count 30 --min-time 1735689600000

# 列自己收藏的 20 条
douyin-open-cli user favorites --count 20

# 取一条作品的文案（id 必须是自己可见的作品）
douyin-open-cli video text --video-id 7715109812681411880

# 查登录态 / 发起扫码 / 扫完兑换
douyin-open-cli auth status
douyin-open-cli auth login --begin
douyin-open-cli auth login --complete

# 版本与更新检查（只查不装）
douyin-open-cli --version
douyin-open-cli self update --check
```

输出统一是 JSON：`{"ok":true,"data":{...},"meta":{"schema_version":"1"}}`。有 `err_no` / `error.code` 就是业务错误，不是网络错误。

## 授权怎么走

1. `auth status` —— 看 `logged_in` 和 `credential_status`。
2. `auth login --begin` —— 返回二维码图路径、`verification_url`、`expires_at`（约 15 分钟）。
   - 把二维码给用户扫，并补一句「扫不开就在抖音里打开这个链接」。
3. 用户说扫好了 → `auth login --complete`，内部按 `retry_after_seconds` 串行重试几次，**不要并发**。
4. `logged_in: true` 即成功。

## 三条硬规则

1. **数字只从 CLI 返回值里取。** 没返回的播放量、条数、时长写「未取到」，不推断、不写「大约」。
2. **空就是空。** `ItemIds: []` 且 `FilterReason` 有值，就照原样报，别让用户以为账号出问题。
3. **不做写操作。** 这个 CLI 没有写接口，用户要发作品只能去抖音 App / 创作服务平台。

## 安装 / 缺件

`douyin-open-cli --version` 报找不到命令 = 缺件，不是环境不支持：

- **Windows 小白**：下安装包 <https://github.com/1396748809/douyin-workbench> 里的一键安装包，双击即可，不需要 Node。
- **已有命令行环境**：从同一个仓库取 `cli/douyin-open-cli.exe`，放到 `%LOCALAPPDATA%\douyin-open-cli\bin\` 下，把该目录加进 PATH。

先问一句「要我装吗」，用户点头再动手。**不要搜别的下载站、不要用镜像。**

## 排障

| 现象 | 真因 | 怎么办 |
|---|---|---|
| `unknown command "xxx"` | 这个命令在当前版本不存在 | 别换拼法重试，直接说没这功能 |
| `AUTH_REQUIRED` | token 过期 | `auth status` 看 `reauthorization_reason`，再 `auth login` |
| `err_no: 28001007` | `--video-id` 填的不是自己的作品 | 说清「只查自己的作品」，`retryable:false` 不要重试 |
| 列表空 + `block_douyin_connector_privacy_video` | 服务端隐私过滤 | 直说是过滤，不是没作品，换 token 也没用 |
| 中文乱码 | PowerShell 5.1 代码页 936 | 命令里别带中文参数；脚本存 UTF-8 带 BOM |

## Gotchas

**`video list` 的 `--count` 上限是 30**，超了会报 `INVALID_ARGUMENT`，别一个劲儿往上加。

**时间戳是毫秒，不是秒。** `--min-time` / `--max-time` 都按毫秒给。

**`video text` 和 `video parse` 是同一接口的两个版本**，参数一样，返回字段名有差异；拿不到就用另一个试一次，还不行就是没权限。

**别把 CLI 当爬虫。** 它只调开放平台接口，拿不到别人的内容和媒体流。要下载视频走 `douyin-download` 技能。

**凭证不在环境变量里。** 授权状态只认本机 `%LOCALAPPDATA%\douyin-open-cli` 下的凭证文件，别试图用 `$env:TOKEN` 传进去。
