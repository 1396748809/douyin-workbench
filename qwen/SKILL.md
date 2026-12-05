---
name: douyin-ai-toolbox
description: 查抖音真实数据与文案。Use when 用户说 抖音、我的作品、我发的视频、我的收藏、点赞数、互动数据、播放数据、视频文案、看看我抖音、最近发了什么、这条视频讲什么、扫码授权抖音、整理抖音报告、抖音数据看板。
---

# 抖音 AI 工具箱

让用户在千问里查自己抖音账号的**真实**数据，不需要登录网页版、不需要自己数数。

## 0. 先判断走哪条路（必读，别跳）

有两个入口。**先试 A，A 不可用立刻走 B，不要停下来问用户「exe 在哪」。**

**A. 连接器工具（如果存在）**

可用工具：`dy_help` `dy_run` `dy_auth` `dy_works` `dy_text` `dy_favorites` `dy_self`。

先调 `dy_help` 探活。拿到正常返回，就统一用这 7 个工具，不要直接调命令。

**B. 直接调本机 CLI（兜底，必须会）**

```powershell
$exe = Join-Path $env:LOCALAPPDATA 'douyin-open-cli\bin\douyin-open-cli.exe'
Test-Path $exe          # False 才走第 5 节让用户重装
& $exe help             # 确认能跑
```

连接器没加载是**已知常态**（2026-12 实测：配置文件写好了，千问启动时并不拉起它）。遇到时走 B，并且只用一句话告诉用户：

> 你的连接器没起来，我直接用本机 CLI 跑，结果一样。

不要把「连接器没加载」当成失败报给用户，也不要让他去改配置。

## 1. 扫码授权（唯一需要用户动手的一步）

先查状态，别急着让他扫码：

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
- 已登录时会直接返回 `"reused": true`、`"status": "success"` —— 说明不用扫，跳到干活。
- 需要扫时，stderr 会打一行 `QR image: C:\Users\<你>\AppData\Local\Temp\douyin-login-<数字>.png`，同时 stdout 会打一个终端字符二维码。
- PowerShell 会把那一行 stderr 报成 `NativeCommandError`（红字），**那是正常的，不是命令失败**，加 `2>&1` 接住即可。

把那张 PNG **显示给用户**（就是 `QR image:` 后面那个路径），并说：

> 用抖音 App 扫这个码，扫完在这边回我一声。

**第二步：轮询等扫完**

```powershell
& $exe auth login --complete --output json
```

返回 `data.status`：

- `"pending"` → 还没扫。等 `data.interval_seconds` 秒（实测 1 秒）再跑一次，最多试 60 次。
- `"success"` → 好了。
- 其它 / `ok:false` → 把 `data` 里的原始信息给用户看，别自己编原因。

返回里还有 `data.qr_image_path` 和 `data.verification_url`，二维码过期了就重新走第一步。

**第三步：复核**

```powershell
& $exe auth status --output json
```

`logged_in: true` 才算完成。记住 `data.expires_at`，过期了要重新扫。

**硬规则**：
- 不要 `auth logout`，除非用户明确说「退出抖音授权」。
- 不要 `--force`，除非用户明确说「重新授权」。`--force` 会作废旧授权重新要一次。
- 不要读、不要打印任何 token / cookie / 密钥文件。

## 2. 命令速查（v1.0.12 真实参数）

CLI 只有四组命令。**不存在** `comment`、`search`、`publish`、`avatar`、`history`、下载、删除 —— 别再试。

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
| 版本号 | `-v`（顶层 flag） |

常用参数：
- `video list`：`--count` 取值 1–30（默认 20）、`--min-time` / `--max-time` 是毫秒时间戳（下限含、上限不含）、`--type` 媒体类型。
- `user favorites`：`--count`（默认 20）、`--min-time` / `--max-time`（毫秒）。
- 所有查询类都支持 `--output json`，**一律带上**，别用默认表格输出。
- `--dry-run` 只看请求不发；`--debug` 打脱敏 curl；`--debug-unsafe` 会带凭据，**不许用**。

## 3. 能力边界（照实说，不许含糊）

- ✅ 查**自己**已发布作品列表与互动数据（点赞 / 评论 / 分享 / 收藏）
- ✅ 查**自己**的收藏列表
- ✅ 用 `video text` / `video parse` 按数字 video-id 取视频文本（任何视频 id 都行）
- ❌ 查**别人**的作品列表、账号详情、粉丝画像 —— 开放平台只放自己的数据
- ❌ 查评论（v1.0.12 没有 `comment` 子命令）
- ❌ 搜关键词、搜选题
- ❌ 发布、删除、下载原视频、改头像

用户要的东西落在 ❌ 里，就直接说这一版做不到，并给出能做的替代（比如「我能给你自己作品的数据，别人的拿不到」）。**不许假装调用了，也不许给估算值。**

## 4. 数字口径（最容易翻车的地方）

- 所有数字只能来自 CLI 的真实返回。**一个都不许估、不许凑、不许「大约」。**
- 字段是 `[empty]`、`0`、缺字段，就是没查到，写「未取到」，不要写成 0。
- 报数字必须连口径一起报。举例：
  - 「最近 20 条作品（`--count 20` 取的上限内），累计点赞 23.6 万」——不能说「全部作品点赞 23.6 万」。
  - 「收藏取了 19 条，接口还标了还有更多（has_more）」——不能说「你一共收藏了 19 个」。
- 汇总时要说明是**哪几条**的合计、**按什么时间窗**。
- 需要全量时用 `--min-time` 分页往回拉，拉不全就说拉不全。

## 5. CLI 不存在时怎么办

```powershell
$exe = Join-Path $env:LOCALAPPDATA 'douyin-open-cli\bin\douyin-open-cli.exe'
if (-not (Test-Path $exe)) {
  throw "CLI 未安装"
}
```

不要报「环境不支持」。分两种说：

- **用户是从安装包进来的** → 让他重跑一次 `一键安装.bat`，并说「装完这一步会顺带把 CLI 放回来」。
- **用户是第一次用** → 告诉他去 `https://github.com/1396748809/douyin-workbench` 下 `抖音AI工具箱-安装包.zip`，双击里面的 `一键安装.bat`，大约 20 MB，装在用户目录，不用管理员权限。

装完回到第 1 节扫码，不要跳步。

## 6. 回答风格

- 先说结论，再给数据，最后给一句能直接用的判断。
- 表格给清单，长列表超过 10 条就折叠成「前 10 条 + 其余 N 条」。
- 用户要「报告 / 看板」时：同一份真实数字套不同版式出图给他挑，**图里的中文和数字必须由程序写进 HTML/图片再渲染，不能交给文生图**（会糊、会编数）。
- 全程不要提 MCP、stdio、JSON 配置这些词——用户不关心，他要的是结果。
