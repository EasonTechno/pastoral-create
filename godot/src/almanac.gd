extends RefCounted
## A read-only view of the calendar and collection records. Date previews use
## their own clock so browsing into next year never advances a farm or its RNG.

const Farm = preload("res://src/farm.gd")
const Outdoors = preload("res://src/outdoors.gd")
const Story = preload("res://src/story.gd")
const INK = "503320"
const QUIET = "78553b"
const GREEN = "28624e"
const AMBER = "9c511c"
const ROSE = "a53f2c"
const CATCHES = ["fish", "trout", "koi"]
const SKIES = {
	"sun": "晴天日照充足，适合开动太阳能生产线。",
	"cloud": "多云时日照打八折。给电网接上蓄电池。",
	"rain": "阵雨会浇透整片田。趁雨多播几行种子。",
	"snow": "飘雪不会浇湿农田。别忘了给幼苗浇水。",
}
const SEASON_INK = ["3b7051", "266778", "98512a", "485d87"]
const SEASON_TINT = ["edf3c4", "c4eee0", "ffdfaf", "dce9ff"]
const SEASON_ICONS = ["leaf", "sun", "pumpkin", "crystal"]
const TAB_ICONS = ["clock", "wheat", "fish", "heart"]

var _tab = 0
var _date = 0
var _crop = ""
var _sample = 0
var _forecast = Farm.new()
var _portraits = Outdoors.new()

func reset() -> void:
	_tab = 0
	_date = 0
	_crop = ""
	_sample = 0

func _turn(a, tab: int) -> void:
	_tab = tab
	a.refresh(false)

func _select_day(a, day: int) -> void:
	_date = day
	a.refresh(false)

func _select_crop(a, id: String, sample: int = 0) -> void:
	_crop = id
	_sample = sample
	a.refresh(false)

func _seen(source: Dictionary, ids: Array, prefix: String = "") -> int:
	var count = 0
	for id in ids:
		count += int(source.get(prefix + id, 0) > 0)
	return count

func render(a, _page: String, body: VBoxContainer) -> void:
	var ui = a.ui
	var f = a.farm
	var s = f.s
	var titles = [
		"四季历",
		"作物  %d / %d" % [_seen(s.stats, f.crops.keys(), "harvest_"), f.crops.size()],
		"渔获  %d / 3" % _seen(s.catches, CATCHES),
		"牧场  %d / 5" % _seen(s.animals, a.ANIMAL_NAMES.keys()),
	]
	var tabs = ui.h(body, 8)
	for i in titles.size():
		ui.fill(ui.btn(tabs, titles[i], _turn.bind(a, i), TAB_ICONS[i], "green" if i == _tab else "plain", 0, 48))
	match _tab:
		0: _calendar(a, body)
		1: _crops(a, body)
		2: _fish(a, body)
		3: _animals(a, body)

func _canvas(parent, height: int, width: int = 0) -> Control:
	var node = Control.new()
	node.custom_minimum_size = Vector2(width, height)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL if not width else Control.SIZE_SHRINK_CENTER
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.clip_contents = true
	parent.add_child(node)
	return node

func _open(ui, parent, a, page: String, text: String, icon: String, kind: String = "plain") -> void:
	ui.fill(ui.btn(parent, text, a.open.bind(page), icon, kind, 0, 45))

func _year(day: int) -> int:
	return 1 + floori((day - 1) / 28.0)

func _date_text(f, day: int) -> String:
	return "%s季 %d 日" % [f.seasons[floori((day - 1) / 7.0) % 4], 1 + (day - 1) % 7]

func _when(delta: int) -> String:
	if delta == 0:
		return "今天"
	if delta == 1:
		return "明天"
	if delta == -1:
		return "昨天"
	return "%d 天%s" % [absi(delta), "后" if delta > 0 else "前"]

func _sky(day: int) -> String:
	_forecast.s.day = day
	return _forecast.weather()

func _calendar(a, body) -> void:
	var ui = a.ui
	var f = a.farm
	var today = int(f.s.day)
	if _date < 1 or _year(_date) < _year(today):
		_date = today
	var year = _year(_date)
	var first = (year - 1) * 28 + 1
	var layout = ui.h(body, 12)
	var left = ui.v(layout, 0)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.28
	var table = ui.card(left)
	var bar = ui.h(table, 7)
	ui.label(bar, "第 %d 年" % year, 22, INK, true)
	ui.btn(bar, "今天", _select_day.bind(a, today), "", "cream", 80, 42)
	var this_year = year == _year(today)
	ui.btn(bar, "看明年" if this_year else "回今年", _select_day.bind(a, _date + (28 if this_year else -28)), "", "plain", 98, 42)
	for season in 4:
		var week = ui.h(table, 5)
		var badge = ui.v(week, 0)
		badge.alignment = BoxContainer.ALIGNMENT_CENTER
		badge.custom_minimum_size.x = 38
		ui.sprite(badge, SEASON_ICONS[season], 28)
		ui.center(ui.label(badge, f.seasons[season], 18, SEASON_INK[season]))
		for i in 7:
			var day = first + season * 7 + i
			var selected = day == _date
			var fest = i >= 4
			var sky = _sky(day)
			var button = ui.fill(ui.btn(week, "", _select_day.bind(a, day), "", "plain", 45, 64))
			var tint = "306c5d" if selected else ("ffdc8c" if fest else SEASON_TINT[season])
			var edge = "164339" if selected else ("bb7134" if fest else SEASON_INK[season])
			for state in ["normal", "hover", "pressed"]:
				var bg = Color(tint)
				if state == "hover":
					bg = bg.lightened(0.1)
				button.add_theme_stylebox_override(state, ui.frame(bg.to_html(false), edge, 8, 2, 1 if state == "pressed" else 3, 1))
			button.name = "Date%d" % day
			button.set_meta("tip", "%s · %s" % [_date_text(f, day), f.WEATHER_NAMES[sky]])
			if fest:
				button.set_meta("tip", button.get_meta("tip") + " · " + Story.FESTS[season].title)
			button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			button.draw.connect(_draw_day.bind(button, ui, i + 1, sky, day == today, selected))
	var legend = ui.h(table, 6)
	ui.sprite(legend, "star", 26)
	ui.label(legend, "金色日期过节，每季第 5 至 7 日。", 17, QUIET, true)
	var right = ui.card(ui.fill(ui.v(layout, 0)))
	_day_card(a, right, today)

func _draw_day(c: Button, ui, n: int, sky: String, today: bool, selected: bool) -> void:
	var mid = floorf(c.size.x / 2)
	var ink = Color("fff7d5" if selected else INK)
	var text = "今" if today else str(n)
	if today:
		c.draw_circle(Vector2(mid, 17), 12, Color("b34330"))
	c.draw_string(ui.FONT, Vector2(0, 24), text, HORIZONTAL_ALIGNMENT_CENTER, c.size.x, 17, Color.WHITE if today else ink)
	if n >= 5:
		c.draw_rect(Rect2(c.size.x - 12, 6, 7, 9), Color("f68051" if selected else "bf4c30"))
		c.draw_rect(Rect2(c.size.x - 10, 13, 3, 2), Color("306c5d" if selected else "ffdc8c"))
	if sky == "snow":
		var center = Vector2(mid, 44)
		for width in [5.0, 2.0]:
			for i in 6:
				var ray = Vector2.from_angle(i * TAU / 6.0 + PI / 6)
				var color = Color("3b6693" if width > 2 else "e7fbff")
				c.draw_line(center, center + ray * 12, color, width, true)
				for side in [-1, 1]:
					var arm = center + ray * 6
					c.draw_line(arm, arm + ray.rotated(side * 0.85) * 5, color, width, true)
	else:
		c.draw_texture_rect(ui.texture(sky), Rect2(mid - 14, 30, 28, 28), false)

func _day_card(a, card, today: int) -> void:
	var ui = a.ui
	var f = a.farm
	var sky = _sky(_date)
	var season = _forecast.season()
	var panorama = _canvas(card, 86)
	panorama.draw.connect(_landscape.bind(panorama, season, sky))
	var title = ui.h(card, 5)
	ui.label(title, "%s  ·  %s" % [_date_text(f, _date), f.WEATHER_NAMES[sky]], 22, INK, true)
	ui.label(title, _when(_date - today), 17, GREEN)
	ui.label(card, SKIES[sky], 17, QUIET, true)
	var favored = []
	var hot = ""
	for id in f.crops:
		if f.crops[id].season == season:
			favored.append(f.crops[id].name)
		if _forecast.hot(id):
			hot = id
	var crops = "当季生长 +25%　" + "、".join(favored)
	if not favored.is_empty():
		ui.label(card, crops, 17, GREEN, true)
	if hot != "":
		var demand = ui.h(card, 6)
		ui.sprite(demand, hot, 28)
		ui.label(demand, "当日热卖　" + f.crops[hot].name, 18, AMBER, true)
	var q = Story.FESTS[season]
	var stamps = f.s.story.stamps
	var start = _date - (_date - 1) % 7 + 4
	var status = "第 5 至 7 日"
	if stamps[season] == _year(_date):
		status = "已集「%s」印" % q.seal
	elif today > start + 2:
		status = "本年已结束"
	elif _date >= start:
		status = "最后一天" if _date == start + 2 else "节庆日"
	else:
		status = "第 5 日开始"
	var heading = ui.h(card, 5)
	ui.sprite(heading, "trophy", 26)
	ui.label(heading, q.title, 19, INK, true)
	ui.label(heading, status, 16, ROSE)
	var needs = []
	for item in q.give:
		needs.append("%s ×%d" % [f.items[item].name, q.give[item]])
	ui.label(card, "、".join(needs) + "　可得 %d 星币" % q.coins, 17, QUIET, true)
	var actions = ui.h(card, 6)
	_open(ui, actions, a, "seeds", "种子袋", "seed")
	_open(ui, actions, a, "book", "看手记", "book", "green")

func _landscape(c: Control, season: int, sky: String) -> void:
	# Four bands of rolling farmland, with a tilled foreground and tiny cottage.
	var w = int(c.size.x)
	var colors = ["a0d45e", "6bc475", "e7aa4f", "e2f2fa"]
	var ground = Color(colors[season])
	var light = Color({"sun":"76cdd8", "rain":"719ba8", "cloud":"98bed0", "snow":"9ab6cf"}[sky])
	c.draw_rect(Rect2(0,0,w,86), light)
	c.draw_rect(Rect2(0,24,w,25), light.lightened(0.19))
	if sky == "sun":
		c.draw_circle(Vector2(w * 0.69,21), 13, Color("ffea91"))
	for x in [w * 0.12, w * 0.43, w * 0.84]:
		var fill = Color("d0dfe0" if sky == "rain" else "fffae5")
		c.draw_rect(Rect2(x,15,36,6), fill)
		c.draw_rect(Rect2(x+9,10,17,6), fill)
	for x in range(0,w,4):
		var ridge = floori(35 + 7 * sin(x * 0.049))
		c.draw_rect(Rect2(x,ridge,4,49), ground.darkened(0.28))
		var field = floori(49 + 8 * sin(x * 0.025 + 1))
		c.draw_rect(Rect2(x,field,4,50), ground)
		if x % 12 == 0:
			c.draw_rect(Rect2(x, 72 + (x % 13), 5, 3), ground.darkened(0.15))
	for x in [26, 51, w - 48, w - 26]:
		var leaves = Color(["5eaa56", "26775c", "e47d31", "79a8a8"][season])
		c.draw_rect(Rect2(x - 2, 34, 5, 32), Color("8f5439"))
		c.draw_rect(Rect2(x - 12, 28, 24, 24), leaves.darkened(0.2))
		c.draw_rect(Rect2(x - 9, 23, 18, 26), leaves)
		c.draw_rect(Rect2(x - 8, 20, 14, 7), Color("f4f8fb") if season == 3 else leaves.lightened(0.16))
	var house = floori(w * 0.35)
	c.draw_rect(Rect2(house - 21, 36, 43, 27), Color("ffe1a1"))
	c.draw_rect(Rect2(house + 9, 16, 6, 14), Color("904b38"))
	for step in 7:
		var dx = 4 + step * 4
		c.draw_rect(Rect2(house - dx, 20 + step * 3, 2 * dx, 3), Color("b44e36" if step < 6 else "803833"))
	c.draw_rect(Rect2(house - 14, 46, 10, 17), Color("a9563b"))
	c.draw_rect(Rect2(house + 5, 44, 12, 12), Color("845442"))
	c.draw_rect(Rect2(house + 7, 46, 8, 8), Color("ffcc5a"))
	for x in range(8, w - 8, 16):
		if abs(x - house) > 25:
			c.draw_rect(Rect2(x, 60, 4, 13), Color("a06a3d"))
			c.draw_rect(Rect2(x - 6, 64, 16, 4), Color("edd09b"))
	if sky == "rain" or sky == "snow":
		for i in 42:
			var pos = Vector2((i * 97) % w, (i * 23) % 81)
			if sky == "rain":
				c.draw_line(pos, pos + Vector2(-2,5), Color("d1f7ffaf"), 1.5)
			else:
				c.draw_rect(Rect2(pos,Vector2(3,3)), Color("ffffffec"))

func _crops(a, body) -> void:
	var ui = a.ui
	var f = a.farm
	var s = f.s
	var ids = []
	for season in 4:
		for id in f.crops:
			if f.crops[id].season == season:
				ids.append(id)
	if _crop not in ids:
		_crop = s.seed
		for id in ids:
			if s.stats.get("harvest_" + id, 0) > 0:
				_crop = id
				break
	var columns = ui.h(body, 12)
	var left = ui.fill(ui.v(columns, 10))
	left.size_flags_stretch_ratio = 1.25
	var top = ui.h(left, 8)
	ui.sprite(top, "trophy", 32)
	ui.label(top, "累计收获 %d 株" % int(s.stats.get("harvest", 0)), 20, INK, true)
	ui.label(top, "精品 %d 次" % int(s.stats.get("rare", 0)), 18, AMBER)
	# Derive the spread from the selected specimen so changing the parent
	# sample never jumps back to the first page of the herbarium.
	var page = floori(ids.find(_crop) / 9.)
	var pages = ceili(ids.size() / 9.)
	var pager = ui.h(left, 8)
	ui.btn(pager, "上页", _select_crop.bind(a, ids[posmod(page - 1, pages) * 9]), "", "cream", 92, 44)
	ui.space(pager)
	ui.label(pager, "%d / %d" % [page + 1, pages], 18, GREEN)
	ui.space(pager)
	ui.btn(pager, "下页", _select_crop.bind(a, ids[posmod(page + 1, pages) * 9]), "", "cream", 92, 44)
	var grid = ui.grid(left, 3)
	for id in ids.slice(page * 9, (page + 1) * 9):
		var total = int(s.stats.get("harvest_" + id, 0))
		var selected = id == _crop
		var c = f.crops[id]
		var button = ui.fill(ui.btn(grid, "", _select_crop.bind(a, id), "", "green" if selected else "cream", 130, 72))
		button.name = "Crop_" + id
		button.set_meta("tip", c.name + ("　累计收获 %d 株" % total if total > 0 else "　尚未收获"))
		var entry = ui.anchor(ui.h(button, 5), 0, 0, 1, 1, 8, 1, -7, -4)
		entry.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var art = ui.sprite(entry, id, 38)
		if not total:
			art.modulate = Color("c5c1c58e")
		var lines = ui.fill(ui.v(entry, 1))
		lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.alignment = BoxContainer.ALIGNMENT_CENTER
		var name_label = ui.label(lines, c.name, 18, "fff6d3" if selected else INK)
		name_label.clip_text = true
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var label = "%s · %s" % [f.seasons[int(c.season)], "收录" if total else "待收"]
		ui.label(lines, label, 16, "dbf2cf" if selected else (GREEN if total else QUIET))
	ui.label(left, "收获一株即可点亮图鉴，自动收割也会留下亲本。", 17, QUIET, true)
	var right = ui.card(ui.fill(ui.v(columns, 0)))
	var crop = f.crops[_crop]
	var header = ui.h(right, 9)
	ui.sprite(header, _crop, 56)
	var meta = ui.fill(ui.v(header, 2))
	ui.label(meta, crop.name, 23, INK, true)
	var count = int(s.stats.get("harvest_" + _crop, 0))
	var status = "累计收获 %d 株" % count if count else "尚未收获"
	ui.label(meta, "%s季适种  ·  %s" % [f.seasons[int(crop.season)], status], 17, GREEN, true)
	ui.label(right, "基础生长 %d 秒  ·  每株产量 %d" % [crop.seconds, crop["yield"]], 18, INK, true)
	var seed_id = "seed_" + _crop
	var stock = int(s.inv.get(seed_id, 0)) + s.strains[_crop].size()
	var cultivar = Farm.Garden.chosen(s, _crop)
	if cultivar >= 0:
		stock += int(Farm.Garden.entry(s, _crop, cultivar).seeds)
	ui.label(right, "可播 %d 粒  ·  普通种每粒 %d 星币" % [stock, f.price(seed_id, true)], 17, QUIET, true)
	var price_line = "今日%s %d 币  ·  精品 %d 币" % ["热卖" if f.hot(_crop) else "收购", f.price(_crop), f.price("rare_" + _crop)]
	ui.label(right, price_line, 18, AMBER, true)
	var tip = "现在播种生长加快 25%，也更容易收获精品。" if crop.season == f.season() else "现在也能播种。等到%s季，生长速度会提高 25%%。" % f.seasons[int(crop.season)]
	ui.label(right, tip, 17, QUIET, true)
	var bank = s.bank[_crop]
	var entries = ui.h(right, 8)
	ui.sprite(entries, "flask", 27)
	if bank.is_empty():
		ui.label(entries, "亲本记录", 19, INK, true)
		ui.label(right, "第一次收获会留下样本。收集两份亲本后，就能在育种温室选育。", 17, QUIET, true)
	else:
		_sample = clampi(_sample, 0, bank.size() - 1)
		ui.label(entries, "亲本 %d / %d" % [_sample + 1, bank.size()], 18, INK, true)
		var prev = _select_crop.bind(a, _crop, _sample - 1)
		var next = _select_crop.bind(a, _crop, _sample + 1)
		ui.btn(entries, "上一份", prev, "", "plain", 85, 42).disabled = _sample == 0
		ui.btn(entries, "下一份", next, "", "plain", 85, 42).disabled = _sample + 1 == bank.size()
		ui.label(right, f.gene_name(bank[_sample]) + "    " + f.gene_info(bank[_sample]), 17, GREEN, true)
	var actions = ui.h(right, 5)
	_open(ui, actions, a, "seeds", "种子袋", "seed", "green")
	_open(ui, actions, a, "breed", "育种", "flask")
	_open(ui, actions, a, "market", "集市", "cart")

func _fish(a, body) -> void:
	var ui = a.ui
	var f = a.farm
	var s = f.s
	var top = ui.h(body, 7)
	ui.sprite(top, "water", 29)
	ui.label(top, "河湾垂钓  ·  累计 %d 条" % int(s.stats.get("fish", 0)), 20, INK, true)
	ui.label(top, "收线消耗 2 点体力", 17, QUIET)
	var cards = ui.h(body, 10)
	for i in CATCHES.size():
		var id = CATCHES[i]
		var count = int(s.catches.get(id, 0))
		var tile = ui.card(ui.fill(ui.v(cards, 0)))
		var art = _canvas(tile, 108)
		art.draw.connect(_water_scene.bind(art, ui, i, count > 0))
		var row = ui.h(tile)
		ui.label(row, f.items[id].name, 22, INK, true)
		ui.label(row, "钓获 %d 条" % count if count else "未钓获", 17, GREEN if count else QUIET)
		ui.label(tile, ["蓝区收线", "绿区收线", "金区收线"][i] + "  ·  %d 星币" % f.price(id), 18, ["295d84",GREEN,AMBER][i], true)
		ui.label(tile, "背包 %d 条" % int(s.inv.get(id,0)), 17, QUIET, true)
	var tips = ui.card(body)
	var line = ui.h(tips, 10)
	ui.label(line, "过桥前后，点河水抛竿。白色指针会往返，等它进入目标色带再收线。", 18, INK, true)
	ui.btn(line, "看地图", a.open.bind("map"), "map", "plain", 125, 46)
	ui.btn(line, "逛集市", a.open.bind("market"), "cart", "green", 125, 46)
	var gauge = _canvas(tips, 20)
	gauge.draw.connect(_fish_zones.bind(gauge))

func _water_scene(c: Control, ui, i: int, discovered: bool) -> void:
	var w = c.size.x
	var tone = Color(["22668a","226d79","386080"][i])
	for band in range(9):
		c.draw_rect(Rect2(0,band * 12,w,12), tone.lerp(Color("8ee2cc"), (8-band) / 11.0))
	for j in 19:
		var x = fmod(j * 47.0, w)
		c.draw_rect(Rect2(x, (j * 17) % 106, 5 + j % 13, 2), Color("d6faff50"))
	for x in [8, 20, 27, w - 12, w - 25]:
		for k in 5:
			var p = x + 4 * sin(x + k * 0.6)
			c.draw_rect(Rect2(p, 101 - k * 7, 5, 8), Color("3d957c"))
			c.draw_rect(Rect2(p + (4 if k % 2 else -5), 98 - k * 7, 6, 5), Color("86bf6a"))
	for j in 3:
		c.draw_circle(Vector2(w * 0.5 + 44 + 9 * (j % 2), 48 - j * 14), 3 + j, Color("cefffeaa"), false, 1.5, true)
	var tint = Color.WHITE if discovered else Color("183e58bd")
	c.draw_texture_rect(ui.texture(CATCHES[i]), Rect2(w * .5 - 43,10,86,86), false, tint)
	if discovered:
		c.draw_texture_rect(ui.texture("check"), Rect2(w-34,6,28,28), false)

func _fish_zones(c: Control) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color("3c81ac"))
	for pair in [[Outdoors.TROUT_ZONE,"65ba87"], [Outdoors.KOI_ZONE,"ffbe42"]]:
		var radius = c.size.x * pair[0]
		c.draw_rect(Rect2(c.size.x * 0.5 - radius, 0, radius * 2, c.size.y), Color(pair[1]))
	c.draw_rect(Rect2(Vector2.ZERO,c.size), Color("774433"), false, 2)

func _animals(a, body) -> void:
	var ui = a.ui
	var f = a.farm
	var s = f.s
	var fed = 0
	for id in a.ANIMAL_NAMES:
		fed += int(s.animals.get(id, 0) == s.day)
	var top = ui.h(body, 7)
	ui.sprite(top, "heart", 31)
	ui.label(top, "今日照料 %d / 5" % fed, 20, INK, true)
	ui.label(top, "累计喂食 %d 次" % int(s.stats.get("pet", 0)), 18, GREEN)
	var cards = ui.h(body, 8)
	for id in a.ANIMAL_NAMES:
		var last = int(s.animals.get(id, 0))
		var today = last == int(s.day)
		var card = ui.card(ui.fill(ui.v(cards, 0)))
		var portrait = _canvas(card, 88)
		portrait.draw.connect(_animal_portrait.bind(portrait, id, last > 0))
		ui.center(ui.label(card, a.ANIMAL_NAMES[id], 22, INK))
		ui.center(ui.label(card, Outdoors.SPECIES[id], 17, QUIET))
		var note = "还没喂过" if not last else ("今日已喂" if today else "%d 天前喂过" % (int(s.day) - last))
		ui.center(ui.label(card, note, 16, GREEN if today else AMBER, true))
		for pair in [["爱吃", a.ITEM_COST[id]], ["回礼", a.PRODUCT[id]]]:
			var goods = ui.h(card, 4)
			ui.sprite(goods, pair[1], 25)
			ui.label(goods, pair[0] + " " + f.items[pair[1]].name, 16, QUIET, true)
	var row = ui.h(ui.card(body), 8)
	var tip = "每天给每只动物喂一份食物，收下它的回礼。" if s.planet == 0 else "动物们留在星穗谷。回到谷里就能照料它们。"
	ui.label(row, tip, 18, QUIET, true)
	ui.btn(row, "买食物", a.open.bind("market"), "cart", "plain", 132, 46)
	if s.planet == 0:
		ui.btn(row, "去照料", a.open.bind("animal"), "heart", "green", 132, 46)
	else:
		ui.btn(row, "看星图", a.open.bind("map"), "map", "green", 132, 46)

func _animal_portrait(c: Control, id: String, met: bool) -> void:
	c.draw_circle(c.size * .5, 40, Color("f3cf81" if met else "e3d2ad"))
	c.draw_circle(c.size * .5, 36, Color("c2db97" if met else "f4e7c6"))
	_portraits._pet_face(c, id)
