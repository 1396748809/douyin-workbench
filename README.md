# 抖音AI工具箱 · douyin-workbench

> 把抖音开放平台命令行工具（`douyin-open-cli`）包成一个 Agent Skill。
> 三个宿主实测可跑：**DS Bot**、**千问办公**、**WorkBuddy**。一份技能，三种接法。

装上以后用人话就能让它查你自己发过什么、存了什么、某条作品的文案是什么。

这不是又一个「AI 帮你写文案」的壳。它管的是**数字从哪来**：所有条数、点赞、播放量只从 CLI 的返回值里取，模型不许估；接口没返回的就写「未取到」。

> English: [README.en.md](README.en.md)

## Windows 一键安装包（给没有 Node / Python 的电脑）

**不需要装 Node、不需要 Python、不需要命令行经验。** 压缩包自带 CLI 和 MCP 服务端，双击一个 bat 就装完。

| 步骤 | 做什么 |
|---|---|
| 1 | 下载 [抖音AI工具箱-安装包.zip](https://github.com/1396748809/douyin-workbench/raw/main/%E6%8A%96%E9%9F%B3AI%E5%B7%A5%E5%85%B7%E7%AE%B1-%E5%AE%89%E8%A3%85%E5%8C%85.zip)（约 10 MB），解压到任意文件夹 |
| 2 | 双击「一键安装.bat」，等十几秒看到「装完了」 |
| 3 | 完全退出千问办公（托盘退出），重新打开 |
| 4 | 在对话里说「请调用 dy_auth，action 填 begin」，扫返回的二维码 |

装完落在 `%LOCALAPPDATA%\douyin-ai-toolbox`（程序）和 `%LOCALAPPDATA%\douyin-open-cli`（CLI），删这两个文件夹即可卸载。

包内构成：`install.ps1`（安装器，自动合并 `mcp.json`、备份坏配置、装完自检）、`一键安装.bat`（双击入口）、`cli\douyin-open-cli.exe`、`mcp\server.ps1`（PowerShell 写的 MCP 服务端，7 个工具）、`使用说明.txt`。

## 三条通道

①这个仓库的**一键安装包**（上面那个 zip，Windows 小白专用）；
②直接在 GitHub 搜 `抖音AI工具箱` 或 `douyin-workbench`，仓库就是 <https://github.com/1396748809/douyin-workbench>；
③夸克网盘同一个包：<https://pan.quark.cn/s/77e135376cf2>（在「千问办公资料包」里）。

三条路是同一个包。本机缺 `douyin-open-cli` 时它会先问你一句要不要装，不会直接判失败。

## 能做什么（按 CLI 1.0.12 的真实命令树）

CLI 只有 4 个命令组：`auth`、`video`、`user`、`self`。跟着这张表走，别试别的：

| 要做的事 | 能不能 | 走哪条命令 |
|---|---|---|
| 查**自己**发布的作品 | ✅ | `video list --count 20` |
| 查**自己**收藏的作品 | ✅ | `user favorites --count 20` |
| 按 id 取**自己**作品的文案 | ✅ | `video text --video-id <id>` |
| 扫码授权 / 查登录态 / 退出 | ✅ | `auth login` / `auth status` / `auth logout` |
| 查版本 / 查更新 | ✅ | `--version` / `self update --check` |
| 看任意视频的评论 | ❌ | 当前版本**没有 `comment` 命令** |
| 搜索视频 / 搜账号 / 搜选题 | ❌ | 当前版本**没有 `search` 命令** |
| 发图文 / 发视频 / 投稿 | ❌ | 当前版本**没有 `publish` 命令**，本技能也不发帖 |
| 主页数据 / AI 分身 / 观看历史 | ❌ | 没有这些命令 |
| 下载原视频 | ❌ | 只给元数据与文案，不拉媒体流 |
| 删作品 | ❌ | 没有 |

早期版本 README 里写的「查任意视频评论」「搜选题」「发图文」都是**当时以为有、实测没有**的功能，已在 2.0.0 全部删掉。要下载视频请用 `douyin-download` 技能。

还有一条常被问的：**自己作品的播放和点赞普遍取不到**——`video list` 大量账号返回 `ItemIds: []`、`AwemeList: []`，`FilterReason` 是 `block_douyin_connector_privacy_video`。这是服务端隐私过滤，换 token、重新扫码都没用。收藏列表一般能拿到真实数据。

## 三个宿主，一份技能

差别只在两件事：**技能放哪个目录**、**用什么方式调 CLI**。

| 宿主 | 技能目录 | 怎么调 CLI | 实测 |
|---|---|---|---|
| **DS Bot** | `<工作区>/skills/douyin-workbench/` | 本机 shell 直接跑 `douyin-open-cli` | ✅ |
| **千问办公** | `%USERPROFILE%\.qwenworkcn\v2\1\identities\<身份id>\skills\douyin-workbench\` | 挂 MCP stdio 连接器（server 名不能带点） | ✅ 一键安装包代写配置 |
| **WorkBuddy** | `%USERPROFILE%\.codebuddy\skills\douyin-workbench\` | 自带本机 shell，直接跑 CLI | ✅ 2026-12-04 实测 |

对应两份 SKILL.md：

- 根目录 [`SKILL.md`](SKILL.md)——**MCP 版**，走 7 个 `dy_*` 工具，给千问办公这类通过连接器接的宿主。
- [`workbuddy/SKILL.md`](workbuddy/SKILL.md)——**shell 版**，直接命令行调 CLI，给 WorkBuddy、DS Bot 这类自带终端/shell 的宿主。

选错版本的症状很典型：MCP 版装到没挂连接器的宿主里，它会一直说「工具不存在」；shell 版装到没终端的宿主里，它会让你「自己开个终端跑一下」。

## 7 个 MCP 工具

连接器名 `douyin`，`mcp/server.ps1` 暴露 7 个工具（PowerShell 5.1 写的，Win10/11 自带，不吃 Node）：

| 工具 | 干什么 | 背后命令 |
|---|---|---|
| `dy_help` | 看命令树或某个子命令的真实参数 | `help ...` |
| `dy_run` | 万能执行器，argv 原样交给 CLI | 任意 |
| `dy_auth` | `status` / `begin` / `complete` / `logout` | `auth ...` |
| `dy_works` | 列你自己发布的作品 | `video list` |
| `dy_text` | 按 video_id 取一条作品文案 | `video text` / `video parse` |
| `dy_favorites` | 列你自己收藏的作品 | `user favorites` |
| `dy_self` | 当前版本 / 查有没有新版（只查不装） | `--version` / `self update --check` |

`mcp/server.mjs` 是旧的 Node 版（5 个工具，含两个当时以为存在的 `dy_search` / `dy_publish`），**已废弃**，留着只为兼容老配置；新装一律用 `server.ps1`。

## 扫码成功那一刻：它会给你 6 个选项

授权一过，它不会干巴巴问一句「要做什么」，而是列出来让你挑一个：

| | 选项 | 背后工具 |
|---|---|---|
| **A** | 看你最近发的作品 | `dy_works` |
| **B** | 看你收藏了什么 | `dy_favorites` |
| **C** | 取某条作品的文案 | `dy_text` |
| **D** | 拼一份最近报告 | `dy_works` + `dy_favorites`，出 6 套版式给你挑 |
| **E** | 查版本 / 看有没有新版 | `dy_self` |
| **F** | 退出登录或换号 | `dy_auth logout` |

只列一次，你挑一个它做那一个。挑 C 但没给 id，它只会回一句「把 video_id 发我（纯数字，可以先选 A 让我列出来）」。

挑 D 时它先取完真数，再把同一份数字套 6 套版式（大字报 / 三栏卡片 / 深色数据墙 / 时间轴 / 极简白 / 动漫风）。**图里的字是程序写进 HTML 再截出来的，不交给文生图**——文生图会画错中文、会编数字。有本机 shell 的宿主（DS Bot / WorkBuddy）直接给 6 张 PNG；千问办公没有终端，只能给 6 个 HTML。

## 三个宿主之外：千问办公的四个坑

1. **界面里没有连接器 ≠ 配置错。** 配置只在客户端启动时读一次，没有热更新，改完必须重启。
2. **server 名字里不能有点。** 用 `douyin`，别写 `douyin.cli`——点在这个产品里是路径分隔符，会被直接拒。
3. **agent 跑在虚拟机，MCP 跑在主机。** 中间走 vsock 转发。所以「配置对但调不通」和「配置错」表现一模一样，都是超时。
4. **这个环境里没有终端。** 别跟用户说「请运行 `douyin-open-cli ...`」——他在客户端里没有 shell。要么自己调工具，要么让他去主机开 PowerShell。

## 三条硬规则

1. **数字只从工具返回值里取。** 没返回的写「未取到」，不推断、不「大约」。
2. **空就是空。** 空列表、被过滤、字段缺失，都按原样报，不用「大概」「应该有」补。
3. **不承诺没有的能力。** 搜索、评论、投稿、下载、主页数据——问就说没有，理由说清（当前 CLI 版本没这些命令）。

## WorkBuddy 实测记录（2026-12-04）

宿主：WorkBuddy 5.12.3（Electron 37.10.3 / node 22.21.1）。它内部跑的是 `codebuddy-lite-wb.mjs`，与全局 `codebuddy` v2.184.0 同一套引擎。

技能放进 `~/.codebuddy/skills/douyin-workbench` 后自动被发现，执行的命令与返回：

```powershell
douyin-open-cli.exe user favorites --count 5
```

返回真实收藏数据（`ItemIds` 有内容、带标题与作者）。同期 `video list --count 5` 返回 `ItemIds: []`、`FilterReason: block_douyin_connector_privacy_video`——同一台机器、同一个 token，一个能取一个被过滤，说明这是服务端按账号/接口策略过滤，不是配置问题。

**三个坑，踩过才知道：**

1. **App 可能零窗口。** 进程全在跑（主进程 + gpu + network + renderer + crashpad + 一个 `--stdio` 的 daemon），但 `MainWindowHandle=0`，没有任何顶层窗口。此时 GUI 没法操作，走 CLI 更省事。
2. **App 的登录态不共享给它的 CLI。** 直接跑 WorkBuddy 自带的 `cli\bin\codebuddy`，会报 `Error: Cannot find module '../dist/codebuddy'`；换同目录的 `dist\codebuddy-lite-wb.mjs` 能启动，但报 `Authentication required`，设 `WORKBUDDY_CONFIG_DIR` / `CODEBUDDY_CONFIG_DIR` 也不管用。
3. **正确入口是全局 `codebuddy`。** 已经登录过的全局 CLI 直接可用，无头跑通：

```powershell
codebuddy -p "只回四个字：通道正常" --output-format text
# → 通道正常   exit=0
```

## 和花叔那版（[huashu-douyin-kit](https://github.com/alchaincyf/huashu-douyin-kit)）什么关系

同一个 CLI，不同的宿主环境。他跑在 Claude Code / Codex / Kimi Code，中间不需要连接器；我们这版额外验证了千问办公（多一层 MCP 连接器和虚拟机 vsock 转发）和 WorkBuddy（自带 shell）。

覆盖面也不一样：他那版是八个碎片玩法（照妖镜、今日抖音之类），这版是「自己的账号数据 + 一条能双击装上的通道」——重点在**没有 Node / Python 的电脑也能装完**。

## 装上要三步

### 1. 装 CLI

- **Windows 小白**：用上面的一键安装包，双击即可。
- **已有命令行环境**：取 `cli/douyin-open-cli.exe` 放进 `%LOCALAPPDATA%\douyin-open-cli\bin\`，把该目录加进 PATH。

装完先验：

```powershell
douyin-open-cli --version    # 期望 1.0.12 或更新
douyin-open-cli auth status  # 期望 logged_in: true
```

### 2. 按宿主接上

**自带 shell 的宿主（DS Bot / WorkBuddy）**：不用额外配置，把 shell 版 `SKILL.md` 放进技能目录即可。

**千问办公**：一键安装包会自动写好 `%USERPROFILE%\.qwenworkcn\mcp.json`；手写的话是这个样子（注意是 `server.ps1`，不是 `server.mjs`）：

```json
{
  "mcpServers": {
    "douyin": {
      "command": "C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe",
      "args": ["-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
               "-File", "C:\\Users\\<你>\\AppData\\Local\\douyin-ai-toolbox\\mcp\\server.ps1"]
    }
  }
}
```

两条硬约束：

- **server 名不能带点**，用 `douyin`，别写 `douyin.cli`。
- **配置只在客户端启动时读一次**，改完必须重启千问办公。

### 3. 放技能

把对应版本的 `SKILL.md` 放到上表里那个目录。千问办公刷新技能页就会识别（已安装数 +1）。界面上的「+ 添加 → 上传技能」是另一条路，效果一样。

想让它在中英文界面都显示得好看，再往同一个目录放一份 `.skill-metadata.yaml`——中英繁港日葡六套显示名、描述和示例问法。结构和生成方法见 [qwen/README.md](qwen/README.md)。

## 目录

```
SKILL.md                    # MCP 版技能（千问办公这类走连接器的宿主）
workbuddy/SKILL.md          # shell 版技能（DS Bot / WorkBuddy 这类自带 shell 的宿主）
mcp/server.ps1              # PowerShell 版 MCP 服务端（7 个工具，当前版本）
mcp/server.mjs              # Node 版 MCP 服务端（5 个工具，已废弃，仅兼容旧配置）
mcp/README.md               # MCP 服务端怎么挂、怎么自测
qwen/README.md              # 千问办公六语言显示配置怎么配（可选）
references/install.md       # 三步安装的完整版 + 排障顺序
抖音AI工具箱-安装包.zip       # Windows 一键安装包（CLI + server.ps1 + 安装器）
LICENSE                     # MIT
```

## 许可

MIT。你拿去改、商用、再分发都行。
