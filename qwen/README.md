# 千问办公显示配置（`.skill-metadata.yaml`）

千问办公读技能目录时会顺带读同目录下的 `.skill-metadata.yaml`，用来渲染技能卡片上的显示名、描述示例问法。没有这个文件技能照样能跑，只是卡片上是原始的 `name` 和一行 description。

## 它长什么样

```yaml
examples:
  - id: douyin-find-topics
    title:
      zh: 搜抖音选题
      en: Find Douyin Topics
      zh-TW: 搜抖音選題
      zh-HK: 搵抖音選題
      ja: Douyin のお題を探す
      pt-BR: Buscar pautas no Douyin
    description:
      zh: 用关键词搜抖音选题，返回真实条数与标题，并说明这是搜索结果样本
      en: Search Douyin topics by keyword, return the real hit count and titles...
    prompt:
      zh: |-
        用 douyin 连接器帮我搜一下「AI 办公」这个方向的选题，返回 20 条。
        1. 先调 dy_search，把真实返回的条数和标题原样列出来
        2. 数字必须带口径，说明这是搜索结果样本，不是全站样本
        ...
```

三处结构要点：

- **`title` / `description` / `prompt` 三个字段都要六套语言**：`zh`、`en`、`zh-TW`、`zh-HK`、`ja`、`pt-BR`。少写不会报错，那个语言界面就回落成英文。
- **`prompt` 用 `|-` 保留换行**，多行提示词写成编号列表，别写成一整段。
- **一个 `example` 对应一个可点的示例入口**，不是越多越好——四个左右覆盖主流程就够，太多会把卡片撑乱。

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
