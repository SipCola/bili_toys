# 项目工作规则

## 日常开发

1. 在本目录运行 `.\agent_commit.cmd --no-pause --start`，查看项目记忆和已有改动。
   为当前 Agent 和当前任务各生成一个 UUID，分别作为稳定的 `agent_id` 和 `task_id`，重试时复用。同一文件的并发修改需先协调或使用独立 worktree，文件列表不能区分文件内不同 Agent 的修改。
2. 游戏代码、场景和游戏内使用的美术、音效放在 `project/`。
3. 修改游戏后按需运行和验证，检查日志。公共引擎为 `..\godot\Godot_console.exe`，编辑器为 `..\godot\Godot.exe`，均用 `--path .\project` 指定工程。

需要检索或获取公共素材时，运行 `.\agent_assets.cmd help`。只将选定的素材复制到本项目。

## 宣传素材（仅按用户要求）

仅当用户明确要求制作或修改宣传视频、图片、音频或封面时，才使用 `promo/`，只处理点名的素材。日常开发和讨论选题时不主动录制或生成素材。制作或修改 B 站封面时，执行 `.\agent_skill.cmd get bilibili-cover` 获取公共封面规则。

## 发布

公共 Skill 通过 `.\agent_skill.cmd list` 查看，使用 `.\agent_skill.cmd get <名称>` 获取。用户决定发布、上线或对外发布时，先执行 `.\agent_skill.cmd get blilitoy-publish-rules`，遵循返回的发布规则。

## 提交与反馈

1. 修改完成后核对 `git status --short -- .` 和指定文件的差异，仅列出当前 Agent 负责的具体文件。文件有混合改动时先协调，不提交其他 Agent 的内容。
2. 运行 `.\agent_commit.cmd --no-pause --agent <agent_id> --task <task_id> --message "改动和实际验证结果" --files "project/main.gd" "其他文件"`。文件相对本目录，包含新增和删除项，不接受目录；`--files` 必须放最后。不要手动编辑 `agent_mem.md`。
3. 脚本先提交指定文件，再单独提交带 `id`、`agent_id`、`task_id` 和业务提交号的记忆，仅保留最新 5 条。报告业务和记忆提交号。记忆失败时执行 `.\agent_commit.cmd --no-pause --recover`，不要重复业务提交。无改动时不增加记录。
