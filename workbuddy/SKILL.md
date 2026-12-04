---
name: douyin-workbench
version: 1.0.0
description: "Run the Douyin open-platform CLI from the local shell to search topics, list your published videos, list comments under any video, read your own comment/view/search history, prepare a post, and publish text or image posts. Use when the user wants to find Douyin topics, review their own works and stats, read the comment section of someone else's video, draft or prepare a Douyin caption/image post, or publish to Douyin. Hard rules: the numbers always come from the CLI (never estimated by the model), publishing never happens without an explicit human confirm, and search results are a search-result sample, never a whole-platform sample. When the CLI is not found on this machine, ask the user whether to download it from the GitHub repo instead of failing."
description_zh: "在自带本机 shell 的宿主里直接调用抖音开放平台 CLI：搜选题、列自己的作品与数据、看任意视频下的评论、看自己的评论/观看/搜索历史、准备图文/文案投稿、发布。当用户要搜抖音选题、复盘自己作品、翻别人视频的评论区、准备或发布抖音图文时使用。三条硬规则：数字只由 CLI 返回、不许模型估算；发布必须由人显式确认；搜索结果只是搜索样本，不是全站样本。本机找不到 CLI 时先问用户要不要从 GitHub 仓库下载，不要直接判失败。"
---

# 抖音AI工具箱（shell 版）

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
| **任意视频下的评论** | `CLI comment list --video-id <id>` |
| 自己的评论历史 | `CLI history comment` |
| 观看 / 搜索历史 | `CLI history video` / `CLI history search` |
| 账号资料 | `CLI user profile` |
| 发文案 | `CLI video publish text ...` |
| 发图文 | `CLI upload-image ...` |
| 分身相关 | `CLI avatar ...` |

## 能查什么、不能查什么

这条边界写死在这里，别到时候靠猜：

| 要做的事 | 能不能 | 走哪条命令 |
|---|---|---|
| **查自己的作品** | ✅ 能 | `CLI video list` |
| **查别人作品下的评论** | ✅ 能 | `CLI comment list --video-id <id>`，id 填谁都行，不需要是自己发的 |
| 查别人作品的详情 | ❌ 不能 | 接口不开放，别拿搜索结果里的标题当详情 |
| 查自己收到的评论 | ⚠️ 要授权范围 | `comment` 系列，没勾对应权限就直接说「需要重新授权」 |
| 搜选题 / 搜账号 | ⚠️ 看版本 | `CLI search all --keyword`；老版本没这条子命令就明说没有 |
| 下载视频文件 | ❌ 不能 | 这个 CLI 只给元数据和文案，不拉媒体流 |
| 删作品 | ❌ 不能 | 工具集里没有 |

**「查别人作品下的评论」是这版的重点能力**：用户甩来一条抖音链接、或者一个 `aweme_id`，
直接 `CLI comment list --video-id <id>` 拿评论，不用先关注、不用是作者本人。

## 本机没找到：先问一句要不要去 GitHub 下

`CLI --version` 报「找不到命令」、`Test-Path` 为假——**这不是失败，是缺件**。
不要直接甩一句「环境不支持」就结束，按下面三步走：

**1. 先自己确认一遍，只报一件：**

```powershell
Get-Command douyin-open-cli -ErrorAction SilentlyContinue   # PATH 里有没有
Test-Path "$env:LOCALAPPDATA\douyin-open-cli\bin\douyin-open-cli.exe"  # 默认装在这儿
```

| 现象 | 缺的东西 |
|---|---|
| PATH 和默认目录都没有 | CLI 二进制（要装） |
| 有文件但一跑就报错 | 装坏了或版本太老，先 `--version`，再按排障顺序查 |

**2. 主动问一句，把地址一起给出来：**

> 本机没找到 `douyin-open-cli`，我可以从 GitHub 拉一份装上（约 20 MB，装在你自己用户目录下，不碰系统盘）。
> 地址：https://github.com/1396748809/douyin-workbench
> 要我下吗？

**3. 等用户点头再动手。** 他说「下」「装」「来」才下；只回「哦」「知道了」就停在这里，不要自己往下走。
装完按 `references/install.md` 的三步走，装完再验一次 `CLI auth status`。

**唯一的源就是这个仓库**：https://github.com/1396748809/douyin-workbench
不要临时去搜别的下载站、不要用镜像、不要换成第三方地址——来源没法验证，装进用户机器就是风险。

**别把这句理解成「去网上搜这个技能」。** 这里的「没找到」专指**本机找不到文件**。
用户问「这技能在哪找」，答案才是 GitHub 搜 `抖音AI工具箱` 或 `douyin-workbench`。

## 扫码成功那一刻：给用户 8 个可选项

`CLI auth login` 给出二维码链接、用户扫完，`CLI auth status` 返回 `logged_in: true` 之后，
**不要只说一句「授权成功，请问要做什么」**，也不要自己挑一件事先跑起来。
按下面这 8 条原样列给用户，编号 A–H，每条一行，说完停下等他挑：

| | 选项 | 干什么 | 背后命令 |
|---|---|---|---|
| **A** | 搜你的近期评论 | 翻你最近发出去的评论、回复过谁 | `CLI history comment` |
| **B** | 分析你的视频 | 列你自己的作品，挑一条看详情与文案 | `CLI video list` → `CLI video get` |
| **C** | 给我一个链接，查它的评论区 | 任意视频下的公开评论，不用关注、不用是作者 | `CLI comment list --video-id <id>` |
| **D** | 帮你找选题 | 按关键词搜视频，看同行在讲什么 | `CLI search all --keyword <词>` |
| **E** | 看你最近刷过什么、搜过什么 | 观看历史 + 搜索历史，反推你的兴趣与卡点 | `CLI history video` / `CLI history search` |
| **F** | 看你的账号资料和 AI 分身 | 主页数据、分身开通了哪些场景 | `CLI user profile` / `CLI avatar biz list` |
| **G** | 给我一个链接，把口播转成文字稿 | 平台字幕优先，没字幕才只取音轨转写并给摘要 | `douyin-download` 技能（需本机 Python） |
| **H** | 给我出一份最近报告 | 近 7 天的作品、评论、搜索和同行选题汇成一页复盘，**出 6 套版式给你挑** | `CLI video list` + `CLI history comment` + `CLI history search` + `CLI search all` 汇总 |

六条配套规矩：

1. **只列一次。** 用户挑了一个就去做那一个，别把 8 条挨个跑一遍——那是 8 次授权调用，不是 8 个功能演示。
2. **C 项要等链接。** 用户挑 C 但没给链接时，只回一句「把抖音分享链接或 `aweme_id` 发我」，不要拿搜索结果里的 id 顶替。
3. **选项之外的需求照常接。** 这 8 条是入口，不是白名单；用户说别的，按「能查什么、不能查什么」那张表判断。
4. **G 项先查 Python。** 跑一句 `python --version`；缺了就明说「转写要用本机 Python，现在没装上」，给出 <https://www.python.org/downloads/>，Windows 必须勾 `Add python.exe to PATH`；装完回一句话就继续，不用重装技能。
5. **H 项报数带口径。** 每类数字都注明是哪个命令取的、时间窗是哪段；取不到就写「接口未返回」，不要估算。
6. **H 项出 6 套版式，直接出图。** 取完数后把同一份数字套 6 套版式（大字报 / 三栏卡片 / 深色数据墙 / 时间轴 / 极简白 / 动漫风），各截一张 PNG 让用户挑，挑完再定稿。
   - **动漫风用纯 CSS 画**：描边字（`-webkit-text-stroke`）、速度线（重复线性渐变）、网点（radial-gradient）、对话气泡、赛璐璐色块。不为此调文生图——用户要的是版式，不是重画一张。
   - **图里的字必须由程序写进 HTML，不许交给文生图。** 文生图会画错中文、会编数字，等于把「数字只从工具返回值里取」拆掉；文生图最多画无字的封面底图。
   - 截图命令（本机实测可用，中文不乱码）：`chrome --headless --disable-gpu --screenshot=out.png --window-size=900,1200 --hide-scrollbars file.html`
   - **输出路径别带空格**：`--screenshot=C:\Users\..\DS Bot\..\out.png` 会静默不生成（退出码还是 0）。先 `cd` 到 HTML 所在目录，用相对文件名 `--screenshot=out.png`。
   - Chrome 不在默认路径时先 `Get-Command chrome` 摸一下；找不到就问用户装没装 Chrome，别默默退回只给 HTML。
   - **截图不通就改走 Pillow 直绘。** 有 Python 3 + Pillow + 系统中文字体就能出图：先 `python -c "import PIL;print(PIL.__version__)"` 探一下。字体用 `ImageFont.truetype(r"C:\Windows\Fonts\msyhbd.ttc", size)`，其次 `msyh.ttc` / `simhei.ttf`。**排每个元素前先用 `textbbox()` 量出宽高再定位，别写死 y**——否则改字号就撞行、字长了就被切。投影字＝先画偏移深色再画本色；爆炸气泡用 `ImageDraw.polygon` 按极坐标算尖角；圆角块用 `rounded_rectangle`。含中文的脚本存 UTF-8，命令行不要带中文参数（代码页 936 会啃字）。
   - **文生图只做无字底图**：出图 → 程序叠中文与真实数字 → 底部深色信息条注明「底图：某模型生成 · 文字与版式：程序绘制」。模型自带的水印（千问右下角那个半透明「AI生成」）用信息条盖住并在条内写明来源，不要修图抹掉。
   - **prompt 要点名风格**：只说「做张海报」会得到扁平商务插画（工位、图表图标、没有人）；要漫画感必须写「日系漫画、赛璐璐上色、粗黑描边、表情夸张」，并加一句「画面里不要出现任何文字、字母、数字」。

## 标准流程

### 一、选题：`search all`

拿到结果后，**先把条数和前 N 条标题原样列给用户**，再谈判断。

不要在没跑命令的情况下给出「大概有 X 条相关视频」这类数字。搜不到就说搜不到。

### 二、复盘：`video list`

返回的是**你自己账号的作品**。全部条目都会带 `block_douyin_connector_privacy_video` 标记——这是服务端隐私过滤，不是登录失效，播放量因此拿不到，直接说拿不到。要单条详情再用 `video get`。

### 三、看评论：`comment list`

```
CLI comment list --video-id 7300000000000000000
```

`--video-id` 填任意作品的 id，不限于自己发的。这是本技能里少数能碰到「别人内容」的地方。

### 四、投稿：两步走

**第一步永远是预览。** 先把将要提交的标题、正文、图片路径原样贴给用户看，然后问一句「确认发吗」。

**第二步才是真发。** 只有用户在这一轮明确回答「发」「确认」「发吧」之后，才加 `--yes`（或对应确认开关）。

用户说「帮我发一条关于 XX 的」不算确认——那是在描述任务，不是在看预览之后授权。预览还没给，就没有确认。

## 三条硬规则

1. **数字只从命令返回值里取。** 命令没返回的条数、播放量、时长，一律写「未取到」，不要推断、不要「大约」。
2. **发布是不可逆动作。** 没有任何理由跳过预览。就算用户说「直接发别问了」，也要先给预览——他说的「别问」是别问第二次，不是别看。
3. **搜索结果是样本。** 报数字时必须带口径：「本次搜索返回 57 条，这是搜索结果样本，不代表全站」。

## 什么时候说「做不到」

- 用户要**视频**投稿 → 本技能只覆盖文案与图文（`video publish text` / `upload-image`）。短视频上传要么走 CLI 的 `video upload` 手工补，要么告诉用户这一步得在抖音 App 里做。
- 用户要**下载视频文件** → 不做。这个 CLI 不是爬虫，拿不到媒体流；要文件得在抖音 App 里存。
- 用户要**评论互动 / 粉丝数据** → `comment` 子命令有，但需要相应授权范围；没授权时直接报「需要重新授权并勾选该权限」，不要假装能调。
- 用户要**删作品** → 工具集里没有，明确说不支持。
- 用户要**分身开通** → `avatar create` 当前账号会返 `error_code:4009`，真因是实名与年龄校验没过（`real_name:false`、`age:false`），不是命令错。这一步只能本人去抖音 App 做，不要反复重试。

## 排障

按这个顺序，不要跳：

1. **命令不存在 / ENOENT** → CLI 路径变了。先 `Test-Path`，再 `--version`；都没有就走「本机没找到」那一节，问用户要不要从 GitHub 下。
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
