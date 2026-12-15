# 画境 6.2.0 验证记录

本次以 Godot 4.4.1 标准版和 GL Compatibility 导出。以下数字是本轮实际执行的检查，画风预览均取自游戏运行画面。

## 屏幕和手机

- 在模拟 2608 × 1200 横屏的 Godot 窗口里，用圆角与摄像头遮罩检查主页、菜单、农庄和编辑器。对称边距包括镜头避让区，幕布、背景和纸张仍然覆盖屏幕。使用不同挖孔位置及翻转方向，`glass.gd` 通过 1,762 项无头断言。
- `pocket.gd` 检查 171 个手机页面布局。9 组窗口尺寸的 `edges.gd` 图形测试完成 573 项检查，共抽样 163,264 个边缘像素，未发现漏边。
- 在安卓 9 x86-64 软件模拟器安装正式 APK，确认 6.1.0 (62) 和 6.2.0 (63) 两个应用同时保留，各自拥有独立的数据目录。系统报告横屏 1304 × 600，左边凹口范围为 (0,228) 至 (72,372)，游戏窗口覆盖 (0,0) 至 (1304,600)。横屏启动时实际检查了启动背景和插画。模拟器自动旋转过程中系统界面曾异常重启，固定横屏后继续测试。
- 本轮没有小米 17 Pro Max 实机数据。模拟器结果不能推算实机持续帧率、发热或厂商的手势区处理。安卓 10 及以上系统相册的发布与错误清理只做了模拟调用测试，安卓 9 使用应用内画册。

![模拟圆角与开孔的总览](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v62/phone.webp)

## 画材、取景和声音

- `editions.gd` 分别渲染白天广角、黄昏风车、夜景与人物近景，共 16 张画面。每组四种材质的缩略像素哈希各不相同。此项验证切换生效，艺术效果请看[同机位对照](guide.md#试三种笔触)。
- `easel.gd` 覆盖偏好存储、缩略图、留影、印章、机位恢复、前后对照、查看与删除。图形测试确认 1630 × 750 原片分辨率与窗口相同，取景控件、分隔线和九宫格均不入画。在 Linux 导出成品上又从主页操作，选油画、开农庄、F12 取景、留影、打开原片、恢复机位并换成版画。
- `studio.gd` 通过 222 项检查。取景判定使用相机投影和遮挡近似。细小或不规则物件的边缘可能与肉眼看到的轮廓有出入。
- `carillon.gd` 通过 24,255 项检查，覆盖曲库、解题、提示、计分、乐谱编辑和存取。图形测试使用虚拟显示和 Dummy 音频驱动，未判断实体扬声器的音质或延迟。
- Linux 环境运行了 `tools/test-valley.sh` 的完整默认流程，含 1,250 项学堂检查、单人流程、云档、主客同步、七名访客和一名房主的联机验证，以及 9 项服务器测试、3 项常驻农庄测试。未开启额外的工业压力测试。

## 交付包

安卓安装包通过 v1、v2、v3 签名、ZIP 对齐、启动主题、应用标识、清单和图标验证。包括 ARM64、ARMv7、x86-64 三种架构。官方 4.4.1 模板内的原生库最小 ELF 对齐为 4 KiB，未在仅支持 16 KiB 内存页的设备上验证。四个平台均核对 143 个编译脚本，测试脚本和签名私钥不包含在客户端中。Windows 与 macOS 只验包，未上机运行。macOS 使用临时签名，未经 Apple 公证。

服务端 ZIP 解压后检查 28 项文件和权限，内置常驻引擎与 Linux 客户端二进制的 SHA-256 相同。实际启动服务，访问本机 `/healthz` 返回 HTTP 200，随后正常停服。各包独立 SHA-256 列在 Release 的 SHA256SUMS 中。

## 复查

在仓库根目录用 Godot 4.4.1 和 Node.js 22 或更高版本执行。图形测试需要可用的显示和 OpenGL 驱动，输出目录须预先建立。

```sh
GODOT=godot sh tools/test-valley.sh
mkdir -p /tmp/valley-prints
PRINTS=/tmp/valley-prints/ godot --path godot --fixed-fps 30 --script res://tests/editions.gd
PRINTS=/tmp/valley-prints/ godot --path godot --fixed-fps 30 --script res://tests/easel.gd
GLASS=/tmp/valley-prints/ godot --path godot --script res://tests/glass.gd
bash tools/verify-android.sh Pastoral-Create-6.2.0-Android.apk
python3 tools/verify-packages.py Pastoral-Create-6.2.0-*
sha256sum -c SHA256SUMS
```
