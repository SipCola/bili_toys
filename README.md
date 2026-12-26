# Bili Toys

在 Windows 上用一套 Godot 引擎开发多个小游戏，共用一个本地素材库。可以直接在浏览器里管理素材，也可以让 Harness 分批识别，自己审核后再供项目检索。

## 第一次使用

1. 准备 Windows 10/11 x64、[Git for Windows](https://git-scm.com/downloads/win) 和 [uv](https://docs.astral.sh/uv/getting-started/installation/)。已有 Python 3.13 并能在终端运行 `python` 的用户也可不用 uv。
2. 在 PowerShell 中克隆仓库。打算自行推送项目时，先在 GitHub 上 Fork，再把命令中的 `SipCola` 换成自己的账号。

```powershell
git clone https://github.com/SipCola/bili_toys.git
cd bili_toys
.\init.cmd
```

3. 首次初始化需要联网。它会在仓库内生成快捷方式，准备 [Godot 4.8 标准版](https://github.com/godotengine/godot/releases/tag/4.8-stable)、Python 虚拟环境、媒体预览工具和 [中文 BGE 向量模型](https://huggingface.co/Xenova/bge-small-zh-v1.5)。看到 `Setup complete.` 后即可关闭窗口。

| 根目录快捷方式 | 原始命令 | 用途 |
| --- | --- | --- |
| 新建项目 | `create_project.cmd` | 输入项目名，复制模板，更新 Godot 名称并重置项目记忆 |
| 打开素材库 | `library.cmd` | 打开本机审核页面。使用期间保留命令行窗口，关闭窗口可停止服务 |
| 同步仓库 | `sync.cmd` | 手动执行 `git pull` 和 `git push`。需要远程写入权限，拉取失败时停止 |

快捷方式包含本机路径。移动仓库后，运行 `.\init.cmd --icons` 重建图标和快捷方式。这一步不下载引擎和模型。

## 创建第一个项目

双击「新建项目」，输入 `弹跳小球`。脚本会创建 `弹跳小球/`，已有同名目录会被保留。也可以从仓库根目录运行：

```powershell
.\create_project.cmd "弹跳小球"
.\godot\Godot.exe --editor --path ".\弹跳小球\project"
```

新项目从空白 2D 主场景开始。游戏放在 `project/`，宣传素材放在 `promo/`。把项目文件夹交给支持命令行的 AI，要求它先读项目的 `AGENTS.md`。例如：

> 给小球加入跳跃和落地反馈，用公共 Godot 验证并告诉我结果。

`agent_commit.cmd` 仅提交当前 Agent 明确指定的文件。首次提交前配置 Git 用户名和邮箱，在项目目录为 Agent 和任务各生成一个 UUID，重试时复用相同标识。

```powershell
$agentId = [guid]::NewGuid().ToString()
$taskId = [guid]::NewGuid().ToString()
.\agent_commit.cmd --no-pause --start
.\agent_commit.cmd --no-pause --agent $agentId --task $taskId --message "调整小球跳跃，尚未运行验证" --files "project/main.gd"
```

`--files` 放在最后，可列多个相对项目目录的具体文件，支持新增和已跟踪的删除项，不接受目录。脚本不会提交未列出的业务文件。多个 Agent 同时修改同一文件时，文件列表无法区分行的归属，需先协调或采用独立 Git worktree。

记忆由脚本管理，不再累计压缩。`agent_mem.md` 保留最新 5 条 JSON 记录，每条包含唯一 UUID `id`、调用者提供的 `agent_id` 和 `task_id`、业务提交号 `commit`、时间、说明和文件列表。旧格式首次提交时迁移，无法确定的历史 Agent、任务标记为 `unknown`，更早记录可从 Git 历史查阅。

脚本先提交指定文件，再单独提交记忆，输出两个提交号，避免提交号的自引用。使用仓库共享锁串行执行脚本提交，锁忙时稍后重试。记忆失败或进程中断时，运行 `.\agent_commit.cmd --no-pause --recover`，脚本根据业务提交中的记录 ID 恢复，无需重复提交业务文件。未提交成功则清除恢复标记并要求核对后重试。恢复信息只存在本地。不要同时使用其他 Git 写操作绕过这把锁。无改动时不新增记忆。

### 在项目中获取公共 Skill

新项目自带 `agent_skill.cmd`。在项目目录内运行以下命令，AI 就能从终端输出读取公共 Skill，无需直接打开上一级的 Skill 文件。

```powershell
.\agent_skill.cmd list
.\agent_skill.cmd get bili-toys
.\agent_skill.cmd get bilibili-cover
.\agent_skill.cmd get blilitoy-publish-rules
```

`list` 显示可用 Skill 的名称和用途，`get <名称>` 输出正文、源文件位置及相对参考文件的路径基准。根据任务按需获取，发布项目时先获取 `blilitoy-publish-rules`。仓库根目录也支持相同命令。

项目入口调用上一级仓库的公共脚本，Harness 仍需获得该公共目录的访问权限。仅上传单个项目文件夹到云端无法调用本机的公共 Skill。参考文件或附带脚本需要按输出位置另行读取或运行，`get` 不会自动执行它们。

## 批量导入和审核

1. 打开素材库，点击「导入文件夹」或把**多个文件夹和文件一起拖入页面**。窗口按后缀自动统计图片、视频、音效、音乐和模型。确认后点击「开始导入」。WAV、OGG、OPUS 默认归为音效，MP3、FLAC、M4A、AAC、WMA 默认归为音乐。音频用途不能仅凭后缀确定，可在导入时批量调整或在审核时逐条修改。
2. 导入会递归扫描子目录，跳过空文件、不支持的扩展名、点号开头的文件和目录、常见缓存目录等。相同内容只收录一次。按内容去重，因此同名但内容不同的素材可以同时保留。**不会删除或改名你的源文件。** 跳过整棵目录时计为一项。
3. 导入完成后点击「复制提示词」，发给在仓库根目录工作的 Harness。提示词包含自动生成的 `assets_library/work/task.md` 绝对路径。中断后可再次发送，已提交的草稿不会重新排队。也可直接输入以下提示词。

> 请按根目录 AGENTS.md 维护公共素材库，分批识别所有待处理素材并提交草稿。无法查看或试听的条目注明原因，留给我审核。

4. 待预标记清零后点击「进入审核模式」。黄色字段表示需要检查。名称和内容说明必须补全才能通过，其他字段可留空，独立的 `?` 会在入库时忽略。按 A 不通过、S 跳过、D 通过、空格播放或暂停、Ctrl+Z 撤销上一步、Esc 退出。输入时使用按钮操作。跳过的素材留在待审核队列，未通过的单独保留，可修改、重新识别或移入回收站。音视频默认自动播放，侧栏和卡片顶部的开关全库通用。若浏览器限制自动播放，点击播放即可。
5. 已审核的副本按 `名称[内容说明]＜情绪，标签1，标签2＞时间.扩展名` 命名。到「已入库」用自然语言、类型和标签搜索。

素材识别使用你选择的 Harness 的媒体能力。检索使用本地模型，只对已审核的**文字描述、情绪与标签**计算向量。是否将原件或预览发给外部模型由 Harness 的配置决定。

### 命令行示例

从仓库根目录运行，按实际情况替换路径。`add` 同时接受文件和目录，处理完会列出新增、重复、跳过和失败项。

```powershell
.\assets_library\agent_assets.cmd add "D:\素材\音效" "D:\素材\场景" "D:\下载\封面.png"
.\assets_library\agent_assets.cmd stats
.\assets_library\agent_assets.cmd --start
```

在具体项目内获取已通过审核的素材。`search` 默认最多返回 5 条，示例 ID 要替换为实际结果。

```powershell
cd ".\弹跳小球"
.\agent_assets.cmd search "金币碰撞的清脆声" --type audio --unused
.\agent_assets.cmd info A000001
.\agent_assets.cmd get A000001 --target project/audio
```

`get` 创建独立副本，记录项目使用情况，只允许写入当前项目的 `project/` 或 `promo/`，不会覆盖内容不同的同名文件。

## 通过 GitHub 分享 Skill

仓库内的 [Bili Toys Skill](skills/bili-toys/SKILL.md) 包含项目创建、文件夹导入、识别送审、检索与取用的操作说明。朋友可直接让 AI 读取这个文件，或把整个 [skills/bili-toys](skills/bili-toys) 目录复制到支持 Skill 的工具中。例如，Codex 用户可以复制到 `%USERPROFILE%\.codex\skills\bili-toys\`，再在新会话中使用 `$bili-toys`。只安装 Skill 不会安装程序，首次使用仍需克隆仓库并初始化。

也可以直接分享 [GitHub Skill 链接](https://github.com/SipCola/bili_toys/blob/main/skills/bili-toys/SKILL.md)。克隆仓库后，具体项目统一通过 `agent_skill.cmd list` 和 `agent_skill.cmd get <名称>` 获取公共 Skill；本地安装的 Skill 作为工作流入口，命令输出提供仓库中的当前版本。

> 使用 $bili-toys，在当前工作区创建「星际快递」，搜索适合起飞的音效，列出候选给我挑。

## 哪些内容会被分享

- Git 跟踪脚本、规则、Skill、项目模板，以及各项目中提交的工程和宣传素材。**复制到具体项目的素材会随项目提交。**
- 公共库的原件、预览、数据库、识别草稿、模型、虚拟环境、Godot 程序和本机快捷方式均被忽略。朋友克隆后拥有独立的空素材库。要备份个人素材库，请先关闭服务，再一起备份 `assets_library/` 下的 `assets/`、`incoming/`、`database/`、`previews/` 和 `work/`。
- 发布前检查 `git status` 和 `git ls-files`。若使用 GitHub 的 Download ZIP，解压目录没有 Git 历史，项目提交和同步功能需使用 Git 克隆的工作区。

## 常见问题

- **初始化中断**　检查网络能否访问 GitHub、Python 包源和 Hugging Face，再运行 `init.cmd`。只修复素材库时运行 `.\assets_library\setup.cmd`，只安装引擎时运行 `powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\godot\install.ps1`。
- **网页未自动打开**　复制命令行窗口中的 `http://127.0.0.1:端口/` 到浏览器。端口可能变化。
- **查不到素材**　确认已审核、筛选条件正确。必要时在「素材库管理」中重建索引。
- **识别失败**　检查 Harness 是否能读取对应类型，或在详情页手动补全资料。扫描目录时不会展开压缩包。
- **项目如何制作封面**　仅在用户提出制作需求时，在项目目录运行 `.\agent_skill.cmd get bilibili-cover` 获取公共封面规则。规则统一保存在根目录的 `skills/bilibili-cover/`，素材和成品仍放在当前项目的 `promo/` 中。
