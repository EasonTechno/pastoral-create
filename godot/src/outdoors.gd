extends RefCounted
## State here is local to an open panel. Farm mutations go through the host.
const W = preload("res://src/world.gd")
const INK = "503320"
const QUIET = "78553b"
const GREEN = "28624e"
const GOLD = "99541c"
const RED = "a73f2f"
const SPECIES = {"chick": "小鸡", "chick2": "小鸡", "cow": "奶牛", "sheep": "绵羊", "cat": "小猫"}
const GREETING = {
	"chick": ["啄了啄你的鞋尖。", "扑腾着翅膀追阳光。"],
	"chick2": ["歪着头等一把谷粒。", "在暖和的地方打盹。"],
	"cow": ["朝你伸出了湿漉漉的鼻子。", "嚼着草，轻轻摇铃。"],
	"sheep": ["凑近来蹭了蹭你的手。", "一团小云朵，睡着啦。"],
	"cat": ["尾巴在脚边绕了个问号。", "把捡来的星莓推到你脚边。"],
}
const LANDMARKS = {
	"cottage": ["农舍", "home"], "market": ["集市", "cart"],
	"mill": ["工坊", "hammer"], "tower": ["钟楼", "clock"],
}
const PLANETS = ["home", "leaf", "crystal"]
const ORE_COLORS = {"ore": "d28e6a", "copper": "fa8742", "coal": "554146", "stone": "ced3c2", "crystal": "89f4ff"}
const TREE_COLORS = {"pine": "267462", "pink": "f7a8ae", "gold": "f2b64f", "oak": "478345"}
const CAST_DELAY = 1.35
const SWEEP = 1.64
const TROUT_ZONE = 0.175
const KOI_ZONE = 0.048

var resting := false
var tips := false
var pet := ""
var started := -1
var reeled := false
var bite := 0.5
var cursor := 0.0
var time := 0.0
var water: Control
var cast_label: Label
var reel_button: Button
var cast_at := Vector2i.ZERO
var closeup := false
var chart_center := Vector2i.ZERO
var cursor_tile := Vector2i.ZERO
var centered := false
var chart: Control
var coordinate: Label
var sheet: Texture2D
var landmarks := []
var symbols := []
var origin := Vector2i.ZERO
var span := Vector2i.ZERO

func reset() -> void:
	resting = false
	tips = false
	pet = ""
	started = -1
	reeled = false
	water = null
	cast_label = null
	reel_button = null
	closeup = false
	centered = false
	chart = null
	coordinate = null
	sheet = null
	landmarks.clear()
	symbols.clear()

func render(a, page: String, body: VBoxContainer) -> void:
	match page:
		"home": _home(a, body)
		"animal": _animals(a, body)
		"fish": _fish(a, body)
		"map": _map(a, body)

func _canvas(parent, w: int, h: int, interactive := false) -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2(w, h)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.clip_contents = true
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	if interactive:
		node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(node)
	return node

func _night_scene(c: Control, hour: float, season: int) -> void:
	var width := c.size.x
	var h := c.size.y
	var night := hour < 6 or hour >= 18
	var ground := [Color("86b557"), Color("65a968"), Color("d29448"), Color("dae7dc")][season] as Color
	if night:
		ground = ground.darkened(0.36)
	c.draw_rect(Rect2(0, 0, width, h), Color("253c62") if night else Color("80cec9"))
	c.draw_circle(Vector2(width * 0.75, h * 0.28), 18, Color("ffec9d") if night else Color("ffdc74"))
	if night:
		c.draw_circle(Vector2(width * 0.75 + 8, h * 0.28 - 6), 16, Color("253c62"))
		for i in 17:
			c.draw_rect(Rect2(W.rand_at(i, 7) * width, W.rand_at(i, 11) * h * 0.56, 2, 2), Color("fff4c0"))
	for f in [0.18, 0.76]:
		var center := Vector2(width * f, h * 1.04)
		c.draw_circle(center, h * 0.56, ground.darkened(0.16))
	c.draw_rect(Rect2(0, h * 0.72, width, h * 0.28), ground)
	for x in [width * 0.11, width * 0.79, width * 0.9]:
		c.draw_rect(Rect2(x - 3, h * 0.58, 6, 31), Color("754533"))
		for i in 3:
			c.draw_circle(Vector2(x, h * 0.5 + i * 10), 11 + i * 3, Color("36715d").lightened(i * 0.04))
	var home := Vector2(width * 0.43, h * 0.81)
	c.draw_rect(Rect2(home.x - 30, home.y - 41, 60, 42), Color("efae65"))
	c.draw_rect(Rect2(home.x + 13, home.y - 65, 9, 25), Color("7b4c45"))
	for i in 6:
		c.draw_rect(Rect2(home.x - 10 - i * 6, home.y - 65 + i * 5, 20 + i * 12, 6), Color("bc5938"))
	c.draw_rect(Rect2(home.x - 40, home.y - 35, 80, 6), Color("784133"))
	c.draw_rect(Rect2(home.x - 8, home.y - 24, 16, 25), Color("804638"))
	for x in [home.x - 20, home.x + 20]:
		c.draw_rect(Rect2(x - 6, home.y - 23, 12, 12), Color("fff092"))
		c.draw_line(Vector2(x, home.y - 23), Vector2(x, home.y - 11), Color("854e32"), 2)
	c.draw_line(home + Vector2(-55, 2), home + Vector2(54, 2), ground.darkened(0.2), 4)

func _rest(a, confirm: bool) -> void:
	if confirm:
		if (a.guest and not a.net.is_owner):
			a.toast("请让房主安排休息。")
			return
		a.do("sleep", [])
		a.close()
	else:
		resting = not resting
		a.refresh(false)

func _guide(a) -> void:
	tips = not tips
	a.refresh(false)

func _fed(a) -> int:
	var s: Dictionary = a.farm.s
	var count := 0
	for id in a.ANIMAL_NAMES:
		count += int(s.animals.get(id, 0) == s.day)
	return count

func _home(a, body) -> void:
	var ui = a.ui
	var f = a.farm
	var s: Dictionary = f.s
	var day := int(s.day)
	var box = ui.card(body)
	var row = ui.h(box, 15)
	var pic := _canvas(row, 195, 119)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pic.draw.connect(_night_scene.bind(pic, float(s.hour), f.season()))
	var text = ui.fill(ui.v(row, 7))
	var date := "第 %d 年 · %s季第 %d 天" % [1 + floori((day - 1) / 28.0), f.seasons[f.season()], 1 + (day - 1) % 7]
	ui.label(text, date + "　" + f.WEATHER_NAMES[f.weather()], 22, INK, true)
	var energy = ui.h(text, 6)
	ui.sprite(energy, "energy", 27)
	ui.label(energy, "体力 %d / 100" % int(s.energy), 19, GREEN)
	var tomorrow: bool = s.hour >= 6
	var hint := "休息后体力回满，田里作物成熟。"
	if tomorrow:
		hint += " 日单会换新。"
		if day % 7 == 0:
			hint += " 明天换季。"
	else:
		hint += " 现在休息不会跨日。"
	ui.label(text, hint, 17, QUIET, true)
	var actions = ui.v(row, 6)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	if resting:
		ui.btn(actions, "确认休息", _rest.bind(a, true), "moon", "green", 172, 50)
		ui.btn(actions, "再等等", _rest.bind(a, false), "", "plain", 172, 45)
	else:
		var title := "明早 6 点起" if tomorrow else "睡到 6 点"
		if (a.guest and not a.net.is_owner):
			title = "由房主安排"
		ui.btn(actions, title, _rest.bind(a, false), "moon", "green", 172, 54).disabled = (a.guest and not a.net.is_owner)
	if resting:
		ui.label(box, "要休息了吗？休息时机器暂停运转，其他星球上的田地不受影响。", 18, RED, true)
	var columns = ui.h(body, 12)
	var yard = ui.card(ui.fill(ui.v(columns, 0)))
	var shore = ui.card(ui.fill(ui.v(columns, 0)))
	for card in [yard, shore]:
		var is_yard: bool = card == yard
		var title_bar = ui.h(card)
		ui.sprite(title_bar, "egg" if is_yard else "koi", 34)
		var status := "今日照料　%d / 5" % _fed(a) if is_yard else "成功收线　%d 次" % int(s.stats.get("fish", 0))
		ui.label(title_bar, status, 21, INK)
		if is_yard:
			ui.label(card, "小鸡爱吃谷物，小猫等着鲜鱼。每天喂一次，收下它们的回礼。", 18, QUIET, true)
			ui.btn(card, "看看小动物", a.open.bind("animal"), "heart", "gold", 0, 48)
		else:
			ui.label(card, "去河边点水面抛竿。等浮标立起来，瞄准金色区域收线。", 18, QUIET, true)
			ui.btn(card, "收起指南" if tips else "钓鱼指南", _guide.bind(a), "fish", "gold", 0, 48)
	if tips:
		_fishing_guide(a, body)
	var links = ui.h(body, 9)
	ui.fill(ui.btn(links, "山谷手记", a.open.bind("book"), "book", "plain", 0, 48))
	ui.fill(ui.btn(links, "农事年鉴", a.open.bind("almanac"), "leaf", "plain", 0, 48))
	ui.fill(ui.btn(links, "农庄升级", a.open.bind("renovate"), "hammer", "gold", 0, 48))
	ui.fill(ui.btn(links, "地图与航线", a.open.bind("map"), "map", "plain", 0, 48))
	ui.fill(ui.btn(links, "农庄指南", a.open.bind("help"), "star", "plain", 0, 48))

func _pet_face(c: Control, id: String) -> void:
	var mid := c.size * 0.5
	var fur := Color({"chick": "ffdd60", "chick2": "ffa849", "cat": "e58b43", "cow": "fff6e0", "sheep": "98725d"}[id])
	var brown := Color("60392c")
	if id == "sheep":
		for i in 11:
			var tuft := mid + Vector2.from_angle(TAU * i / 11.0) * 19
			c.draw_circle(tuft, 8, Color("fffdf1"))
	elif id == "cat":
		for side in [-1, 1]:
			c.draw_colored_polygon(PackedVector2Array([mid + Vector2(21 * side, -24), mid + Vector2(3 * side, -14), mid + Vector2(21 * side, -1)]), fur)
	elif id == "cow":
		for side in [-1, 1]:
			c.draw_circle(mid + Vector2(side * 20, -8), 8, brown)
			c.draw_circle(mid + Vector2(side * 14, -18), 5, Color("d19959"))
	else:
		for i in 3:
			c.draw_circle(mid + Vector2(i * 6 - 6, -19), 5, Color("d84e32"))
	c.draw_circle(mid, 21, fur)
	if id == "cow":
		c.draw_circle(mid + Vector2(-8, -6), 10, Color("8b5844"))
		c.draw_circle(mid + Vector2(0, 9), 12, Color("f1a688"))
		for x in [-5, 5]:
			c.draw_circle(mid + Vector2(x, 8), 2, brown)
	elif id.begins_with("chick"):
		c.draw_colored_polygon(PackedVector2Array([mid + Vector2(-8, 3), mid + Vector2(8, 3), mid + Vector2(0, 11)]), Color("d27026"))
	else:
		c.draw_circle(mid + Vector2(0, 5), 3, Color("f6ac91"))
		c.draw_line(mid + Vector2(-4, 10), mid + Vector2(4, 10), brown, 2)
	for x in [-9, 9]:
		c.draw_circle(mid + Vector2(x, -3), 3.3, Color("392626"))
		c.draw_circle(mid + Vector2(x + 1, -4), 1, Color.WHITE)

func _animals(a, body) -> void:
	var ui = a.ui
	var s: Dictionary = a.farm.s
	if a.animal in SPECIES:
		pet = a.animal
	a.animal = ""
	var ids: Array = a.ANIMAL_NAMES.keys()
	if pet in ids:
		ids.erase(pet)
		ids.push_front(pet)
	var top = ui.h(body)
	ui.sprite(top, "heart", 30)
	var hint := "今日照料 %d / 5　·　每只每天喂一次，消耗一份食物。" % _fed(a)
	if s.planet != 0:
		hint = "小动物留在星穗谷，回去后再来喂食吧。"
	ui.label(top, hint, 18, QUIET, true)
	if s.planet == 0:
		ui.btn(top, "买食物", a.open.bind("market"), "cart", "gold", 126, 45)
	else:
		ui.btn(top, "看航线", a.open.bind("map"), "rocket", "gold", 126, 45)
	for id in ids:
		var row = ui.h(ui.card(body), 12)
		var face := _canvas(row, 64, 58)
		face.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		face.draw.connect(_pet_face.bind(face, id))
		var fed: bool = s.animals.get(id, 0) == s.day
		var cost: String = a.ITEM_COST[id]
		var reward: String = a.PRODUCT[id]
		var stock := int(s.inv.get(cost, 0))
		var story = ui.fill(ui.v(row, 1))
		ui.label(story, "%s  ·  %s" % [a.ANIMAL_NAMES[id], SPECIES[id]], 21, GREEN if id == pet else INK)
		ui.label(story, GREETING[id][int(fed)], 17, QUIET, true)
		var goods = ui.fill(ui.v(row, 1))
		var food = ui.h(goods, 6)
		ui.sprite(food, cost, 26)
		ui.label(food, "%s　库存 %d" % [a.farm.items[cost].name, stock], 17, GREEN if stock else RED, true)
		var gift = ui.h(goods, 6)
		ui.sprite(gift, reward, 26)
		ui.label(gift, "回礼　%s ×%d" % [a.farm.items[reward].name,a.renovate.gift_qty(s,id)], 17, GOLD, true)
		var text := ("已照料" if fed else ("喂食" if stock > 0 else "缺食物"))
		var action = ui.btn(row, text, a.do.bind("pet", [id]), "check" if fed else "heart", "green", 142, 49)
		action.disabled = fed or stock < 1 or s.planet != 0

func _fishing_guide(a, parent) -> void:
	var ui = a.ui
	var box = ui.card(parent)
	ui.label(box, "东边的河　·　过桥前后都能钓", 20, GREEN)
	ui.label(box, "点击河水抛竿。等白色指针移动，点水面、点收线或按空格。指针会往返游动，可以等下一趟。每次收线消耗 2 点体力。", 18, QUIET, true)
	_fish_legend(a, box)

func _fish_legend(a, parent) -> void:
	var ui = a.ui
	var row = ui.h(parent, 7)
	for entry in [["fish", "蓝", "265c79"], ["trout", "绿", GREEN], ["koi", "金", GOLD]]:
		var id: String = entry[0]
		ui.sprite(row, id, 34)
		var n := int(a.farm.s.catches.get(id, 0))
		ui.label(row, "%s区 · %s　%d 条" % [entry[1], a.farm.items[id].name, n], 18, entry[2], true)

func _fish(a, body) -> void:
	var ui = a.ui
	if started == -1 or cast_at != a.fish_tile:
		started = Time.get_ticks_msec()
		a.cast_started = started
		reeled = false
		cast_at = a.fish_tile
		bite = 0.25 + W.rand_at(cast_at.x, cast_at.y, started % 100000) * 0.50
	var box = ui.card(body)
	var top = ui.h(box, 7)
	ui.sprite(top, "water", 32)
	cast_label = ui.label(top, "浮标落水，等鱼儿靠近……", 21, GREEN, true)
	ui.sprite(top, "energy", 25)
	ui.label(top, "体力 %d　·　需 2" % int(a.farm.s.energy), 18, QUIET)
	water = _canvas(box, 400, 208, true)
	water.draw.connect(_draw_water.bind(water))
	water.gui_input.connect(_fish_press.bind(a, water))
	_fish_legend(a, box)
	var row = ui.h(body, 12)
	ui.label(row, "指针经过金色时收线。可以等下一趟，取消不消耗体力。", 18, QUIET, true)
	ui.btn(row, "取消", a.close, "", "plain", 106, 57)
	reel_button = ui.btn(row, "收线 · 空格", reel.bind(a), "fish", "green", 210, 60)
	update(a)

func _pressed(event: InputEvent) -> bool:
	return (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or \
		(event is InputEventScreenTouch and event.pressed)

func _fish_press(event: InputEvent, a, c: Control) -> void:
	if _pressed(event):
		c.accept_event()
		reel(a)

func _elapsed() -> float:
	return (Time.get_ticks_msec() - started) * 0.001

func update(a) -> void:
	if started < 0 or reeled or not is_instance_valid(water) or not is_instance_valid(reel_button):
		return
	time = _elapsed()
	cursor = pingpong(maxf(0.0, time - CAST_DELAY) / SWEEP, 1.0)
	var enough: bool = a.farm.s.energy >= 2
	var live := time >= CAST_DELAY and enough
	reel_button.disabled = not live
	if not enough:
		cast_label.text = "体力不足，吃点东西再来吧。"
	elif live:
		cast_label.text = "鱼咬钩了！点水面、按空格或点收线。"
	else:
		cast_label.text = "浮标落水，等鱼儿靠近……"
	water.queue_redraw()

func _grade(where: float) -> int:
	var gap := absf(where - bite)
	return 2 if gap <= KOI_ZONE else (1 if gap <= TROUT_ZONE else 0)

func reel(a) -> void:
	if started < 0 or reeled or not is_instance_valid(water):
		return
	if a.farm.s.energy < 2:
		a.toast("需要 2 点体力，吃点东西再来吧。")
		return
	if time < CAST_DELAY:
		a.toast("等鱼儿靠近，白色指针动起来再收线。")
		return
	# Score the needle the player saw, not a position extrapolated at input time.
	reeled = true
	a.do("fish", [cast_at.x, cast_at.y, _grade(cursor)])
	a.close()

func _swim(c: Control, pos: Vector2, kind: int, facing: int, phase: float) -> void:
	var base := Color(["83cfec", "7c9acc", "fff3cf"][kind])
	var accent := Color(["3283a4", "455c93", "ed6b31"][kind])
	var edge := Color("204f61")
	var wave := sin(phase * 2.3)
	c.draw_set_transform(pos, wave * 0.05, Vector2(facing, 1))
	var tail := PackedVector2Array([Vector2(-9, 0), Vector2(-29, -10 + 4 * wave),
		Vector2(-25, 4 * wave), Vector2(-29, 10 + 4 * wave)])
	c.draw_colored_polygon(tail, accent)
	c.draw_polyline(tail, edge, 1.5)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-12, -5), Vector2(-9, -15), Vector2(7, -8)]), accent)
	var outline := PackedVector2Array([Vector2(-18, 0), Vector2(-9, -9), Vector2(6, -10),
		Vector2(15, -6), Vector2(20, 0), Vector2(14, 7), Vector2(1, 10), Vector2(-10, 7), Vector2(-18, 0)])
	c.draw_colored_polygon(outline.slice(0, 8), base)
	c.draw_polyline(outline, edge, 2.0)
	c.draw_line(Vector2(-7, 5), Vector2(8, 5), Color("fff4bd"), 2.0)
	c.draw_circle(Vector2(-7, -3), 4 if kind == 2 else 2.5, accent)
	c.draw_circle(Vector2(2, -6), 3, accent)
	c.draw_colored_polygon(PackedVector2Array([Vector2(2, 0), Vector2(-7, 9 + 3 * wave), Vector2(-8, 2)]), accent)
	c.draw_circle(Vector2(11, -2), 3.5, Color("fffbe2"))
	c.draw_circle(Vector2(12, -2), 2.1, Color("233748"))
	c.draw_set_transform(Vector2.ZERO, 0)

func _draw_water(c: Control) -> void:
	var w := c.size.x
	var h := c.size.y
	var area := w - 58.0
	var line := h - 48.0
	var x := 29.0 + area * cursor
	var active := time >= CAST_DELAY
	var surface := 61.0
	var anchor := Vector2(x, surface + sin(time * 4.5) * 2.4)
	if not active:
		anchor.x = lerpf(w - 80, 29, smoothstep(0.0, CAST_DELAY, time))
		anchor.y -= sin(PI * time / CAST_DELAY) * 36
	for i in 9:
		var shade := Color("76d3cb").lerp(Color("1d5268"), i / 8.0)
		c.draw_rect(Rect2(0, h * i / 9.0, w, h / 9.0 + 1), shade)
	for i in 42:
		var start := Vector2(fposmod(i * 81.0 + sin(i + time * 1.3) * 6, w), 6 + W.rand_at(i, 1) * 106)
		c.draw_line(start, start + Vector2(8 + 24 * W.rand_at(i, 6), 0), Color("dcfff754"), 2)
	for i in 5:
		var phase := time * 1.8 + i * 1.7
		var pos := Vector2(w * (0.11 + 0.19 * i) + sin(time * 0.8 + i) * 21, 90 + sin(phase) * 16)
		var facing := 1 if cos(time * 0.8 + i) >= 0 else -1
		_swim(c, pos, [0, 1, 0, 2, 0][i], facing, phase)
		var offset := fposmod(time * 16 + i * 7, 35.0)
		c.draw_arc(pos + Vector2(24 * facing, -offset), 3, 0, TAU, 12, Color("d7ffffba"), 1)
	for i in 3:
		var lily := Vector2(38 + i * 45, 23 + sin(0.8 * time + i) * 6 + i % 2 * 13)
		c.draw_set_transform(lily, 0.05, Vector2(1.0, 0.53))
		c.draw_circle(Vector2(0, 4), 21, Color("427d65"))
		c.draw_circle(Vector2.ZERO, 21, Color("81b759"))
		c.draw_line(Vector2.ZERO, Vector2(19, 2), Color("5d984a"), 2)
		c.draw_set_transform(Vector2.ZERO, 0)
		if i == 1:
			for side in [-1, 0, 1]:
				c.draw_circle(lily + Vector2(side * 6, -11 + absi(side) * 5), 6, Color("ffc1bc"))
			c.draw_circle(lily + Vector2(0, -5), 4, Color("ffda72"))
	# The fishing line and float travel together above the ruler.
	c.draw_line(Vector2(w * 0.75, -7), anchor, Color("f6f6d5bb"), 1.5, true)
	for i in 2:
		var ripple := fposmod(time * 15.0 + i * 13, 26.0)
		c.draw_set_transform(anchor + Vector2(0, 6), 0, Vector2(1.0, 0.32))
		c.draw_arc(Vector2.ZERO, 7 + ripple, 0, TAU, 32, Color(0.9, 1.0, 0.94, 1.0 - ripple / 26.0), 3.0)
		c.draw_set_transform(Vector2.ZERO, 0)
	c.draw_line(anchor + Vector2(0, -26), anchor, Color("6c382b"), 3.5)
	c.draw_circle(anchor, 12, Color("6d3b2d"))
	c.draw_circle(anchor, 10, Color("fff8d3"))
	c.draw_arc(anchor, 5, PI, TAU, 20, Color("e65332"), 10)
	c.draw_rect(Rect2(23, line - 6, area + 12, 38), Color("153c4b"))
	c.draw_rect(Rect2(29, line, area, 26), Color("4c9bce"))
	for pair in [[TROUT_ZONE, "64c879"], [KOI_ZONE, "ffcf44"]]:
		var radius := float(pair[0])
		c.draw_rect(Rect2(29 + area * (bite - radius), line, area * 2 * radius, 26), Color(pair[1]))
	for k in 21:
		var tick := Vector2(29 + area * k / 20.0, line + 26)
		c.draw_line(tick, tick - Vector2(0, 5 if k % 5 else 9), Color("153c4b87"), 1.5)
	var tip := Vector2(29 + area * bite, line - 17)
	c.draw_colored_polygon(PackedVector2Array([tip + Vector2(-8, 0), tip + Vector2(0, -8), tip + Vector2(8, 0), tip + Vector2(0, 8)]), Color("ffe687"))
	if active:
		c.draw_rect(Rect2(x - 5, line - 9, 10, 44), Color("282d39"))
		c.draw_rect(Rect2(x - 3, line - 7, 6, 40), Color("fffbd9"))
	else:
		c.draw_rect(Rect2(29, line, area * time / CAST_DELAY, 26), Color("fffbe34e"))

func _map(a, body) -> void:
	var ui = a.ui
	var f = a.farm
	var s: Dictionary = f.s
	var planet := int(s.planet)
	if not centered:
		chart_center = Vector2i(a.world.survey_center.round()) if a.world.survey else Vector2i(roundi(s.player.x), roundi(s.player.z))
		cursor_tile = chart_center
		centered = true
	var columns = ui.h(body, 13)
	var left = ui.card(ui.fill(ui.v(columns, 0)))
	var heading = ui.h(left, 6)
	ui.sprite(heading, "map", 30)
	ui.label(heading, "%s · 正北朝上" % f.regions[planet], 20, INK, true)
	ui.btn(heading, "定位", _locate.bind(a), "", "plain", 77, 42)
	ui.btn(heading, "全景" if closeup else "放大", _zoom.bind(a), "", "plain", 77, 42)
	chart = _canvas(left, 414, 342, true)
	chart.draw.connect(_draw_chart.bind(chart, ui, s, a.world))
	chart.gui_input.connect(_inspect.bind(a))
	coordinate = ui.label(left, "", 18, GREEN, true)
	_redraw_map(a)
	var side = ui.v(columns, 9)
	side.custom_minimum_size.x = 285
	var departures = ui.card(side)
	var header = ui.h(departures, 6)
	ui.sprite(header, "rocket", 35)
	ui.label(header, "星际航线", 22, INK)
	ui.btn(departures, "云梭船坞", a.open.bind("airship"), "gear", "gold", 0, 48)
	var can_fly: bool = s.inv.get("rocket", 0) > 0
	for i in f.regions.size():
		var here: bool = i == planet
		var text: String = f.regions[i] + (" · 所在地" if here else " · 启航")
		var button = ui.btn(departures, text, _travel.bind(a, i), PLANETS[i], "gold" if here else "green", 0, 50)
		button.disabled = here or (a.guest and not a.net.is_owner) or (not can_fly and i != 0)
	if (a.guest and not a.net.is_owner):
		ui.label(departures, "由房主选择全队的目的地。", 17, QUIET, true)
	elif not can_fly:
		ui.label(departures, "研究恒星能源，再去工坊造一艘星际飞船。", 17, QUIET, true)
		var shortcuts = ui.h(departures, 6)
		ui.fill(ui.btn(shortcuts, "研究", a.open.bind("tech"), "flask", "plain", 0, 44))
		ui.fill(ui.btn(shortcuts, "工坊", a.open.bind("craft"), "hammer", "plain", 0, 44))
	else:
		ui.label(departures, "同一艘飞船可以往返。离开的星球会暂停生产。", 17, QUIET, true)
	var key = ui.card(side)
	ui.btn(key, "移到选中位置", _goto.bind(a), "map", "green", 0, 49)
	if planet == 0:
		var legend = ui.grid(key, 2)
		for id in LANDMARKS:
			var line = ui.h(legend, 5)
			ui.sprite(line, LANDMARKS[id][1], 25)
			ui.label(line, LANDMARKS[id][0], 17, INK)
	else:
		ui.label(key, "菱形为矿点，蓝色为水面，白色箭头指向你的朝向。", 17, QUIET, true)

func _travel(a, i: int) -> void:
	if (a.guest and not a.net.is_owner) or i == int(a.farm.s.planet):
		return
	a.do("travel", [i])
	if i == int(a.farm.s.planet):
		a.close()

func _goto(a) -> void:
	a.survey_to(cursor_tile.x,cursor_tile.y)

func _locate(a) -> void:
	var player: Dictionary = a.farm.s.player
	chart_center = Vector2i(a.world.survey_center.round()) if a.world.survey else Vector2i(roundi(player.x), roundi(player.z))
	cursor_tile = chart_center
	_redraw_map(a)

func _zoom(a) -> void:
	closeup = not closeup
	chart_center = cursor_tile
	a.refresh()

func _inspect(event: InputEvent, a) -> void:
	if not _pressed(event):
		return
	chart.accept_event()
	var coords: Vector2 = event.position / chart.size * Vector2(span)
	cursor_tile = origin + Vector2i(coords.floor()).clamp(Vector2i.ZERO, span - Vector2i.ONE)
	_describe(a)
	chart.queue_redraw()

func _describe(a) -> void:
	var s: Dictionary = a.farm.s
	var x := cursor_tile.x
	var z := cursor_tile.y
	var k := W.key(x, z)
	var building := W.building(s, x, z)
	var feature := W.feature(s, x, z)
	var detail := ""
	if building != "":
		detail = LANDMARKS[building][0]
	elif W.bridge(s, x, z):
		detail = "木桥"
	elif W.water(s, x, z):
		detail = "水面 · 可钓鱼"
	elif k in s.plots:
		var crop: Dictionary = s.plots[k]
		detail = "空田" if crop.id == "" else "%s · %d%%" % [a.farm.items[crop.id].name, floori(crop.growth * 100)]
	elif k in s.machines:
		detail = a.farm.items[s.machines[k].id].name
	elif k in s.props:
		detail = "木篱笆"
	elif feature in TREE_COLORS:
		detail = "树木 · 可采伐"
	elif feature in ORE_COLORS:
		detail = a.farm.items[feature].name + " · 可采集"
	elif feature != "":
		detail = "农庄设施"
	else:
		var terrain := W.terrain(s, x, z)
		detail = "小径" if terrain == "path" else a.farm.items.get(terrain, {}).get("name", "原野")
	coordinate.text = "X %d　Z %d　·　%s　·　高度 %d" % [x, z, detail, W.elev(s, x, z)]

func _ground(s: Dictionary, x: int, z: int, k: String, level: int, season: int) -> Color:
	if W.bridge(s, x, z):
		return Color("d19a57")
	if level < 0 and not k in s.edits:
		return Color("4bacc4") if level == -1 else Color("3383a2")
	if k in s.plots:
		var plot: Dictionary = s.plots[k]
		if plot.id == "":
			return Color("a76c3c")
		return Color("fbd155") if plot.growth >= 1.0 else Color("65954c")
	if k in s.machines:
		return Color("805878")
	if k in s.props:
		return Color("995628")
	if W.building(s, x, z) != "":
		return Color("be6745")
	if W.path(s, x, z):
		return Color("ecd199")
	var color := Color(["a4c96f", "8aba65", "dab26b", "dbe7da"][season])
	if s.planet == 1:
		color = Color("b2ce88")
	elif s.planet == 2:
		color = Color("e6a269")
	if level > 5:
		color = Color("b7ac97")
	if k in s.edits:
		var terrain: String = s.edits[k].get("type", "")
		color = Color({"brick": "bf6e48", "sand": "f0d897", "stone": "a9a099", "plank": "c5854e", "glass": "a9deda"}.get(terrain, color.to_html()))
	return color.darkened(clampf(level * 0.022 + W.rand_at(x, z, 43) * 0.055, 0.0, 0.25))

func _redraw_map(a) -> void:
	var s: Dictionary = a.farm.s
	span = Vector2i(31, 21) if closeup else Vector2i(65, 45)
	origin = chart_center - Vector2i(span.x >> 1, span.y >> 1)
	var surface := Image.create(span.x, span.y, false, Image.FORMAT_RGBA8)
	var season: int = a.farm.season()
	symbols.clear()
	landmarks.clear()
	# One nearest-filtered pixel per actual tile. Compute terrain only at map changes.
	for row in span.y:
		var z := origin.y + row
		for col in span.x:
			var x := origin.x + col
			var k := W.key(x, z)
			var level := W.elev(s, x, z)
			surface.set_pixel(col, row, _ground(s, x, z, k, level, season))
			if level < 0:
				continue
			var id := W.feature(s, x, z)
			if id in TREE_COLORS or id in ORE_COLORS:
				symbols.append([Vector2(col + 0.5, row + 0.5), id])
	if s.planet == 0:
		for id in LANDMARKS:
			var house: Array = W.HOUSES[id]
			var cell := Vector2i(house[0], house[1]) - origin
			if Rect2i(Vector2i.ZERO, span).has_point(cell):
				landmarks.append([Vector2(cell) + Vector2(0.5, 0.5), LANDMARKS[id][1]])
	sheet = ImageTexture.create_from_image(surface)
	_describe(a)
	chart.queue_redraw()

func _draw_chart(c: Control, ui, s: Dictionary, world) -> void:
	if not sheet or span == Vector2i.ZERO:
		return
	c.draw_texture_rect(sheet, Rect2(Vector2.ZERO, c.size), false)
	var scale := c.size / Vector2(span)
	for symbol in symbols:
		var pos: Vector2 = symbol[0] * scale
		var id: String = symbol[1]
		if id in TREE_COLORS:
			var radius := 6.0 if closeup else 3.3
			c.draw_circle(pos + Vector2(0, 1), radius + 0.7, Color("466440"))
			c.draw_circle(pos, radius, Color(TREE_COLORS[id]))
		else:
			var w := 6.5 if closeup else 3.5
			var diamond := PackedVector2Array([pos - Vector2(w, 0), pos - Vector2(0, w), pos + Vector2(w, 0), pos + Vector2(0, w), pos - Vector2(w, 0)])
			c.draw_colored_polygon(diamond.slice(0, 4), Color(ORE_COLORS[id]))
			c.draw_polyline(diamond, Color("544330"), 1)
	for entry in landmarks:
		var pos: Vector2 = entry[0] * scale
		c.draw_circle(pos, 14, Color("804a30"))
		c.draw_circle(pos, 12, Color("ffeab2"))
		c.draw_texture_rect(ui.texture(entry[1]), Rect2(pos - Vector2(11, 11), Vector2(22, 22)), false)
	var selected := (Vector2(cursor_tile - origin) + Vector2(0.5, 0.5)) * scale
	c.draw_circle(selected, 12, Color("633820"), false, 4.5, true)
	c.draw_circle(selected, 12, Color("ffdc63"), false, 2.5, true)
	var at: Vector2 = world.survey_center if world.survey else Vector2(s.player.x, s.player.z)
	var here := (at - Vector2(origin) + Vector2(0.5, 0.5)) * scale
	var front := Vector2(-sin(world.view_yaw()),-cos(world.view_yaw())) if world.survey else Vector2(sin(s.player.face), cos(s.player.face))
	var right := front.orthogonal()
	c.draw_circle(here, 9, Color("bb4433"))
	c.draw_colored_polygon(PackedVector2Array([here + front * 14, here - front * 6 - right * 6, here - front * 3, here - front * 6 + right * 6]), Color("fffde5"))
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color("80542e"), false, 4)
