# 审查说明

本仓库只有 markdown 和 JSON，审的是 skill 的指令。

## 必查

- 改了某个 skill 的行为时，下面三处要在同一个改动里同步，漏了哪一处就逐个点名，报 Important：
  - 该插件 `plugins/<插件>/.claude-plugin/plugin.json` 的 `version` 和 `description`
  - `.claude-plugin/marketplace.json` 里该插件的 `description`
  - 四份 README：`README.md`、`README.en.md`、`README.ja.md`、`README.zh-Hant.md`

## Important 还包括

- skill 的指令互相矛盾，或和它引用的文件、别的 skill 对不上。
- 命令、路径、frontmatter 字段名在仓库里或 Claude Code 官方文档里查不到。

## 不报

- 措辞、标点、排版。
- 让 skill 写得更详细、多加步骤、多加例子的建议。
- 四份 README 之间的翻译用词差异。
