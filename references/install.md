# 安装与排障

按顺序走，别跳步。每一步都有可验证的返回值，验不过就别往下走。

## 一、装 CLI

`douyin-open-cli` 是抖音开放平台的命令行工具，单个二进制，约 20 MB。

```powershell
douyin-open-cli --version
```

期望输出 `1.0.4` 或更新的版本号。没有这个命令，说明没装进 PATH。

**注意**：CLI 装在哪、有没有配置文件，都不影响技能能不能用——技能只认 MCP 连接器。本机实测 `%LOCALAPPDATA%\douyin-open-cli` 下只有三样：`bin\douyin-open-cli.exe`、`bin\.douyin-open-cli-install`、`locks\*.lock`，**没有独立的凭据文件**；授权态由 CLI 自己管。

## 二、扫码授权

```powershell
douyin-open-cli auth status
```

期望 `logged_in: true`，并带 `expires_at`。没登录就用 `auth login`，扫二维码。

**授权是按账号走的**：每个用户扫自己的码，token 落在自己的机器上，彼此不串。所以「换个用户装上扫码」这一步本身没问题。

## 三、配 MCP 连接器

千问办公读 `%USERPROFILE%\.qwenworkcn\mcp.json`，挂一个 stdio server：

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

字段说明：

| 字段 | 值 | 坑 |
|---|---|---|
| server 名 | `douyin` | **不能带点**。`douyin.cli` 会被当成路径分隔符直接拒 |
| command | `node` | 用绝对路径更稳 |
| args | `server.mjs` 的绝对路径 | 路径里别用中文目录 |

server 暴露 5 个工具：`dy_help`、`dy_run`、`dy_auth`、`dy_search`、`dy_publish`。

## 四、放技能

```
%USERPROFILE%\.qwenworkcn\v2\1\identities\<身份id>\skills\douyin-workbench\
    SKILL.md
    .skill-metadata.yaml      # 可选，六语言显示配置
```

刷新技能页 → 已安装数 +1 → 生效。

## 五、重启

**改完 mcp.json 必须重启千问办公客户端。** 配置只在启动时读一次，没有热更新。重启前看到旧状态（连接器不在、工具调不通）是正常的，别当故障排查。

## 排障顺序

按这个顺序，别跳：

1. **工具全部不在** → 连接器没起来。重启客户端。
2. **报找不到命令 / ENOENT** → `server.mjs` 拉不起 CLI 子进程。先手工跑 `douyin-open-cli --version`，确认 CLI 路径和 Node 路径没变。
3. **报未授权** → `dy_auth { action: "status" }` 看状态；要授权就 `dy_auth { action: "begin" }`，把返回的二维码链接给用户。
4. **前三步都正常但一直超时** → 大概率是宿主与虚拟机之间的 MCP 通道不通，不是配置错。这一条要让用户在主机侧确认，agent 自己查不到。

第 4 条是最容易误判的：千问办公的 agent 跑在虚拟机里，MCP server 跑在主机上，中间是 vsock 转发。通道断了和配置写错了，表现完全一样——都是超时或连接失败。

## 已知的数据边界

| 项 | 结果 | 口径 |
|---|---|---|
| 账号资料 | 拿得到 | `Nickname`、`AwemeCount` 等，`auth status` 之后可读 |
| 搜索 | **已下线**（2026-12-04 实测） | `search video --keyword 美食` → `ok:false`、`err_no:28001056`、`该能力API已下线，不再支持调用`、`retryable:false`、`http_status:200`；改参数重试没用 |
| 评论历史 | 拿得到 | `history comment` 必须带 `--start-time` 与 `--end-time`，否则报 `INVALID_ARGUMENT` |
| 单条作品详情 | 拿得到 | `video get --video-id <id>`；作者名在 `RelatedUserInfo`，不在 `AuthorInfo` |
| 自己作品列表 | **过滤后为空** | `video list` 20 条全被 `connector_privacy_video` 过滤 |
| 播放量 / 粉丝数 | **取不到** | 返回 JSON 里 `PlayCount`、`FollowerCount` 出现次数为 0 |

`--item-id` 是错的参数名，正确的是 `--video-id`。对已删作品，`video get` 不报错，返回 `NotExistVideos` 数组。
