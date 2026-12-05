# 千问办公技能（`SKILL.md` ＋ `.skill-metadata.yaml`）

千问办公没有技能商店，只认本地技能目录。把一份 `SKILL.md` 放进技能目录，它的 Agent 就能读到并使用；同目录再放一份 `.skill-metadata.yaml`，技能卡片才会有正经的显示名、描述和可点的示例问法。没有 metadata 文件技能照样能用，只是卡片上显示的是原始 `name` 和一行 description。

## 一、放在哪

```
%USERPROFILE%\.qwenworkcn\skills\douyin-ai-toolbox\
    SKILL.md
    .skill-metadata.yaml
```

要点：

- 目录名用 `douyin-ai-toolbox`，和 `SKILL.md` frontmatter 里的 `name` 保持一致，别用中文名。
- 这个目录是**用户级**的，和千问内置的 `web-search\` 同一层（都只有一个 `SKILL.md`），不是 `v2\1\identities\<身份id>\skills\` 那种带身份 id 的旧路径。
- 装进去之后要**重启千问**才会重新读目录；只刷新技能页不一定重新扫描磁盘。只有 `mcp.json` 那种连接器配置才是启动时读一次。

## 二、`SKILL.md` 怎么写

frontmatter 只用两个字段：

```yaml
---
name: douyin-ai-toolbox
description: 查自己已发布的抖音作品与真实互动数据、查自己收藏的作品、取某条视频的文案、扫码授权抖音。用户说「看看我的抖音作品」「抖音这条视频文案是什么」「授权抖音」时使用。
---
```

正文的硬要求（这份技能真踩过的坑）：

- **写双路径兜底**：先试连接器的 `dy_*` 工具（用 `dy_help` 探活），不通就立刻直调 CLI 的绝对路径（`$env:LOCALAPPDATA\douyin-open-cli\bin\douyin-open-cli.exe`）。不要停下来问用户 exe 在哪。
- **能力边界写死**：查自己作品 ✅、查自己收藏 ✅、取文案 ✅、扫码授权 ✅；查任意视频的公开评论 ❌、搜选题 ❌、发布 ❌、下载 ❌。CLI 1.0.12 只有 `auth` / `user` / `video` / `self` 四组命令，别写不存在的 `comment`、`search`、`publish`。
- **数字只能来自 CLI**，不许模型估。
- **面向的是没装过任何环境的人**：路径按 `%LOCALAPPDATA%` / `%USERPROFILE%` 现场算，不写死别人的用户名。
- 全程不要提 MCP、stdio、JSON 配置这些词——用户不需要懂。

## 三、`.skill-metadata.yaml` 怎么写

```yaml
examples:
  - id: douyin-video-text
    title:
      zh: 看这条视频的文案
      en: Read a Video's Caption
      zh-TW: 睇這條影片的文案
      zh-HK: 睇呢條片嘅文案
      ja: 動画のキャプションを読む
      pt-BR: Ler a legenda de um vídeo
    description:
      zh: 给一个视频 id 或链接，取出它的文案原文，不改写不概括
      en: Given a video id or link, extract the original caption without rewriting or summarizing
      zh-TW: 給一個影片 id 或連結，取出它的文案原文，不改寫不概括
      zh-HK: 畀一個影片 id 或者連結，攞出佢嘅文案原文，唔改寫唔概括
      ja: 動画 id またはリンクから元のキャプション本文を取り出し、書き換えや要約はしません
      pt-BR: Com um id ou link de vídeo, extrair o texto original da legenda, sem reescrever nem resumir
    prompt:
      zh: |-
        帮我取这条抖音视频的文案：https://www.douyin.com/video/7715109812681411880
        1. 从链接里取数字 video-id，调 video text --video-id
        2. 把文案原文原样贴出来，不要改写、不要概括
        3. 文案里的话题标签单独列一行
        4. 取不到就说取不到和原因，不要编
      # en / zh-TW / zh-HK / ja / pt-BR 同理
```

三个结构要点：

- **`title` / `description` / `prompt` 都要六套语言**：`zh`、`en`、`zh-TW`、`zh-HK`、`ja`、`pt-BR`。少写不报错，那个语言的界面回落成英文。
- **`prompt` 用 `|-` 保留换行**，写成编号列表，别写成一整段。
- **一条 `example` 对应卡片上一个可点的入口**，四个左右覆盖主流程就够（看作品、看收藏、取文案、扫码授权），太多会把卡片撑乱。

现有四条：`douyin-review-works`、`douyin-favorites`、`douyin-video-text`、`douyin-auth`，见仓库里的 `qwen/.skill-metadata.yaml`。

## 四、怎么验证装进去了

1. 重启千问，技能页里应该出现「抖音AI工具箱」这张卡，卡片上是 metadata 里的中文标题和示例问法。
2. 对它说「抖音工具箱能干嘛」，它应该说得出查作品、查收藏、看文案这几件事。
3. 再说「看看我的抖音作品」，它应该真的调出 CLI 并返回带点赞/评论/分享/收藏的真实数字，而不是编。

第 3 步能跑通才算真装上——第 1、2 步只说明它读到了文件。
