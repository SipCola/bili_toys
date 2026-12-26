# Bili Toys 工作规则

- 维护公共素材库时，从仓库根目录运行 `.\assets_library\agent_assets.cmd --start`，按提示分批预标记并提交。未知字段填 `?`，无法识别也提交草稿并说明原因。待预标记清零后提醒用户在页面审核。
- 开发具体项目时遵循项目内的 `AGENTS.md`。公共 Skill 用 `.\agent_skill.cmd list` 查看，完整工作流用 `.\agent_skill.cmd get bili-toys` 获取。
- 多 Agent 提交需明确 Agent、任务标识和文件范围。同一文件的混合改动先协调；项目脚本只提交指定文件并保留最新 5 条可追溯进展。
