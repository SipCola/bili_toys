# 项目工作规则

在 macOS 上，下面的 `.\名称.cmd` 对应 `./名称.command`。参数和运行目录相同。引擎使用 `../godot/godot`，可按顺序运行以下命令检查工程。

```sh
../godot/godot --headless --path ./project --import
../godot/godot --headless --path ./project --script "$PWD/../godot/check.gd"
../godot/godot --headless --path ./project --quit-after 3
```

## 日常开发

1. 直接读取本目录的 `agent_mem.md`，了解最近进展。
2. 游戏代码、场景和游戏内使用的美术、音效放在 `project/`。
3. 修改游戏后按需运行和验证，检查日志。公共引擎为 `..\godot\Godot_console.exe`，编辑器为 `..\godot\Godot.exe`，均用 `--path .\project` 指定工程。

需要检索或获取公共素材时，运行 `.\agent_assets.cmd help`。只将选定的素材复制到本项目。

## 宣传素材

首次发布或更新上线时，按发布规则自动生成 Toy 封面和图标。其他宣传素材仅在用户明确要求时制作或修改，放在 `promo/`。日常开发和讨论选题时不主动录制或生成素材。制作或修改 B 站视频封面时，执行 `.\agent_skill.cmd get bilibili-cover` 获取公共封面规则。

## 发布

用户决定发布、上线或对外发布时，先执行 `.\agent_skill.cmd get blilitoy-publish-rules`，遵循返回的发布规则。

## 提交与反馈

1. 提交前用 `git status --short -- .` 查看本项目的改动。
2. 运行 `.\agent_commit.cmd --no-pause --message "改动和实际验证结果"`。不要手动编辑 `agent_mem.md`。
3. 收到「待压缩」提示时，立即重读 `agent_mem.md`，将压缩区原摘要与实时区前 25 条合并为 400 字以内的单行累计摘要，执行 `.\agent_commit.cmd --no-pause --compress "累计摘要"`。满 30 条的当次提交就要完成压缩，保留最新 5 条，不重复提交业务改动。
4. 压缩范围为 `0-y`，y 为已压缩的最大 ID，实时区从 y+1 连续递增。若上次压缩中断，先补完压缩。成功后报告原业务 ID，失败时按提示处理。
