# Bili Toys

在 Windows 上用一套 Godot 引擎开发多个小游戏，共用一个本地素材库。可以直接在浏览器里管理素材，也可以让 Harness 分批识别，自己审核后再供项目检索。

## 第一次使用

1. 准备 Windows 10/11 x64、[Git for Windows](https://git-scm.com/downloads/win) 和 [uv](https://docs.astral.sh/uv/getting-started/installation/)。已有 Python 3.13 并能在终端运行 `python` 的用户也可不用 uv。
2. 在 PowerShell 中克隆仓库。默认从 Gitee 同步；打算自行推送项目时，先在 Gitee 上 Fork，再把命令中的 `SipCola` 换成自己的账号。

```powershell
git clone https://gitee.com/SipCola/bili_toys.git
cd bili_toys
.\init.cmd
```

3. 首次初始化需要联网。它会在仓库内生成快捷方式，准备 [Godot 4.8 标准版](https://github.com/godotengine/godot/releases/tag/4.8-stable)、Python 虚拟环境、媒体预览工具和 [中文 BGE 向量模型](https://huggingface.co/Xenova/bge-small-zh-v1.5)。看到 `Setup complete.` 表示初始化成功。

| 根目录快捷方式 | 原始命令 | 用途 |
| --- | --- | --- |
| 新建项目 | `create_project.cmd` | 输入项目名，复制模板，更新 Godot 名称并重置项目记忆 |
| 打开素材库 | `library.cmd` | 打开本机审核页面。使用期间保留命令行窗口，关闭窗口可停止服务 |
| 同步仓库 | `sync.cmd` | 默认先从 Gitee 拉取，成功后显示待推送的提交数，再用 `git push --progress` 推送到 Gitee 并显示各阶段进度。需要 Gitee 写入权限，拉取失败时停止 |

从 Gitee 克隆的仓库，`origin` 就是 Gitee 仓库。日常双击「同步仓库」只会同步 `origin`（Gitee），不会连接 GitHub。如需 GitHub 备份，可先运行 `git remote add github https://github.com/SipCola/bili_toys.git`（本机已配置），再运行 `git push github main`。

如果旧克隆的 `origin` 仍指向 GitHub，可在仓库根目录运行以下命令，把日常同步改到 Gitee 并保留 GitHub 为备用远程：

```powershell
git remote rename origin github
git remote add origin https://gitee.com/SipCola/bili_toys.git
git fetch origin
git branch --set-upstream-to=origin/main main
```

仓库里的 `.cmd` 脚本成功后会在原终端输出下方逐秒显示「一切正常还有3秒自动退出」「一切正常还有2秒自动退出」「一切正常还有1秒自动退出」，倒计时结束后自动退出，不会清屏或清空已有内容。出错时保留窗口，按任意键退出。素材库和本地试玩会一直运行到服务停止。脚本互相调用时只在最外层等待一次。自动化任务可在当前进程设置 `BILI_NO_PAUSE=1` 跳过等待和按键提示，原有的 `--no-pause` 参数仍然有效。

### 让 AI 创建三个快捷方式

快捷方式包含本机路径，Git 会忽略它们。首次运行 `.\init.cmd` 会自动创建三个入口。刚克隆仓库、移动文件夹或更新后发现快捷方式缺失时，在仓库根目录打开 AI 编程助手，复制下面这段话发给它。

> 请读取根目录的 AGENTS.md，在 Windows 上运行 `.\init.cmd --icons`，为我在当前仓库根目录创建「新建项目」「同步仓库」「打开素材库」三个中文快捷方式。请逐一检查目标脚本、工作目录和图标路径，确认它们都指向当前仓库，并告诉我从哪里开始新建项目。

也可以在仓库根目录手动运行 `.\init.cmd --icons`。这一步只重建图标和快捷方式，不下载引擎或模型。

## 创建第一个项目

双击「新建项目」，输入 `弹跳小球`。脚本会创建 `弹跳小球/`，已有同名目录会被保留。也可以从仓库根目录运行：

```powershell
.\create_project.cmd "弹跳小球"
.\godot\Godot.exe --editor --path ".\弹跳小球\project"
```

新项目从空白 2D 主场景开始。游戏放在 `project/`，宣传素材放在 `promo/`。把项目文件夹交给支持命令行的 AI，要求它先读项目的 `AGENTS.md`。例如：

> 给小球加入跳跃和落地反馈，用公共 Godot 验证并告诉我结果。

`agent_commit.cmd` 自动提交脚本所在项目的改动。首次提交前配置 Git 用户名和邮箱，直接读取项目里的 `agent_mem.md` 查看进展。提交示例：

```powershell
.\agent_commit.cmd --no-pause --message "调整小球跳跃，尚未运行验证"
```

提交包括项目内的新增、修改和删除，遵循 Git 忽略规则。其他项目已经暂存的改动也不会被带入。

提交成功后脚本显示一个数字编号，每个项目从 `ID=1` 开始，之后依次为 2、3、4。`agent_mem.md` 保留最近 5 条进展，按编号可查到提交说明和 Git 提交号。提交中断时按提示运行 `.\agent_commit.cmd --no-pause --recover`。

### 在项目中获取公共 Skill

新项目自带 `agent_skill.cmd`。在项目目录内运行以下命令，AI 就能从终端输出读取公共 Skill，无需直接打开上一级的 Skill 文件。

```powershell
.\agent_skill.cmd list
.\agent_skill.cmd get bili-toys
.\agent_skill.cmd get bilibili-cover
.\agent_skill.cmd get bilibili-video-script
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

## 通过 Gitee 分享 Skill

仓库内的 [Bili Toys Skill](skills/bili-toys/SKILL.md) 包含项目创建、文件夹导入、识别送审、检索与取用的操作说明。朋友可直接让 AI 读取这个文件，或把整个 [skills/bili-toys](skills/bili-toys) 目录复制到支持 Skill 的工具中。例如，Codex 用户可以复制到 `%USERPROFILE%\.codex\skills\bili-toys\`，再在新会话中使用 `$bili-toys`。只安装 Skill 不会安装程序，首次使用仍需克隆仓库并初始化。

也可以直接分享 [Gitee Skill 链接](https://gitee.com/SipCola/bili_toys/blob/main/skills/bili-toys/SKILL.md)。克隆仓库后，具体项目统一通过 `agent_skill.cmd list` 和 `agent_skill.cmd get <名称>` 获取公共 Skill；本地安装的 Skill 作为工作流入口，命令输出提供仓库中的当前版本。

> 使用 $bili-toys，在当前工作区创建「星际快递」，搜索适合起飞的音效，列出候选给我挑。

## 哪些内容会被分享

- Git 跟踪脚本、规则、Skill、项目模板，以及各项目中提交的工程和宣传素材。**复制到具体项目的素材会随项目提交。**
- 公共库的原件、预览、数据库、识别草稿、模型、虚拟环境、Godot 程序和本机快捷方式均被忽略。朋友克隆后拥有独立的空素材库。要备份个人素材库，请先关闭服务，再一起备份 `assets_library/` 下的 `assets/`、`incoming/`、`database/`、`previews/` 和 `work/`。
- 发布前检查 `git status` 和 `git ls-files`。若使用网页的 Download ZIP（Gitee 或 GitHub），解压目录没有 Git 历史，项目提交和同步功能需使用 Git 克隆的工作区。

## 常见问题

- **初始化中断**　检查网络能否访问 GitHub、Python 包源和 Hugging Face，再运行 `init.cmd`。只修复素材库时运行 `.\assets_library\setup.cmd`，只安装引擎时运行 `powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\godot\install.ps1`。
- **网页未自动打开**　复制命令行窗口中的 `http://127.0.0.1:端口/` 到浏览器。端口可能变化。
- **查不到素材**　确认已审核、筛选条件正确。必要时在「素材库管理」中重建索引。
- **识别失败**　检查 Harness 是否能读取对应类型，或在详情页手动补全资料。扫描目录时不会展开压缩包。
- **项目如何制作封面**　仅在用户提出制作需求时，在项目目录运行 `.\agent_skill.cmd get bilibili-cover` 获取公共封面规则。规则统一保存在根目录的 `skills/bilibili-cover/`，素材和成品仍放在当前项目的 `promo/` 中。
