# 发条农庄 · 星穗谷　6.2 画境

**Gitee 源码版**　基于 [GitHub 8173d63](https://github.com/EasonTechno/pastoral-create/tree/8173d632010da4c2a35838ac9a682caa00aaa7d5)。本仓库包含游戏、服务端、测试和工具的源码。大型二进制素材与演示视频按需从固定版本获取。

在仓库根目录运行 `python3 tools/fetch_assets.py` 补齐并校验游戏素材，再用 Godot 4.4.1 导入 `godot/project.godot`。可加 `--docs` 获取文档插图与视频。若已有完整上游目录，使用 `--from-dir 路径` 可离线复制缺失素材。脚本不会覆盖已修改的文件。自有代码采用 [GPL-3.0-only](LICENSE)，素材与第三方声明见文末。

[![发条农庄主界面，玻璃风车房与黄铜云梭](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v6/cover.png)](https://github.com/EasonTechno/pastoral-create/releases/tag/v6.2.0)

**把收割机开进自己种的麦田。** 给履带车接一排机架，前面装收割头，后面装喷头。田边的风力面包房正等着第一袋小麦。想给星港留点粮，就让感应箱在仓库见底前停下石磨。

[下载 6.2 正式版](https://github.com/EasonTechno/pastoral-create/releases/tag/v6.2.0) · [更新说明](docs/v62/CHANGELOG.md) · [操作与存档](godot/README.md) · [5.0 稳定版](https://github.com/EasonTechno/pastoral-create/releases/tag/v5.0.0)

## 今天想画什么

试试「设置 → 材质 → 试色册」。去「总览 → 四季画会」挑一张画题，等下个季节再用「今昔复拍」回到原机位。也可以去「风车乐坊」听一听邻居送来的谱子。[画会和乐坊操作指南](docs/v62/guide.md)

| 水彩 · 雨后花笺 | 版画 · 靛青套色 |
| --- | --- |
| ![冷压纸和湿画法](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v62/wash.webp) | ![木刻刀痕与套色](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v62/relief.webp) |
| 油画 · 向日厚彩 | 今昔复拍 · 左右拖动比对 |
| ![油画厚涂](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v62/oil.webp) | ![在同一机位比较两次拍摄](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v62/then_now.webp) |
| 四季画会 | 风车乐坊 |
| ![画会日题](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v62/exhibit.webp) | ![齿轮与音钉](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v62/music.webp) |

## 第一次来，先收一垄麦

定居时保留「首日跟学」，跟着麦田和底栏上的金圈走。**老存档从「总览 → 星穗学堂」进，电脑按 F10。** 学堂里有 [90 课、557 步](docs/v62/guide.md)。搜「面粉」可以学会烤第一块面包，再试着把石磨接上风帆。

| 第一次收麦 | 星穗学堂 |
| --- | --- |
| ![实景麦穗指引](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v61/first.webp) | ![跟学与查课](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v61/class.webp) |
| 麦田里的问候 | 集市主厨 |
| ![角色挥手](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v61/greeting.webp) | ![主厨的木勺与围裙](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v61/chef.webp) |

## 在农庄里找一件想做的事

点「总览 → 万象图鉴」或按 F1，搜索品种、居民或机器的名字。选中条目就能进入对应玩法。新农庄里还没开放的功能会显示旅程条件。

[第一次育种和远行](docs/v6/atlas.md) · [工业专机与多关节机架](docs/v6/foundry.md) · [居民故事和节庆](docs/v6/social.md) · [野生观察和水族展](docs/v6/fauna.md) · [逐条查阅 3,017 项内容](docs/v6/catalog.csv)

| 正午的谷仓 | 入夜的星穗谷 |
| --- | --- |
| ![正交视角的麦田与风车](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v6/grove-day.png) | ![夜间玻璃和灯笼](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v6/grove-night.png) |
| 万象图鉴 | 十二奇境 |
| ![从游戏索引打开各玩法](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v61/registry.webp) | ![十二处可以落地的目的地](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v61/routes.webp) |

## 选一个平台

| 平台 | 安装文件 | 说明 |
| --- | --- | --- |
| Android | [APK](https://github.com/EasonTechno/pastoral-create/releases/download/v6.2.0/Pastoral-Create-6.2.0-Android.apk) | 横屏触控，支持 ARM64、ARMv7、x86-64 |
| Windows | [x86-64 ZIP](https://github.com/EasonTechno/pastoral-create/releases/download/v6.2.0/Pastoral-Create-6.2.0-Windows-x86_64.zip) | 解压后运行 EXE |
| Linux | [x86-64 ZIP](https://github.com/EasonTechno/pastoral-create/releases/download/v6.2.0/Pastoral-Create-6.2.0-Linux-x86_64.zip) | 解压后运行 .x86_64 文件 |
| macOS | [Universal ZIP](https://github.com/EasonTechno/pastoral-create/releases/download/v6.2.0/Pastoral-Create-6.2.0-macOS-universal.zip) | Apple Silicon 与 Intel，临时签名，未经 Apple 公证 |
| 自建联机 | [星穗谷服务端](https://github.com/EasonTechno/pastoral-create/releases/download/v6.2.0/Pastoral-Valley-Server-6.2.0.zip) | 含 Linux x86-64 常驻引擎，另需 Node.js 22+ |

[文件校验值](https://github.com/EasonTechno/pastoral-create/releases/download/v6.2.0/SHA256SUMS) · [版本测试记录](docs/v62/validation.md)

**安卓先保留旧版。** 6.2 使用独立签名和包名，可与 6.1 共存。请按[旧档迁移](godot/README.md#旧档迁移)通过自建服务器转移农庄。电脑沿用原生版存档目录，升级前请备份。

## 第一座农庄

![第六日的农庄，横屏操作界面](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v6/fields.png)

主画面默认可以自由拖动正交镜头。点成熟作物收割，点土格播种，长按后沿着一垄滑动。按「框选」可以一次打理一片。喜欢亲自走进田里时，在总览里切换到角色漫游。

| 想试什么 | 从哪里开始 |
| --- | --- |
| [在地面组装机器](docs/v6/works.md) | 点「建造」或按 X。先把巡田风车放在麦垄之间。 |
| [第一次轮作和授粉](docs/v6/seasons.md) | 总览 → 农庄 → 四季农事。开局就能用。先放蜂，再手摘。 |
| [听河岸的故事](docs/v6/neighbors.md) | 收获三株，打开河谷邻里。点人物卡寻找今天的去处。 |
| [给家里点灯](docs/v6/chronicle.md) | 总览 → 小镇 → 山谷共建。把三份小麦交给钟楼。 |
| [让离合器看懂日落](docs/v6/rivet.md) | 总览 → 工坊 → 发条谱。打开「日照离合器」，点试运行。 |
| [到云鲸星建港](docs/v6/cosmos.md) | 旅程第五站开放星际聚落。先为麦灯星准备木材、面包和赤铜。 |
| [把世界留给朋友](valley-server/README.zh.md) | 联机大厅提供临时房间和常驻农庄。使用同版本自建服务，最多八人。 |

| 田野巡游车 | 钟楼星盘 |
| --- | --- |
| ![驾驶履带收割车](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v6/crawler.png) | ![随工程点亮的星盘](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v6/spire.png) |
| 游丝号改造 | 云鲸星港 |
| ![船舱和发条结构](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v6/ship.png) | ![在云鲸星建造温室](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v6/whale.png) |

## 从一张图纸到一座工厂

![大地机械的巡田风车](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v6/factory.png)

七张预制图纸可以随意拆改。把石磨前的直轴换成离合器，接到一只感应箱。给转台加上装卸货钩，再让两路传送带分走原料。现场点选部件就能查看动力、负载和库存。框选整套机构即可收藏、旋转、镜像，或带到另一颗星球。

原有的 [12 × 8 机械工坊](docs/v5/blueprints.md) 仍可用 K 打开。大地机械可以读取三个工坊图纸槽。P 翻发明图鉴，Y 铺田间轨道，N 打开河畔小镇。[模组工坊](docs/valley/mods/README.md) 支持改作物、配方、委托和事件脚本。

## 从源码运行

主分支使用 Godot 4.4.1。用编辑器导入 [godot/project.godot](godot/project.godot)，或在仓库根目录运行下列命令。

```sh
godot --headless --path godot --import
godot --path godot
```

准备好 Node.js 22+ 后，运行 `sh tools/test-valley.sh` 验证玩法、存档、触控和联机。[开发与导出说明](godot/README.md)列出了各模块入口、各端打包步骤和第三方声明。

[原 HTML 版存档分支](https://github.com/EasonTechno/pastoral-create/tree/archive/html-v2) · [Godot 3.3.1 分支](https://github.com/EasonTechno/pastoral-create/tree/godot/valley)

## 许可范围

Copyright © 2026 EasonZYC (EasonTechno)

发条农庄 · 星穗谷 中作者享有著作权的原创程序代码采用 [GNU 通用公共许可证第 3 版](LICENSE)（`GPL-3.0-only`）。程序按原样提供，不附带任何担保。复制、修改和分发时请遵守许可证全文。

第三方代码、库与资源依各自许可使用，保留原作者的声明。参见[Godot 与字体](godot/notices/)及 [ws](valley-server/vendor/ws/LICENSE)。美术、音频、字体、标志、截图及其他非代码素材不在上述代码授权范围内，请按各素材的授权使用。
