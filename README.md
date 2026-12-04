# 抖音AI工具箱 · douyin-workbench

> 基于抖音开放平台命令行工具（`douyin-open-cli`）做的 Agent Skill，主战场是 **千问办公**。
> 装上以后用人话就能让它搜选题、复盘作品、准备图文投稿、反查自己的评论记录。

这不是又一个「AI 帮你写文案」的壳。它管的是**数字从哪来**：所有条数、点赞、播放量只从 CLI 的返回值里取，模型不许估；发布必须等你看到预览后亲口确认。

## 玩法

| 玩法 | 你这样说 | 它做什么 |
|---|---|---|
| 搜选题 | 「帮我搜一下 AI 办公方向的选题，20 条」 | 调 `dy_search`，先报真实条数和标题，再挑值得跟的 3 条 |
| 复盘作品 | 「看看我最近发的作品数据」 | 调 `video list`，有播放/点赞就写，没有的明写「接口未返回」 |
| 准备图文 | 「把这条图文准备好，先别发」 | 只出预览，字段原样贴给你，等你说「确认」 |
| 反查评论 | 「我最近给谁评论了」 | `history comment` 拿 `aweme_id`，再 `video get` 补成作者名 |
| 扫码授权 | 「授权一下抖音」 | 返回二维码链接，你扫，token 落在你自己机器上 |

## 和花叔那版（[huashu-douyin-kit](https://github.com/alchaincyf/huashu-douyin-kit)）什么关系

同一个 CLI，不同的宿主环境。他跑在 Claude Code / Codex / Kimi Code，我们这版跑在千问办公——中间多一层 MCP 连接器和虚拟机 vsock 转发，所以坑也换了一批（见下）。

覆盖面也不一样：他那版是八个碎片玩法（照妖镜、今日抖音之类），这版是工作台——搜索、复盘、投稿、评论反查，都是发内容的人每天要做的动作。

## 装上要三步

> **本机没装的话，它会先问你一句再动手。** 第一次调用时如果 5 个 `dy_*` 工具一个都没出现，或报「找不到 `douyin-open-cli`」，技能会停下来问你要不要从 GitHub 拉一份装上（约 20 MB，装在你自己用户目录下，不碰系统盘），并把这个仓库地址给你：https://github.com/1396748809/douyin-workbench ——你说「下」它才下，说别的就停在那，不会自己偷偷装。

### 1. 装 CLI

`douyin-open-cli` 装到本机（约 20 MB 二进制），装完先验：

```powershell
douyin-open-cli --version    # 期望 1.0.4 或更新
douyin-open-cli auth status  # 期望 logged_in: true
```

### 2. 配 MCP 连接器

在 `%USERPROFILE%\.qwenworkcn\mcp.json` 里挂一个 stdio server，指向 `server.mjs`：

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

把本仓库的 `SKILL.md` 放到：

```
%USERPROFILE%\.qwenworkcn\v2\1\identities\<身份id>\skills\douyin-workbench\SKILL.md
```

刷新技能页就会识别（已安装数 +1）。界面上的「+ 添加 → 上传技能」是另一条路，效果一样。

想让它在中英文界面都显示得好看，再往同一个目录放一份 `.skill-metadata.yaml`——中英繁港日葡六套显示名、描述和示例问法。结构和生成方法见 [qwen/README.md](qwen/README.md)。

## 它做不到什么（写在前面，省得你试）

| 你以为能做 | 实际 |
|---|---|
| 看自己作品的播放和点赞 | 取不到。`video list` 返回的 20 条全被 `connector_privacy_video` 过滤，`ItemIds: []`、`AwemeList: []` |
| 发短视频 | 做不到。只覆盖文案与图文（`video publish text` / `upload-image`），视频得在抖音 App 里发 |
| 删作品 | 做不到，工具集里没有 |
| 评论互动 | 要对应授权范围，没勾就直接说「需要重新授权」，不假装能调 |

## 千问办公专属的四个坑

1. **界面里没有连接器 ≠ 配置错。** 配置只在启动时加载，没有热更新。
2. **server 名字里不能有点。** 见上。
3. **agent 跑在虚拟机，MCP 跑在主机。** 中间走 vsock 转发。所以「配置对但调不通」和「配置错」表现一模一样，都是超时。分不清时用 `dy_help` 探一下。
4. **这个环境里没有终端。** 别跟用户说「请运行 `douyin-open-cli search xxx`」——他在客户端里没有 shell。要么自己调工具，要么让他去主机开 PowerShell。

## 三条硬规则

1. **数字只从工具返回值里取。** 没返回的写「未取到」，不推断、不「大约」。
2. **发布不可逆。** 永远先给预览。用户说「直接发别问了」——那是别问第二次，不是别看。
3. **`dy_search` 是搜索样本。** 报数必须带口径：「本次搜索返回 N 条，是搜索结果样本，不代表全站」。

## 目录

```
SKILL.md                    # 技能本体，agent 读的就是这个
qwen/README.md              # 千问办公六语言显示配置怎么配（可选）
references/install.md       # 三步安装的完整版 + 排障顺序
LICENSE                     # MIT
```

## 许可

MIT。你拿去改、商用、再分发都行。
