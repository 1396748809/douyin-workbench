---
name: douyin-workbench
version: 1.0.0
description: "Run the Douyin open-platform CLI through the attached `douyin` MCP connector to search topics, list your published videos, prepare a post, and publish text or image posts. Use when the user wants to find Douyin topics, review their own works and stats, draft or prepare a Douyin caption/image post, or publish to Douyin. Hard rules: the numbers always come from the CLI (never estimated by the model), publishing never happens without an explicit human confirm, and dy_search results are a search-result sample, never a whole-platform sample."
description_zh: "通过已挂载的 `douyin` MCP 连接器调用抖音开放平台 CLI：搜选题、列自己的作品与数据、准备图文/文案投稿、发布。当用户要搜抖音选题、复盘自己作品、准备或发布抖音图文时使用。三条硬规则：数字只由 CLI 返回、不许模型估算；发布必须由人显式确认；dy_search 的结果是搜索结果样本，不是全站样本。"
---

# 抖音AI工具箱

本技能不自己算数，也不自己发帖。它只做一件事：**决定什么时候该调哪个 `dy_*` 工具，以及拿到结果之后该怎么解释**。

## 工具清单

连接器名 `douyin`，共 5 个工具。先调 `dy_help` 确认它们在，再往下走。

| 工具 | 输入 | 输出 | 什么时候用 |
|---|---|---|---|
| `dy_help` | 无 | CLI 子命令树 | 每次会话第一次动手前，自查一次 |
| `dy_run` | `args: string[]` | stdout / exitCode | 前四个工具覆盖不到的子命令 |
| `dy_auth` | `action: "status" \| "begin" \| "complete" \| "logout"` | 授权状态 / 二维码图片路径 | 任何工具报「未授权」 |
| `dy_search` | `kind: "video" \| "image-text" \| "users" \| "all"`, `keyword`, `count?` | 条目数组 | 找选题 |
| `dy_publish` | `video_path`, `title`, `dry_run?: boolean` | 预览 / 发布结果 | 投稿 |

## 首次使用：先接通道、再扫码（必读）

技能包里带着连接器源码 `mcp/server.mjs`，但**它还没被挂到宿主上**。第一次用时
按下面五步走完再谈业务；第 2、3 步会装东西、改配置，**必须先拿到用户一句明确同意**
（用户已经说过「按你说的装吧」这类话，就不必再问一遍）。

1. **查通道**：`dy_help`。返回命令树 → 直接跳到第 4 步；报「CLI 不存在」/ 工具不存在 → 第 2 步。
2. **装 CLI**（要同意）：「我要在你机器上装抖音官方 CLI，单文件约 20 MB，不装就没法调抖音。装吗？」
   同意后按 `references/install.md` 第一节装，装完用 `douyin-open-cli --version` 验（期望 1.0.4+）。
3. **挂连接器**（要同意）：「要在你的千问（或当前宿主）配置里加一项名为 `douyin` 的 MCP，
   指向技能目录下的 `mcp/server.mjs`，加完要重启一次客户端，重启后工具才出现。改吗？」
   同意后写 `%USERPROFILE%\.qwenworkcn\mcp.json`（只加 `douyin` 一项，别动已有的）→ **重启宿主** → 再 `dy_help` 验。
4. **扫码**：`dy_auth {action:"begin"}` → 把返回的 `qr_image_path` 图片**直接展示出来**（不要让用户去点链接）→
   等他说「扫好了」→ `dy_auth {action:"complete"}`。失败按 `retry_after_seconds` 串行重试，**不要并发**。
5. **回报**：`dy_auth {action:"status"}`，原样贴 `logged_in` / `credential_status` / `expires_at`。
   `logged_in:true` 才算通，缺一个字段都不要说「成功」。

**授权不跨宿主共享**（实测：同一台机器，A 侧 `credential_status:"valid"`、有效期 2026-12-05，
B 侧的千问里同时查是 `"missing"`）。换个宿主就要在那个宿主里自己扫一次，别说「你刚扫过了」。

## 标准流程

### 一、选题：`dy_search`

```
dy_search { kind: "video", keyword: "AI 办公", count: 20 }
```

拿到结果后，**先把条数和前 N 条标题原样列给用户**，再谈判断。

不要在没调用的情况下给出「大概有 X 条相关视频」这类数字。搜不到就说搜不到。

### 二、复盘：`dy_run` 调 `video list`

```
dy_run { args: ["video", "list"] }
```

这一步返回的是**你自己账号的作品**，可以带播放/点赞。要单条详情再用 `video get`。

### 三、投稿：`dy_publish`，两步走

**第一步永远是预览。** 不传 `confirm`，或显式传 `confirm: false`：

```
dy_publish {
  title: "标题",
  content: "正文",
  images: ["C:\\path\\a.jpg"]
}
```

它会返回将要提交的完整字段。**把这份预览原样贴给用户看**，然后问一句「确认发吗」。

**第二步才是真发。** 只有用户在这一轮明确回答「发」「确认」「发吧」之后，才传 `confirm: true`。

用户说「帮我发一条关于 XX 的」不算确认——那是在描述任务，不是在看预览之后授权。预览还没给，就没有确认。

## 三条硬规则

1. **数字只从工具有返回值里取。** 工具没返回的条数、播放量、时长，一律写「未取到」，不要推断、不要「大约」。
2. **发布是不可逆动作。** 没有任何理由跳过预览。就算用户说「直接发别问了」，也要先给预览——他说的「别问」是别问第二次，不是别看。
3. **`dy_search` 是搜索样本。** 报数字时必须带口径：「本次搜索返回 57 条，这是搜索结果样本，不代表全站」。

## 什么时候说「做不到」

- 用户要**视频**投稿 → 本连接器只覆盖文案与图文（`video publish text` / `upload-image`）。短视频上传要么走 CLI 的 `video upload` 手工补，要么告诉用户这一步得在抖音 App 里做。
- 用户要**评论互动 / 粉丝数据** → `dy_run` 里 `comment` 子命令有，但需要相应授权范围；没授权时直接报「需要重新授权并勾选该权限」，不要假装能调。
- 用户要**删作品** → 工具集里没有，明确说不支持。

## 排障

按这个顺序，不要跳：

1. **工具全部不在** → 连接器没起来。让用户重启千问办公客户端（配置只在启动时读）。
2. **报了找不到命令 / ENOENT** → `server.mjs` 拉不起 CLI 子进程，多半是 CLI 路径或 Node 路径变了。让用户跑一次 `douyin-open-cli --version` 确认。
3. **报未授权** → `dy_auth { action: "status" }` 看状态；需要授权时 `dy_auth { action: "begin" }`，把返回的二维码链接给用户扫。
4. **前面三条都正常但一直超时** → 大概率是宿主与虚拟机之间的 MCP 通道不通，不是配置错。这条要让用户在主机侧确认，agent 自己查不到。

## Gotchas

**「界面里没有这个连接器」不等于配置错。**
配置读的是 `%USERPROFILE%\.qwenworkcn\mcp.json`，只在客户端启动时加载一次，没有热更新。改完必须重启，重启前看到旧状态是正常的。

**server 名字里不能有点。**
用 `douyin`，别写 `douyin.cli`。名字里的点在这个产品里是路径分隔符，会被直接拒绝。

**agent 跑在虚拟机里，MCP 跑在主机上。**
中间是 vsock 转发。所以「配置对但调不通」和「配置错」表现完全一样，都会是超时或连接失败。分不清的时候按排障第 4 条走。

**这个环境里没有终端。**
别输出「请运行 `douyin-open-cli search xxx`」这种话给用户当步骤——用户在这个客户端里没有 shell。要么你自己调工具，要么告诉他去主机上开 PowerShell。

**`dy_run` 不是万能钥匙。**
它转发的是白名单内的子命令。不在白名单里的会被拒，此时不要反复重试同一串参数，换个工具或者直接说做不到。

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
