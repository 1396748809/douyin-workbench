# 千问办公显示配置（`.skill-metadata.yaml`）

千问办公读技能目录时会顺带读同目录下的 `.skill-metadata.yaml`，用来渲染技能卡片上的显示名、描述和示例问法。没有这个文件技能照样能跑，只是卡片上是原始的 `name` 和一行 description。

## 它长什么样

```yaml
examples:
  - id: douyin-my-works
    title:
      zh: 看看我最近发了什么
      en: My Recent Douyin Videos
      zh-TW: 看看我最近發了什麼
      zh-HK: 睇下我最近出咗咩
      ja: 最近の投稿を見る
      pt-BR: Meus vídeos recentes
    description:
      zh: 列出你自己最近发布的作品，条数与标题原样返回，取不到的写「未取到」
      en: List your most recent Douyin videos, returning the real count and titles...
    prompt:
      zh: |-
        用 douyin 连接器列出我最近发过什么：
        1. 先调 dy_works，count 填 10
        2. 把真实返回的条数和标题原样列出来，别补没返回的字段
        3. 如果 ItemIds 是空的、FilterReason 是 block_douyin_connector_privacy_video，
           就直说「被隐私过滤」，不要说我账号有问题
```

三处结构要点：

- **`title` / `description` / `prompt` 三个字段都要六套语言**：`zh`、`en`、`zh-TW`、`zh-HK`、`ja`、`pt-BR`。少写不会报错，那个语言界面就回落成英文。
- **`prompt` 用 `|-` 保留换行**，多行提示词写成编号列表，别写成一整段。
- **一个 `example` 对应一个可点的示例入口**，四个左右覆盖主流程就够，太多会把卡片撑乱。

示例问法**只能指向真实存在的 7 个工具**（`dy_help`、`dy_run`、`dy_auth`、`dy_works`、`dy_text`、`dy_favorites`、`dy_self`）。早期版本写过 `dy_search`、`dy_publish`——这两个工具没有对应命令，点了只会报错，已全部删掉。

## 怎么生成

千问办公自带一个叫 `create-skill` 技能，专门干这件事：跟它说「我要给 XX 技能写 metadata」，它会按上面的结构产出六语言版本。手写也行，注意 YAML 缩进——`title` 下面那层 `zh:`/`en:` 要缩两格，`prompt` 的多行内容缩四格。

## 放在哪

和 `SKILL.md` 同一个目录：

```
%USERPROFILE%\.qwenworkcn\v2\1\identities\<身份id>\skills\douyin-workbench\
    SKILL.md
    .skill-metadata.yaml
```

放完刷新技能页生效，不用重启客户端（只有 `mcp.json` 改动才需要重启）。
