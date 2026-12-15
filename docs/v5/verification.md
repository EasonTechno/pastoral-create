# 星穗谷 5.0.0 验证记录

客户端使用 Godot 4.4.1 Stable 和 GL Compatibility。标有“场景”的图像来自引擎实际渲染。手机比例的图像由桌面渲染器设置画布大小采集，不能用来估算手机帧率。

## 从麦田到云梭

[新农庄](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v5/garden.png) · [机械工坊](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v5/mill.png) · [自动化试车](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v5/logic.png) · [铺轨](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v5/rail.png) · [小镇](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v5/district.png) · [船坞](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v5/airship.png)

- 机械求解 387 项，轨道与图鉴 61 项，自动化试车 25 项，小镇 218 项，云梭 329 项，均通过。试车还检查把昼夜当成晴雨的错误接线，避免两个环境变量意外同步。
- [六张公开图纸](blueprints.md)用游戏实际导入器读取。39 项检查覆盖编码、校验、装配、成品、储能、节拍与列车往返。
- 5.0 跨系统流程共 32 项检查。用同一座测试农庄装配面包房、分享图纸、领取展评、牵引小车、建立车站、改装云梭，存盘重开并核对状态。流程用推进日期的方式开放后期页面。渐进解锁另有 81 项检查。
- 在真实 3.3.1 客户端生成的存档副本上，读取、改造工坊、保存并重开。原档 34 个字段、86 块田、工坊和备份均通过迁移校验。另用旧版网络客户端上传至本地测试服务器，5.0 从同一账号读取，原有内容逐项一致。
- 服务端九项测试全部通过。覆盖八个 WebSocket 客户端同时在线、第九人被拒、七个访客提交机械指令、成员补位和房主离开。另用两组独立 Godot 进程验证云档、会话、访客操作和快照。随后启动八个独立的无界面 Godot 客户端，七个访客在同步点同时发起登录，全部成功。每人装一个零件，房主运转磨粉机。八端一致确认图板版本 7，小麦从 8 变为 6，面粉从 0 变为 1。房主进度可读回，访客的原存档摘要未变。未覆盖八台实体设备和公网弱网。

![晚霞下的星穗谷](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v5/evening.png)

## 屏幕与发行包

- 在 2608 × 1200、978 × 450、1280 × 720、1560 × 720、1600 × 720、1680 × 720、1024 × 768、1307 × 589 和 1764 × 720 九种画布下，模拟左右开孔与系统边距。菜单、按钮热区、弹窗等共 564 项检查通过。设置与确认弹窗的遮罩在白色底板上抽查四边共 163,264 个像素，未发现露边。
- Linux x86-64 发行版在 X11 与 Mesa 软件渲染环境下启动，实测从主页新建正交农庄、创建本地存档，再按 K [打开机械工坊](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v5/linux-workshop.png)。另以正常计时无头启动，成功加载主页。固定步长强制提前退出可能中断异步加载，不能据此判断启动是否完成。
- Windows 验证了 PE、版本资源、包内文件和脚本。macOS 验证了双架构、可执行权限、版本、临时签名的代码页与资源摘要。Windows 与 macOS 尚未进行系统实机游玩。
- Android 的 ARM64、ARMv7、x86-64 三套原生库、应用包名、双向横屏、两处深色启动背景以及 APK v1、v2、v3 签名通过检查。三个库的 ELF 加载段最小对齐为 4 KiB，尚未验证仅支持 16 KiB 页的设备。Android 构建工具报告模板内缺少可选的 themed_icon.xml，系统主题图标可能无法显示。
- 在 Android 9 x86-64 模拟器上，5.0 与旧版 3.3.1 并排安装成功。SwiftShader 4 的 GLES 3.0 路径报告片元着色器 uniform 上限不足，启动后灰屏。切换模拟器到 ANGLE GLES 3.1 后，同一 APK 的动画与[横屏主页](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/v5/android-home.png)正常显示，轻点「开启新农庄」可以打开新建界面。没有小米 17 Pro Max 真机帧率数据。
- 四个客户端各包含 68 个编译后的游戏脚本，逐份 SHA-256 相同。服务端 ZIP 在空目录解压后可启动，健康检查和自带测试通过。

## 复现

在仓库根目录运行。需要 Godot 4.4.1 与 Node.js 22 或更新版本。第一条命令使用隔离的测试目录。图像采集需要图形显示环境。

```sh
GODOT=godot sh tools/test-valley.sh
node valley-server/test-godot.mjs godot --eight
mkdir -p /tmp/valley5
PRINTS=/tmp/valley5/ godot --path godot --script res://tests/launch5.gd
EDGES=/tmp/valley5/ godot --path godot --script res://tests/edges.gd
godot --headless --path godot --script res://tests/migrate.gd -- /absolute/path/to/old-slot-copy.json
```

把发布页的四个客户端包、服务端包和 SHA256SUMS 放在同一个下载目录。在仓库根目录执行下列命令，按需修改目录。第二步需要 Python 3，最后一步还需要 JDK，以及 PATH 中的 Android SDK Build Tools 35.0.0。签名核对工具匹配官方 5.0.0 的证书。

```sh
D="$HOME/Downloads/valley-5"
(cd "$D" && sha256sum -c SHA256SUMS)
python3 tools/verify-packages.py "$D"/Pastoral-Create-5.0.0-* --scripts src/main.gdc src/clockwork.gdc src/bench.gdc src/airship.gdc
bash tools/verify-android.sh "$D/Pastoral-Create-5.0.0-Android.apk"
```
