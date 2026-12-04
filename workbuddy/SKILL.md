---
name: douyin-workbench
version: 1.0.0
description: "Run the Douyin open-platform CLI to search topics, list your published videos, query account stats, prepare a post, and publish text or image posts. Use when the user wants to find Douyin topics, review their own works and stats, draft or prepare a Douyin caption/image post, or publish to Douyin. Hard rules: the numbers always come from the CLI (never estimated by the model), publishing never happens without an explicit human confirm, and search results are a search-result sample, never a whole-platform sample."
description_zh: "调用抖音开放平台 CLI：搜选题、列自己的作品与数据、准备图文/文案投稿、发布。当用户要搜抖音选题、复盘自己作品、准备或发布抖音图文时使用。三条硬规则：数字只由 CLI 返回、不许模型估算；发布必须由人显式确认；搜索结果只是搜索样本，不是全站样本。"
---

# 抖音百宝箱（shell 版）

本技能不自己算数，也不自己发帖。它只做一件事：**决定什么时候该跑哪条命令，以及拿到结果之后该怎么解释**。

这一版给**自带本机 shell 的宿主**用：DS Bot、WorkBuddy 这类能直接执行命令的环境。宿主只能挂 MCP 连接器、没有终端时，用仓库根目录那份 MCP 版 `SKILL.md`。

## 在这个宿主里怎么调

不需要挂 MCP 连接器，直接命令行调 CLI。

```
CLI = douyin-open-cli
# 已加进 PATH 就用这个名字。没加时用绝对路径，例如 Windows：
#   %LOCALAPPDATA%\douyin-open-cli\bin\douyin-open-cli.exe
```

- 先 `CLI --version` 确认是 `1.0.4` 上下，再往下走；版本不对，后面的参数可能对不上。
- 如果环境里另有 `douyin` 连接器（`dy_*` 工具）可用，优先用它——它封装的就是同一支 CLI，两者结果应当一致。
- 参数不确定就先跑 `<子命令> --help`，**不要凭印象拼参数**。`search all` 的关键字开关是 `--keyword`（不是 `--query`）；`history video` 用 `--min-time/--max-time`（毫秒，`--count` 上限 30）；`history search` 用 `--start-time/--end-time`（秒）且必填。

## 能力清单

| 要干的事 | 怎么跑 |
|---|---|
| 查子命令树 | `CLI --help` |
| 授权状态 | `CLI auth status` |
| 搜选题 | `CLI search all --keyword "AI 办公"` |
| 列自己的作品 | `CLI video list` |
| 单条作品详情 | `CLI video get` |
| 发文案 | `CLI video publish text ...` |
| 发图文 | `CLI upload-image ...` |
| 分身相关 | `CLI avatar ...` |

## 标准流程

### 一、选题：`search all`

拿到结果后，**先把条数和前 N 条标题原样列给用户**，再谈判断。

不要在没跑命令的情况下给出「大概有 X 条相关视频」这类数字。搜不到就说搜不到。

### 二、复盘：`video list`

返回的是**你自己账号的作品**。全部条目都会带 `block_douyin_connector_privacy_video` 标记——这是服务端隐私过滤，不是登录失效，播放量因此拿不到，直接说拿不到。

### 三、投稿：两步走

**第一步永远是预览。** 先把将要提交的标题、正文、图片路径原样贴给用户看，然后问一句「确认发吗」。

**第二步才是真发。** 只有用户在这一轮明确回答「发」「确认」「发吧」之后，才加 `--yes`（或对应确认开关）。

用户说「帮我发一条关于 XX 的」不算确认——那是在描述任务，不是在看预览之后授权。预览还没给，就没有确认。

## 三条硬规则

1. **数字只从命令返回值里取。** 命令没返回的条数、播放量、时长，一律写「未取到」，不要推断、不要「大约」。
2. **发布是不可逆动作。** 没有任何理由跳过预览。就算用户说「直接发别问了」，也要先给预览——他说的「别问」是别问第二次，不是别看。
3. **搜索结果是样本。** 报数字时必须带口径：「本次搜索返回 57 条，这是搜索结果样本，不代表全站」。

## 什么时候说「做不到」

- 用户要**视频**投稿 → 本技能只覆盖文案与图文（`video publish text` / `upload-image`）。短视频上传要么走 CLI 的 `video upload` 手工补，要么告诉用户这一步得在抖音 App 里做。
- 用户要**评论互动 / 粉丝数据** → `comment` 子命令有，但需要相应授权范围；没授权时直接报「需要重新授权并勾选该权限」，不要假装能调。
- 用户要**删作品** → 工具集里没有，明确说不支持。
- 用户要**分身开通** → `avatar create` 当前账号会返 `error_code:4009`，真因是实名与年龄校验没过（`real_name:false`、`age:false`），不是命令错。这一步只能本人去抖音 App 做，不要反复重试。

## 排障

按这个顺序，不要跳：

1. **命令不存在 / ENOENT** → CLI 路径变了。先 `Test-Path`，再 `--version`。
2. **报未授权** → `CLI auth status` 看 `logged_in` 与 `expires_at`；需要重新授权就把返回的二维码链接给用户扫。
3. **超时但配置看着没问题** → 先确认命令本身单跑能不能通（在同一台机器上），把「CLI 通、宿主不通」和「CLI 本身不通」分开。
4. **`INVALID_ARGUMENT`** → 参数写错了，去跑 `--help`，不要重试同一串参数。

## Gotchas

**这个宿主有 shell，别绕。**
不用教用户「去开 PowerShell」，你自己就能跑。只有需要他本人做的事（扫码、App 内实名、最后的发布确认）才交回给他。

**技能装了不等于立刻生效。**
WorkBuddy 的引擎读 `%USERPROFILE%\.codebuddy\skills\`（实测生效），App 侧另有 `%USERPROFILE%\.workbuddy\skills\`。技能列表有缓存；改完 SKILL.md 或新建目录后，要重开一个会话或重扫一次技能列表，旧会话里看不到新技能是正常的。

**`dy_run` 不是万能钥匙（走 MCP 时）。**
它只转发白名单内的子命令。不在白名单里的会被拒，此时不要反复重试同一串参数，换个工具或者直接说做不到。

**stderr 里的 WMIC 告警是噪声。**
只要 `exit 0` 且 stdout 有 JSON，就当成功，别把告警当失败原因报给用户。

## 输出模板

拿到搜索结果后，按这个格式给用户，不要写成散文：

```
搜「AI 办公」返回 20 条（搜索结果样本，非全站）
1. 标题一
2. 标题二
...
值得跟的 3 条：X（因为…）、Y（因为…）、Z（因为…）
```

这个顺序不能反：先摆数，再解释。反过来就是让模型一边编数一边解释，用户无法判断哪句话有依据。
