# 方块枪手·植物守卫战

先种花，再端枪。守住三路农田的蓝色防线，击退三波共 66 只僵尸，最后一波小心巨型矿工。

[下载桌面版 v1.0.0](https://github.com/SipCola/bili_toys/releases/tag/block-gunner-v1.0.0) · [观看 32 秒宣传片](promo/videos/方块枪手·植物守卫战_B站宣传片_1080p60.mp4) · [视频封面](promo/covers/)

![种个花还发枪？！](promo/covers/方块枪手·植物守卫战-种个花还发枪-16x9.jpg)

## 开始游戏

在发布页下载对应平台的 ZIP，解压后运行。两个版本都支持键盘和鼠标，无需安装 Godot。

| 平台 | 下载包 | 启动文件 |
| --- | --- | --- |
| macOS（Apple 芯片和 Intel） | `BlockGunner-v1.0.0-macOS-universal.zip` | `方块枪手·植物守卫战.app` |
| Windows 64 位 | `BlockGunner-v1.0.0-Windows-x64.zip` | `BlockGunner.exe` |

macOS 版采用本地临时签名，未经 Apple 公证。Windows 版未签名。系统可能会显示开发者验证提示。

## 玩法

开局有 300 点阳光，刚好可以每路种一株晶刺花。也可以先种金铃花攒阳光，亲自开枪补防。战斗中按 Tab 能回到布防视角，僵尸会放慢脚步，仍会继续前进。

| 按键 | 操作 |
| --- | --- |
| 1 / 2 / 3 | 选择晶刺花、金铃花、铁叶盾 |
| 布防时左键 / 右键 | 种植 / 铲除并收回一半阳光 |
| 回车或空格 | 开始战斗 |
| WASD / Shift / 空格 | 移动 / 奔跑 / 跳跃 |
| 战斗时左键 / 右键 / R | 射击 / 瞄准 / 换弹 |
| Tab / Esc / M | 切换布防和射击 / 暂停或继续 / 切换声音 |

v1.0.0 已修正战场上三种植物的朝向，晶刺花从正面发射。宣传片录制于修正前，部分镜头中的植物朝向会有差异。

## 源码运行与验证

用 Godot 4.8 标准版打开 `project/project.godot`。在本目录可用以下命令运行自动测试。

```sh
godot --headless --path ./project --import
godot --headless --path ./project --script res://tests/defense.gd
```

桌面导出预设位于 `project/export_presets.cfg`。安装同版本的官方导出模板后，可在 macOS 上构建两个平台的程序。

```sh
mkdir -p release
godot --headless --path ./project --export-release "macOS" "$PWD/release/方块枪手·植物守卫战.app"
godot --headless --path ./project --export-release "Windows Desktop" "$PWD/release/BlockGunner.exe"
```
