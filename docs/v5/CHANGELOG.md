## 发条农庄 · 星穗谷 5.0.0

春天的第一天，你可以把水轮接上磨粉机。给传动轴加一只感应箱，就能让它在面粉架装满时停下。把同一根轴分成两路，一路送面粉，一路带动铜铃。到了冬天，那些齿轮还可以跟着你的木船飞向星穗摇篮。

![星穗谷的第一天](https://raw.githubusercontent.com/EasonTechno/pastoral-create/v5.0.0/docs/v5/garden.png)

### 前十分钟

1. 新建「正交经营」农庄。拖动地图，轻点金色麦穗，或长按后沿着一整行划过。
2. 点「机械 → 图纸」，试装「河岸面包房」。把烤炉前的离合器断开，观察面粉和面包的变化。机器会消耗背包原料，退出工坊前可点暂停。
3. 翻开[桥叔的图纸夹](https://github.com/EasonTechno/pastoral-create/blob/v5.0.0/docs/v5/blueprints.md)，挑一张喜欢的机器。复制 PC5 代码到「总览 → 发明图鉴 → 图纸交换」，校验后存入空槽。先收藏自己的设计，再替换图板。

### 可以造什么

- **机械工坊**有 12 × 8 格和 24 种零件。齿轮齿数决定传动比，发条能蓄能，回路转速不合会卡齿。可以框选、旋转、镜像、盖印，或撤销最近的装配。
- **自动化**支持八种感应条件、串并联、取反和八拍铜钉滚筒。试车场提供三道常驻题和一道按游戏日更新的题目，每题检查四组工况。发明展柜有十枚奖章。
- **田间轨道**最多铺设 96 节，由牵引轮驱动。选配三节车厢，用不同的顺序收割、播种、浇水或演奏。
- **河畔小镇**有七个站点、三种货运班次和四位按天气与时间出行的居民。建设矿井、培育种子，或排出从麦田到面包坊的路线。
- **云梭船坞**提供两层十格甲板和八种舱件。推力、升力、重心与相邻舱室会影响航行。顺着六条航线，从风筝浅滩飞向星穗摇篮。
- **多人共建**支持最多八人同房，房主模拟农庄。自建服务提供账号、三个云档位和房间转发，房主下线后房间结束。

### 安装前请读

在下方 Assets 下载平台对应的 APK 或 ZIP。服务端为可选项，单人可离线游玩。校验文件为 SHA256SUMS。

- **Android 请保留旧版。** 5.0 独立包名为 `com.clockwork.farm5`，与原生 3.x 可并排安装。先用旧版上传云档，再用 5.0 在同一服务器、同一账号读取。读取会写入本机同编号槽位。确认迁移成功前不要卸载旧版。
- **桌面端先备份 PastoralValley。** Windows 包没有发行商签名。macOS 包含 Apple Silicon 和 Intel 架构，使用临时签名，未做 Apple 公证。
- **联机请一起升级。** 升级自建服务前先停机备份数据。旧 HTML 版保留在 [archive/html-v2](https://github.com/EasonTechno/pastoral-create/tree/archive/html-v2)，存档格式与原生版不同。

[安装与存档迁移](https://github.com/EasonTechno/pastoral-create/blob/v5.0.0/godot/README.md) · [联机服务部署](https://github.com/EasonTechno/pastoral-create/blob/v5.0.0/valley-server/README.zh.md) · [测试范围与兼容性](https://github.com/EasonTechno/pastoral-create/blob/v5.0.0/docs/v5/verification.md)
