# 抖音AI工具箱 · douyin-workbench

把抖音开放平台的 `douyin-open-cli` 包成 Agent Skill：查授权、扫码、查自己的作品和收藏、取作品文本。数字来自实际返回，空列表和隐私过滤如实报告。

> English: [README.en.md](README.en.md)

📦 获取顺序：①你收到的 `抖音AI工具箱-安装包.zip`；②[GitHub 仓库](https://github.com/1396748809/douyin-workbench)；③[夸克网盘](https://pan.quark.cn/s/77e135376cf2)。Windows 安装包需要**解压后双击**；如果你拿到的是旧的 `抖音AI工具箱-skill.zip`，那是另一种技能包，不能当成本安装包。网盘更新可能滞后，请核对包内说明版本；本次为 2.1.1。

## Windows 小白：从下载到扫码

1. [下载抖音AI工具箱-安装包.zip](https://raw.githubusercontent.com/1396748809/douyin-workbench/main/%E6%8A%96%E9%9F%B3AI%E5%B7%A5%E5%85%B7%E7%AE%B1-%E5%AE%89%E8%A3%85%E5%8C%85.zip)，完整解压到一个文件夹。
2. 双击 `一键安装.bat`，等待安装结果。不需要管理员权限、Node 或 Python；Windows 10/11 自带的 PowerShell 即可运行安装器。
3. 从托盘完全退出千问办公，再打开并**新建任务**。在「技能·扩展 → 专家套件」确认 `douyin-ai-toolbox` 已启用。
4. 把下面一整段复制给千问，出现操作确认时点允许；需要登录时用手机抖音扫码。

```text
请使用 douyin-ai-toolbox，帮我完成抖音授权并查询最近 5 条作品。
先在「此电脑」的内置 Bash 中按完整路径执行：
"$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe" auth status --output json
已登录就查；未登录则用同一路径执行 auth login --begin --output json，
打开本次 qr_image_path 对应的二维码图片给我扫码，等我说扫完后，
执行同一路径的 auth login --complete --output json 并复核授权。
查询用：
"$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe" video list --count 5 --output json
请保留双引号和 $LOCALAPPDATA；把查询的退出码和原始输出原样贴出来，不要总结、不要翻译。
不要因为裸命令或 which 查不到就说没安装，也不要查 npm 包。
若沙箱不准访问，请按千问的主机执行确认流程请求允许；完整路径确实缺文件才提示重装。
```

登录有效时直接查，无需重扫。旧任务可能保留旧技能快照；更新后新建任务，不要靠旧对话复述作为验证。

## 这次修复了什么（2.1.1）

🔧 安装包会放好 exe，但不把它加入 PATH。之前只教千问跑裸命令，导致它报 `command not found` 后误判未安装。现固定用当前用户 `LOCALAPPDATA` 下的完整路径，Bash、PowerShell 分开写语法；不要求用户提供 exe，不搜索 npm，不改系统 PATH。

2026-12-05 的真实千问调用记录：裸命令查授权退出 127，自动改用完整路径后成功；另一次裸命令查作品仍退出 127。随后直接调用千问自带的同一份 Bash，完整路径的版本、授权状态和作品查询均退出 0。随后用户在千问真实任务中执行完整路径查询，28 秒完成、退出码 0，并返回原始 JSON，确认「千问 → 本机 CLI → 抖音接口 → 原始输出」命令链路通过；作品数据是否取到仍按下节的业务字段判断。

## 两层验收

✅ **命令执行成功**：完整路径能运行，产生实际 JSON 和退出码。

**作品数据取到了**：还要看 JSON 内实际作品列表。`--count 5` 是请求上限，不保证返回 5 条；不能只看 `ok:true` 或 `err_no:0`。

本机回归请求 `video list --count 5 --output json`，退出 0，返回 `AwemeList:[]`、`ItemIds:[]`，`FilterReason` 中 5 条均为 `block_douyin_connector_privacy_video`。这是 5 条过滤记录、0 条可用作品，不是 5 条作品详情。业务内容可能位于 `data.data`，解析时按实际结构处理。

📊 遇到空列表、缺字段或隐私过滤就写「未取到」。明确返回且未被过滤的数值 0 仍是 0；不补标题、播放量或点赞数，不把重装或重新扫码当成过滤问题的修复。

## 能做什么

CLI 1.0.12 的命令组只有 `auth`、`user`、`video`、`self`。以下表格是**子命令参数**；调用前缀见下一节。

| 需求 | 子命令 | 限制 |
|---|---|---|
| 查授权 | `auth status --output json` | 登录状态不代表所有业务字段都可取到 |
| 扫码 | `auth login --begin --output json` → `auth login --complete --output json` | 已登录可直接复用；不自行 logout 或 force |
| 自己的作品 | `video list --count 5 --output json` | count 1–30；可能被服务端隐私过滤 |
| 自己的收藏 | `user favorites --count 5 --output json` | 只报告本次实际返回的条目 |
| 视频文本 | `video text --video-id <数字id> --output json` | 以接口返回为准，传入 id 不代表保证能取到 |
| 文本解析 | `video parse --video-id <数字id> --output json` | 同上 |
| 版本和更新检查 | `-v` / `self update --check` | 后者不接受 `--output` |

CLI 1.0.12 没有搜索、评论、投稿、账号主页、观看历史、原视频下载功能。`mcp/server.mjs` 中旧的 `dy_search` / `dy_publish` 不可作为能力依据。

## 在不同宿主里调用

| 宿主 | 技能位置 | 调用方式 |
|---|---|---|
| 千问办公 | `%USERPROFILE%\.qwenworkcn\plugins-custom\douyin-ai-toolbox\skills\douyin-ai-toolbox\SKILL.md` | 安装器落成专家套件；「此电脑」内置 Bash 按完整路径调用 |
| DS Bot | Agent 的技能目录，例如 `%USERPROFILE%\.agents\skills\douyin-workbench\` | 本机命令工具，按当前 Shell 选择语法 |
| WorkBuddy | `%USERPROFILE%\.codebuddy\skills\douyin-workbench\` | 自带 Shell，按完整路径调用 |

根目录 [SKILL.md](SKILL.md) 提供路由；[qwen/SKILL.md](qwen/SKILL.md) 是安装包里的千问版；[workbuddy/SKILL.md](workbuddy/SKILL.md) 是 Shell 版。保留仓库的中英元数据；千问分发版 frontmatter 只用 name 和 description。

Bash（千问「此电脑」）：

```bash
"$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe" -v
"$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe" auth status --output json
```

Windows PowerShell：

```powershell
$exe = Join-Path $env:LOCALAPPDATA 'douyin-open-cli\bin\douyin-open-cli.exe'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'CLI_FILE_NOT_FOUND' }
& $exe -v
& $exe auth status --output json
& $exe video list --count 5 --output json
```

`$LOCALAPPDATA` 属于 Bash，`$env:LOCALAPPDATA` 属于 PowerShell，`%LOCALAPPDATA%` 属于命令提示符。每次工具调用可能启动新进程，不假定变量能跨调用保留。

## 可选连接器

直接命令通道不依赖连接器。安装器仍保留 `mcp/server.ps1` 及千问同名 `douyin` 配置的合并写入，以兼容既有安装；默认不修改其它产品的配置。

服务端实现 7 个工具：`dy_help`、`dy_run`、`dy_auth`、`dy_works`、`dy_text`、`dy_favorites`、`dy_self`。这只是服务端清单；只有当前会话真正暴露了它们才能调用。安装器自检成功不代表千问已经把工具挂进当前会话。工具不在时按完整路径走命令通道。

`mcp/server.mjs` 是已废弃的 Node 兼容文件，新安装不用它。详见 [安装与排障](references/install.md)。

## 数据报告与扫码后菜单

🔐 授权完成后，提供作品、单条文案、收藏、授权状态、最近报告这几个入口，等用户选。选报告时先取真实数据；若作品数据被过滤，就报告缺失，不能生成带假数字的看板。可用数据够时，同一份数字可套大字报、三栏卡片、深色数据墙、时间轴、极简白、动漫风六套版式供选择。

图片中的中文与数字由程序排进 HTML 或直接绘制，不交给文生图。视频文件下载、口播转写属于另外的技能；本安装包不包含其运行依赖，不能当作本 CLI 的功能承诺。

## WorkBuddy 的已知差异

WorkBuddy 的 App 与其附带 CLI 不一定共享登录态；本机历史验证使用已登录的全局 `codebuddy` v2.184.0。技能目录是 `~/.codebuddy/skills`。App 进程存在也可能没有可捕获的顶层窗口，不能仅凭进程存在判定 GUI 可操作。

## 与花叔那版的关系

[huashu-douyin-kit](https://github.com/alchaincyf/huashu-douyin-kit) 同样使用抖音 CLI；本仓库侧重 Windows 小白安装、千问命令通道和真实返回的验收。其它仓库写出的子命令不能替代本机 `-v` / `--help` 的能力证据。

## 隐私与许可

CLI 与抖音官方服务通信，凭据由本机 CLI 管理，安装包不包含个人登录态。通过 AI 宿主查询的输出会进入当前会话；不读取或展示 token、Cookie、密钥文件。

本仓库自编写的技能、脚本按 [MIT](LICENSE) 开源。随包的抖音官方 CLI 是第三方二进制，使用及再分发条件以官方发布物条款为准，本仓库的 MIT 不替代其许可。
