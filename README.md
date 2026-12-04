# 抖音AI工具箱 · douyin-workbench

> 把抖音开放平台命令行工具（`douyin-open-cli`）包成一个 Agent Skill。
> 三个宿主实测可跑：**DS Bot**、**千问办公**、**WorkBuddy**。一份技能，三种接法。

装上以后用人话就能让它搜选题、复盘作品、准备图文投稿、反查自己的评论记录。

这不是又一个「AI 帮你写文案」的壳。它管的是**数字从哪来**：所有条数、点赞、播放量只从 CLI 的返回值里取，模型不许估；发布必须等你看到预览后亲口确认。

> English: [README.en.md](README.en.md)

> **一句话找我**：①直接拿我发的 `抖音AI工具箱-skill.zip`——**不用解压**，整个包丢给 Agent 就能装；②或在 GitHub 搜 `抖音AI工具箱` 或 `douyin-workbench`，仓库就是 https://github.com/1396748809/douyin-workbench ；③或从夸克网盘拿同一个包：https://pan.quark.cn/s/77e135376cf2 （在「千问办公资料包」里，点下载拿到的是 zip 本身）。三条路是同一个包；本机缺 `douyin-open-cli` 时它会先问你一句要不要从同一个仓库拉一份。

## 玩法

| 玩法 | 你这样说 | 它做什么 |
|---|---|---|
| 搜选题 | 「帮我搜一下 AI 办公方向的选题，20 条」 | 调 CLI 的 `search all`，先报真实条数和标题，再挑值得跟的 3 条 |
| 复盘作品 | 「看看我最近发的作品数据」 | 调 `video list`，有播放/点赞就写，没有的明写「接口未返回」 |
| 准备图文 | 「把这条图文准备好，先别发」 | 只出预览，字段原样贴给你，等你说「确认」 |
| 反查评论 | 「我最近给谁评论了」 | `history comment` 拿 `aweme_id`，再 `video get` 补成作者名 |
| 扫码授权 | 「授权一下抖音」 | 返回二维码链接，你扫，token 落在你自己机器上 |

## 三个宿主，一份技能

差别只在两件事：**技能放哪个目录**、**用什么方式调 CLI**。

| 宿主 | 技能目录 | 怎么调 CLI | 实测 |
|---|---|---|---|
| **DS Bot** | `<工作区>/skills/douyin-workbench/` | 本机 shell 直接跑 `douyin-open-cli` | ✅ |
| **千问办公** | `%USERPROFILE%\.qwenworkcn\v2\1\identities\<身份id>\skills\douyin-workbench\` | 挂 MCP stdio 连接器（server 名不能带点） | ✅ |
| **WorkBuddy** | `%USERPROFILE%\.codebuddy\skills\douyin-workbench\` | 自带本机 shell，直接跑 CLI | ✅ 2026-12-04 实测 |

对应两份 SKILL.md：

- 根目录 [`SKILL.md`](SKILL.md)——**MCP 版**，走 `dy_*` 工具，给千问办公这类通过连接器接的宿主。
- [`workbuddy/SKILL.md`](workbuddy/SKILL.md)——**shell 版**，直接命令行调 CLI，给 WorkBuddy、DS Bot 这类自带终端/shell 的宿主。

内容逻辑一样，只有「怎么调」这一段不同。选错版本的症状很典型：MCP 版装到没挂连接器的宿主里，它会一直说「工具不存在」；shell 版装到没终端的宿主里，它会让你「自己开个终端跑一下」。

## WorkBuddy 实测记录（2026-12-04）

宿主：WorkBuddy 5.12.3（Electron 37.10.3 / node 22.21.1）。它内部跑的是 `codebuddy-lite-wb.mjs`，与全局 `codebuddy` v2.184.0 同一套引擎。

技能放进 `~/.codebuddy/skills/douyin-workbench` 后自动被发现，执行的命令与返回：

```powershell
douyin-open-cli.exe search all --keyword "AI编程" --publish-time 7 --sort-type 1 --count 5
```

`ok:true`，5 条按点赞降序：**1122 / 756 / 553 / 235 / 147**。前四条与作者本人直接跑 CLI 的结果逐条一致；第五条两次跑分别为 123 与 147（实时数据在动，不是编造）。

**三个坑，踩过才知道：**

1. **App 可能零窗口。** 进程全在跑（主进程 + gpu + network + renderer + crashpad + 一个 `--stdio` 的 daemon），但 `MainWindowHandle=0`，没有任何顶层窗口。此时 GUI 没法操作，走 CLI 更省事。
2. **App 的登录态不共享给它的 CLI。** 直接跑 WorkBuddy 自带的 `cli\bin\codebuddy`，会报 `Error: Cannot find module '../dist/codebuddy'`；换同目录的 `dist\codebuddy-lite-wb.mjs` 能启动，但报 `Authentication required. Please use /login command to sign in to your account`，设 `WORKBUDDY_CONFIG_DIR` / `CODEBUDDY_CONFIG_DIR` 也不管用。
3. **正确入口是全局 `codebuddy`。** 已经登录过的全局 CLI 直接可用，无头跑通：

```powershell
codebuddy -p "只回四个字：通道正常" --output-format text
# → 通道正常   exit=0
```

## 和花叔那版（[huashu-douyin-kit](https://github.com/alchaincyf/huashu-douyin-kit)）什么关系

同一个 CLI，不同的宿主环境。他跑在 Claude Code / Codex / Kimi Code，中间不需要连接器；我们这版额外验证了千问办公（多一层 MCP 连接器和虚拟机 vsock 转发）和 WorkBuddy（自带 shell）。

覆盖面也不一样：他那版是八个碎片玩法（照妖镜、今日抖音之类），这版是工作台——搜选题、复盘作品、准备图文、评论反查，都是发内容的人每天要做的动作。

## 装上要三步

> **本机没装，它会先问你一句再动手。** 第一次调用时如果找不到 `douyin-open-cli`（MCP 版是 5 个 `dy_*` 工具一个都没出现，shell 版是命令报「找不到」），技能会停下来问你要不要从 GitHub 拉一份装上——约 20 MB，装在你自己用户目录下，不碰系统盘——并把这个仓库地址给你：https://github.com/1396748809/douyin-workbench
>
> 你说「下」它才下；说别的就停在那，不会自己偷偷装。**唯一的源是上面这个仓库**，不走镜像、不换第三方下载站。

### 1. 装 CLI

`douyin-open-cli` 装到本机（约 20 MB 二进制），装完先验：

```powershell
douyin-open-cli --version    # 期望 1.0.4 或更新
douyin-open-cli auth status  # 期望 logged_in: true
```

> **只有「转成文字稿」这一件事才需要 Python。** 只查数据、发布图文，装完 CLI 就够了；要转写时本机得有 Python 3（<https://www.python.org/downloads/>，Windows 安装界面**必须勾 `Add python.exe to PATH`**）和 `faster-whisper`（首次会下载几百 MB 模型）。缺 Python 时技能会在对话里直接说「缺的是 Python」并给这个下载地址，不会含糊丢一句「环境不支持」；装完回一句话就能继续，不用重装技能。

### 2. 按宿主接上

**自带 shell 的宿主（DS Bot / WorkBuddy）**：不用额外配置，把 shell 版 `SKILL.md` 放进技能目录即可。

**千问办公**：在 `%USERPROFILE%\.qwenworkcn\mcp.json` 里挂一个 stdio server，指向 `server.mjs`：

```json
{
  "mcpServers": {
    "douyin": {
      "command": "node",
      "args": ["C:\\path\\to\\douyin-mcp\\server.mjs"]
    }
  }
}
```

两条硬约束：

- **server 名不能带点**，用 `douyin`，别写 `douyin.cli`——点在这个产品里是路径分隔符，会被直接拒。
- **配置只在客户端启动时读一次**，改完必须重启千问办公，重启前看到旧状态是正常的。

### 3. 放技能

把对应版本的 `SKILL.md` 放到上表里那个目录。千问办公刷新技能页就会识别（已安装数 +1）。界面上的「+ 添加 → 上传技能」是另一条路，效果一样。

想让它在中英文界面都显示得好看，再往同一个目录放一份 `.skill-metadata.yaml`——中英繁港日葡六套显示名、描述和示例问法。结构和生成方法见 [qwen/README.md](qwen/README.md)。

## 能查什么、不能查什么（7 条，写在前面省得你试）

| # | 要做的事 | 能不能 | 走哪条命令 |
|---|---|---|---|
| 1 | **查自己的作品** | ✅ 能 | `video list` |
| 2 | **查任意视频下的评论** | ✅ 能 | `comment list --video-id <id>`，id 填谁都行，不用关注、不用是作者 |
| 3 | 查自己收到的评论 | ⚠️ 要授权范围 | `comment` 系列；没勾就直接说「需要重新授权」，不假装能调 |
| 4 | 搜选题 / 搜账号 | ⚠️ 看版本 | `search all --keyword`；老版本没这条子命令就明说没有 |
| 5 | 查别人作品的详情 | ❌ 不能 | 接口不开放，别拿搜索结果里的标题当详情 |
| 6 | 下载视频文件 | ❌ 不能 | 只给元数据和文案，不拉媒体流；要文件得在抖音 App 里存 |
| 7 | 删作品 | ❌ 不能 | 工具集里没有 |

另外两条常被问的：**发短视频** 做不到，只覆盖文案与图文（`video publish text` / `upload-image`）；**自己作品的播放和点赞** 取不到——`video list` 返回的 20 条全被 `block_douyin_connector_privacy_video` 过滤（`ItemIds: []`、`AwemeList: []`），这是服务端隐私过滤，换 token 也没用。

## 扫码成功那一刻：它会给你 8 个选项

授权一过，它不会干巴巴问一句「要做什么」，而是按 A–H 列出来让你挑一个：

| | 选项 | 背后命令 |
|---|---|---|
| **A** | 搜你的近期评论 | `history comment` |
| **B** | 分析你的视频 | `video list` → `video get` |
| **C** | 给我一个链接，查它的评论区 | `comment list --video-id <id>` |
| **D** | 帮你找选题 | `search all --keyword <词>` |
| **E** | 看你最近刷过什么、搜过什么 | `history video` / `history search` |
| **F** | 看你的账号资料和 AI 分身 | `user profile` / `avatar biz list` |
| **G** | 给我一个链接，把口播转成文字稿 | `douyin-download` 技能（需本机 Python） |
| **H** | 给我出一份最近报告 | 近 7 天的作品、评论、搜索与同行选题，出 6 套版式给你挑 |

只列一次，你挑一个它做那一个。挑 C 但没给链接，它只会回一句「把分享链接或 `aweme_id` 发我」。挑 G 而本机没装 Python，它会当场告诉你缺什么、给你官网链接，装完回一句话就继续，不用重装技能。

挑 H 时它先取完真数，再把同一份数字套 6 套版式（大字报 / 三栏卡片 / 深色数据墙 / 时间轴 / 极简白 / 动漫风）。**图里的字是程序写进 HTML 再截出来的，不交给文生图**——文生图会画错中文、会编数字。动漫风也一样用纯 CSS 画（描边字、速度线、网点、对话气泡、赛璐璐色块），不依赖文生图，任何宿主都能出；想要更浓的底图才会补一张无字背景。有本机 shell 的宿主（DS Bot / WorkBuddy）直接给你 6 张 PNG；千问办公没有终端，只能给 6 个 HTML，要 PNG 得回主机重出一遍。

## 千问办公专属的四个坑

1. **界面里没有连接器 ≠ 配置错。** 配置只在启动时加载，没有热更新。
2. **server 名字里不能有点。** 见上。
3. **agent 跑在虚拟机，MCP 跑在主机。** 中间走 vsock 转发。所以「配置对但调不通」和「配置错」表现一模一样，都是超时。分不清时先调一次最轻的工具探一下。
4. **这个环境里没有终端。** 别跟用户说「请运行 `douyin-open-cli search xxx`」——他在客户端里没有 shell。要么自己调工具，要么让他去主机开 PowerShell。

## 三条硬规则

1. **数字只从工具返回值里取。** 没返回的写「未取到」，不推断、不「大约」。
2. **发布不可逆。** 永远先给预览。用户说「直接发别问了」——那是别问第二次，不是别看。
3. **搜索结果只是样本。** 报数必须带口径：「本次搜索返回 N 条，是搜索结果样本，不代表全站」。

## 目录

```
SKILL.md                    # MCP 版技能（千问办公这类走连接器的宿主）
workbuddy/SKILL.md          # shell 版技能（DS Bot / WorkBuddy 这类自带 shell 的宿主）
qwen/README.md              # 千问办公六语言显示配置怎么配（可选）
references/install.md       # 三步安装的完整版 + 排障顺序
LICENSE                     # MIT
```

## 许可

MIT。你拿去改、商用、再分发都行。
