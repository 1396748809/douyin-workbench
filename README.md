# 抖音AI工具箱 · douyin-workbench

> 把抖音开放平台命令行工具（`douyin-open-cli`）包成一个 Agent Skill。
> 三个宿主实测可跑：**DS Bot**、**千问办公**、**WorkBuddy**。一份技能，三种接法。

装上以后用人话就能让它扫码授权、列你自己的作品与数据、取一条视频的文案、查你的收藏。

这不是又一个「AI 帮你写文案」的壳。它管的是**数字从哪来**：所有条数、点赞、播放量只从 CLI 的返回值里取，模型不许估；CLI 没返回的就写「未取到」。

> English: [README.en.md](README.en.md)

> **一句话找我**：①直接拿我发的 `抖音AI工具箱-skill.zip`——**不用解压**，整个包丢给 Agent 就能装；②或在 GitHub 搜 `抖音AI工具箱` 或 `douyin-workbench`，仓库就是 https://github.com/1396748809/douyin-workbench ；③或从夸克网盘拿同一个包：https://pan.quark.cn/s/77e135376cf2 （在「千问办公资料包」里，点下载拿到的是 zip 本身）。三条路是同一个包；本机缺 `douyin-open-cli` 时它会先问你一句要不要从同一个仓库拉一份。

## 玩法

| 玩法 | 你这样说 | 它做什么 |
|---|---|---|
| 扫码授权 | 「授权一下抖音」 | 出二维码，你扫，token 落在你自己机器上 |
| 复盘作品 | 「看看我最近发的作品数据」 | 调 `video list`，有播放/点赞就写，没有的明写「接口未返回」 |
| 取视频文案 | 「这条视频讲什么」＋链接或 id | `video text --video-id <id>`，原样贴回文案 |
| 查收藏 | 「我收藏了什么」 | `user favorites --count N` |
| 出报告 | 「给我出一份最近报告」 | 取完真数，同一份数字套多套版式各出一张供你挑 |

**选不了题的**：搜选题、搜账号、看评论区、反查自己的评论记录——1.0.12 里都没有这些子命令，它只会直接告诉你「这条能力没有」，不会编。

## 三个宿主，一份技能

差别只在两件事：**技能放哪个目录**、**用什么方式调 CLI**。

| 宿主 | 技能目录 | 怎么调 CLI | 实测 |
|---|---|---|---|
| **DS Bot** | `<工作区>/skills/douyin-workbench/` | 本机 shell 直接跑 `douyin-open-cli` | ✅ |
| **千问办公** | `%USERPROFILE%\.qwenworkcn\v2\1\identities\<身份id>\skills\douyin-workbench\` | **首选内置「此电脑」直接执行命令**（不装连接器也能跑）；想挂 MCP stdio 连接器也行（server 名不能带点） | ✅ 2026-12-05 实测「此电脑」通 |
| **WorkBuddy** | `%USERPROFILE%\.codebuddy\skills\douyin-workbench\` | 自带本机 shell，直接跑 CLI | ✅ 2026-12-04 实测 |

对应两份 SKILL.md：

- 根目录 [`SKILL.md`](SKILL.md)——**MCP 版**，走 `dy_*` 工具，给千问办公这类通过连接器接的宿主。
- [`workbuddy/SKILL.md`](workbuddy/SKILL.md)——**shell 版**，直接命令行调 CLI，给 WorkBuddy、DS Bot 这类自带终端/shell 的宿主。

内容逻辑一样，只有「怎么调」这一段不同。选错版本的症状很典型：MCP 版装到没挂连接器的宿主里，它会一直说「工具不存在」；shell 版装到没终端的宿主里，它会让你「自己开个终端跑一下」。连接器没被拉起是已知常态，不是配置错——这时让它走宿主自己的命令执行通道即可。

## WorkBuddy 实测记录（2026-12-04）

宿主：WorkBuddy 5.12.3（Electron 37.10.3 / node 22.21.1）。它内部跑的是 `codebuddy-lite-wb.mjs`，与全局 `codebuddy` v2.184.0 同一套引擎。

技能放进 `~/.codebuddy/skills/douyin-workbench` 后自动被发现，执行的命令与返回：

```powershell
douyin-open-cli.exe auth status --output json
```

返回 `credential_status:"valid"`、`logged_in:true`、带 `open_id` 与 `expires_at`；`video list --count 5` 返回条数与字段齐全，但 `ItemIds` 为空时说明这批作品被服务端隐私过滤挡掉了（见下文第 7 条）。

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

覆盖面也不一样：他那版是八个碎片玩法，这版是工作台——授权、复盘作品、取文案、查收藏、出报告，都是发内容的人每天要做的动作。

## 装上要三步

> **本机没装，它会先问你一句再动手。** 第一次调用时如果找不到 `douyin-open-cli`（MCP 版是 `dy_*` 工具一个都没出现，shell 版是命令报「找不到」），技能会停下来问你要不要从 GitHub 拉一份装上——约 20 MB，装在你自己用户目录下，不碰系统盘——并把这个仓库地址给你：https://github.com/1396748809/douyin-workbench
>
> 你说「下」它才下；说别的就停在那，不会自己偷偷装。**唯一的源是上面这个仓库**，不走镜像、不换第三方下载站。

### 1. 装 CLI

`douyin-open-cli` 装到本机（约 20 MB 二进制），装完先验：

```powershell
douyin-open-cli --version    # 期望 1.0.12 或更新
douyin-open-cli auth status --output json  # 期望 logged_in: true；没登录会返回 false，要先 auth login
```

> **只有「转成文字稿」这一件事才需要 Python。** 只查数据、取文案，装完 CLI 就够了；要转写时本机得有 Python 3（<https://www.python.org/downloads/>，Windows 安装界面**必须勾 `Add python.exe to PATH`**）和 `faster-whisper`（首次会下载几百 MB 模型）。缺 Python 时技能会在对话里直接说「缺的是 Python」并给这个下载地址，不会含糊丢一句「环境不支持」；装完回一句话就能继续，不用重装技能。

### 2. 扫码授权

```powershell
douyin-open-cli auth login --begin --output json
```

返回里带 `qr_image_path` 与 `verification_url`，把二维码给用户扫；随后轮询：

```powershell
douyin-open-cli auth login --complete --output json
```

`status:"success"` 就通了。已登录时 `--begin` 会直接返回 `reused:true`，要换号才加 `--force`（需用户明确要求）。 PowerShell 会把 `QR image: <路径>` 这行报成 `NativeCommandError`，用 `2>&1` 接住即可。

### 3. 按宿主接上

**自带 shell 的宿主（DS Bot / WorkBuddy）**：不用额外配置，把 shell 版 `SKILL.md` 放进技能目录即可。

**千问办公**：首选让它用内置的「此电脑」直接跑 CLI——**不用装连接器、不用改配置**。2026-12-05 实测：在对话里说「用此电脑执行 douyin-open-cli auth status --output json」，1 分 19 秒返回，拿到的有效期与本机直跑 CLI 逐字一致。用这条路要先告诉它两件事：

1. 它会弹「已允许操作」，点允许就行（一条命令有时弹两次）。
2. 要数字的命令必须加一句「**把原始输出原样贴出来，不要总结、不要翻译**」，否则它会把 JSON 加工成中文摘要，数字就不可信了。

只有想挂 MCP 连接器时，才在 `%USERPROFILE%\.qwenworkcn\mcp.json` 里加一个 stdio server，指向安装器写好的 `server.ps1`（路径按 `%LOCALAPPDATA%` 现算，别抄死某个用户名）：

```json
{
  "mcpServers": {
    "douyin": {
      "command": "C:\\WINDOWS\\System32\\WindowsPowerShell\\v1.0\\powershell.exe",
      "args": ["-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", "C:\\Users\\<你>\\AppData\\Local\\douyin-ai-toolbox\\mcp\\server.ps1"]
    }
  }
}
```

两条硬约束：

- **server 名不能带点**，用 `douyin`，别写 `douyin.cli`——点在这个产品里是路径分隔符，会被直接拒。
- **配置只在客户端启动时读一次**，改完必须重启千问办公，重启前看到旧状态是正常的。

### 4. 放技能

把对应版本的 `SKILL.md` 放到上表里那个目录。千问办公刷新技能页就会识别（已安装数 +1）。界面上的「+ 添加 → 上传技能」是另一条路，效果一样。

想让它在中英文界面都显示得好看，再往同一个目录放一份 `.skill-metadata.yaml`——中英繁港日葡六套显示名、描述和示例问法。结构和生成方法见 [qwen/README.md](qwen/README.md)。

## 能查什么、不能查什么（写在前面省得你试）

| # | 要做的事 | 能不能 | 走哪条命令 |
|---|---|---|---|
| 1 | **扫码授权 / 看授权状态** | ✅ 能 | `auth login` / `auth status` |
| 2 | **查自己的作品列表** | ✅ 能 | `video list --count N`（1–30，默认 20） |
| 3 | **取一条视频的文案 / 结构** | ✅ 能 | `video text --video-id <id>`、`video parse --video-id <id>` |
| 4 | **查自己的收藏** | ✅ 能 | `user favorites --count N` |
| 5 | 查任意视频下的评论 | ❌ 不能 | 1.0.12 没有 `comment` 子命令 |
| 6 | 搜选题 / 搜账号 | ❌ 不能 | 没有 `search` 子命令 |
| 7 | 查别人作品的详情 | ❌ 不能 | 接口不开放，别拿搜索结果里的标题当详情 |
| 8 | 下载视频文件 | ❌ 不能 | 只给元数据和文案，不拉媒体流；要文件得在抖音 App 里存 |
| 9 | 发布 / 投稿（文案、图文、视频） | ❌ 不能 | 没有 `publish` / `upload` 子命令，投稿只能在抖音 App 里做 |
| 10 | 删作品 | ❌ 不能 | 工具集里没有 |

另外两条常被问的：**自己作品的播放和点赞** 可能取不到——`video list` 有时整批被 `block_douyin_connector_privacy_video` 过滤（`ItemIds: []`、`AwemeList: []`），这是服务端隐私过滤，换 token 也没用，遇到就明说「本次未取到」。**旧版本曾把 `search all`、`comment list`、`video publish` 写进文档，那是错的**，1.0.12 里都不存在。

## 扫码成功那一刻：它会给你 6 个选项

授权一过，它不会干巴巴问一句「要做什么」，而是按 A–F 列出来让你挑一个：

| | 选项 | 背后命令 |
|---|---|---|
| **A** | 看看我最近发的作品与数据 | `video list --count 20` |
| **B** | 给我一条视频的 id，取它的文案 | `video text --video-id <id>` |
| **C** | 看看我收藏了什么 | `user favorites --count 20` |
| **D** | 看授权状态和到期时间 | `auth status --output json` |
| **E** | 给我出一份最近报告 | 用 A 取到的真实数字出多套版式供你挑 |
| **F** | 给我一个链接，把口播转成文字稿 | `douyin-download` 技能（需本机 Python） |

只列一次，你挑一个它做那一个。挑 B 但没给 id，它只会回一句「把 `video_id` 或分享链接发我」。挑 F 而本机没装 Python，它会当场告诉你缺什么、给你官网链接，装完回一句话就继续，不用重装技能。

挑 E 时它先取完真数，再把同一份数字套多套版式（大字报 / 三栏卡片 / 深色数据墙 / 时间轴 / 极简白 / 动漫风）。**图里的字是程序写进 HTML 或直接绘制出来的，不交给文生图**——文生图会画错中文、会编数字。有本机 shell 的宿主（DS Bot / WorkBuddy）直接出 PNG；千问办公没有终端时给 HTML，要 PNG 得回主机重出一遍。

## 千问办公专属的四个坑

1. **界面里没有连接器 ≠ 配置错。** 配置只在启动时加载，没有热更新；连接器卡片列的工具名如果是旧的（`dy_search` / `dy_publish`），那是旧版本残留，实际能用的是 7 个 `dy_*`。
2. **server 名字里不能有点。** 见上。
3. **agent 跑在虚拟机，MCP 跑在主机。** 中间走 vsock 转发。所以「配置对但调不通」和「配置错」表现一模一样，都是超时。分不清时先调一次最轻的工具探一下，或干脆走内置命令通道。
4. **这个环境里不一定有终端。** 别跟用户说「请运行 `douyin-open-cli search xxx`」——那命令不存在；也别让他自己开 PowerShell，宿主有命令执行通道就自己跑。

## 三条硬规则

1. **数字只从 CLI 返回值里取。** 没返回的写「未取到」，不推断、不「大约」。
2. **发布不可逆，而 CLI 也发不了。** 别答应「帮你发上去」，让用户在抖音 App 里做。
3. **报数必须带口径**：「本次 `video list` 返回 N 条，`--count` 上限 30，不代表全部作品」。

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
