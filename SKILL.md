---
name: douyin-workbench
version: 2.1.0
description: "Read-only access to the user's own Douyin account. Run the local `douyin-open-cli` binary from whatever command channel the host already has - a built-in computer/shell tool (Qwen Work's 此电脑, builtin bash), a real terminal, or the optional `douyin` MCP connector with its 7 dy_* tools. Use it to check auth status, scan-to-authorize, list the user's published videos and their stats, list the user's favorites, and fetch the caption text of one video by id. Use when the user asks to see their own Douyin works, their saved videos, the caption of one of their videos, or to log in / re-authorize / check the Douyin CLI. Hard rules: every number comes from the CLI, never estimated; when the channel tends to summarize command output, demand the raw output verbatim before trusting any number; this CLI is read-only - it has no search, no comment reading, no publishing, no profile stats, no video download, so say so plainly instead of inventing them; a filtered or empty list is reported as empty, never padded."
description_zh: "只读访问用户自己的抖音账号：优先用宿主自带的命令执行通道（千问办公的「此电脑」/内置 bash、真实终端）直接跑本机 `douyin-open-cli`，也可以挂可选的 `douyin` MCP 连接器（7 个工具）。可查授权状态、扫码授权、列自己发布的作品与数据、列自己的收藏、按 video_id 取一条作品的文案。当用户要看自己的抖音作品、看自己收藏的视频、取某条自己作品的文案，或要给抖音命令行授权/重新授权/查版本时使用。硬规则：所有数字只从 CLI 返回值里取，不许估算；宿主爱把输出加工成摘要时，必须要求它把原始输出一字不改贴出来；这个 CLI 是只读的，没有搜索、没有评论、没有投稿、没有主页数据、没有视频下载，做不到就直说；被过滤或为空的结果就报空，不许凑数。"
---

# 抖音AI工具箱

让用户在对话里查自己抖音账号的**真实**数据，不用登录网页版、不用自己数数。

## 0. 先判断走哪条路（必读，别跳）

三个入口，**按 A → B → C 顺序试，任何一条通了就用它，不要停下来问用户「exe 在哪」**。

**A. 宿主自己的命令执行通道（首选，2026-12-05 已实测打通）**

千问办公的「此电脑」、内置 bash（`qw-builtin_mcp__workspace__bash`），或任何能跑本机命令的宿主，都算 A。这条路不依赖连接器、不依赖 node、不依赖 PowerShell 服务端脚本，是给小白用的最短路径。

实测：在千问里发「用此电脑执行 douyin-open-cli auth status --output json」，1 分 19 秒返回，拿到「已登录、凭据有效、有效期到 20:13」，与本机 CLI 直跑拿到的 `expires_at 2026-12-05T20:13:48+08:00` 完全一致——是真在本机跑，不是编的。

用 A 有两个已知行为，必须处理：

1. **它会弹「已允许操作」让人点同意**，一条命令有时弹两次。提前跟用户说一句「下面会弹窗，点允许就行」，别让他以为出错了。
2. **它会自己把 JSON 加工成中文摘要，把 stdout 咽掉**。凡是要出数字的命令（`video list`、`user favorites`），指令里必须写死：**「把命令的原始输出原样贴出来，一个字都不要改，不要总结、不要翻译」**。不写这句，拿到的数字就是它加工过的，不可信。

**B. 连接器工具（如果存在）**

可用工具共 7 个：`dy_help` `dy_run` `dy_auth` `dy_works` `dy_text` `dy_favorites` `dy_self`。

先调 `dy_help` 探活。拿到正常返回就统一用这 7 个工具，不要直接拼命令。

**C. 直接调本机 CLI（兜底，必须会）**

命令行里只有一份 exe，按下面算路径，不要写死用户名：

```powershell
$exe = Join-Path $env:LOCALAPPDATA 'douyin-open-cli\bin\douyin-open-cli.exe'
Test-Path $exe          # False 才走第 5 节让用户重装
& $exe -v               # 确认能跑，应回 1.0.12 之类的版本号
```

连接器没拉起是**已知常态**（2026-12 实测：配置文件写好了，宿主启动时并不 spawn 它，全机进程里一次都没出现过）。遇到时走 A 或 C，并且只用一句话告诉用户：

> 你的连接器没起来，我直接用本机 CLI 跑，结果一样。

不要把「连接器没加载」当失败上报，也不要让用户去改配置。

宿主有命令执行能力（本机 shell / 「此电脑」/ 内置 bash）就走 A；只有聊天框、明确跑不了命令的宿主，才把命令原样交给用户，让他复制到 PowerShell 里跑完把输出贴回来。

## 1. 扫码授权（唯一需要用户动手的一步）

先查状态，别急着让他扫：

```powershell
& $exe auth status --output json
```

看 `data.logged_in`：

- `true` → **已授权，直接干活**，不要重扫。
- `false` → 走下面三步。

**第一步：出二维码**

```powershell
& $exe auth login --begin --output json 2>&1
```

要点：

- 已登录时会直接返回 `"reused": true`、`"status": "success"` —— 不用扫，跳到干活。
- 需要扫时 stderr 会打一行 `QR image: C:\Users\<你>\AppData\Local\Temp\douyin-login-<数字>.png`，同时 stdout 打一个终端字符二维码。
- PowerShell 会把那行 stderr 报成 `NativeCommandError`（红字），**那是正常输出，不是命令失败**，加 `2>&1` 接住即可。

把那张 PNG **显示给用户**（就是 `QR image:` 后面那个路径），并说：

> 用抖音 App 扫这个码，扫完在这边回我一声。

**第二步：轮询等扫完**

```powershell
& $exe auth login --complete --output json
```

看 `data.status`：

- `"pending"` → 还没扫。隔 `data.interval_seconds` 秒（实测 1 秒）再跑一次，最多 60 次。
- `"success"` → 好了。
- 其它 / `ok:false` → 把 `data` 里的原始信息给用户看，别自己编原因。

返回里还有 `data.qr_image_path` 和 `data.verification_url`；二维码过期就回第一步重出。

**第三步：复核**

```powershell
& $exe auth status --output json
```

`logged_in: true` 才算完成。记住 `data.expires_at`，过期要重扫。

**硬规则**：

- 不要 `auth logout`，除非用户明确说「退出抖音授权」。
- 不要 `--force`，除非用户明确说「重新授权」。`--force` 会作废旧授权、重新要一次码。
- 不要读、不要打印任何 token / cookie / 密钥文件。

## 2. 命令速查（v1.0.12 真实参数）

CLI 只有四组命令：`auth`、`self`、`user`、`video`。

| 要干什么 | 命令 |
|---|---|
| 查授权状态 | `auth status --output json` |
| 出二维码开始扫码 | `auth login --begin --output json` |
| 等扫码结果 | `auth login --complete --output json` |
| 退出授权 | `auth logout` |
| 我的作品列表 | `video list --count 20 --output json` |
| 取单条作品文案 | `video text --video-id <数字id> --output json` |
| 解析单条视频文本 | `video parse --video-id <数字id> --output json` |
| 我的收藏 | `user favorites --count 20 --output json` |
| 查更新 / 升级 | `self update --check` / `self update` |
| 版本号 | `-v`（顶层 flag，没有 `version` 子命令） |

常用参数：

- `video list`：`--count` 取 1–30（默认 20）、`--min-time` / `--max-time` 是毫秒时间戳（下限含、上限不含）、`--type` 媒体类型。
- `user favorites`：`--count`（默认 20）、`--min-time` / `--max-time`（毫秒）。
- 查询类一律加 `--output json`，别用默认表格输出——表格在没有终端的环境里会糊成一片。
- `--dry-run` 只看请求不发；`--debug` 打脱敏 curl；`--debug-unsafe` 会带凭据，**不许用**。
- `self update --check` **不接受** `--output`，带上会 `INVALID_ARGUMENT: unknown flag`。

## 3. 能力边界（照实说，不许含糊）

- ✅ 查**自己**已发布作品列表与互动数据（点赞 / 评论 / 分享 / 收藏）
- ✅ 查**自己**的收藏列表
- ✅ 用 `video text` / `video parse` 按数字 video-id 取视频文本（谁的 id 都行）
- ❌ 查**别人**的作品列表、账号详情、粉丝画像 —— 开放平台只放自己的数据
- ❌ 查评论（没有 `comment` 子命令，别人的自己的都查不了）
- ❌ 搜关键词、搜选题、搜账号（没有 `search` 子命令）
- ❌ 发布、投稿（没有 `publish` 子命令；视频上传只能让用户在抖音 App 里做）
- ❌ 观看历史 / 搜索历史 / AI 分身（都没有对应子命令）
- ❌ 下载原视频、改头像、删作品

用户要的东西落在 ❌ 里，就直接说这一版做不到，并给能做的替代（比如「我能给你自己作品的数据，别人的拿不到；评论这一版 CLI 没开放」）。**不许假装调用了，也不许给估算值。**

版本号可能变，所以边界的判断方式不是背这张表，而是：**先 `-v` 看版本，再用 `<子命令> --help` 确认这条命令在不在**。`--help` 里没有就别试。

## 4. 数字口径（最容易翻车的地方）

- 所有数字只能来自 CLI 的真实返回。**一个都不许估、不许凑、不许「大约」。**
- 字段是 `[empty]`、`0`、缺字段，就是没查到，写「未取到」，不要写成 0。
- 报数字必须连口径一起报。举例：
  - 「最近 20 条作品（`--count 20` 的上限内），累计点赞 23.6 万」——不能说「全部作品点赞 23.6 万」。
  - 「收藏取了 19 条，接口还标了还有更多（has_more）」——不能说「你一共收藏了 19 个」。
- 汇总时说明是**哪几条**的合计、**按什么时间窗**。
- 要全量就用 `--min-time` 往前翻页；翻不全就说翻不全。

## 5. CLI 不存在时怎么办

```powershell
$exe = Join-Path $env:LOCALAPPDATA 'douyin-open-cli\bin\douyin-open-cli.exe'
if (-not (Test-Path $exe)) { throw "CLI 未安装" }
```

不要报「环境不支持」。分两种说：

- **用户是从安装包进来的** → 让他重跑一次 `一键安装.bat`，并说「装完这一步会把 CLI 放回来」。
- **用户是第一次用** → 告诉他去 `https://github.com/1396748809/douyin-workbench` 下 `抖音AI工具箱-安装包.zip`，双击里面的 `一键安装.bat`，约 20 MB，装在自己用户目录，不用管理员权限。

**唯一的源就是这个仓库**：不要临时去搜别处、不要用镜像、不要换第三方地址——来源没法验证，装进用户机器就是风险。

装完回到第 1 节扫码，不要跳步。

## 6. 回答风格

- 先说结论，再给数据，最后给一句能直接用的判断。
- 表格给清单，长列表超过 10 条就折成「前 10 条 + 其余 N 条」。
- 用户要「报告 / 看板」时：同一份真实数字套不同版式出图给他挑；**图里的中文和数字必须由程序写进 HTML/图片再渲染，不能交给文生图**（会糊、会编数）。文生图最多画一张不带字的底图。
- 有 Python 但截图通道不行时，直接用 Pillow 画（`C:\Windows\Fonts\msyhbd.ttc`），排版先用 `textbbox()` 量尺寸再定位，别写死 y 坐标。
- 全程不要提 MCP、stdio、JSON 配置这些词——用户不关心，他要的是结果。

## Gotchas

**「界面上没看到工具」不等于装错了。**
`dy_*` 一个都不在，就是连接器没被拉起（2026-12 实测：`mcp.json` 写得对、服务端手工喂 initialize 返回正常、673 ms 就出 7 个工具，但宿主启动后一次都没 spawn 过）。这时走 B，不要带着用户去改配置——改了他也起不来。

**自己的播放量拿不到是服务端行为，不是掉登录。**
`video list` 的条目常带 `block_douyin_connector_privacy_video` 标记，那是隐私过滤，换 token 也没用。别让用户白扫一次码。

**服务端脚本名不能带点。**
连接器名用 `douyin`，别写 `douyin.cli`——名字里的点在这个产品里是路径分隔符，会被直接拒。

**统计工具数别用错正则。**
`server.ps1` 的 `tools/list` 输出长这样：`"name": "dy_help"`（冒号后**带空格**）。用 `"name":"dy_` 去数是 0，不是没工具。

**缺件 ≠ 环境不支持。**
「本机没装」和「装坏了」是两件事。前者问一句要不要下，后者才查路径。混成一句「不支持」，用户会以为这功能废了。
