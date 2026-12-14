extends RefCounted
## Permanent improvements shared by everyone on the farm. The host checks
## the next tier and pays its full cost before changing the saved level.

const GREEN := "27674f"
const MUTED := "79563c"
const RED := "a13527"
const PATHS := {
	"boots": {
		"name": "山野轻靴", "icon": "leaf", "tone": "e4efc7", "edge": "86a966",
		"base": "步行和奔跑速度正常",
		"hint": "给毛球喂一把小麦，收下羊毛，就可以缝第一双靴子了。",
		"tiers": [
			{"name": "羊毛鞋垫", "coins": 145, "cost": {"wool": 1, "wood": 4}},
			{"name": "棉布绑腿", "coins": 360, "cost": {"cotton": 4, "wool": 2, "iron": 4}},
			{"name": "星晶弹簧", "coins": 760, "cost": {"gear": 4, "plate": 3, "crystal": 2}},
		],
	},
	"creel": {
		"name": "柳编鱼篓", "icon": "trout", "tone": "d4ebe7", "edge": "66a7a4",
		"base": "每次收线只收获一条鱼",
		"hint": "点河面抛竿。双份收获时，瞄准金色区就能带回两条锦鲤。",
		"tiers": [
			{"name": "柳枝篓底", "coins": 150, "cost": {"wood": 6, "fish": 3}},
			{"name": "铜环提梁", "coins": 320, "cost": {"plank": 5, "copper": 3, "trout": 3}},
			{"name": "星光双篓", "coins": 680, "cost": {"gear": 3, "crystal": 2, "koi": 2}},
		],
	},
	"barn": {
		"name": "暖阳畜棚", "icon": "home", "tone": "ffdfb5", "edge": "cf9052",
		"base": "每只动物吃饱后送一份回礼",
		"hint": "每只动物每天喂一次。回礼翻倍后，饲料用量不变。",
		"tiers": [
			{"name": "稻草暖巢", "coins": 175, "cost": {"wood": 8, "wheat": 6}},
			{"name": "向阳羊舍", "coins": 350, "cost": {"plank": 8, "iron": 4, "wool": 3}},
			{"name": "谷仓阁楼", "coins": 710, "cost": {"brick": 10, "gear": 4, "milk": 4}},
		],
	},
}
const CATCH_INTERVAL := [0, 6, 4, 3]
const GIFT_LEVEL := {"chick": 1, "chick2": 1, "sheep": 2, "cow": 3, "cat": 3}
const BARN_TEXT := ["", "两只小鸡的回礼翻倍", "小鸡和绵羊的回礼翻倍", "全部五只动物的回礼翻倍"]

var _selected := "boots"


func reset() -> void:
	_selected = "boots"


func _valid_level(value: Variant) -> bool:
	return (value is int or value is float) and value >= 0 and value <= 3 and int(value) == value


func valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	if not data.has("upgrades"):
		return true
	if not data.upgrades is Dictionary:
		return false
	for id in data.upgrades:
		if not PATHS.has(id) or not _valid_level(data.upgrades[id]):
			return false
	return true


func level(s: Dictionary, id: String) -> int:
	if not PATHS.has(id) or not s.get("upgrades") is Dictionary:
		return 0
	var rank: Variant = s.upgrades.get(id, 0)
	return int(rank) if _valid_level(rank) else 0


# Only scale horizontal travel. The jump and simulation clocks stay unchanged.
func speed(s: Dictionary) -> float:
	return 1.0 + level(s, "boots") * 0.1


# Count successful casts, including the next one, using the existing statistic.
# Extra fish never advance the counter or change the rarity earned by timing.
func _casts_left(s: Dictionary, rank: int) -> int:
	var interval: int = CATCH_INTERVAL[rank]
	return interval - int(s.stats.get("fish", 0)) % interval


func catch_qty(s: Dictionary) -> int:
	var rank := level(s, "creel")
	return 2 if rank > 0 and _casts_left(s, rank) == 1 else 1


func gift_qty(s: Dictionary, animal: String) -> int:
	return 2 if level(s, "barn") >= GIFT_LEVEL.get(animal, 4) else 1


func _effect(id: String, rank: int) -> String:
	if rank == 0:
		return PATHS[id].base
	if id == "boots":
		return "步行和奔跑速度提高 %d%%" % (rank * 10)
	if id == "creel":
		return "每成功收线 %d 次，最后一次收获双份" % CATCH_INTERVAL[rank]
	return BARN_TEXT[rank]


func _shortage(farm, tier: Dictionary) -> String:
	var coins := int(tier.coins) - int(farm.s.money)
	if coins > 0:
		return "还差 %d 星币" % coins
	for part in tier.cost:
		var missing := int(tier.cost[part]) - int(farm.s.inv.get(part, 0))
		if missing > 0:
			return "还缺%s ×%d" % [farm.items[part].name, missing]
	return ""


func upgrade(farm, id: String) -> String:
	if not PATHS.has(id):
		return "没有这项改造"
	var s: Dictionary = farm.s
	if not valid(s):
		return "农庄改造记录有误"
	var rank := level(s, id)
	if rank >= 3:
		return "%s已升至满级" % PATHS[id].name
	var tier: Dictionary = PATHS[id].tiers[rank]
	var shortage := _shortage(farm, tier)
	if not shortage.is_empty():
		return shortage
	s.money = int(s.money) - int(tier.coins)
	for part in tier.cost:
		s.inv[part] = int(s.inv[part]) - int(tier.cost[part])
	if not s.has("upgrades"):
		s["upgrades"] = {}
	s.upgrades[id] = rank + 1
	return "%s已升至 %d 级 · %s" % [PATHS[id].name, rank + 1, _effect(id, rank + 1)]


func _select(a, id: String) -> void:
	_selected = id
	a.refresh(false)


func _buy(a, id: String, rank: int) -> void:
	# The host can finish an upgrade while a guest still sees the previous row.
	if level(a.farm.s, id) + 1 != rank:
		a.toast("改造进度已更新，请查看新等级")
		a.refresh()
		return
	a.do("upgrade", [id])


func render(a, page: String, body: VBoxContainer) -> void:
	if page != "renovate":
		return
	var ui = a.ui
	var s: Dictionary = a.farm.s
	var tabs = ui.h(body, 8)
	for id in PATHS:
		var title := "%s   %d / 3" % [PATHS[id].name, level(s, id)]
		var kind := "green" if id == _selected else "plain"
		ui.fill(ui.btn(tabs, title, _select.bind(a, id), PATHS[id].icon, kind, 0, 50))

	var path: Dictionary = PATHS[_selected]
	var rank := level(s, _selected)
	var banner = ui.h(ui.panel(body, ui.frame(path.tone, path.edge, 12, 2, 2, 10)), 14)
	var art := Control.new()
	art.custom_minimum_size = Vector2(91, 72)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(art)
	art.draw.connect(_draw_badge.bind(art, _selected, rank))
	var summary = ui.fill(ui.v(banner, 3))
	var heading = ui.h(summary, 10)
	ui.label(heading, "当前效果", 18, GREEN)
	ui.label(heading, _effect(_selected, rank), 21)
	ui.space(heading)
	ui.label(heading, "永久生效 · 全员共享", 16, MUTED)
	var hint: String = path.hint
	if _selected == "creel" and rank > 0:
		var left := _casts_left(s, rank)
		hint = "下一次成功收线就是双份！" if left == 1 else "再成功收线 %d 次就能收获双份。" % left
		hint += "双份时两条鱼品种相同。"
	elif _selected == "boots" and rank > 0:
		hint = "穿上轻靴，去远处找矿吧。三颗星球上都能走得更快。"
	ui.label(summary, hint, 17, MUTED, true)

	for step in range(1, 4):
		_tier(a, body, _selected, step, rank)


func _tier(a, body: VBoxContainer, id: String, step: int, rank: int) -> void:
	var ui = a.ui
	var farm = a.farm
	var tier: Dictionary = PATHS[id].tiers[step - 1]
	var done := step <= rank
	var next := step == rank + 1
	var available := next and _shortage(farm, tier).is_empty()
	var card = ui.card(body)
	var row = ui.h(card, 13)
	var badge = ui.panel(row, ui.frame("347966" if done else "ffdf97",
		"1c4943" if done else "d6a264", 9, 2, 2, 9))
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.custom_minimum_size = Vector2(55, 52)
	ui.center(ui.label(badge, "%d级" % step, 19, "fff6d3" if done else MUTED))
	var details = ui.fill(ui.v(row, 4))
	var title = ui.h(details, 13)
	ui.label(title, tier.name, 21)
	ui.label(title, _effect(id, step), 18, GREEN if done else MUTED, true)
	if not done:
		var needs = ui.h(details, 13)
		_material(ui, needs, "coin", "星币", int(farm.s.money), tier.coins)
		for part in tier.cost:
			_material(ui, needs, part, farm.items[part].name, int(farm.s.inv.get(part, 0)), tier.cost[part])
	if done:
		ui.sprite(row, "check", 29)
		ui.label(row, "已完成", 18, GREEN)
	elif next:
		var text := "交付升级" if available else "尚未集齐"
		var button = ui.btn(row, text, _buy.bind(a, id, step), "hammer" if available else "", "gold", 150, 52)
		button.disabled = not available
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	else:
		ui.label(row, "先完成 %d 级" % (step - 1), 17, MUTED)


func _material(ui, row, id: String, title: String, stock: int, required: int) -> void:
	var item = ui.h(row, 4)
	ui.sprite(item, id, 24)
	var enough := stock >= required
	var label := "%s ×%d" % [title.left(5), required] if enough else "%s %d/%d" % [title.left(5), stock, required]
	ui.label(item, label, 17, GREEN if enough else RED)


# Small stitched emblems, drawn at whole-pixel multiples to match the item art.
const THREAD := {
	"#": "573823", "w": "fff7d3", "g": "ffca56", "b": "b46d36", "o": "e69a48",
	"r": "c44d36", "s": "863d2d", "t": "33898e", "a": "7be1d7", "d": "225066",
}
const EMBLEMS := {
	"boots": [
		"....########.......",
		"...#wwwwwwww#......",
		"...#wggggggw#......",
		"....########.......",
		"....#obbbb#........",
		"....#obbgog#.......",
		".ww.#obbgbbg#......",
		"..w.#obbggbb###....",
		"....#obbbggboo###..",
		"...#bobbssbbbowwo#.",
		"...#bsbbbssbbbbbo#.",
		"...###############.",
		"...#sssss#..#sss#..",
		"....#####....###...",
	],
	"creel": [
		".......#####.......",
		".....##ooooo##.....",
		"....#o#######o#....",
		"...#o#.......#o#...",
		"...#o#...ddd.#o#...",
		"..####..daaad####..",
		"..#ogo#datdadogo#..",
		"...#b#attttd#bb#...",
		"..###############..",
		"..#gobogobogobog#..",
		"..#boogboogboogb#..",
		"...#gobogobogob#...",
		"...#bbbbbbbbbbb#...",
		"....###########....",
	],
	"barn": [
		"........###........",
		"......##www##......",
		"....##wwrrrww##....",
		"...#wwrrrrrrrww#...",
		"..#wwrrrwwwrrrww#..",
		".#wwrrrwgggwrrrww#.",
		".##rrrwwgggwwrrr##.",
		"...#rrrwwwwwrrr#...",
		"...#rwwwwwwwwwr#...",
		"...#rwwsswsswwr#...",
		"...#rwswswswswr#...",
		"...#rwsswwwsswr#...",
		"...#rwswswswswr#...",
		"...#############...",
	],
}


func _draw_badge(canvas: Control, id: String, rank: int) -> void:
	var cloth: Array = EMBLEMS[id]
	for y in cloth.size():
		var line: String = cloth[y]
		for x in line.length():
			var thread := line[x]
			if thread != ".":
				canvas.draw_rect(Rect2(8 + x * 4, y * 4, 4, 4), Color(THREAD[thread]))
	for i in 3:
		var x := 25 + 17 * i
		canvas.draw_rect(Rect2(x, 63, 9, 5), Color("855132"))
		canvas.draw_rect(Rect2(x + 2, 61, 5, 9), Color("855132"))
		canvas.draw_rect(Rect2(x + 2, 63, 5, 5), Color("ffd351" if rank > i else "ffeecb"))
