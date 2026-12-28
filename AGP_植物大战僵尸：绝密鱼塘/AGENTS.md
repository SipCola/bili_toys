# 项目工作规则

## 日常开发

1. 直接读取本目录的 `agent_mem.md`，了解最近进展。
2. 游戏代码、场景和游戏内使用的美术、音效放在 `project/`。
3. 修改游戏后按需运行和验证，检查日志。公共引擎为 `..\godot\Godot_console.exe`，编辑器为 `..\godot\Godot.exe`，均用 `--path .\project` 指定工程。

需要检索或获取公共素材时，运行 `.\agent_assets.cmd help`。只将选定的素材复制到本项目。

需要解包、查找或复核 main.pak 原版素材时，先读 [解包提示词](tools/解包提示词.md)。解包结果仅保留在本机。若用户只要求同步仓库，无需解包。

## 宣传素材

首次发布或更新上线时，按发布规则自动生成 Toy 封面和图标。其他宣传素材仅在用户明确要求时制作或修改，放在 `promo/`。日常开发和讨论选题时不主动录制或生成素材。

- 制作或修改 B 站视频封面时，执行 `.\agent_skill.cmd get bilibili-cover` 获取公共封面规则。
- 讨论 B 站视频选题、撰写或修改视频文案时，执行 `.\agent_skill.cmd get bilibili-video-script` 获取公共选题和文案规则。

## 发布

用户决定发布、上线或对外发布时，先执行 `.\agent_skill.cmd get blilitoy-publish-rules`，遵循返回的发布规则。

## 提交与反馈

确认本项目待提交的改动或者改动任何文件后，运行 `.\agent_commit.cmd --no-pause --message "改动和实际验证结果"`。
按脚本提示完成后续操作，成功后报告业务 ID。不要手动编辑 `agent_mem.md`。
