# 项目工作规则

路径均相对本目录。开始时运行 `.\agent_commit.cmd --no-pause --start`。

- 游戏工程在 `project/`。直接调用公共引擎 `..\godot\Godot_console.exe`（编辑器 `..\godot\Godot.exe`），用 `--path .\project` 指定工程，按改动验证并检查日志。
- 宣传素材放在 `promo/`。制作或审查 B 站封面时先读 [封面 Skill](promo/bilibili-cover/SKILL.md)。

提交前执行 `git status --short -- .`。有无关改动时暂停并告知用户，否则运行 `.\agent_commit.cmd --no-pause "改动和验证结果"`，按提示压缩记忆并报告结果。
