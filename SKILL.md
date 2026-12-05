---
name: douyin-workbench
version: 2.1.1
description: "Read-only access to the user's own Douyin account. Run the local `douyin-open-cli` binary from whatever command channel the host already has - a built-in computer/shell tool (Qwen Work's 此电脑, builtin bash), a real terminal, or the optional `douyin` MCP connector with its 7 dy_* tools. Use it to check auth status, scan-to-authorize, list the user's published videos and their stats, list the user's favorites, and fetch the caption text of one video by id. Use when the user asks to see their own Douyin works, their saved videos, the caption of one of their videos, or to log in / re-authorize / check the Douyin CLI. Hard rules: every number comes from the CLI, never estimated; when the channel tends to summarize command output, demand the raw output verbatim before trusting any number; this CLI is read-only - it has no search, no comment reading, no publishing, no profile stats, no video download, so say so plainly instead of inventing them; a filtered or empty list is reported as empty, never padded."
description_zh: "只读访问用户自己的抖音账号：优先用宿主自带的命令执行通道（千问办公的「此电脑」/内置 bash、真实终端）直接跑本机 `douyin-open-cli`，也可以挂可选的 `douyin` MCP 连接器（7 个工具）。可查授权状态、扫码授权、列自己发布的作品与数据、列自己的收藏、按 video_id 取一条作品的文案。当用户要看自己的抖音作品、看自己收藏的视频、取某条自己作品的文案，或要给抖音命令行授权/重新授权/查版本时使用。硬规则：所有数字只从 CLI 返回值里取，不许估算；宿主爱把输出加工成摘要时，必须要求它把原始输出一字不改贴出来；这个 CLI 是只读的，没有搜索、没有评论、没有投稿、没有主页数据、没有视频下载，做不到就直说；被过滤或为空的结果就报空，不许凑数。"
---

# 抖音AI工具箱

让用户在对话里查自己抖音账号的**真实**数据，不用登录网页版、不用自己数数。

## 0. 先定位程序，再调用（硬门禁）

Windows 安装包把 CLI 放在当前用户的 `%LOCALAPPDATA%\douyin-open-cli\bin\douyin-open-cli.exe`，**不承诺它在 PATH 中**。不要先跑裸命令 `douyin-open-cli`；`command not found` / `which` 没结果只说明命令搜索失败，不能证明没有安装。它是独立 exe，不用查 npm 包，也不要让用户提供路径。

**A. 宿主有本机命令执行通道：按当前 Shell 用完整路径执行。**

千问办公的「此电脑」提供内置 Bash（`qw-builtin_mcp__workspace__bash`）。先在 Bash 里执行：

```bash
exe="$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe"
test -f "$exe" || { printf '%s\n' 'CLI_FILE_NOT_FOUND'; exit 2; }
"$exe" -v
"$exe" auth status --output json
```

后续查询固定使用同一完整路径；每次工具调用可能启动新 Shell，变量不能跨调用假定保留。千问查作品可直接执行这一行：

```bash
"$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe" video list --count 5 --output json
```

Windows PowerShell 则用下面的语法（不要把 `$env:LOCALAPPDATA` 原样塞进 Bash）：

```powershell
$exe = Join-Path $env:LOCALAPPDATA 'douyin-open-cli\bin\douyin-open-cli.exe'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'CLI_FILE_NOT_FOUND' }
& $exe -v
& $exe auth status --output json
```

正文其余 PowerShell 示例中的 `& $exe <参数>`，在 Bash 中替换为 `"$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe" <参数>`。两种 Shell 都不用安装 node 或启动服务端脚本。

- 工具返回权限请求时，向用户说明「下面会弹操作确认，请点允许」；有时一条命令会出现两次确认。沙箱拒绝访问不等于文件不存在，按宿主提供的主机执行确认继续；无法获准时报告阻断，不能写「未安装」。
- 用户要原始结果时，原样返回命令 stdout 与退出码；不要把中文总结当成原始 JSON。要数字时保留原始返回作为依据。
- **过闸条件：完整路径执行 `-v` 成功，才进入授权与业务查询。** 只有在主机环境确认完整路径缺失时才走第 5 节。

**B. 宿主没有 Shell，但已暴露连接器工具：先调 `dy_help`。**

服务端实现 7 个工具：`dy_help`、`dy_run`、`dy_auth`、`dy_works`、`dy_text`、`dy_favorites`、`dy_self`。只有出现在当前可调用工具清单中才使用；文档写着名字不代表它已加载。未暴露时回到 A，不让用户反复改配置。

**C. 两条通道都不可用：说明实际阻断。**

只有宿主确实无法执行本机命令时，才把对应 Shell 的完整路径命令交给用户。不要把「没有工具」「沙箱不准访问」「PATH 没有命令」混成「没有安装」。

2026-12-05 回归证据：千问的真实调用记录中，裸命令查授权先退出 127，改用 `$LOCALAPPDATA` 完整路径后成功；随后裸命令查作品仍退出 127。直接调用千问自带 Bash 复测，完整路径的版本、授权状态和作品查询均退出 0。后者只验证该 Bash 能运行 CLI，不等于千问新会话已端到端验收。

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
- `[empty]`、缺字段、空列表或隐私过滤表示未取到。明确返回且未被过滤的数值 `0` 保留为 0，不能和缺失混淆。
- 报数字必须连口径一起报。举例：
  - 「最近 20 条作品（`--count 20` 的上限内），累计点赞 23.6 万」——不能说「全部作品点赞 23.6 万」。
  - 「收藏取了 19 条，接口还标了还有更多（has_more）」——不能说「你一共收藏了 19 个」。
- 汇总时说明是**哪几条**的合计、**按什么时间窗**。
- 分页按实际返回的 `Cursor` / `HasMore` 与当前命令帮助处理；只请求了 5 条就不能声称覆盖全部。

## 5. 完整路径确认缺文件时怎么办

先按第 0 节分清「文件不存在」与「权限拒绝」。仅有 `which` / `Get-Command` 失败、退出码 127、或 npm 查不到，都不能进入重装流程。

- **已运行过安装包的用户**：确认当前用户完整路径确实缺失后，再请他重跑 `一键安装.bat`。
- **第一次使用的用户**：先问一次是否从 https://github.com/1396748809/douyin-workbench 获取 `抖音AI工具箱-安装包.zip`，解压后双击 `一键安装.bat`。压缩包约 10 MB，内含约 20 MB 的 CLI，装在用户目录，不需要管理员权限、Node 或 Python。

来源只用上述仓库或用户指定的夸克分发包，不临时换镜像或第三方下载站。装好后先复核完整路径 `-v`，再按第 1 节查授权；已登录时直接查询，不强制重扫。

## 6. 回答风格

- 先说结论，再给数据，最后给一句能直接用的判断。
- 表格给清单，长列表超过 10 条就折成「前 10 条 + 其余 N 条」。
- 用户要「报告 / 看板」时：同一份真实数字套不同版式出图给他挑；**图里的中文和数字必须由程序写进 HTML/图片再渲染，不能交给文生图**（会糊、会编数）。文生图最多画一张不带字的底图。
- 有 Python 但截图通道不行时，直接用 Pillow 画（`C:\Windows\Fonts\msyhbd.ttc`），排版先用 `textbbox()` 量尺寸再定位，别写死 y 坐标。
- 全程不要提 MCP、stdio、JSON 配置这些词——用户不关心，他要的是结果。

## Gotchas

### Gotcha：千问说「这台电脑没有安装」

**症状**：Bash 报 `douyin-open-cli: command not found`，`which` 与 npm 检索也没有结果。
**真因**：安装器放好了独立 exe，但目录没有加入 PATH；千问上一次可能自动补全了路径，这次未必会补。
**正确做法**：在同一宿主执行 `"$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe" -v`。主机权限下完整路径也确认缺文件后，才让用户重装。

### Gotcha：JSON 返回成功，但没有作品

**症状**：`ok:true`、`err_no:0`，同时 `AwemeList:[]`、`ItemIds:[]`。
**真因**：请求完成了，但业务数据可能被服务端过滤；`--count 5` 是请求上限，不是实际返回条数。
**正确做法**：检查可能位于 `data.data` 内的 `FilterReason`，若值是 `block_douyin_connector_privacy_video`，报告「作品数据未取到」，不能编标题、点赞或把 5 条过滤记录当 5 条作品。

### Gotcha：工具名字在说明里，当前却调不到

**症状**：看到了 `dy_*` 的介绍，实际工具清单里没有。
**真因**：文档、安装状态与会话中的工具暴露是三件事。
**正确做法**：走第 0 节 A，用完整路径直接执行；不要让用户继续调未暴露的工具。

**自己的播放量拿不到是服务端行为，不是掉登录。**
`video list` 的条目常带 `block_douyin_connector_privacy_video` 标记，那是隐私过滤，换 token 也没用。别让用户白扫一次码。

**服务端脚本名不能带点。**
连接器名用 `douyin`，别写 `douyin.cli`——名字里的点在这个产品里是路径分隔符，会被直接拒。

**统计工具数别用错正则。**
`server.ps1` 的 `tools/list` 输出长这样：`"name": "dy_help"`（冒号后**带空格**）。用 `"name":"dy_` 去数是 0，不是没工具。

**缺件 ≠ 环境不支持。**
「本机没装」和「装坏了」是两件事。前者问一句要不要下，后者才查路径。混成一句「不支持」，用户会以为这功能废了。
