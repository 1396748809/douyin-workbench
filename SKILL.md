---
name: douyin-workbench
version: 2.0.0
description: "Read-only access to the user's own Douyin account through the attached `douyin` MCP connector (7 tools, no Node required): check auth status, scan-to-authorize, list the user's published videos, list the user's favorites, fetch caption text of one video by id, and check the CLI version. Use when the user asks to see their own Douyin works, their saved videos, the caption of one of their videos, or to log in / re-authorize / check the Douyin CLI. Hard rules: every number comes from the CLI, never estimated; this CLI is read-only — it has no search, no comment reading, no publishing, no profile stats, no video download, so say so plainly instead of inventing them; a filtered or empty list is reported as empty, never padded."
description_zh: "通过已挂载的 `douyin` MCP 连接器（7 个工具，不需要 Node）只读访问用户自己的抖音账号：查授权状态、扫码授权、列自己发布的作品、列自己的收藏、按 video_id 取一条作品的文案、查 CLI 版本。当用户要看自己的抖音作品、看自己收藏的视频、取某条自己作品的文案，或要给抖音命令行授权/重新授权/查版本时使用。硬规则：所有数字只从 CLI 返回值里取，不许估算；这个 CLI 是只读的，没有搜索、没有评论、没有投稿、没有主页数据、没有视频下载，做不到就直说；被过滤或为空的结果就报空，不许凑数。"
---

# 抖音AI工具箱

本技能不自己算数，也不自己发帖。它只做一件事：**决定什么时候该调哪个 `dy_*` 工具，以及拿到结果之后该怎么解释**。

## 工具清单

连接器名 `douyin`，共 7 个工具。会话第一次动手前先调 `dy_help` 自查一次。

| 工具 | 输入 | 干什么 | 背后命令 |
|---|---|---|---|
| `dy_help` | `path?: string[]` | 看命令树或某个子命令的真实参数与默认值 | `help ...` |
| `dy_run` | `args: string[]`, `timeout_ms?` | 万能执行器，args 原样交给 CLI | 任意 |
| `dy_auth` | `action: status\|begin\|complete\|logout`, `force?` | 扫码授权、查登录态、退出 | `auth ...` |
| `dy_works` | `count?` 1-30, `min_time?` 毫秒, `max_time?` 毫秒, `type?` | 列**你自己**已发布的作品 | `video list` |
| `dy_text` | `video_id: number`, `mode?: text\|parse` | 按 id 取一条作品的文案 | `video text` / `video parse` |
| `dy_favorites` | `count?`, `min_time?`, `max_time?` | 列**你自己**收藏的作品 | `user favorites` |
| `dy_self` | `action: version\|check` | 看 CLI 版本 / 查有没有新版（只查不装） | `--version` / `self update --check` |

## 能查什么、不能查什么

这条边界按 CLI 1.0.12 的真实命令树写死，别靠猜。**CLI 只有 4 个命令组：`auth`、`video`、`user`、`self`。**

| 要做的事 | 能不能 | 说明 |
|---|---|---|
| 查**自己**发布的作品 | ✅ 能 | `dy_works`。但很多账号会被隐私策略过滤成空列表，见 Gotchas |
| 查**自己**收藏的作品 | ✅ 能 | `dy_favorites`，实测能拿到真实数据 |
| 按 id 取**自己**作品的文案 | ✅ 能 | `dy_text`。别人的 id 一律报 `28001007` |
| 扫码授权 / 查登录态 / 退出 | ✅ 能 | `dy_auth` 四个 action |
| 查别人作品详情 / 查别人的作品列表 | ❌ 不能 | 接口只对本人开放 |
| 看任意视频下的评论 | ❌ 不能 | 1.0.12 里**没有 `comment` 命令**，别再向用户承诺 |
| 搜索视频 / 搜账号 / 搜选题 | ❌ 不能 | 1.0.12 里**没有 `search` 命令** |
| 发图文 / 发视频 / 投稿 | ❌ 不能 | 1.0.12 里**没有 `publish` 命令**，本技能也不发帖 |
| 看主页数据 / AI 分身 / 观看历史 / 搜索历史 | ❌ 不能 | 1.0.12 里没有这些命令 |
| 下载视频文件 | ❌ 不能 | 只给元数据与文案，不拉媒体流 |
| 删作品 | ❌ 不能 | 没有 |

**用户问到上面打 ❌ 的事，正确回应是：「当前版本的抖音命令行工具没有这个功能，我只能查你自己的作品和收藏。」** 不要编一个能用的命令，也不要说「需要更高权限」——那是两回事。

## 第一次用：扫码授权

安装包不带登录态，必须用户本人扫一次码。

1. `dy_auth { action: "status" }` —— 先看有没有登录态，`logged_in: false` 或 `credential_status: "expired"` 才走下一步。
2. `dy_auth { action: "begin" }` —— 工具会**直接返回二维码图片**并显示给用户，同时给 `expires_at`（约 15 分钟）和 `verification_url`。
   - 把二维码给用户，并补一句「手机抖音扫它；扫不开就在抖音里打开下面这个链接」。
3. 用户说扫好了 → `dy_auth { action: "complete" }` —— 内部会按 `retry_after_seconds` 串行重试几次，**不要并发调**，也不要在用户说「扫了」之前反复调。
4. 返回 `logged_in: true` 即成功。失败就再 `status` 查一次，把 `reauthorization_reason` 原样告诉用户（`token_expired` = 到期了，重新 `begin`；其它值照原样转述）。

`force: true` 只在换号、或用户要求重扫时用。

## 扫码成功那一刻：给用户 6 个可选项

**不要只说一句「授权成功，请问要做什么」**，也不要自己挑一件事先跑起来。原样列出这 6 条，说完停下等他挑：

| | 选项 | 干什么 | 背后工具 |
|---|---|---|---|
| **A** | 看你最近发的作品 | 列自己账号的作品和数据 | `dy_works` |
| **B** | 看你收藏了什么 | 按收藏时间倒序列收藏 | `dy_favorites` |
| **C** | 取某条作品的文案 | 给我一个 video_id，把这支的口播/文案取出来 | `dy_text` |
| **D** | 拼一份最近报告 | 把作品和收藏汇成一页复盘，**出 6 套版式给你挑** | `dy_works` + `dy_favorites` |
| **E** | 查版本 / 看有没有新版 | 只查不装 | `dy_self` |
| **F** | 退出登录或换号 | 清掉本机授权 | `dy_auth logout` |

四条配套规矩：

1. **只列一次。** 用户挑了一个就做那一个，别把 6 条挨个跑一遍。
2. **C 项要等 id。** 用户挑 C 但没给 id 时，只回一句「把作品的 video_id 发我（纯数字，可以先选 A 让我列出来）」。
3. **选项之外的需求照常接。** 这 6 条是入口不是白名单，按上面那张边界表判断。
4. **D 项报数带口径。** 每个数字注明来源工具与时间窗，取不到写「接口未返回」，不估算。

## 标准流程

### 一、列自己的作品：`dy_works`

```
dy_works { count: 10 }
```

要按时间段就换算成毫秒传给 `min_time` / `max_time`（`min` 含、`max` 不含）。

返回里三件事要分开说：`ItemIds` 有没有内容、`AwemeList` 有没有内容、`FilterReason` 是什么。**如果列表是空的而 `FilterReason` 是 `block_douyin_connector_privacy_video`，就说「接口返回了空列表，原因是隐私策略过滤，不是你没发过作品」**，不要让用户以为账号有问题。

### 二、列收藏：`dy_favorites`

```
dy_favorites { count: 20 }
```

这个一般能拿到真实数据：标题、作者、点赞、收藏时间。拿到后先摆数，再说要不要挑。

### 三、取文案：`dy_text`

```
dy_text { video_id: 7715109812681411880 }
```

`video_id` 必须是**你自己可见的**作品，通常先用 `dy_works` 拿到 id。填别人的 id 会返回：

```
err_no: 28001007   err_msg: "查询失败，确认是否查询的是自己的视频"   retryable: false
```

看到这个就直说「这个接口只查自己的作品，别人的取不到」，**不要重试**（`retryable` 已经是 false）。

## 四条硬规则

1. **数字只从工具返回值里取。** 工具没返回的条数、播放量、时长，一律写「未取到」，不要推断、不要「大约」。
2. **空就是空。** 空列表、被过滤、字段缺失，都按原样报，不许用「大概」「应该有」补。
3. **不承诺没有的能力。** 搜索、评论、投稿、下载、主页数据——问就说没有，理由说清（当前 CLI 版本没这些命令）。
4. **授权是用户的事。** 二维码必须显示给用户本人扫，不要尝试自动化、不要索要账号密码。

## 本机没找到 CLI：先问一句要不要装

`dy_help` 报找不到命令、或工具调用报 ENOENT，**这不是失败，是缺件**。不要直接甩「环境不支持」：

> 本机没找到抖音命令行工具，我可以从 GitHub 拉一份装上（约 20 MB，装在你自己用户目录，不碰系统盘）。
> Windows 上更省事的是直接跑安装包：https://github.com/1396748809/douyin-workbench
> 要我装吗？

等用户点头再动手。

## 排障

按顺序，不要跳：

1. **7 个工具一个都不在** → 连接器没起来。让用户完全退出千问办公（托盘退出，不是关窗口）再打开——配置只在启动时读一次。还不行就是没装，走上一节。
2. **报 ENOENT / 找不到命令** → 连接器起了但 CLI 不在。让用户重跑一次安装包。
3. **报未授权 / `AUTH_REQUIRED`** → `dy_auth status` 看 `reauthorization_reason`，再决定 `begin`。
4. **前三条都对但一直超时** → 宿主与虚拟机之间的 MCP 通道问题，不是配置错，要让用户确认主机侧，agent 自己查不到。

## Gotchas

**列表空 ≠ 没有作品。**
`video list` 大量账号返回 `ItemIds: []` + `FilterReason: block_douyin_connector_privacy_video`。这是服务端隐私过滤，换 token、重新扫码都没用。别让用户白扫一次码。

**别人的 video_id 拿不到文本。**
`28001007` 是业务错误不是网络错误，`retryable: false`，重试只会浪费时间。

**MCP 版和 shell 版别装错。**
本文件是 **MCP 版**，给千问办公这类通过连接器接的宿主。根目录 `workbuddy/SKILL.md` 是 **shell 版**，直接命令行调 CLI，给 DS Bot、WorkBuddy 这类自带终端的宿主。装错版本的典型症状：MCP 版装到没挂连接器的地方 → 一直说「工具不存在」；shell 版装到没终端的地方 → 一直让用户「自己开个终端跑一下」。

**server 名字里不能有点。**
用 `douyin`，别写 `douyin.cli`。点在这个产品里是路径分隔符，会被拒。

**agent 跑在虚拟机里，MCP 跑在主机上。**
中间是 vsock 转发，「配置对但调不通」和「配置错」表现一样，都是超时。

**`dy_run` 不是万能的。**
它只是把 argv 原样交出去，CLI 不支持的命令照样报 `unknown command`。报这个错就说明命令不存在，**别换个拼法反复试**。

**缺件 ≠ 环境不支持。**
「本机没装」和「装坏了」是两件事。前者该问一句要不要装，后者才去查路径。

## 输出模板

拿到列表后按这个格式给用户，不要写成散文：

```
你自己发布的作品：接口返回 0 条
原因：FilterReason = block_douyin_connector_privacy_video（隐私策略过滤，不是你没发过）

你自己收藏的作品：本次取回 2 条（口径：user favorites --count 2，按收藏时间倒序）
1. 伦敦UCL线下分享回放（6）…（作者 xxx，点赞 1.2w）
2. …
```

先摆数，再解释。反过来就是让模型一边编数一边解释，用户无法判断哪句话有依据。
