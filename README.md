# 发条农庄 · 星穗谷

一架沉默了七年的钟，一片等你收割的麦田，还有四位记得那声晚饭钟的邻居。

![晨风里的星穗谷](docs/valley/opening.png)

## Godot 版 v3.3.1

这次更新调整了宽屏横向布局。启动画和主页的渐暗效果覆盖屏幕四边，按钮单独避开摄像头和手势区。触控布局下，可在「游戏设置 → 屏幕边距」选择自动、稍宽或加宽。[查看 2608 × 1200 主页](docs/valley/title.png) · [查看设置](docs/valley/wide-settings.png)

[看开场动画](docs/valley/opening.mp4) · [逛逛新农庄](docs/valley/farm.mp4) · [黄昏](docs/valley/dusk.png) · [夜景](docs/valley/eve.png)

清晨，热气球越过风车，河边的小船刚刚靠岸。新农庄有 86 格耕地，其中西边是 16 格[浆果与葡萄园](docs/valley/orchard.png)，南边留了 16 格开垦好的空田。老农庄保留原布局。

点下三株麦子，[第一站](docs/valley/unlocked.png)就到了。按左侧的[田园旅程](docs/valley/journey.png)查看八个站点，领一袋胡萝卜种子。每站都有农事目标，也可以随游戏日自然开放。第六天能看到[全部入口](docs/valley/overview.png)。

手指轻轻一推，隔着河也能照料另一块田。新农庄默认采用正交镜头，开垦、种植、采集、建造和钓鱼都可以直接点地图。松手后镜头留在原地。想亲自下地走走，点「总览 → 切换模式」即可。

![触屏操作](docs/valley/mobile.png)

[3.2 正交手势示范](docs/valley/orthographic.mp4) · [新建农庄](docs/valley/new.png) · [角色漫游](docs/valley/mobile-3.1.png)

在手机上拖动地图，双指缩放。按住第一株约 0.3 秒再划过一行，也可以按右下角「框选」，拖出最多 8 × 8 格。确认前可看到符合条件的地块数、体力与种子需求。误框时点「取消」就好。

- [花房与蜂场](docs/valley/apiary.png)里有 24 个花种。从两盆花起步，观察花色和性状，培育新品种，安置蜂箱，收集四季花蜜。
- [山谷剧场](docs/valley/theatre.png)有四出戏、16 幕分支故事。白天和邻居排练，周末定票价、选餐食、布置舞台。剧团会留下 32 封信和 12 种结局海报。
- [星海航运](docs/valley/voyage.png)连接四片海域的 24 座岛。决定每段航程的去向，整修船只，收集 16 件四季遗迹。
- [星穗商会](docs/valley/guild.png)有 41 种委托。运来木料，修好码头，再把作物交给渡船。四个地标各有三期修缮和两条发展路线。
- [风车餐厅](docs/valley/kitchen.png)收录 30 道菜。跟着四位熟客的口味安排食材，做好工作餐，逐步扩建餐厅。
- [野外考察](docs/valley/expedition.png)从桥头的罗盘出发。在三颗星球的 21 个地点选择调查路线，找出补给箱，集齐 12 枚季节印章。

| 平台 | 下载 |
| --- | --- |
| Android 横屏测试版 | [APK · ARMv7、ARM64、x86-64](releases/Pastoral-Create-v3-Android.apk) |
| Windows | [x86-64 便携版](releases/Pastoral-Create-v3-Windows-x86_64.zip) |
| Linux | [x86-64 便携版](releases/Pastoral-Create-v3-Linux-x86_64.zip) |
| macOS | [Apple Silicon 与 Intel 通用版](releases/Pastoral-Create-v3-macOS-universal.zip) |
| 多人和云存档服务 | [Node.js 22+ 服务包](releases/Pastoral-Valley-Server.zip) |

[安装、操作与构建说明](godot/README.md) · [开服指南](valley-server/README.zh.md) · [模组示例](docs/valley/mods/) · [文件校验值](releases/SHA256SUMS) · [验证记录](docs/valley/verification.md)

单人离线即可游玩。联机请使用自己或朋友搭建的服务器。Windows 未签名，macOS 使用未公证的临时签名，Android 可侧载调试包。安卓用户可直接覆盖安装仓库内的 3.0、3.1、3.2 或 3.3.0 版，请勿先卸载。联机时请使用 3.3 客户端与同版服务端。原生版使用独立于 v2 的存档和服务。

- **谷中生活**。四季轮转、热卖行情和节庆使每一季都有不同的打算。种下 12 种作物，选育亲本，照顾五只动物，在河湾钓鱼。
- **伙伴与手记**。沿八章钟楼主线找回谷里的钟声。四位居民有十二段个人故事，还有支线、节庆印章、成就、日单与远航订单。
- **建造与探索**。组合 21 种设备，规划电力、传送带和库存。九项永久升级覆盖行走、钓鱼与畜牧。造出飞船后，前往绯樱星与赤砂星。
- **一起经营**。最多四人进入同一农场，房主负责结算。每个账号有三个独立云档，上传时校验版本以防旧进度覆盖新进度。
- **自定义世界**。通过游戏内编辑器启用数据模组，改变作物属性、配方、配色与委托。存档保留当时的模组定义。

![触控布局与夜景](docs/valley/eve.png)

## 网页版 v2

在有行星环的天空下经营异星农场。收割第一片小麦，选育既高产又耐旱的亲本，把收获送到集市。接上太阳能板和矿机，让熔炉在你打理田地时生产铁锭，最后造一艘飞船前往绯樱星和赤砂星。

这是从空白目录编写的 v2 独立版本。界面、体素模型、天空、音效、音乐和像素图标均为本版制作。前端只需要 WebGL 2 浏览器。Three.js r175 随仓库提供，日常运行无需安装依赖或构建。

### 即刻试玩

下载 [Pastoral-Create-v2.html](play/Pastoral-Create-v2.html) 后，用支持 WebGL 2 的浏览器打开。GitHub 文件页右上角的下载按钮会保存原文件。单文件版无需联网，支持本地保存、导入和导出。浏览器和文件路径可能影响本机存档的可见性，换设备前请导出。云存档和手机安装请使用下方的服务器版。

## 启动

使用 Node.js 20 或更新版本，在项目根目录运行以下命令。

```sh
npm start
```

打开 <http://127.0.0.1:17890>。在同一局域网的手机上测试时可用 `HOST=0.0.0.0 npm start`，再用手机打开电脑的局域网地址和端口。离线安装需要 HTTPS 或 localhost。普通静态托管可以运行游戏，帐号和云存档需要配套 Node 服务。静态部署只发布 index.html、style.css、manifest.webmanifest、icon.svg、icon-*.png、sw.js、version.json、src/ 和 vendor/，不要发布 server/。

## 玩法

1. 点击金色麦穗收割，再点空田播种，点击幼苗浇水。水壶也能预先打湿空田。种子袋再点一次可以换品种。作物不会因离线而枯萎。
2. 每种作物保留最近八个亲本。两个亲本各随机传递每组中的一个基因。A 丰产、B 早熟、cc 耐旱，每次选育得到同一基因型的三粒种子，最新一批优先播种。
3. 在集市查看今日热卖和三份订单。零点更新行情，休息到清晨可以让作物成熟。打开手记领取星币奖励。
4. 收集木材和矿物，在工坊制作设备。开局集市前方的矿机通过传送带给熔炉供料，铁锭在最右端的箱子里。背包里选中机器并装备，选空地放置，点击设备查看电量、配方、输入和输出。方向以北为负 Z。
5. 相邻机器和电缆构成电网。日照、降雨会影响发电，夜间可用电池、锅炉或反应堆。传送带支持转弯、合流和满载停机。自动收割机会原地补种，保留原基因。
6. 研究冶金学、智能制造、恒星能源，在工坊造飞船后从星图启航。各星球独立保留改动，离开的星球暂停生产。

| 功能 | 电脑 | 触屏 |
|---|---|---|
| 移动、跳跃 | WASD 或方向键，Shift 奔跑，空格跳跃 | 左摇杆，右侧箭头 |
| 视角 | 拖动或 Q / E，滚轮缩放，V 切换 | 拖动、双指缩放，右侧地图图标切换 |
| 操作 | 点击地块，F 就近互动，数字 1–8 选工具 | 点地块、互动键、底部快捷栏 |
| 建造 | R 调方向，右键或矿镐回收 | 点工具名旁的朝向按钮，用矿镐回收 |
| 菜单 | Tab 背包，T 工坊，M 集市，J 手记，B 育种，G 星图，U 研究，H 指南 | 顶部图标，手记内可进入育种、研究和星图 |
| 休息与暂停 | 左上角时间进入农舍，Esc 设置或返回 | 点时间或齿轮 |

## 存档和扩展

- 游戏运行中每 12 秒自动存档，关闭面板或隐藏页面时也会保存。除机器详情外，打开面板会暂停世界。设置中可以导入、导出 JSON，替换进度前会尝试保留一份本地备份。
- 本版使用独立的 v2 存档格式和账号服务，不兼容 v1 数据。请单独部署，保持原站的用户数据、域名和服务不变。不要将 v2 服务指向旧数据目录。
- 默认仅监听本机，环境变量有 HOST、PORT、DATA_DIR、PUBLIC_ORIGIN。单进程服务器将账号和存档写入 DATA_DIR，默认 server/data/。生产托管请在 HTTPS 反向代理后设置 PUBLIC_ORIGIN 为站点源，保留原始 Host 和 Origin，并给数据目录配置持久卷与备份。会话在重启时过期。每个账号有 3 个手动云存档槽，合计 10 MiB，保存时校验修订号。
- 设置中的自定义面板支持单个 PNG 图标和声明式 JSON 格式的 .pcmod。可以下载示例，调整地形颜色、作物名称、售价、时间和产量。自定义数据仅在本机生效。旧版脚本和 ZIP 模组、外部材质包不可直接加载。
- 图像使用程序化体素建模和实例化批次，地形为流式生成的可编辑高度列。矿镐可以逐层开采和回收，不支持悬空洞穴。低功耗设备可改用省电画质，关闭动态投影和缩短绘制距离。

## 验证与维护

```sh
npm test
npm run refresh
node tools/version.js check
```

改动公开资源后运行 refresh，离线缓存版本由文件内容决定。已安装的旧版本须关闭全部标签并重新打开以完成更新。

如果要更新 play/ 中的单文件版，使用以下可选构建步骤。分发文件与服务器版使用同一套源代码。

```sh
npm install --no-save --package-lock=false esbuild@0.28.2
node tools/standalone.js
```

可选浏览器验收需要 Playwright 及 Chromium，截图目录可以省略。

```sh
npm install --no-save --package-lock=false playwright
npx playwright install chromium
node tests/preview.js ./screenshots
```

模拟、渲染、输入和面板分别位于 src/farm.js、src/industry.js、src/scene.js、src/input.js、src/hud.js、src/panels.js。服务端测试使用独立临时目录。Three.js 的 MIT 许可见 [vendor/THREE-LICENSE.txt](vendor/THREE-LICENSE.txt)。
