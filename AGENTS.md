# Bili Toys 工作规则

- 维护公共素材库时，从仓库根目录运行 `.\assets_library\agent_assets.cmd --start`，按提示分批预标记并提交。未知字段填 `?`，无法识别也提交草稿并说明原因。待预标记清零后提醒用户在页面审核。
- 开发具体项目时遵循项目内的 `AGENTS.md`。公共 Skill 用 `.\agent_skill.cmd list` 查看，完整工作流用 `.\agent_skill.cmd get bili-toys` 获取。
- 项目提交以项目目录为范围，记忆保留最近 5 条进展。
