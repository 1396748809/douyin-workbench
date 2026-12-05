# 安装与排障（2.1.1）

## 一、Windows 安装

下载仓库根目录的 `抖音AI工具箱-安装包.zip`，完整解压，双击 `一键安装.bat`。安装器使用 Windows 自带 PowerShell，不要求管理员权限、Node 或 Python。

CLI 安装位置：`%LOCALAPPDATA%\douyin-open-cli\bin\douyin-open-cli.exe`。
千问插件位置：`%USERPROFILE%\.qwenworkcn\plugins-custom\douyin-ai-toolbox\skills\douyin-ai-toolbox\SKILL.md`。
兼容服务端位置：`%LOCALAPPDATA%\douyin-ai-toolbox\mcp\server.ps1`。

安装器自检用完整路径，不依赖 PATH；默认只合并千问办公的同名连接器配置，保留其他连接器，不修改其它产品的配置。

完全退出千问办公后重开，并新建任务。确认「技能·扩展 → 专家套件」里的 `douyin-ai-toolbox` 已开启。单纯把 SKILL.md 裸放到 `~/.qwenworkcn/skills/` 在本次客户端验证中不够，使用安装器提供的插件形态。

## 二、先证实文件能运行

千问内置 Bash：

```bash
"$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe" -v
"$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe" auth status --output json
```

PowerShell：

```powershell
$exe = Join-Path $env:LOCALAPPDATA 'douyin-open-cli\bin\douyin-open-cli.exe'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'CLI_FILE_NOT_FOUND' }
& $exe -v
& $exe auth status --output json
```

每次工具调用可能是新进程，不能假定前一次 `$exe` 变量保留。后续 PowerShell 命令复用前先重新设置路径；Bash 用同一完整路径加子命令参数。

裸命令找不到、`which` 没结果、npm 包不存在，都不能证明没有安装。它是独立 exe，安装器没有把所在目录加到 PATH。沙箱拒绝访问也不能证明文件缺失：按宿主提供的主机执行确认继续；无法获准则报告权限阻断。

## 三、扫码授权

先查 `auth status --output json`。`data.logged_in:true` 时不重扫。

只有未登录时执行：

```bash
"$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe" auth login --begin --output json
```

将本次返回 `qr_image_path` 对应 PNG 显示或打开给用户，用手机抖音扫描并确认。二维码打开仍受宿主权限与图片显示工具影响，不能仅凭路径返回就声称用户已看到图。兜底可在 `%TEMP%` 找最新 `douyin-login-数字.png`。

用户确认扫完后执行：

```bash
"$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe" auth login --complete --output json
"$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe" auth status --output json
```

`pending` 按返回的 interval 等待，最多等待一分钟；`success` 后仍复核登录状态。不自行 `auth logout` 或加 `--force`。不读取、打印凭据文件。

PowerShell 可能将 stderr 的 `QR image:` 文本显示为 `NativeCommandError`。保留 stdout/stderr 和退出码，结合实际返回判断，不把所有 stderr 都当成功或失败。

## 四、查作品并分两层验收

```bash
"$LOCALAPPDATA/douyin-open-cli/bin/douyin-open-cli.exe" video list --count 5 --output json
```

让千问把退出码与原始输出原样贴出，不总结、不翻译。

- **命令执行层**：程序确实运行并返回 JSON。
- **业务数据层**：还要看业务 `err_no`、实际 `AwemeList` / `ItemIds`、`FilterReason`，字段可能再嵌套于 `data.data`。

2026-12-05 回归请求 5 条，退出 0、`ok:true`、`err_no:0`，但两个列表都为空，5 条过滤记录全是 `block_douyin_connector_privacy_video`。这表示本次未取到作品详情；不能编标题与互动数，也不应让用户通过重装或重扫去解决过滤。

`--count` 只是请求上限，不代表返回数量或全部作品数。明确返回且未被过滤的数字 0 要保留，不能与缺失字段混为一谈。

## 五、可选连接器

安装器兼容登记 `douyin` → `powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File <完整server.ps1路径>`。配置在用户目录，修改后重启客户端。

服务端清单有 7 个工具：`dy_help`、`dy_run`、`dy_auth`、`dy_works`、`dy_text`、`dy_favorites`、`dy_self`。只有当前会话真正暴露后才调用；安装器能启动服务端只是服务端自检，不代表宿主已加载。

工具不在时用第二节的完整路径路线，不反复让用户改连接器。server 名用 `douyin`，旧的 `server.mjs` 及其 `dy_search` / `dy_publish` 不用于新安装。

## 六、排障对应动作

| 现象 | 先做的一个动作 |
|---|---|
| `command not found` / 退出 127 | 在同一宿主按完整路径执行 `-v` |
| 沙箱不准访问本机 exe | 请求宿主提供的主机执行确认，保留原始拒绝原因 |
| 主机环境确认完整路径缺文件 | 重跑解压目录中的 `一键安装.bat` |
| 技能调用说不在快照中 | 确认专家套件启用后新建任务；测试命令可直接用完整路径，无需先调技能 |
| 工具清单没有 `dy_*` | 用内置命令通道，按完整路径调用 |
| `logged_in:false` | 按第三节扫码，不能只看旧对话里的授权结论 |
| `ok:true` 但作品列表为空 | 看实际 `FilterReason`，报告本次数据缺失 |
| 窗口一闪消失 | 从解压目录命令提示符运行 BAT 保留错误，不直接归因为权限或自动提权 |

## 七、版本边界

CLI 1.0.12 只有 `auth`、`user favorites`、`video list|text|parse`、`self update`。
没有 `comment`、`search`、`publish`、下载或账号主页子命令；接口历史描述不等于当前命令可用。`self update --check` 不接受 `--output`。以当前二进制 `-v` / `--help` 与本次真实响应为证据。
