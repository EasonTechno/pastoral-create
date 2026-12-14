# 发条农庄 · 星穗谷

[![夕阳下的风车、麦田和黄铜云梭](docs/v5/cover.png)](https://github.com/EasonTechno/pastoral-create/releases/tag/v5.0.0)

**一座可以自己发明机器的农庄。** 早晨收麦子，中午给水轮接上磨坊。入夜前，把烤炉的开关交给两个感应箱。等月亮升起来，面粉也攒够了，第一炉面包才开始转。

[下载 5.0.0 正式版](https://github.com/EasonTechno/pastoral-create/releases/tag/v5.0.0) · [桥叔的六张图纸](docs/v5/blueprints.md) · [游玩手册与存档迁移](godot/README.md) · [更新说明](docs/v5/CHANGELOG.md)

## 选一个平台

| 平台 | 安装文件 | 说明 |
| --- | --- | --- |
| Android | [APK](https://github.com/EasonTechno/pastoral-create/releases/download/v5.0.0/Pastoral-Create-5.0.0-Android.apk) | 横屏触控，支持 ARM64、ARMv7、x86-64 |
| Windows | [x86-64 ZIP](https://github.com/EasonTechno/pastoral-create/releases/download/v5.0.0/Pastoral-Create-5.0.0-Windows-x86_64.zip) | 解压后运行 EXE |
| Linux | [x86-64 ZIP](https://github.com/EasonTechno/pastoral-create/releases/download/v5.0.0/Pastoral-Create-5.0.0-Linux-x86_64.zip) | 解压后运行 .x86_64 文件 |
| macOS | [Universal ZIP](https://github.com/EasonTechno/pastoral-create/releases/download/v5.0.0/Pastoral-Create-5.0.0-macOS-universal.zip) | Apple Silicon 与 Intel，临时签名，未经 Apple 公证 |
| 自建联机 | [星穗谷服务端](https://github.com/EasonTechno/pastoral-create/releases/download/v5.0.0/Pastoral-Valley-Server-5.0.0.zip) | Node.js 22+，单人游玩无需安装 |

[文件校验值](https://github.com/EasonTechno/pastoral-create/releases/download/v5.0.0/SHA256SUMS) · [版本测试记录](docs/v5/verification.md)

**安卓旧玩家请先保留原应用。** 5.0 用独立包名，能和 3.x 同时安装。用旧版上传云档，在新版连接同一台自建服务器，用同一账号读取。先确认目标槽位可以覆盖。桌面原生版沿用原存档目录，请先备份。网页版存档无法直接读取。

## 第一块麦田

![星穗谷的正交经营视角](docs/v5/garden.png)

默认是自由的正交经营视角。拖动地图，双指缩放，轻点作物即可收获。长按再沿田埂划过，或者点「框选」一次照料整片田。想散步时，新建农庄也能选角色漫游。

**第一天就能造机器。** 收几株小麦，点右上角「机械」，再打开「图纸」试装「河岸面包房」。看看上方的磨粉机、下方的烤炉和最右边的铜铃。断开烤炉前的离合器，听听哪一件还在响。

![正在运转的河岸面包房](docs/v5/mill.png)

工坊有 12 × 8 格和 24 种零件。小齿轮带大齿轮可以反转减速，让一只水轮也带得动冲床。把两只感应箱串联或并联，给滚筒插上不同的铜钉，机器就有了自己的工作条件与节拍。随时点零件查看转速、负载和故障。

想从一个小机关开始，可以打开[桥叔的图纸夹](docs/v5/blueprints.md)。复制一行 `PC5-` 代码，在「总览 → 发明图鉴 → 图纸交换」校验，存入空槽后回工坊装配。图纸只携带设计。工坊会消耗你背包里的材料，离开工坊前也可以按暂停。

## 从风车下出发

| [田间轨道](docs/v5/rail.png) | [河畔小镇](docs/v5/district.png) |
| --- | --- |
| ![沿田埂铺设小车路线](docs/v5/rail.png) | ![小镇的七个站点](docs/v5/district.png) |
| 牵引轮驱动小车，沿途割麦、播种、浇水。换一下车厢顺序，看看同一块田发生什么。 | 赶集、赴约、挖矿、育种。在磨坊和面包坊之间排一趟车，沿路把小麦换成面包。 |

![云梭船坞与十格双层甲板](docs/v5/airship.png)

到了第五站，打开「云梭船坞」。让卷簧舱挨着蒸汽机，把玻璃暖房搬到上层。看着偏载刻度调整甲板，再带上粮食去风筝浅滩。六条航线的尽头是星穗摇篮。

## 一起造

- [联机与云档](valley-server/README.zh.md)支持最多八人同房、三个手动云档位。房主运行农庄，朋友可分头耕田、装机器和规划铁路。房主离开后房间关闭。
- [模组指南与示例](docs/valley/mods/README.md)介绍怎样添加作物、配方和委托。启用的内容随新农庄保存。
- 电脑按 `K` 进工坊、`P` 翻图鉴、`Y` 铺轨、`N` 进小镇。工坊里用 `R` 转向、空格启停、`Ctrl+Z` 撤销。

## 从源码运行

主分支使用 Godot 4.4.1。用编辑器导入 [godot/project.godot](godot/project.godot)，或在仓库根目录运行下列命令。

```sh
godot --headless --path godot --import
godot --path godot
```

准备好 Node.js 22+ 后，运行 `sh tools/test-valley.sh` 验证玩法、存档、触控和联机。[开发与导出说明](godot/README.md)列出了各模块入口、各端打包步骤和第三方声明。

[原 HTML 版存档分支](https://github.com/EasonTechno/pastoral-create/tree/archive/html-v2) · [Godot 3.3.1 分支](https://github.com/EasonTechno/pastoral-create/tree/godot/valley)
