---
name: douyin-workbench
version: 2.1.1
description: "Read-only access to the user's own Douyin account by running the `douyin-open-cli` binary from a local shell (no MCP connector needed). List the user's published videos, list the user's favorites, fetch caption text of one video by id, check or start QR-code authorization, and check the CLI version. Use when the host has a real terminal — DS Bot, WorkBuddy, Codex, Claude Code — and the user wants their own Douyin works, their saved videos, or the caption of one of their videos. Hard rules: every number comes from the CLI, never estimated; the CLI is read-only — no search, no comment reading, no publishing, no profile stats, no video download; an empty or filtered list is reported as empty."
description_zh: "在自带终端/本机 shell 的宿主里直接跑 `douyin-open-cli`（不需要 MCP 连接器）来只读访问用户自己的抖音账号：列自己发布的作品、列自己的收藏、按 video_id 取一条作品的文案、查/发起扫码授权、查 CLI 版本。当宿主有真实终端（DS Bot、WorkBuddy、Codex、Claude Code），用户要看自己的抖音作品、收藏或某条作品的文案时使用。硬规则：数字只从 CLI 返回值里取、不许估算；CLI 是只读的，没有搜索、评论、投稿、主页数据、视频下载；空或被过滤的结果就报空。"
---

# 抖音AI工具箱（shell 版 / WorkBuddy）

本技能不自己算数，也不自己发东西。它只做一件事：**决定什么时候该跑哪条命令，以及拿到结果之后怎么解释**。

这一版给**自带本机 shell 的宿主**用：DS Bot、WorkBuddy、千问办公这类能直接执行命令的环境。

## 0. 完整路径优先，不依赖 PATH

Windows 安装包把独立 exe 放在 `%LOCALAPPDATA%\douyin-open-cli\bin\douyin-open-cli.exe`。裸命令找不到、`which` 为空或 npm 包列表没有它，都不能证明未安装。

PowerShell 每次执行时先设路径：

```powershell
$exe = Join-Path $env:LOCALAPPDATA 'douyin-open-cli\bin\douyin-open-cli.exe'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'CLI_FILE_NOT_FOUND' }
& $exe -v
```

千问内置 Bash 每次调用使用：

```bash
"$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe" -v
"$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe" video list --count 5 --output json
```

下面 `& $exe <参数>` 是 PowerShell 示例；Bash 使用上面的完整路径前缀。变量不假定能跨工具调用保留。权限拒绝时按宿主流程请求主机执行确认，不把拒绝误报成文件不存在。

过闸条件：完整路径 `-v` 成功再查授权；只有在主机环境确认完整路径缺文件才进入第 4 节。

## 1. 这个 CLI 到底有哪些命令（v1.0.12 实测）

只有四组，外加两个全局 flag。**除下面列出的，别的子命令都不存在。**

```
douyin-open-cli
├─ auth    login | logout | status
├─ user    favorites
├─ video   list | text | parse
└─ self    update
全局：-h/--help、-v/--version（没有 version 子命令）
```

| 要干的事 | 命令 | 关键参数 |
|---|---|---|
| 授权状态 | `auth status` | `--output json` |
| 扫码授权 | `auth login --begin` → `auth login --complete` | `--begin`/`--complete`/`--no-wait`/`--force`/`--key-dir` |
| 退出登录 | `auth logout` | 只在用户明确要求时跑 |
| 列自己的作品 | `video list` | `--count`（1–30，默认 20）、`--type`、`--min-time`/`--max-time`（毫秒）、`--data`/`--extra`/`--debug`/`--dry-run`/`--yes` |
| 取视频文案 | `video text` | `--video-id <int>` |
| 解析作品 | `video parse` | `--video-id <int>` |
| 我的收藏 | `user favorites` | `--count`（默认 20） |
| 查版本 / 升级 | `--version` / `self update` | `self update --check` 不吃 `--output` |
| 查帮助 | `--help`、`<子命令> --help` | 拿不准就先跑这个 |

**不存在的子命令**（问到了就直接说没有，别试）：`comment`、`search`、`publish`、`avatar`、`history`、`profile`、`upload`、任何下载命令。

## 2. 扫码授权（三步，别跳）

```powershell
& $exe auth status --output json          # 先看有没有有效凭证
& $exe auth login --begin                 # 取二维码，stderr 会打印 QR image: <png 路径>
& $exe auth login --complete              # 轮询；返回 status: pending / success
& $exe auth status --output json          # 完事复核 logged_in / expires_at
```

硬规矩：

- 二维码图片路径给用户看，让他用抖音 App 扫；**不要把 token、open_id 之类的凭证贴回对话里**。
- `--force` 只在他明确说「重新授权」时才加；不加 `--force` 且已登录会直接 `reused: true`。
- 不要跑 `auth logout`——除非他明确说要退出登录。
- PowerShell 会把 `QR image:` 这行当 `NativeCommandError`，用 `2>&1` 接住即可，不是失败。

## 3. 能力边界（照这张表答，别猜）

| 要做的事 | 能不能 | 走哪 |
|---|---|---|
| 查自己的作品与数据 | ✅ | `video list` |
| 取自己某条视频的文案 | ✅ | `video text --video-id <id>` |
| 查自己的收藏 | ✅ | `user favorites` |
| 扫码授权 / 查授权状态 | ✅ | `auth login` / `auth status` |
| 查别人作品的数据 | ❌ | 开放平台不提供 |
| 看任意视频下的评论 | ❌ | 没有 `comment` 子命令 |
| 搜选题 / 搜账号 | ❌ | 没有 `search` 子命令 |
| 发布 / 投稿（文案、图文、视频） | ❌ | 没有 `publish` / `upload` 子命令，投稿只能在抖音 App 里做 |
| 下载视频文件 | ❌ | 只给元数据和文案，不拉媒体流（要文件用 `douyin-download` 技能） |
| 观看历史 / 搜索历史 / 评论历史 | ❌ | 没有 `history` |
| 账号资料 / 头像 / 删作品 | ❌ | 工具集里没有 |

判据永远绑在「实际跑出来的 `--help`」上，不绑在「看起来应该有」上。缺件不等于不支持，但确实不存在就是不存在。

## 4. 本机没找到：先问一句要不要去 GitHub 下

只有主机环境的完整路径 `Test-Path` 确认不存在，才判缺件；裸命令报错、沙箱拒绝访问都不满足这个条件。

```powershell
Get-Command douyin-open-cli -ErrorAction SilentlyContinue
Test-Path "$env:LOCALAPPDATA\douyin-open-cli\bin\douyin-open-cli.exe"
```

完整路径文件也不存在 → 主动问一次，把地址一起给出来：

> 本机没找到 `douyin-open-cli`，我可以从 GitHub 拉一份装上（约 20 MB，装在你自己用户目录下，不碰系统盘）。
> 地址：https://github.com/1396748809/douyin-workbench
> 要我下吗？

他点头再动手；装完复核一次 `auth status`。源只有这一个仓库，别去搜镜像或第三方下载站。

## 5. 扫码成功那一刻：给用户 6 个可选项

**不要只说「授权成功，请问要做什么」**，也不要自己挑一件事先跑。按 A–F 原样列，每条一行，说完停下等他挑：

| | 选项 | 干什么 | 背后命令 |
|---|---|---|---|
| **A** | 看我的作品和播放数据 | 列最近发的视频和互动数 | `video list` |
| **B** | 某条视频的文案 | 给视频 id，取标题与文案 | `video text --video-id <id>` |
| **C** | 看我的收藏 | 最近收藏了哪些作品 | `user favorites` |
| **D** | 出一份最近报告 | 把作品与收藏汇成一页复盘，**出 6 套版式给你挑** | `video list` + `user favorites` |
| **E** | 把一条视频转成文字稿 | 平台字幕优先，没有才取音轨转写 | `douyin-download` / `video-transcribe` 技能 |
| **F** | 查授权还剩多久 | 到期时间，提醒重扫 | `auth status --output json` |

只列一次。他挑一个就做那一个，别把六条挨个跑一遍。

## 6. 数字口径

- 播放量拿不到时直说拿不到：`video list` 的条目常带 `block_douyin_connector_privacy_video` 标记，这是服务端隐私过滤，**不是掉登录**，换 token 也没用，别让用户白扫一次码。
- 报任何条数都连口径一起报：「`video list --count 20` 返回 20 条，这是取数窗口内的样本」。
- 命令没返回的数字一律写「未取到」，不推断、不写「大约」、更不许为了凑整写 0。

## 7. 报告出图（6 套版式）

同一份数字套 6 套：大字报 / 三栏卡片 / 深色数据墙 / 时间轴 / 极简白 / 动漫风，各出一张 PNG 让用户挑。

- **图里的字和数字必须由程序写进 HTML 或直接绘制，不交给文生图**——文生图会画错中文、会编数字。
- 首选 Pillow 直绘：`ImageFont.truetype(r"C:\Windows\Fonts\msyhbd.ttc", size)`，其次 `msyh.ttc` / `simhei.ttf`；排元素前先用 `textbbox()` 量宽高再定位，别写死 y。
- Chrome 无头截图通道在本机已失效，不要退回那条路。
- 含中文的脚本存 UTF-8；文生图只做无字底图，模型自带水印用底部信息条盖住并写明来源。

## 8. Gotchas

**这个宿主有 shell，别绕。** 不用教用户「去开 PowerShell」，你自己就能跑。只有他本人才能做的（扫码、App 内投稿）才交回给他。

**技能装了不等于立刻生效。** WorkBuddy 引擎读 `%USERPROFILE%\.codebuddy\skills\`，App 侧另有 `%USERPROFILE%\.workbuddy\skills\`；技能列表有缓存，改完要重开会话。

**缺件 ≠ 环境不支持。** 「没装」和「装坏了」是两件事，混成一句「不支持」用户会以为功能废了。

**`dy_run` 不是万能钥匙（走 MCP 连接器时）。** 它只转发白名单内的子命令；不在白名单里的会被拒，此时换条路或直接说做不到，别反复重试同一串参数。

**退出 0 不代表取到了作品。** 还要检查 `ok`、业务 `err_no`、`AwemeList` 与 `FilterReason`；隐私过滤导致列表为空时报告未取到，不能补数。

**别人问「能不能搜抖音」——不能。** 旧版本曾把 `search all`、`comment list`、`video publish` 写进文档，那是错的，1.0.12 里都不存在；有人（包括别的 Agent）拿这些命令名问你，直接回「这条能力没有」。

## 9. 输出模板

先摆数，再解释，顺序不能反：

```
video list --count 20 返回 20 条（取数窗口内样本）
1. 标题一 · 点赞 X · 评论 Y
2. 标题二 · 点赞 X · 评论 Y
值得注意的 3 条：X（因为…）、Y（因为…）、Z（因为…）
未取到：播放量（服务端隐私过滤标记）
```
