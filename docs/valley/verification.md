# 星穗谷 3.3.1 宽屏验证

## 开场与主页

以[小米 17 Pro Max 主屏规格](https://www.mi.com/prod/xiaomi-17-pro-max)为基准，使用 Godot 渲染 [2608 × 1200 开场](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/opening.png)、[主页](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/title.png)与[设置](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/wide-settings.png)。[动画](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/opening.mp4)使用 1304 × 600 同比例窗口录制。启动画保持 163∶75 的宽高比，开场动画与主页都把渐暗层和按钮布局分开处理。

[屏幕布局测试](../../godot/tests/edges.gd)覆盖九种尺寸，包含 2608 × 1200、978 × 450、非整数缩放、4∶3 平板、左右不同的开孔位置、底部手势条与切换横屏后的安全区变化。图形模式下 555 项检查通过。在弹窗和确认框后放置纯白参照层，逐一比较四边最外两排像素，共 163,264 次采样，未发现漏出底色的像素。另检查了开场四个时刻和主页，两侧最外一列与相邻一列的平均 RGB 亮度差都低于 1 个色阶。

[地图覆盖测试](../../godot/tests/frustum.gd)覆盖 17 个视口与相机组合。开场摇镜、旋转与变焦、读取较宽镜头、切换窗口大小及高地都需要在首帧覆盖实际可见地面。回归中没有发现缺块。完整无头测试、七项服务端测试及两轮 Godot 联机测试均通过。

## Android 与 Linux 成品验证

在 Android 9 x86-64 模拟器上从 3.3.0 原位升级，版本代码从 33 变为 34，启动前 1 号存档的校验值与升级前相同。模拟器设为横向 978 × 450 的逻辑显示，与 2608 × 1200 比例相同。实际截图来自 960 × 540 的物理缓冲区，模拟器在游戏窗口上、下补了黑边。左右两边都有游戏画面。模拟器使用软件渲染，冷启动时重编译着色器，耗时数分钟。

[系统启动](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/android-native-331.png)的左右背景均为深青色。[动态开场](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/android-opening-331.png)两侧各 441 个有效像素中，外侧一列的平均亮度均低于相邻内侧一列，未发现亮条。随后从[主页](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/android-title-331.png)点击设置进入[触屏设置页](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/android-settings-331.png)。在两张截图左右两侧最外列共检查 1,764 个有效像素，均未发现异常亮点或黑色缺口。此测试没有覆盖小米手机本身的系统启动动画。

[Linux 压缩包](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/linux-331.png)通过独立目录启动测试。新建农庄后点击三株小麦，写出的存档包含 86 格耕地，收获与小麦收获两项均为 3。Windows、macOS 仅校验打包结构和文件完整性。

## 安装包

Android 版本代码为 34。启动主题的两处背景都已核验为 `#133439`，横屏方向为 `userLandscape`，调试签名沿用 3.3.0。以上分辨率画面由引擎渲染，未在实体小米手机上测量帧率或验证澎湃 OS 的系统窗口行为。

---

# 星穗谷 3.3 验证记录

## 从开场走到第一站

- [开场](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/opening.mp4)来自 Godot 项目入口，包含原声、异步加载和转入主页，更新后的录像为 1304 × 600，共 170 帧。[启动测试](../../godot/tests/boot.gd)同时检查完整播放和点按跳过，确认输入没有落到下层菜单。引擎启动时先显示静态图，进入场景后才播放动画。
- [开场布局](../../godot/tests/opening.gd)在 2608 × 1200、1630 × 750、1440 × 810、1404 × 648、1440 × 648、[1512 × 648](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/opening-wide.png) 和 [1080 × 810](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/opening-tablet.png) 七种窗口各渲染四帧。画面随横屏宽高比变化。此处测的是窗口布局，未覆盖全部挖孔屏或折叠机设备。
- [新农庄](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/farm.mp4)使用 1280 × 720 触控布局，在[回放脚本](../../godot/tests/harvest_film.gd)里送入触摸事件。长按后划过四株小麦，确认累计收获为 4，第一站开放。果园运镜与最后的昼夜变化做了时间压缩。两段录像均使用引擎固定 30 帧输出，不能用于测量设备帧率或真实加载时长。
- [Linux x86-64](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/linux-33.png)解压成品后以空白用户目录在 X11 下启动。等待启动动画结束，再点击新建、定居和三株小麦。实际写出的 1 号存档有 86 格田，收获 3 株小麦，扩建标记与新手路线标记均为 1，正交镜头大小为 20。

## 经营、存档与联机

[回归脚本](../../tools/test-valley.sh)中有计数的 12 组逻辑及进度测试共 7,300 项检查。新增的[田园旅程](../../godot/tests/journey.gd)有 78 项，[花房与蜂场](../../godot/tests/apiary.gd)有 875 项，[山谷剧场](../../godot/tests/theatre.gd)有 868 项，[星海航运](../../godot/tests/voyage.gd)有 996 项。其余测试还覆盖场景切换、分块加载、触控、键鼠、框选、手势回放和弹窗宽度。

[服务端](../../valley-server/server.test.mjs)通过七项测试。两轮本地双进程测试分别检查传输和共享农庄。[完整会话](../../godot/tests/network_session.gd)里，访客提前采花被房主拒绝。日期推进到第六天后，访客重复领取面包，农场库存只增加两份。随后访客采花、选择剧目分支，花一份面包启航。房主保存后仍有这些记录，访客原来的独立存档保持不变。

## Android 9 模拟器 · 3.3.0

以 x86-64 软件渲染环境安装仓库内的调试包。原机运行 3.2.0，1 号存档累计收获 3 格，库存中有 6 份小麦，镜头中心在 (−7.37, 0.17)。执行覆盖安装，版本代码从 32 变为 33。首次进入游戏前再次读取原存档，SHA-256 与覆盖安装前一致。

[启动动画截图](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/android-opening-33.png)来自模拟器。冷启动中 Android 系统界面弹出过无响应提示，选择等待后继续。日志显示图形驱动的着色器缓存未命中，触发重编译。模拟器加载过程持续数分钟，不能据此推断实体手机的加载速度。

[继续旧农庄](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/android-resume-33.png)后，镜头中心仍为 (−7.37, 0.17)。[点收一株小麦](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/android-harvest-33.png)后，收获次数从 3 变成 4，小麦从 6 份变成 9 份。平移后切到后台，存档写入了新的镜头中心 (−0.66, −0.98)，角色位置未改变。

## 导出边界

[五份文件](../../releases/SHA256SUMS)均验证 SHA-256，独立服务包内文件逐项与源码比对。Windows、macOS 检查了包结构、可执行文件或资源与压缩完整性，未在对应系统实机运行。macOS 版未公证。本轮没有 iOS 安装包。

Android 包名为 `com.clockwork.farm`，版本代码 33，调试签名与 3.2 一致。支持 ARMv7、ARM64、x86-64。检查了签名、清单、横屏方向、联网及振动权限。三种架构的引擎原生库均为 4 KiB 段对齐，未确认仅支持 16 KiB 页的设备能否运行。没有实体手机的帧率、发热或触控延迟数据。

---

# 星穗谷 3.2 验证记录

## 安装包与旧存档

- 安卓采用 Android 9 x86-64 模拟器。以仓库内的 3.1.0 为起点，先覆盖安装 3.2 测试包，再升级到修复地图切换的最终包。三次检查中 1 号存档内容的 SHA-256 相同。最终 APK 的版本号为 3.2.0，版本代码为 32，包名和签名与旧版一致。清单核验了横屏、联网和振动权限以及三种处理器架构。
- [安卓续玩](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/android-resume-32.png)进入旧农庄，任务为 2/3。[轻点麦穗](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/android-harvest-32.png)后任务可领取，体力由 100 变为 99，小麦增加 3 份、种子增加 1 份。[向右拖图](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/android-pan-32.png)后切到后台，存档内累计收获为 3，小麦库存为 6。镜头中心从 (0, −1) 变为 (−7.37, 0.17)，原有角色坐标与朝向均未改变。拖图没有额外采收。
- [Linux x86-64](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/linux-32.png) 使用独立用户目录启动最终包，在 X11 窗口中点选新建、定居和三株小麦。任务变成 3/3，存档内小麦收获计数为 3，保存的正交视野大小为 20。
- 所有安装包和独立服务包均核对了 [SHA-256](../../releases/SHA256SUMS)。Windows 和 macOS 仅检查包结构、资源及完整性，没有在对应系统上启动。本轮未导出 iOS 版本。
- 模拟器以软件执行图形渲染，首次启动时 Android 系统界面曾提示无响应，选择等待后恢复。首次编译着色器和载入农庄耗时数分钟，不能据此判断实体手机上的启动速度、帧率、发热或输入延迟。

## 地图、手势与画面

[手机横屏](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/mobile.png) · [宽屏](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/wide.png) · [平板俯视](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/overhead.png) · [南风岗](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/ridge.png) · [夜景](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/eve.png) · [触控回放](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/orthographic.mp4)

[正交经营测试](../../godot/tests/survey.gd)把触控事件送入 Godot 游戏视口，逐一检查指尖与地块的偏移、双指中心、单指遗留触点、确认和取消、重复请求、快速跨格、失焦中断、远距离开垦、放置设备、垂钓及存档恢复。分别在 1560 × 720、1024 × 768 和 960 × 540 的窗口检查 25 个操作目标的中心命中和可见范围。由角色漫游打开地图定位也会切换整套控件。

[触控回放脚本](../../godot/tests/orthographic.gd)在引擎内平移地图并缩放，收割一垄小麦，再播种和浇水，最后框选相邻两垄并确认。结果为收获 12 格、播种 4 格、浇水 4 格。视频为 1280 × 720，442 帧，固定每秒 30 帧。圆环和文字用于演示，确认操作由脚本触发，音乐及音效使用游戏采样混合。视频展示游戏逻辑和画面，无法用它测量手机的帧率或响应时间。

## 内容与联机

[回归脚本](../../tools/test-valley.sh)的八组游戏逻辑测试共 4,483 项断言。其中[商会](../../godot/tests/guild.gd)有 785 项、[餐厅](../../godot/tests/kitchen.gd)有 736 项、[考察](../../godot/tests/expedition.gd)有 1,037 项。另测地形更新、手机及键鼠操作、两种模式下的手势回放和页面布局。六项服务端测试和两轮双客户端测试覆盖账号、云存档、建房、移除成员、访客操作、重复请求和退出恢复。3.2 使用扩充后的服务端指令表，联机双方与服务端需同步更新。

[星穗商会](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/guild.png) · [风车餐厅](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/kitchen.png) · [野外考察](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/expedition.png)

---

# 星穗谷 3.1 验证记录

## 安装包与存档

- **Android 9 x86-64 模拟器**。先安装仓库内的 3.0，再覆盖安装 3.1。签名证书一致，安装前后 1 号存档的 SHA-256 值一致。进入原有农庄，点击「收获」一次，任务由 0/3 变为 1/3，体力由 100 变为 99。向左拖摇杆后，存档位置从 (0.00, 1.00) 变为 (−2.58, 1.51)，已收获计数为 1。随后更新了启动图和第一人称准星，再次覆盖安装最终 APK。原档校验值相同，继续游戏回到原位置，任务为 1/3。轻触行动键后进度变为 2/3，收获小麦 3 和种子 1。拖动摇杆走回小径后，存档坐标变为 (−0.66, 1.03)，收获次数为 2，小麦库存为 3。
- **Linux x86-64**。解压最终 ZIP，在 X11 虚拟显示器中启动。通过鼠标选择鸢尾紫装束，建立本机农庄。按 F 三次，手记进入 3/3 可领取状态。核对自动存档，装束索引为 3，胡萝卜收获两次，南瓜收获一次。
- **所有平台**。四份客户端和独立服务包均通过 SHA-256 校验。Android 清单包含横屏、联网、振动权限和三个 ABI。Windows、Linux 的内嵌资源及 macOS 通用包的版本信息、文件完整性均已检查。Windows 和 macOS 尚未在对应系统上实跑。
- **测试环境**。移动端运行于软件模拟器，首次启动时 Android 系统界面一度无响应，选择等待后恢复。冷启动涉及着色器重编译，不能据此推断实体手机启动时间、帧率、发热或输入延迟。多指并行通过 Godot 视口注入触控事件验证。未提供 iOS 包。

## 手势、场景和联机

[回归脚本](../../tools/test-valley.sh) 通过五组共 1,925 项游戏逻辑断言、触控和地形分块测试、键鼠及触控布局测试、界面检查、六项服务端测试和两轮双客户端联机演练。服务端协议和存档版本沿用 3.0。

- [触控测试](../../godot/tests/touch.gd) 覆盖多指并行、浮动与固定摇杆、摇杆取消、跨控件拖动、双指缩放、第一人称准星、连续收种浇水、切后台和菜单中断。
- [地形测试](../../godot/tests/streaming.gd) 覆盖分块边界反复穿越、局部收获、植被移除、侧壁更新和镜头碰撞变化。
- [触控演示](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/gestures.mp4) 使用 [手势脚本](../../godot/tests/gestures.gd) 将事件注入实际游戏，叠加教学文字和触点圆环。用 Godot 的固定帧率录制功能导出 442 帧，用游戏内乐器与动作采样配乐并同步音效。自动回放时还会核对收获、播种、浇水各成功四次。视频无法反映手机帧率。

[3.0 同机位](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/mobile-3.0.png) · [3.1 同机位](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/mobile-3.1.png) · [第一人称](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/aim.png) · [冬日黄昏](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/winter.png) · [安卓续玩](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/android-resume.png) · [安卓收获](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/android-31.png) · [安卓移动](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/android-moved.png) · [Linux 键盘收获](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/linux-31.png)

---

# 星穗谷 3.0 验证记录（历史）

## 客户端实测

- **Linux x86-64**。从发布 ZIP 解压启动，在 X11 虚拟显示器里用鼠标操作。选择第四套鸢尾紫装束，创建农庄，收割三株小麦，打开手记和设置，保存并回主页。读取生成的存档后确认装束索引为 3、收获计数为 3。换用画布内悬停提示后，复测未出现之前的窗口焦点错误。
- **Android 9 x86-64 模拟器**。首轮集成包通过横屏主页、新建农庄、触屏收割和存档写入检查。点一次成熟小麦，任务从 0/3 变为 1/3，体力从 100 变为 99，种子从 16 变为 17。切换页面时曾记录一次控件已离开场景树的错误，游戏继续运行。随后将移动端按钮回调延后到触控事件分发完毕，再次运行输入测试并导出 APK。最终 APK 已验证压缩包、清单、架构、横屏、联网权限与签名，尚未重新在模拟器或实体手机上完整游玩。
- **Windows 与 macOS**。检查了 ZIP 完整性、Windows 可执行文件内嵌资源、macOS 通用包资源与临时签名文件。没有在这两种系统上进行运行时测试。
- **性能**。本轮使用软件渲染与 CPU 模拟环境，无法据此推断用户设备的帧率、耗电或温度。尚无 iOS 安装包。

![Android 首轮集成包在触屏收获后的画面](https://raw.githubusercontent.com/EasonTechno/pastoral-create/8173d632010da4c2a35838ac9a682caa00aaa7d5/docs/valley/android-harvest.png)

## 自动化与联机

[回归脚本](../../tools/test-valley.sh) 使用临时用户目录。农场 327、剧情及手记 767、模组 137、存储 83、工业 611，五组共 1,925 项断言。另有联机菜单、游戏输入和界面布局检查。输入场景覆盖三种视角、双指操作、种子切换、存档续玩、升级和年鉴。

服务端运行六项自动化测试，覆盖登录、账号冲突、云档隔离与版本冲突、重启后恢复、房间权限、异常断线和消息限流。解压独立服务包后另行运行了同一组测试。

本机启动了两个独立的 Godot 进程，连接同一个测试服务，验证角色移动、聊天、农场操作、访客退出、房主存档和访客本地数据隔离。两个玩家同时收割同一块地时，只有一人获得收成，共享体力只消耗一次。四人上限已实现，未做四台实体设备、公网延迟或长时间负载测试。未部署公共服务器。
