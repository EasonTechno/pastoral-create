# 6.1.0 验证记录

## 新玩家跟学

在 Godot 4.4.1 中使用独立的用户目录，测试按投影后的金色标记发送触屏事件。收获 3 株、播种 2 格、浇水 2 次后保存，回主页再读取，仍停留在旅程领奖步骤。实际领取第一份到站礼后课程结束。另测了收起和展开、主动关闭、查找面粉和两类课程、已有存档选课、锁定页面与机械放件。过期的放置指令和正确地点放错部件均不计为放好进料斗。

- [跟学测试](../../godot/tests/school.gd) 在无图形模式通过 1,206 项断言，包含全部 86 课、537 步的结构检查。175 步配置了自动判定，其余 362 步由玩家确认阅读或操作完成。没有逐项实玩所有剧情分支。
- [编辑器讲解条](../../godot/tests/ribbon.gd) 覆盖大地机械、机械工坊和花园营造。检查讲解条尺寸、触点归属、收起后占地和安全区。用真实窗口渲染时三处高度分别约为 68、96、96 个逻辑像素。
- [角色专项](../../godot/tests/porcelain.gd) 通过 1,412 项断言。最复杂的角色有 12,120 个三角面、7 个网格，复用模型和材质。截图为 Godot 场景取景，未测小米真机的帧率、发热或耗电。

## 触控与安全区

[横屏布局检查](../../godot/tests/pocket.gd) 在三档安全区下检查 159 个页面及分栏状态。验证页面铺满可用区域、内容最小宽度不超出滚动区。另测了背包交易、种子筛选、育种、设备、存档、房间和键盘遮挡时的滚动。

[屏幕边缘检查](../../godot/tests/edges.gd) 在桌面渲染器模拟九种横屏尺寸，包含 2608×1200、978×450、1280×720、1024×768 及多种开孔和手势区。573 项断言通过，检查外沿 163,264 个像素，未发现漏边。此项用例不代表在九部手机上安装测试。

| 建档与新装束 | 触控设置 |
| --- | --- |
| ![新建农庄](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v61/start.webp) | ![左右两列设置](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v61/settings.webp) |

## 构建与回归

- [回归脚本](../../tools/test-valley.sh) 覆盖农田、生产、编辑器、社交、地图、存档和网络。通过主回归、八名客户端加入同一房间、云存档恢复、常驻世界重启与断线重连。修正编辑器讲解条后单独重跑跟学、布局和三种编辑器用例。
- [跨平台验包](../../tools/verify-packages.py) 读取 Linux、Windows、macOS 和 Android 的编译脚本并比较摘要。四份客户端各含 129 个编译脚本。服务端包内的 Linux 可执行文件与同版客户端一致。
- [安卓验包](../../tools/verify-android.sh) 校验包名、版本代码、签名指纹、启动背景及架构。包名 com.clockwork.farm5，版本代码 62，支持 arm64-v8a、armeabi-v7a、x86_64。三份引擎原生库的 ELF 最小对齐为 4 KiB，未验证仅支持 16 KiB 页的设备。
- 在实际导出的 Linux 成品上建档、按 F10 调出学堂并进入大地机械。Windows 与 macOS 完成包结构、版本和脚本校验，未在对应操作系统上启动。Windows 未做代码签名，macOS 未经 Apple 公证。

## 复查

先安装 Godot 4.4.1、Node.js 22 或更高版本，再从仓库根目录执行以下命令。需要抓图时把 PRINTS、EDGES 设为已存在且可写的目录，并保留末尾的斜杠。

```sh
GODOT=godot sh tools/test-valley.sh
PRINTS=/tmp/ godot --path godot --fixed-fps 30 --script res://tests/school.gd
PRINTS=/tmp/ godot --path godot --fixed-fps 30 --script res://tests/ribbon.gd
EDGES=/tmp/ godot --path godot --fixed-fps 30 --script res://tests/edges.gd
python3 tools/verify-packages.py Pastoral-Create-6.1.0-*
bash tools/verify-android.sh Pastoral-Create-6.1.0-Android.apk
```
