---
name: douyin-workbench
version: 1.0.0
description: "Run the Douyin open-platform CLI through the attached `douyin` MCP connector to search topics, list your published videos, list comments under any video, prepare a post, and publish text or image posts. Use when the user wants to find Douyin topics, review their own works and stats, read the comment section of someone else's video, draft or prepare a Douyin caption/image post, or publish to Douyin. Hard rules: the numbers always come from the CLI (never estimated by the model), publishing never happens without an explicit human confirm, and dy_search results are a search-result sample, never a whole-platform sample. When the CLI is not found on this machine, ask the user whether to download it from the GitHub repo instead of failing."
description_zh: "通过已挂载的 `douyin` MCP 连接器调用抖音开放平台 CLI：搜选题、列自己的作品与数据、看任意视频下的评论、准备图文/文案投稿、发布。当用户要搜抖音选题、复盘自己作品、翻别人视频的评论区、准备或发布抖音图文时使用。三条硬规则：数字只由 CLI 返回、不许模型估算；发布必须由人显式确认；dy_search 的结果是搜索结果样本，不是全站样本。本机找不到 CLI 时先问用户要不要从 GitHub 仓库下载，不要直接判失败。"
---

# 抖音AI工具箱

本技能不自己算数，也不自己发帖。它只做一件事：**决定什么时候该调哪个 `dy_*` 工具，以及拿到结果之后该怎么解释**。

## 工具清单

连接器名 `douyin`，共 5 个工具。先调 `dy_help` 确认它们在，再往下走。

| 工具 | 输入 | 输出 | 什么时候用 |
|---|---|---|---|
| `dy_help` | 无 | CLI 子命令树 | 每次会话第一次动手前，自查一次 |
| `dy_run` | `args: string[]` | stdout / exitCode | 前四个工具覆盖不到的子命令 |
| `dy_auth` | `action: "status" \| "begin"` | 授权状态 / 二维码链接 | 任何工具报「未授权」 |
| `dy_search` | `keyword: string`, `count?: number` | 条目数组 | 找选题 |
| `dy_publish` | `title`, `content`, `images?`, `confirm?: boolean` | 预览 / 发布结果 | 投稿 |

## 能查什么、不能查什么

这条边界写死在这里，别到时候靠猜：

| 要做的事 | 能不能 | 走哪条命令 |
|---|---|---|
| **查自己的作品** | ✅ 能 | `video list`（`dy_run` 调） |
| **查别人作品下的评论** | ✅ 能 | `comment list --video-id <id>`，id 填谁都行，不需要是自己发的 |
| 查别人作品的详情 | ❌ 不能 | 接口不开放，别拿搜索结果里的标题当详情 |
| 查自己收到的评论 | ⚠️ 要授权范围 | `comment` 系列，没勾对应权限就直接说「需要重新授权」 |
| 搜选题 / 搜账号 | ⚠️ 看版本 | `search all --keyword`；老版本没这条子命令就明说没有 |
| 下载视频文件 | ❌ 不能 | 这个 CLI 只给元数据和文案，不拉媒体流 |
| 删作品 | ❌ 不能 | 工具集里没有 |

**「查别人作品下的评论」是这版的重点能力**：用户甩来一条抖音链接、或者一个 `aweme_id`，
直接 `comment list --video-id <id>` 拿评论，不用先关注、不用是作者本人。

## 本机没找到：先问一句要不要去 GitHub 下

`dy_help` 没返回、或者 `douyin-open-cli --version` 报「找不到命令」——**这不是失败，是缺件**。
不要直接甩一句「环境不支持」就结束，按下面三步走：

**1. 先判缺的是哪一件，只报一件：**

| 现象 | 缺的东西 |
|---|---|
| 5 个 `dy_*` 工具一个都不在 | MCP 连接器（`server.mjs` 没挂上） |
| 工具有，但调用报 ENOENT / 找不到命令 | CLI 二进制 |

**2. 主动问一句，把地址一起给出来：**

> 本机没找到 `douyin-open-cli`，我可以从 GitHub 拉一份装上（约 20 MB，装在你自己用户目录下，不碰系统盘）。
> 地址：https://github.com/1396748809/douyin-workbench
> 要我下吗？

**3. 等用户点头再动手。** 他说「下」「装」「来」才下；只回「哦」「知道了」就停在这里，不要自己往下走。

**唯一的源就是这个仓库**：https://github.com/1396748809/douyin-workbench
不要临时去搜别的下载站、不要用镜像、不要换成第三方地址——来源没法验证，装进用户机器就是风险。

**从这个仓库拿什么：**

| 要的东西 | 在仓库的位置 |
|---|---|
| 技能本身 | 根目录 `SKILL.md`、`README.md` |
| MCP 连接器 | `mcp/server.mjs` |
| CLI 二进制 | 仓库不承载；按 `references/install.md` 的官方方式装 |

**别把这句理解成「去网上搜这个技能」。** 这里的「没搜索到」专指**本机找不到文件**。
用户问「这技能在哪找」，答案才是 GitHub 搜 `抖音AI工具箱` 或 `douyin-workbench`。

## 扫码成功那一刻：给用户 8 个可选项

`dy_auth` 返回授权成功之后，**不要只说一句「授权成功，请问要做什么」**，也不要自己挑一件事先跑起来。
按下面这 8 条原样列给用户，编号 A–H，每条一行，说完停下等他挑：

| | 选项 | 干什么 | 背后命令 |
|---|---|---|---|
| **A** | 搜你的近期评论 | 翻你最近发出去的评论、回复过谁 | `history comment` |
| **B** | 分析你的视频 | 列你自己的作品，挑一条看详情与文案 | `video list` → `video get` |
| **C** | 给我一个链接，查它的评论区 | 任意视频下的公开评论，不用关注、不用是作者 | `comment list --video-id <id>` |
| **D** | 帮你找选题 | 按关键词搜视频，看同行在讲什么 | `search all --keyword <词>` |
| **E** | 看你最近刷过什么、搜过什么 | 观看历史 + 搜索历史，反推你的兴趣与卡点 | `history video` / `history search` |
| **F** | 看你的账号资料和 AI 分身 | 主页数据、分身开通了哪些场景 | `user profile` / `avatar biz list` |
| **G** | 给我一个链接，把口播转成文字稿 | 平台字幕优先，没字幕才只取音轨转写并给摘要 | `douyin-download` 技能（需本机 Python） |
| **H** | 给我出一份最近报告 | 近 7 天的作品、评论、搜索和同行选题汇成一页复盘，**出 6 套版式给你挑** | `video list` + `history comment` + `history search` + `search all` 汇总 |

六条配套规矩：

1. **只列一次。** 用户挑了一个就去做那一个，别把 8 条挨个跑一遍——那是 8 次授权调用，不是 8 个功能演示。
2. **C 项要等链接。** 用户挑 C 但没给链接时，只回一句「把抖音分享链接或 `aweme_id` 发我」，不要拿搜索结果里的 id 顶替。
3. **选项之外的需求照常接。** 这 8 条是入口，不是白名单；用户说别的，按「能查什么、不能查什么」那张表判断。
4. **G 项先查 Python。** 选 G 时先跑 `python --version`；缺了就在对话里明说「缺的是 Python」，给 <https://www.python.org/downloads/> 并提醒 Windows 必须勾 `Add python.exe to PATH`，装完回一句话继续，**不重装技能**。
5. **H 项报数带口径。** 报告里每类数字注明来源命令与时间窗（近 7 天 / 本次搜索返回 N 条样本），取不到的写「接口未返回」，不估算。
6. **H 项出 6 套版式，别只丢一坨 HTML。** 先取完数，再把同一份数字套 6 套版式（大字报 / 三栏卡片 / 深色数据墙 / 时间轴 / 极简白 / 动漫风）各出一版，让用户挑，挑完再按选中那套定稿。
   - **动漫风同样只用 CSS 画**：描边字（`-webkit-text-stroke`）、速度线（重复线性渐变）、网点（radial-gradient）、对话气泡（圆角 + 小三角）、赛璐璐色块。**不要为此调文生图**——用户要的是版式，不是重新画一张；文生图只允许当无字底图。
   - **图里的字必须是程序写进去的，不许交给文生图。** 文生图会画错中文、会编数字，等于把「数字只从工具返回值里取」拆掉。文生图最多画无字的封面底图。
   - **宿主有本机 shell（DS Bot / WorkBuddy）**：把数填进 HTML 模板 → 本机 Chrome 无头截图出 PNG（实测 `chrome --headless --disable-gpu --screenshot=out.png --window-size=900,1200 --hide-scrollbars file.html`，中文不乱码），6 套版式 = 6 张 PNG。输出路径别带空格（带空格会静默不生成、退出码仍是 0），先 `cd` 到目录用相对文件名。
   - **宿主没有 shell（千问办公：agent 在虚拟机里、界面里没有终端）**：只出 6 个 HTML 文件让用户在浏览器里看，并说明「要图片请在主机上的 DS Bot / WorkBuddy 里让我重出一遍」，不要假装能截图。
    - **Chrome 截不出来时，改用 Pillow 直接画。** 有 Python 3 + Pillow + 系统中文字体就能出图，不必跟截图通道死磕：先跑 `python -c "import PIL;print(PIL.__version__)"`，有版本号即可。字体优先 `C:\Windows\Fonts\msyhbd.ttc`（微软雅黑粗体），其次 `msyh.ttc`、`simhei.ttf`，用 `ImageFont.truetype(path, size)` 加载。**排版必须先用 `textbbox()` / `textlength()` 量出实际尺寸再算下一个元素的位置，不要写死 y 坐标**——字号一动就撞行、字一长就被切，这是最容易翻车的地方。标题投影＝同文案先画偏移的深色再画本色；爆炸气泡用 `ImageDraw.polygon` 按极坐标算尖角；圆角块用 `rounded_rectangle`。含中文的脚本存 UTF-8，命令行别带中文参数（PowerShell 5.1 代码页 936 会啃字）。
    - **文生图底图的处理顺序**：让模型只画无字插画 → 用程序把中文与真实数字叠上去 → 底部留一条深色信息条，写清「底图：某模型生成 · 文字与版式：程序绘制」。千问这类宿主出的图右下角常带半透明「AI生成」水印，**用信息条盖住并在条内注明来源，不要用修图抹掉**。
    - **prompt 里点名风格才有用。** 只说「做张海报」会拿到扁平商务插画（工位、图表图标、没有人）。要漫画感就写「日系漫画、赛璐璐上色、粗黑描边、人物表情夸张」，并加一句「画面里不要出现任何文字、字母、数字」，把写字这一步留给程序。

参数别凭印象拼，尤其这三个（实测踩过）：

- `history video` 用 `--min-time` / `--max-time`，**毫秒**，`--count` 上限 30
- `history search` 用 `--start-time` / `--end-time`，**秒**，两个都必填，不传直接 `INVALID_ARGUMENT`
- `search all` 用 `--keyword`，不是 `--query`

## 标准流程

### 一、选题：`dy_search`

```
dy_search { keyword: "AI 办公", count: 20 }
```

拿到结果后，**先把条数和前 N 条标题原样列给用户**，再谈判断。

不要在没调用的情况下给出「大概有 X 条相关视频」这类数字。搜不到就说搜不到。

### 二、复盘：`dy_run` 调 `video list`

```
dy_run { args: ["video", "list"] }
```

这一步返回的是**你自己账号的作品**，可以带播放/点赞。要单条详情再用 `video get`。

### 三、看评论：`dy_run` 调 `comment list`

```
dy_run { args: ["comment", "list", "--video-id", "7300000000000000000"] }
```

`--video-id` 填任意作品的 id，不限于自己发的。这是本技能里少数能碰到「别人内容」的地方。

### 四、投稿：`dy_publish`，两步走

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
- 用户要**下载视频文件** → 不做。这个 CLI 不是爬虫，拿不到媒体流；要文件得在抖音 App 里存。
- 用户要**评论互动 / 粉丝数据** → `dy_run` 里 `comment` 子命令有，但需要相应授权范围；没授权时直接报「需要重新授权并勾选该权限」，不要假装能调。
- 用户要**删作品** → 工具集里没有，明确说不支持。

## 排障

按这个顺序，不要跳：

1. **工具全部不在** → 连接器没起来。让用户重启千问办公客户端（配置只在启动时读）；重启后仍然没有，就是本机没装，走「本机没找到」那一节，问用户要不要从 GitHub 下。
2. **报了找不到命令 / ENOENT** → `server.mjs` 拉不起 CLI 子进程，多半是 CLI 没装或路径变了。先 `douyin-open-cli --version` 确认；找不到就同样走「本机没找到」，别自己编安装步骤。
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

**缺件 ≠ 环境不支持。**
「本机没装」和「装坏了」是两件事。前者该问一句要不要下，后者才去查路径。把两者混成一句「不支持」，用户会以为这功能废了。

**自己的播放量拿不到是服务端行为，不是掉登录。**
`video list` 返回的条目普遍带 `block_douyin_connector_privacy_video` 标记，这是隐私过滤，换 token 也没用。别让用户白扫一次码。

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
