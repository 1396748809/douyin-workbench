# 安装与排障

按顺序走，别跳步。每一步都有可验证的返回值，验不过就别往下走。

**两条路先选一条：**

- **A. 双击安装（推荐，小白专用）**：下载仓库根目录的 `抖音AI工具箱-安装包.zip` → 解压 → 双击「一键安装.bat」。CLI、MCP 服务端、`mcp.json` 全自动落好，跳到第四节验证。
- **B. 手工三步**：照下面一、二、三走。

## 一、装 CLI

`douyin-open-cli` 是抖音开放平台的命令行工具，单个 exe，约 20 MB。安装包已经带了一份，位置 `%LOCALAPPDATA%\douyin-ai-toolbox\cli\douyin-open-cli.exe`。

```powershell
douyin-open-cli --version
```

期望输出 `douyin-open-cli version 1.0.12` 或更新。没有这个命令，说明没装进 PATH——不影响 MCP 用（服务端按绝对路径找它），只影响你手工调试。

本机实测：CLI 在本机的安装回执是 `%LOCALAPPDATA%\douyin-open-cli\bin\.douyin-open-cli-install`（记录了 `skills_dir`、version、下载源），目录里只有 `bin\douyin-open-cli.exe`、`bin\.douyin-open-cli-install`、`locks\*.lock`。**没有独立的凭据文件**，授权态由 CLI 自己管，不在环境变量里。

## 二、扫码授权

```powershell
douyin-open-cli auth status
```

期望 `logged_in: true` 并带 `expires_at`。没登录就先 `auth login --begin` 拿二维码，扫完 `auth login --complete`。

**授权是按账号走的**：每个用户扫自己的码，token 落在自己的机器上，彼此不串。

token 过期时 `auth status` 会返回 `credential_status: "expired"`、`logged_in: false`、`reauthorization_reason: "token_expired"`——重新扫一次即可，别去删配置文件。

## 三、配 MCP 连接器

千问办公读 `%USERPROFILE%\.qwenworkcn\mcp.json`，挂一个 stdio server。**当前版本用 PowerShell 写，不吃 Node：**

```json
{
  "mcpServers": {
    "douyin": {
      "command": "C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe",
      "args": ["-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
               "-File", "%LOCALAPPDATA%\\douyin-ai-toolbox\\mcp\\server.ps1"]
    }
  }
}
```

把 `%LOCALAPPDATA%` 换成你机器上的实际路径（`C:\Users\<你>\AppData\Local`）。安装包会自动写好这段，不用手抄。

字段说明：

| 字段 | 值 | 坑 |
|---|---|---|
| server 名 | `douyin` | **不能带点**。`douyin.cli` 会被当成路径分隔符直接拒 |
| command | `powershell.exe` 绝对路径 | 别写裸 `powershell`，MCP 启动环境可能没继承 PATH |
| args | `server.ps1` 绝对路径 | 路径里**不要有空格**，千问的 JSON 预览会把含空格的路径拆成两段 |

server 暴露 7 个工具：`dy_help`、`dy_run`、`dy_auth`、`dy_works`、`dy_text`、`dy_favorites`、`dy_self`。

> 老配置里如果是 `"command": "node"` + `args: ["...server.mjs"]`，那是已废弃的 Node 版（5 个工具，含不存在的 `dy_search` / `dy_publish`）。换成上面这段。

## 四、放技能

```
%USERPROFILE%\.qwenworkcn\v2\1\identities\<身份id>\skills\douyin-workbench\
    SKILL.md
    .skill-metadata.yaml      # 可选，六语言显示配置
```

刷新技能页 → 已安装数 +1 → 生效。界面上的「+ 添加 → 上传技能」也行，效果一样。

有 shell 的宿主（DS Bot / WorkBuddy）不用连接器，直接把 `workbuddy/SKILL.md` 放进它的技能目录。

## 五、重启

**改完 mcp.json 必须重启千问办公客户端。** 配置只在启动时读一次，没有热更新。重启前看到旧状态（连接器不在、工具调不通）是正常的，别当故障排查。

## 排障顺序

按这个顺序，别跳：

1. **工具全部不在** → 连接器没起来。重启客户端。
2. **报找不到命令 / ENOENT** → `server.ps1` 拉不起 CLI 子进程。先手工跑 `douyin-open-cli --version`，确认 CLI 路径没变；不行就设 `DOUYIN_CLI` 环境变量指向 exe 绝对路径。
3. **报「禁止运行脚本」** → PowerShell 执行策略。args 里补 `-ExecutionPolicy Bypass`。
4. **报未授权** → `dy_auth { action: "status" }` 看状态；要授权就 `dy_auth { action: "begin" }`，把返回的二维码链接给用户。
5. **前四步都正常但一直超时** → 大概率是宿主与虚拟机之间的 MCP 通道不通，不是配置错。这一条要让用户在主机侧确认，agent 自己查不到。

第 5 条最容易误判：千问办公的 agent 跑在虚拟机里，MCP server 跑在主机上，中间是 vsock 转发。通道断了和配置写错了表现完全一样——都是超时。

## 已知的数据边界（CLI 1.0.12 实测）

| 项 | 结果 | 口径 |
|---|---|---|
| 自己作品列表 | **多数被过滤成空** | `video list --count 3` → `ok:true`、`err_no:0`、`HasMore:true`，但 `ItemIds:[]`、`AwemeList:[]`、`FilterReason` 三条全是 `block_douyin_connector_privacy_video`。服务端隐私过滤，换 token / 重扫无效 |
| 收藏列表 | **拿得到真数据** | `user favorites --count 2` → `ItemIds:[7715109812681411880, 7714412659064526843]`，带 `Desc` 全文 |
| 取某条文案 | 只对**自己的**作品有效 | `video text --video-id 1` → `err_no:28001007`、`err_msg:"查询失败，确认是否查询的是自己的视频"`、`retryable:false` |
| 搜索 | **接口已下线** | `search video` → `err_no:28001056`、`该能力API已下线，不再支持调用`，改参数重试没用 |
| 评论 | **当前版本没这个命令** | CLI 命令树只有 `auth` / `video` / `user` / `self` 四组 |
| 投稿发布 | **没这个命令** | 同上，`publish` 不存在 |
| 播放量 / 粉丝数 | **取不到** | 返回 JSON 里 `PlayCount`、`FollowerCount` 出现次数为 0 |

参数名提醒：是 `--video-id`，不是 `--item-id`。`--count` 上限 30。`--min-time` / `--max-time` 单位是**毫秒**且左闭右开（`max-time` 默认当前时刻）。
