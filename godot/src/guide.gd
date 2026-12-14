extends RefCounted
## Native help panels. Read the live crop catalog so an enabled extension's
## names, seasons and prices agree with the seed bag and the market.

const GREEN = "276553"
const MUTED = "735036"
const INK = "503320"
const AMBER = "9a5019"
const CREAM = "fff6d9"
const TABS = [
	["起步", "wheat"], ["操作", "hand"], ["四季集市", "cart"],
	["建造工厂", "factory"], ["伙伴节庆", "heart"], ["联机", "cloud"], ["扩展包", "flask"],
]
const SEASON_COLORS = ["d9edbd", "ffe3a0", "ffd1a3", "d8ebec"]
const SEASON_EDGES = ["82ad67", "dfae54", "d88e59", "79a8a7"]
const SEASON_ICONS = ["leaf", "sun", "pumpkin", "moon"]

var tab := 0
var touch_mode := -1

func reset() -> void:
	tab = 0
	touch_mode = -1

func _switch(a, index: int) -> void:
	tab = index
	a.refresh(false)

func _platform(a, index: int) -> void:
	touch_mode = index
	a.refresh(false)

func render(a, page: String, body: VBoxContainer) -> void:
	if page != "help":
		return
	var ui = a.ui
	var nav = ui.h(body, 5)
	for i in TABS.size():
		var t = TABS[i]
		ui.fill(ui.btn(nav, t[0], _switch.bind(a, i), t[1], "green" if tab == i else "plain", 0, 46))
	match tab:
		0:
			if "coach" in a:
				var line=ui.h(ui.card(body),14)
				ui.sprite(line,"book",46)
				ui.label(line,"想边玩边学？从第一垄麦到星港，选一课跟着做。随时可以收起提示。",19,GREEN,true)
				ui.btn(line,"星穗学堂",a.coach.browse.bind(a),"wheat","green",165,58)
			_start(a, body)
		1: _controls(a, body)
		2: _seasons(a, body)
		3: _factory(a, body)
		4: _friends(a, body)
		5: _online(a, body)
		6: _mods(a, body)

func _banner(a, body, icon: String, title: String, note: String, action := "", page := "") -> void:
	var ui = a.ui
	var panel = ui.panel(body, ui.frame("285f54", "193f39", 12, 2, 3, 16))
	var row = ui.h(panel, 14)
	ui.sprite(row, icon, 52)
	var text = ui.fill(ui.v(row, 2))
	ui.label(text, title, 23, CREAM, true)
	ui.label(text, note, 17, "ffe7b2", true)
	if page != "" and (a.playing or page in ["online", "mods", "saves"]):
		var shortcut = ui.btn(row, action, a.open.bind(page), "", "gold", 124, 48)
		shortcut.size_flags_vertical = Control.SIZE_SHRINK_CENTER

func _tile(ui, parent):
	var card = ui.card(ui.fill(ui.v(parent, 0)))
	card.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	return card

func _note(ui, box, icon: String, title: String, description: String) -> void:
	var head = ui.h(box, 8)
	ui.sprite(head, icon, 31)
	ui.label(head, title, 20, GREEN, true)
	ui.label(box, description, 18, INK, true)

func _line(ui, box, icon: String, text: String) -> void:
	var row = ui.h(box, 9)
	ui.sprite(row, icon, 30)
	ui.label(row, text, 18, INK, true)

func _steps(ui, parent, instructions: Array) -> void:
	var row = ui.h(parent, 6)
	for i in instructions.size():
		var step = instructions[i]
		if i > 0:
			ui.label(row, "→", 22, AMBER)
		var item = ui.fill(ui.v(row, 2))
		var image = ui.sprite(item, step[0], 45)
		image.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ui.center(ui.label(item, step[1], 19, GREEN, true))
		ui.center(ui.label(item, step[2], 16, MUTED, true))

func _start(a, body) -> void:
	var ui = a.ui
	_banner(a, body, "clock", "先收三株，听听麦田里的滴答声", "点金黄的麦穗收割。收满三株作物，到「手记」的「可领」页拿 45 星币。", "翻开手记", "book")
	_steps(ui, ui.card(body), [
		["hoe", "开一块田", "铜锄点草地"],
		["seed", "播下种子", "选种后点空田"],
		["can", "浇透土壤", "点幼苗补水"],
		["wheat", "收获留种", "成熟后再点一次"],
	])
	_banner(a, body, "bell", "在山坡上点一盏灯", "把三份小麦交给钟楼，编成第一根灯芯。点亮的灯能改变农庄，最后一盏会让全部效果同时生效。", "山谷共建", "chronicle")
	var tips = ui.grid(body, 2)
	_note(ui, _tile(ui, tips), "heart", "四声应答", "从手记里拜访四位伙伴，各聊一次。接着补种六株、亲手浇水四次，继续修复钟楼。")
	_note(ui, _tile(ui, tips), "bread", "给自己留份早餐", "背包里的麦香面包能恢复 35 点体力。回农舍睡到清晨，体力回满，田里的作物也会成熟。")
	var extra = ui.card(body)
	_line(ui, extra, "egg", "每只动物每天能喂一次。小鸡和羊吃小麦，奶牛吃玉米，小猫柚子喜欢鲜鱼。")
	_line(ui, extra, "koi", "靠近东边的河，点水面抛竿。白色指针进入金色区域时点收线，试试能不能钓到锦鲤。")
	_line(ui, extra, "map", "准备远行时，先研究恒星能源，再去工坊造星际飞船。打开星图就能选目的地。")

func _key(ui, column, keys: String, action: String) -> void:
	var row = ui.h(column, 10)
	var cap = ui.panel(row, ui.frame("ffe3ab", "bd8545", 7, 1, 2, 7))
	cap.custom_minimum_size = Vector2(126, 34)
	ui.center(ui.label(cap, keys, 16, INK))
	ui.label(row, action, 17, INK, true)

func _controls(a, body) -> void:
	var ui = a.ui
	if touch_mode < 0:
		touch_mode = int(OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or a.settings.get("touch", false))
	var bar = ui.h(body, 8)
	for i in 2:
		var label = ["键盘与鼠标", "触屏操作"][i]
		ui.fill(ui.btn(bar, label, _platform.bind(a, i), "", "dark" if touch_mode == i else "cream", 0, 44))
	if a.settings.survey:
		var guide = ui.grid(body, 2)
		_note(ui, _tile(ui,guide), "map", "自由看地图", "一指拖动，双指拉近或拉远。点归位回到农田，星图上选中任意地点即可前往。" if touch_mode==1 else "鼠标拖动或 WASD 平移，滚轮缩放，Q / E 转动。空格回到农田，V 切换俯视。")
		_note(ui, _tile(ui,guide), "hoe", "点选、划过、框选", "直接点作物。长按约 0.3 秒后滑过一行，或点右下角框选，拖出最多 8 × 8 格的矩形。")
		_note(ui, _tile(ui,guide), "seed", "换种与自动化", "再点种子格换种。背包装备机器后，点转向调整出口，再点空地放置。总览里可切换角色漫游。")
		_note(ui, _tile(ui,guide), "stew", "小镇新生活", "商会交货修缮地标，餐厅给客人上菜。点击桥头的罗盘开始考察，寻找季节印章。")
		return
	if touch_mode == 1:
		_steps(ui, ui.card(body), [
			["grass", "摇杆", "左下拖动，推远跑步"],
			["hand", "轻点", "选中地块或伙伴"],
			["home", "拖动画面", "转动镜头"],
			["map", "双指捏合", "缩放画面"],
		])
		var touch = ui.grid(body, 2)
		_note(ui, _tile(ui, touch), "hand", "按住连续作业", "右侧按键会提示附近可做的事。按住可连续收获、播种或浇水，也可以按住一格田再沿田垄滑动，每格只处理一次。")
		_note(ui, _tile(ui, touch), "leaf", "跳跃和切换视角", "移动时可同时跳跃、转动镜头和选工具。双指缩放后松手不会误点。设置中可以切换固定摇杆或关闭连续农活。")
		_line(ui, ui.card(body), "bag", "再点一次选中的种子格可以换种。背包装备机器后，先按「转向」决定出口，再轻点空地放置。")
		return
	var columns = ui.grid(body, 2)
	var motion = _tile(ui, columns)
	var menus = _tile(ui, columns)
	for entry in [
		["WASD / 方向键", "移动"], ["按住 Shift", "奔跑"], ["空格", "跳跃、钓鱼时收线"],
		["鼠标单击", "使用工具、选择地块或伙伴"], ["拖动 / Q、E", "旋转镜头"],
		["滚轮", "拉近或拉远"], ["V", "切换视角"], ["F", "与附近目标互动"], ["R", "调整设备放置方向"],
	]:
		_key(ui, motion, entry[0], entry[1])
	for entry in [
		["Tab / I", "打开背包"], ["T", "工坊制作"], ["U", "科技研究"],
		["M", "集市买卖"], ["B", "选择亲本育种"], ["J", "翻开手记"],
		["L", "农事年鉴和图鉴"], ["G", "打开星图"], ["H", "查看帮助"], ["Esc", "返回或打开设置"],
	]:
		_key(ui, menus, entry[0], entry[1])
	_line(ui, ui.card(body), "seed", "数字键 1 至 8 切换快捷栏。在第 3 格已选中时再按 3，可以打开种子袋换种。")

func _season_box(ui, parent, index: int, current: int, label: String):
	var panel = ui.panel(ui.fill(ui.v(parent, 0)), ui.frame(SEASON_COLORS[index], GREEN if current == index else SEASON_EDGES[index], 10, 3 if current == index else 1, 2, 11))
	var box = ui.v(panel, 5)
	var head = ui.h(box, 6)
	ui.sprite(head, SEASON_ICONS[index], 29)
	ui.label(head, label, 20, GREEN if current == index else INK, true)
	if index == current:
		ui.sprite(head, "check", 24)
	return box

func _seasons(a, body) -> void:
	var f = a.farm
	var ui = a.ui
	var current = f.season()
	_banner(a, body, "leaf", "泥土也记得去年的收成", "在田图点选一垄，查看肥力和前茬。轮作、种花、照顾蜜蜂，按节气备货，看看明天的收购价。", "四季农事", "seasons")
	var title = "每季七天，四季一轮"
	var hint = "选当季作物，生长加快 25%。其他季节也能种，浇水会长得更快。"
	var icon = "sun"
	if a.playing:
		for id in f.crops:
			if f.hot(id):
				icon = id
				title = "%s季第 %d 天  ·  热卖%s" % [f.seasons[current], 1 + (int(f.s.day) - 1) % 7, f.items[id].name]
				hint = "今日每件收 %d 星币，精品收 %d 星币。先看看手记，留足交付物再卖。" % [f.price(id), f.price("rare_" + id)]
				break
	_banner(a, body, icon, title, hint, "去集市", "market")
	var calendar = ui.grid(body, 4)
	for i in 4:
		var box = _season_box(ui, calendar, i, current if a.playing else -1, f.seasons[i] + "季")
		for id in f.crops:
			if int(f.crops[id].season) == i:
				_line(ui, box, id, f.crops[id].name)
	var tips = ui.grid(body, 2)
	_note(ui, _tile(ui, tips), "coin", "每季 7 天，适种时快 25%", "热卖品按基价的 1.5 倍收购。手摘可能得到精品，售价是当天普通品的 3 倍。")
	_note(ui, _tile(ui, tips), "flask", "选两株，育三粒", "每种作物保留最近 8 个亲本。花 12 星币选育，播种时先用最新的优选种。A 丰产，B 早熟，cc 耐旱。")
	if a.playing:
		var row = ui.h(body)
		ui.fill(ui.btn(row, "打开种子袋", a.open.bind("seeds"), "seed", "plain", 0, 46))
		ui.fill(ui.btn(row, "去育种", a.open.bind("breed"), "flask", "green", 0, 46))

func _device(ui, row, id: String, label: String, detail: String) -> void:
	var panel = ui.panel(row, ui.frame("f9de9e", "c38445", 8, 2, 2, 6))
	panel.custom_minimum_size.x = 130
	ui.fill(panel)
	var box = ui.v(panel, 1)
	var sprite = ui.sprite(box, id, 38)
	sprite.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ui.center(ui.label(box, label, 18, INK))
	ui.center(ui.label(box, detail, 15, MUTED))

func _factory(a, body) -> void:
	var ui = a.ui
	_banner(a, body, "hammer", "把图纸铺到田里", "点建造或按 X，打开图纸。先试巡田风车，让收割头转过成熟的麦田。用田野巡游车时，点履带车驾驶。", "大地机械", "works")
	_banner(a, body, "gear", "从一对齿轮开始", "点风车或按 K 打开机械工坊。在蓝图里试车，调换齿轮，观察转速、转向和负载。面包和收成直接进入农庄背包。", "去试车", "bench")
	_banner(a, body, "book", "把发明寄给朋友", "在发明图鉴把当前装配图抄成一段文字。朋友可在自己的农庄校对后装配，彼此的物资不会被复制。", "发明图鉴", "inventions")
	_banner(a, body, "iron", "第一块铁锭，在集市前的木箱里", "白天让这条向东的生产线运转一会儿。拿铜锄点木箱，选「取出存货」。用矿镐点设备会直接回收。", "去工坊", "craft")
	var plan = ui.card(body)
	var source = ui.h(plan, 12)
	var badge = ui.panel(source, ui.frame("daedbd", "86b265", 8, 1, 2, 6))
	badge.custom_minimum_size.x = 130
	var energy = ui.h(badge, 5)
	ui.sprite(energy, "solar", 32)
	ui.label(energy, "太阳能板", 17, GREEN)
	ui.label(source, "贴着矿机北侧，日照充足时发电 10 千瓦。矿机与熔炉同时工作共用 6 千瓦。", 17, GREEN, true)
	var line = ui.h(plan, 7)
	line.alignment = BoxContainer.ALIGNMENT_BEGIN
	var devices = [
		["miner", "采矿机", "8 秒出 1 矿"],
		["belt", "传送带", "运送铁矿石"],
		["furnace", "熔炉", "6 秒炼 1 锭"],
		["belt", "传送带", "运送铁锭"],
		["chest", "木箱", "取出存货"],
	]
	for i in devices.size():
		if i > 0:
			ui.label(line, "→", 23, AMBER)
		_device(ui, line, devices[i][0], devices[i][1], devices[i][2])
	var tips = ui.grid(body, 2)
	_note(ui, _tile(ui, tips), "belt", "自己接一条线", "背包装备设备，点空地放置。按 R 调整放置方向，或点设备旋转。让每个出口正对下一格，拐弯处转动传送带。")
	_note(ui, _tile(ui, tips), "energy", "机器不动，先看状态", "缺电时用电缆把相邻设备接上电源。夜里用蓄电池或给锅炉加煤。若出口堵塞，先清空末端箱子，再检查箭头。")
	_note(ui, _tile(ui, tips), "plank", "铺一座桥", "砍树取原木，在工坊制成木板。背包装备木板，从岸边逐格向水面铺。用矿镐回收方块，别挖掉脚下的路。")
	_note(ui, _tile(ui, tips), "sprinkler", "给田里留个空位", "洒水器放在田地中央，接通电源，每 6 秒浇灌周围 5 × 5 格。收割机也能照顾这么大一片田，收完会自动补种。")
	var extra = ui.card(body)
	_line(ui, extra, "ore", "要挖赤铜或星晶，可以先采掉露天矿，再在原地放采矿机。普通地面默认产铁矿石。")
	_line(ui, extra, "gear", "需要齿轮时，在工坊的「工业与航天」里用铁锭和赤铜制作，或学会冶金学后给组装机送铁锭。")
	if a.playing:
		ui.btn(body, "查看科技研究", a.open.bind("tech"), "flask", "green", 0, 46)

func _friends(a, body) -> void:
	_banner(a, body, "heart", "有人想在河边留一张餐桌", "收获三株作物后，在居民卡上定位拜访。了解邻居的心事，带他们参加共议。盟约会改写村里的日常。", "河谷邻里", "neighbors")
	_banner(a, body, "rocket", "试着向第一座星港发出邀请", "到第五站后，用面包、木材和赤铜建立聚落。造船、经营航线，和六座星港一起推动三次纪元工程。", "星际聚落", "cosmos")
	var ui = a.ui
	var f = a.farm
	var story = a.story
	_banner(a, body, "heart", "聊一次天，再送一份喜欢的礼物", "每天首次交谈 +1，普通礼物 +2，心爱之物 +3，精品再加 1 点。每人每天收一份礼，4 点好感就有一颗心。", "拜访伙伴", "friends")
	var friends = ui.grid(body, 2)
	for id in story.npc_ids:
		var who = story.PEOPLE[id]
		var tile = _tile(ui, friends)
		var row = ui.h(tile, 8)
		ui.sprite(row, who.likes[0], 40)
		var info = ui.fill(ui.v(row, 2))
		ui.label(info, "%s  ·  %s" % [who.name, who.role], 20, GREEN, true)
		var gifts = []
		for gift in who.likes:
			gifts.append(f.items[gift].name)
		ui.label(info, "喜欢" + "、".join(gifts), 17, MUTED, true)
	var header = ui.h(body, 7)
	ui.sprite(header, "trophy", 32)
	ui.label(header, "每季第 5 至 7 天，在手记的「节庆」页交付，集齐四枚印章。", 18, INK, true)
	if a.playing:
		ui.btn(header, "手记", a.open.bind("book"), "book", "plain", 102, 44)
	var events = ui.grid(body, 4)
	for i in story.FESTS.size():
		var fest = story.FESTS[i]
		var box = _season_box(ui, events, i, f.season() if a.playing else -1, fest.title)
		for id in fest.give:
			_line(ui, box, id, "%s ×%d" % [f.items[id].name, fest.give[id]])
		ui.label(box, "「%s」印  ·  %d 星币" % [fest.seal, fest.coins], 16, AMBER, true)
	_line(ui, ui.card(body), "book", "手记中的「交付」会扣除物品。先和伙伴见面，再积累到两颗心、四颗心，继续他们的个人故事。")

func _online(a, body) -> void:
	var ui = a.ui
	_banner(a, body, "cloud", "邀请朋友来帮忙，最多八人共建", "单人游戏可离线玩。联机和云存档需要服务器，同一台服务器上的朋友才能相遇。", "联机大厅", "online")
	var steps = ui.grid(body, 2)
	_note(ui, _tile(ui, steps), "sprinkler", "常驻农庄", "登录后点「创建常驻农庄」。从第一天开始，即使无人在线，服务器也会推进生产、自动保存。可让朋友共建或仅参观。")
	_note(ui, _tile(ui, steps), "home", "临时房间", "先进入要一起玩的本机农庄。到联机大厅登录，点「创建房间」。房主离开时房间关闭，进度留在房主的存档。")
	var rules = ui.card(body)
	_line(ui, rules, "leaf", "把六位房间码发给信任的朋友。对方用自己的账号登录同一台服务器，在「拜访朋友」输入房间码。")
	_line(ui, rules, "bag", "共建时大家共享背包、星币和体力。休息和星际旅行由房主安排。常驻农庄离开后，可在联机大厅重新进入。")
	_line(ui, rules, "chest", "换设备前，手动上传到三个云存档位之一。再用同一服务器和账号登录，核对版本和时间后读取。读取会替换本机同号档，原进度转为备份。")
	var setup = ui.card(body)
	_note(ui, setup, "gear", "自己开服", "装好 Node.js 22 或更新版本，解压服务端包，在解压目录运行下方命令。常驻农庄需同版游戏程序，详见服务端说明。手机上的 127.0.0.1 指向手机自己。")
	var shell = ui.panel(setup, ui.frame("304d4d", "203c3b", 8, 1, 2, 10))
	ui.label(shell, "node valley-server/server.mjs", 18, CREAM, true)
	ui.label(setup, "在可信局域网内，可把环境变量 VALLEY_HOST 设为电脑的局域网地址后再启动。例如电脑地址为 192.168.1.8，两端都填 ws://192.168.1.8:8787。公网请使用可信的 wss:// 服务。", 17, MUTED, true)

func _mods(a, body) -> void:
	var ui = a.ui
	_banner(a, body, "gear", "写一份会自己运转的发条谱", "选日照离合器，先试运行再装入农庄。回到地面，给离合器设频道 0，看看它在黄昏时怎样变化。", "发条谱", "program")
	_banner(a, body, "flask", "给下一座农庄换个玩法", "在模组工坊启用扩展包，再新建农庄。老存档保留开局时的副本，之后停用或移除本地包也能继续玩。", "模组工坊", "mods")
	var examples = ui.grid(body, 2)
	_note(ui, _tile(ui, examples), "rice", "渡口早餐铺", "种一片河湾稻。用稻谷制作种子，再用牛奶和面粉烤面包，去手记里交付早餐。")
	_note(ui, _tile(ui, examples), "lamp", "钟楼守夜人", "试种灯芯棉，用棉花、铁锭和煤炭制作路灯。天一黑，连上电的路灯就会亮起来。")
	var box = ui.card(body)
	_note(ui, box, "grape", "试着改一份「晚霞葡萄园」", "点「打开示例」，把 id 改成不重复的小写英文名，例如 my_grapes。把葡萄的 seconds 从 85 改成 60，缩短基础生长时间。")
	_steps(ui, box, [
		["book", "编辑", "粘贴或修改 JSON"],
		["check", "导入到本机", "查看校验提示"],
		["leaf", "启用", "在新农场列表勾选"],
		["home", "新建农庄", "打开种子袋看变化"],
	])
	var limits = ui.card(body)
	_line(ui, limits, "hammer", "可改作物、配方、委托和配色。支持 UTF-8 的 .json 或 .pcmod 文件，每包最多 64 KiB。")
	_line(ui, limits, "star", "一次最多启用 8 个包。先启用所需的依赖包。如果两个包改了同一处，停用其中一个再试。")
