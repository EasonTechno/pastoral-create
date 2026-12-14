extends RefCounted
## Standalone simulation. Everything needed to resume a farm lives in s.
## Positions use integer x,z keys. Inactive planets retain their own landscapes.

signal dirty(k: String)
signal notice(message: String)

const World = preload("res://src/world.gd")
const Seasons = preload("res://src/seasons.gd")
const Works = preload("res://src/works_core.gd")
const Neighbors = preload("res://src/neighbors.gd")
const Decor = preload("res://src/decor.gd")
const Fauna = preload("res://src/fauna.gd")
const Garden = preload("res://src/garden.gd")
const Social = preload("res://src/social.gd")
const Galley = preload("res://src/galley.gd")
const Routes = preload("res://src/routes.gd")
const Chronicle = preload("res://src/chronicle.gd")
const Cosmos = preload("res://src/cosmos.gd")
const STEP = 0.2
const LIMIT = 1000000
const LAYERS = ["plots", "machines", "props", "edits"]
const TREES = ["oak", "pink", "pine", "gold"]
const DEPOSITS = ["ore", "stone", "coal", "copper", "crystal"]
const BLOCKS = ["grass", "sand", "stone", "plank", "brick", "glass"]
const WEATHER_NAMES = {"sun": "晴朗", "cloud": "多云", "rain": "阵雨", "snow": "飘雪"}
const SUNLIGHT = {"sun": 1.0, "cloud": 0.80, "rain": 0.55, "snow": 0.65}
const TIRED = "体力不足，吃点东西或回农舍休息吧"

var program = preload("res://src/rivet.gd").new()
var clockwork = preload("res://src/clockwork.gd").new()
var tram = preload("res://src/tram.gd").new()
var factory = preload("res://src/industry.gd").new()
var s: Dictionary = {}
var seasons = ["春", "夏", "秋", "冬"]
var regions = ["星穗谷", "绯樱星", "赤砂星"]
var tech_names = ["基础工艺", "冶金学", "智能制造", "恒星能源"]
var research_prices = [120, 260, 540]
var foods = {
	"bread": 35, "stew": 55, "juice": 25, "milk": 12, "egg": 8,
	"carrot": 6, "potato": 7, "tomato": 6, "melon": 12, "berry": 9, "grape": 8, "corn": 8,
}
var crops = {
	"wheat":   {"name": "小麦",   "price": 8,  "seconds": 50,  "yield": 2, "season": 0},
	"carrot":  {"name": "胡萝卜", "price": 13, "seconds": 65,  "yield": 2, "season": 0},
	"potato":  {"name": "土豆",   "price": 11, "seconds": 60,  "yield": 3, "season": 2},
	"beet":    {"name": "甜菜",   "price": 16, "seconds": 80,  "yield": 2, "season": 3},
	"pumpkin": {"name": "南瓜",   "price": 31, "seconds": 110, "yield": 2, "season": 2},
	"berry":   {"name": "星莓",   "price": 24, "seconds": 94,  "yield": 3, "season": 3},
	"corn":    {"name": "玉米",   "price": 14, "seconds": 72,  "yield": 3, "season": 1},
	"tomato":  {"name": "番茄",   "price": 15, "seconds": 70,  "yield": 2, "season": 1},
	"melon":   {"name": "甜瓜",   "price": 38, "seconds": 120, "yield": 2, "season": 1},
	"grape":   {"name": "葡萄",   "price": 26, "seconds": 100, "yield": 3, "season": 2},
	"rice":    {"name": "水稻",   "price": 10, "seconds": 68,  "yield": 3, "season": 0},
	"cotton":  {"name": "棉花",   "price": 21, "seconds": 92,  "yield": 3, "season": 3},
}
var items = {}
var crafts = {
	"plank": {"cost": {"wood": 1}, "count": 2, "tech": 0},
	"fence": {"cost": {"plank": 2}, "count": 2, "tech": 0},
	"brick": {"cost": {"stone": 2, "coal": 1}, "count": 1, "tech": 0},
	"glass": {"cost": {"sand": 2, "coal": 1}, "count": 1, "tech": 0},
	"iron": {"cost": {"ore": 2, "coal": 1}, "count": 1, "tech": 0},
	"gear": {"cost": {"iron": 1, "copper": 1}, "count": 1, "tech": 0},
	"plate": {"cost": {"iron": 2}, "count": 1, "tech": 1},
	"chip": {"cost": {"copper": 2, "glass": 1, "crystal": 1}, "count": 1, "tech": 2},
	"flour": {"cost": {"wheat": 2}, "count": 1, "tech": 0},
	"bread": {"cost": {"flour": 2}, "count": 1, "tech": 0},
	"stew": {"cost": {"potato": 1, "carrot": 1, "tomato": 1}, "count": 1, "tech": 0},
	"juice": {"cost": {"berry": 1, "grape": 1}, "count": 2, "tech": 0},
	"rocket": {"cost": {"plate": 5, "gear": 5, "chip": 3, "crystal": 4}, "count": 1, "tech": 3},
}

func _init() -> void:
	Seasons.extend(self)
	var goods = {
		"hoe": ["铜锄", 0], "can": ["洒水壶", 0], "axe": ["伐木斧", 0],
		"pick": ["矿镐", 0], "hand": ["空手", 0], "wood": ["原木", 4],
		"stone": ["岩石", 5], "coal": ["煤炭", 9], "ore": ["铁矿石", 8],
		"iron": ["铁锭", 25], "copper": ["赤铜", 15], "gear": ["齿轮", 45],
		"crystal": ["星晶", 64], "plate": ["钢板", 48], "chip": ["芯片", 120],
		"glass": ["玻璃", 16], "sand": ["细沙", 4], "brick": ["红砖", 14],
		"plank": ["木板", 3], "flour": ["面粉", 21], "bread": ["麦香面包", 54],
		"stew": ["田园炖菜", 65], "juice": ["星莓果汁", 28], "grass": ["草方块", 3],
		"fence": ["木篱笆", 3], "rocket": ["星际飞船", 2200],
		"fish": ["鲜鱼", 18], "trout": ["鳟鱼", 35], "koi": ["锦鲤", 80],
		"milk": ["牛奶", 28], "egg": ["鸡蛋", 15], "wool": ["羊毛", 22],
	}
	for id in goods:
		items[id] = {"name": goods[id][0], "price": goods[id][1]}
	for id in crops:
		var c = crops[id]
		items[id] = c
		items["seed_" + id] = {"name": c.name + "种子", "price": ceili(c.price * 0.52)}
		items["rare_" + id] = {"name": "精品" + c.name, "price": c.price * 3}
	for id in factory.machines:
		var m = factory.machines[id]
		items[id] = {"name": m.name, "price": m.price}
		crafts[id] = {"cost": m.cost, "count": 1, "tech": m.tech}

	Works.extend(self)

func _key(x: int, z: int) -> String:
	return "%d,%d" % [x, z]

func _spawn() -> Dictionary:
	return {"x": 0.0, "z": 1.0, "face": 0.27}

func start() -> void:
	s = {
		"v": 3, "rng": randi_range(1, 2147483646), "step_time": 0.0, "rest_ticks": 0,
		"plots": {}, "machines": {}, "props": {}, "edits": {}, "planet": 0, "worlds": {},
		"day": 1, "hour": 8.0, "money": 480, "level": 1, "xp": 0, "tech": 0, "energy": 100,
		"player": _spawn(), "dir": 0, "seed": "wheat", "stats": {}, "orders": {},
		"bank": {}, "strains": {},
		"inv": {
			"hoe": 1, "can": 1, "axe": 1, "pick": 1, "wood": 14, "stone": 10, "ore": 6,
			"coal": 6, "copper": 4, "grass": 10, "belt": 3, "chest": 1, "sprinkler": 1,
			"bread": 2,
		},
	}
	for id in crops:
		if id in Garden.Catalog.OLD:
			s.inv["seed_" + id] = 16 if id == "wheat" else 6
		s.bank[id] = []
		s.strains[id] = []
	for z in range(-1, 4):
		for x in range(-6, -1):
			var id = "beet" if z == 3 and x <= -4 else "wheat"
			s.plots[_key(x, z)] = _plot(id, 0.48 if x == -2 and z > 1 else 1.0, _wild())
		for x in range(2, 6):
			var id = "pumpkin" if z <= 0 else ("carrot" if x < 4 else "potato")
			s.plots[_key(x, z)] = _plot(id, 0.55 if z == 3 else 1.0, _wild())
	# A 3x3 trial garden south of the fence, clear of the main path and pasture.
	for bed in [
		[2, 10, 1.0, ["berry", "berry", "berry"]],
		[2, 8, 1.0, ["corn", "tomato", "melon"]],
		[2, 9, 0.68, ["rice", "grape", "cotton"]],
	]:
		for i in range(3):
			s.plots[_key(bed[0] + i, bed[1])] = _plot(bed[3][i], bed[2], _wild())
	for m in [
		["solar", 1, -7, 0], ["miner", 1, -6, 1], ["belt", 2, -6, 1],
		["furnace", 3, -6, 1], ["belt", 4, -6, 1], ["chest", 5, -6, 1],
	]:
		s.machines[_key(m[1], m[2])] = factory.create_machine(m[0], m[1], m[2], m[3])

# Called exactly once for new game worlds. Existing farms keep their
# own landscape, even if they built factories where the new rows go.
func expand_farm() -> void:
	s["grove"] = 1
	for z in range(1, 5):
		for x in range(-13, -9):
			var crop = "berry" if z <= 2 else "grape"
			var stage = 1.0 if z in [1, 3] else .63
			s.plots[_key(x, z)] = _plot(crop, stage, _wild())
	for z in range(8, 12):
		for x in range(-4, 0):
			s.plots[_key(x, z)] = _plot()
	for z in range(0, 5):
		s.props[_key(-14, z)] = "fence"
	for x in [-14, -13, -12, -10]:
		s.props[_key(x, 6)] = "fence"
	for x in [-5, -4, -3, -2]:
		s.props[_key(x, 12)] = "fence"

func _plot(id: String = "", growth: float = 0.0, genes: Array = [0, 0, 0], wet: float = 0.0) -> Dictionary:
	return {"id": id, "growth": growth, "genes": genes, "wet": wet}

# Park–Miller fits in JSON integer precision and keeps the next roll stable across saves.
func _roll() -> float:
	s.rng = (int(s.rng) * 48271) % 2147483647
	return s.rng / 2147483647.0

func _wild() -> Array:
	return [int(_roll() * 3), int(_roll() * 3), int(_roll() * 3)]

func gene_name(genes: Array) -> String:
	var names = [["aa", "Aa", "AA"], ["bb", "Bb", "BB"], ["cc", "Cc", "CC"]]
	return "%s %s %s" % [names[0][int(genes[0])], names[1][int(genes[1])], names[2][int(genes[2])]]

func gene_info(genes: Array) -> String:
	return " · ".join([
		["普通", "丰产", "优质丰产"][int(genes[0])],
		["常速", "早熟", "特早熟"][int(genes[1])],
		["耐旱", "喜水", "喜水"][int(genes[2])],
	])

func breed(id: String, a: int, b: int) -> String:
	if not crops.has(id) or a < 0 or b < 0 or a == b or maxi(a, b) >= s.bank[id].size():
		return "请选择同种作物的两个不同亲本"
	if s.money < 12:
		return "选育需要 12 星币"
	var child = []
	for i in range(3):
		var paternal = int(_roll() < s.bank[id][a][i] * 0.5)
		var maternal = int(_roll() < s.bank[id][b][i] * 0.5)
		child.append(paternal + maternal)
	for i in range(3):
		s.strains[id].push_front(child.duplicate())
	s.money -= 12
	s.seed = id
	stat("breed", 1, 15)
	return "育成 3 粒%s优选种 · %s" % [crops[id].name, gene_name(child)]

func season() -> int:
	return floori((s.day - 1) / 7.0) % 4

func weather() -> String:
	var day = int(s.day)
	if season() == 3 and (day % 2 == 0 or day % 5 == 3):
		return "snow"
	if day % 5 == 3:
		return "rain"
	return "cloud" if day % 4 == 2 else "sun"

func daylight() -> float:
	return clampf(sin(PI * (s.hour - 5.4) / 13.2) * 1.75, 0.0, 1.0)

func _new_day(hour: float) -> String:
	s.hour = hour
	s.day = int(s.day) + 1
	Fauna.tick(self)
	s.orders.clear()
	return "第 %d 天 · %s季 · %s" % [s.day, seasons[season()], WEATHER_NAMES[weather()]]

func sleep() -> String:
	var msg = "早安 · 已休息到清晨"
	if s.hour >= 6.0:
		msg = _new_day(6.0)
	else:
		s.hour = 6.0
	s.energy = 100
	s.rest_ticks = 0
	# Harvest-ready crops on waking, with no unattended production or transport.
	var wet = 80.0 if weather() == "rain" else 0.0
	for k in s.plots:
		var p = s.plots[k]
		if p.id != "":
			p.growth = 1.0
		p.wet = wet
		dirty.emit(k)
	return msg + " · 体力已恢复"

func tick(dt: float) -> void:
	if dt <= 0.0 or not is_finite(dt):
		return
	s.step_time += dt
	while s.step_time >= STEP - 0.000000001:
		s.step_time = maxf(0.0, s.step_time - STEP)
		_step()

func _step() -> void:
	s.hour += STEP / 29.0
	if s.hour >= 24.0:
		notice.emit(_new_day(s.hour - 24.0))
	s.rest_ticks = (int(s.rest_ticks) + 1) % 40
	if s.rest_ticks == 0:
		s.energy = mini(100, int(s.energy) + 1)
	var sky = weather()
	var current = season()
	var sun_bonus = (1.25 if s.get("cosmos", {}).get("era", 0) >= 3 else 1.0) * (1.12 if Chronicle.active(s, 0) else 1.0)
	for k in s.plots:
		var p = s.plots[k]
		var wet = p.wet > 0.0
		var stage = int(p.growth * 3.0)
		if sky == "rain":
			p.wet = 80.0
		elif p.wet > 0.0:
			p.wet = maxf(0.0, p.wet - STEP)
		if p.id != "" and p.growth < 1.0:
			var crop = crops[p.id]
			var rate = 1.65 if wet or sky == "rain" else (1.0 if p.genes[2] == 0 else 0.54)
			rate *= [1.0, 1.24, 1.36][int(p.genes[1])]
			if crop.season == current:
				rate *= 1.25
			rate *= Seasons.rate(self, p, sky)
			rate *= sun_bonus
			p.growth = minf(1.0, p.growth + STEP * rate / crop.seconds)
		if stage != int(p.growth * 3.0) or wet != (p.wet > 0.0):
			dirty.emit(k)
	factory.tick(s, STEP, daylight() * SUNLIGHT[sky], _water, _auto_harvest, _mined)
	clockwork.tick(self)
	tram.tick(self)
	Seasons.tick(self)
	Works.tick(self)
	Cosmos.tick(self)
	Neighbors.tick(self)
	Decor.tick(self)
	Garden.tick(self)
	Social.tick(self)
	Chronicle.tick(self)
	program.tick(self)

func stat(id: String, n: int = 1, xp: int = 3) -> void:
	s.stats[id] = int(s.stats.get(id, 0)) + n
	s.xp = int(s.xp) + xp
	while s.xp >= s.level * 65:
		s.xp -= int(s.level) * 65
		s.level = int(s.level) + 1
		s.money += 40
		notice.emit("农庄升至 %d 级 · +40 星币" % s.level)

func _gain(id: String, n: int) -> void:
	s.inv[id] = int(s.inv.get(id, 0)) + n

func _spend(amount: int) -> bool:
	if s.energy < amount:
		return false
	s.energy -= amount
	return true

func eat(id: String) -> String:
	if not foods.has(id) or s.inv.get(id, 0) <= 0:
		return "背包里没有这种食物"
	var restored = mini(100 - int(s.energy), foods[id])
	if restored <= 0:
		return "体力已满"
	_gain(id, -1)
	s.energy += restored
	stat("eat", 1, 0)
	return "吃掉%s · 体力 +%d" % [items[id].name, restored]

func _needs_water(p: Dictionary) -> bool:
	# The previous crop may leave just seconds of water. Allow topping up
	# immediately after sowing without rewarding repeat clicks on wet soil.
	return p.wet <= 0 or (p.id != "" and p.growth == 0 and p.wet < 80)

func _water(x: int, z: int) -> bool:
	var k = _key(x, z)
	if not s.plots.has(k) or not _needs_water(s.plots[k]):
		return false
	s.plots[k].wet = 80.0
	dirty.emit(k)
	return true

func _collect(p: Dictionary) -> int:
	var bank = s.bank[p.id]
	bank.push_front(p.genes.duplicate())
	if bank.size() > 8:
		bank.pop_back()
	stat("harvest")
	stat("harvest_" + p.id, 1, 0)
	return int(crops[p.id]["yield"]) + int(p.genes[0] > 0)

func _auto_harvest(x: int, z: int) -> Dictionary:
	var k = _key(x, z)
	var p = s.plots.get(k)
	if not p or p.id == "" or p.growth < 1.0:
		return {}
	var n = _collect(p)
	Seasons.reap(self, k, p, true)
	p.growth = 0.0
	dirty.emit(k)
	return {p.id: n}

func _harvest(k: String, p: Dictionary) -> String:
	if not _spend(1):
		return TIRED
	var id = p.id
	var bonus = 2 if Chronicle.active(s, 4) and p.get("loam",{}).get("bee",false) else 0
	var n = _collect(p) + Seasons.reap(self, k, p) + bonus
	var seeds = 1 + int(_roll() < 0.18)
	_gain(id, n)
	_gain("seed_" + id, seeds)
	var msg = "%s +%d · 种子 +%d" % [crops[id].name, n, seeds]
	if p.has("cultivar"):
		msg += " · 苗圃留果「%s」" % Garden.Catalog.NAMES[id][int(p.cultivar)]
	# An extra premium crop rewards hand picking. Machines always deliver
	# the normal batch, keeping downstream recipes and transport predictable.
	var chance = 0.03
	if crops[id].season == season():
		chance += 0.07
	if p.wet > 0.0:
		chance += 0.08
	if p.genes[0] == 2:
		chance += 0.12
	if _roll() < chance:
		_gain("rare_" + id, 1)
		stat("rare", 1, 5)
		msg += " · 精品 +1"
	s.plots[k] = _plot("", 0.0, [0, 0, 0], p.wet)
	Seasons.carry(p, s.plots[k])
	dirty.emit(k)
	return msg

func _tend(x: int, z: int, k: String, tool: String, crop_id: String) -> String:
	var p = s.plots[k]
	if p.id != "" and p.growth >= 1.0:
		return _harvest(k, p)
	if tool == "pick":
		if p.has("cultivar"):
			Garden.recover(s,p)
		elif p.id != "":
			_gain("seed_" + p.id, 1)
		s.plots.erase(k)
		dirty.emit(k)
		return "已回收种子" if p.id != "" else "已平整土地"
	if tool == "can" or p.id != "":
		if not _needs_water(p):
			if p.id == "":
				return "土地已湿润，可以播种"
			return "%s · 成长 %d%% · 土壤湿润" % [crops[p.id].name, int(p.growth * 100.0)]
		if not _spend(1):
			return TIRED
		_water(x, z)
		stat("water")
		return "已浇水 · 生长加快"
	if not crops.has(crop_id):
		return "请先选择种子"
	var selected = not s.strains[crop_id].is_empty()
	var cultivar = Garden.chosen(s,crop_id)
	if cultivar < 0 and not selected and s.inv.get("seed_" + crop_id, 0) < 1:
		return "%s种子用完了，去集市补充吧" % crops[crop_id].name
	if not _spend(1):
		return TIRED
	var genes: Array
	if cultivar >= 0:
		genes = Garden.draw_seed(s,crop_id,cultivar)
	elif selected:
		genes = s.strains[crop_id].pop_front()
	else:
		_gain("seed_" + crop_id, -1)
		genes = _wild()
	s.plots[k] = _plot(crop_id, 0.0, genes, p.wet)
	if cultivar >= 0:
		s.plots[k].cultivar = cultivar
	Seasons.carry(p, s.plots[k])
	s.seed = crop_id
	stat("plant")
	dirty.emit(k)
	if cultivar >= 0:
		return "播下%s · %s" % [crops[crop_id].name,Garden.Catalog.NAMES[crop_id][cultivar]]
	return "播下%s%s" % [crops[crop_id].name, "优选种" if selected else "种子"]

func hot(id: String) -> bool:
	return id == crops.keys()[(int(s.day) + 1) % crops.size()]

func price(id: String, buy: bool = false) -> int:
	if buy and id.begins_with("made_"):return 0
	if not items.has(id) or id == "rocket":
		return 0
	if id.begins_with("seed_"):
		return ceili(crops[id.substr(5)].price * 0.52) if buy else 0
	if id.begins_with("rare_"):
		return 0 if buy else price(id.substr(5)) * 3
	var base = items[id].price
	if base <= 0:
		return 0
	if factory.machines.has(id):
		return ceili(base * (1.0 if buy else 0.58))
	var factor = 1.0
	if crops.has(id):
		var variation = absi(hash("%s/%d" % [id, s.day])) % 36
		factor = 1.5 if hot(id) else 0.85 + variation * 0.01
		factor *= Seasons.market(self, id)
		if Chronicle.active(s,3) and (s.hour>=18 or s.hour<6):factor *= 1.2
	return maxi(1, roundi(base * factor * (1.7 if buy else 1.0)))

func trade(id: String, count, buy: bool) -> String:
	var unit = price(id, buy)
	if unit <= 0 or not _integer(count, 1, 1000000000):
		return "无法进行这笔交易"
	var n = int(count)
	var total = unit * n
	if buy:
		if factory.machines.has(id) and factory.machines[id].tech > s.tech:
			return "请先研究对应科技"
		if s.money < total:
			return "星币不足，还差 %d 星币" % (total - s.money)
		s.money -= total
		_gain(id, n)
		return "买入%s ×%d · −%d 星币" % [items[id].name, n, total]
	if s.inv.get(id, 0) < n:
		return "库存不足"
	s.money += total
	_gain(id, -n)
	Seasons.sold(self, id, n)
	stat("sell", n, mini(n, 12))
	return "售出%s ×%d · +%d 星币" % [items[id].name, n, total]

func craft(id: String) -> String:
	if not crafts.has(id):
		return "没有这种配方"
	var recipe = crafts[id]
	if recipe.tech > s.tech:
		return "请先研究" + tech_names[recipe.tech]
	for part in recipe.cost:
		var missing = recipe.cost[part] - s.inv.get(part, 0)
		if missing > 0:
			return "还缺%s ×%d" % [items[part].name, missing]
	for part in recipe.cost:
		_gain(part, -recipe.cost[part])
	_gain(id, recipe.count)
	stat("craft", 1, 6)
	stat("craft_" + id, recipe.count, 0)
	return "制成%s ×%d" % [items[id].name, recipe.count]

func research() -> String:
	var level = int(s.tech)
	if level >= research_prices.size():
		return "已掌握全部科技"
	var cost = research_prices[level]
	if s.money < cost:
		return "研究经费还差 %d 星币" % (cost - s.money)
	s.money -= cost
	s.tech = level + 1
	stat("research", 1, 30)
	return "已解锁 · " + tech_names[s.tech]

func travel(i: int) -> String:
	if i < 0 or i >= regions.size():
		return "未知的目的地"
	if i != 0 and s.inv.get("rocket", 0) < 1:
		return "请先在工坊制造星际飞船"
	if i != s.planet:
		var old = str(int(s.planet))
		var target = str(i)
		var first_visit = not s.worlds.has(target)
		var destination = s.worlds.get(target, {})
		s.worlds[old] = {}
		for layer in LAYERS:
			s.worlds[old][layer] = s[layer]
			s[layer] = destination.get(layer, {})
		s.worlds.erase(target)
		s.planet = i
		if i != 0:
			stat("travel", 1, 45 if first_visit else 0)
	s.player = _spawn()
	dirty.emit("*")
	return "抵达 · " + regions[i]

func _mined(x: int, z: int) -> String:
	return s.edits.get(_key(x, z), {}).get("deposit", "crystal" if s.planet == 2 else "")

func _gather(x: int, z: int, k: String, feature: String) -> String:
	if feature not in TREES and feature not in DEPOSITS:
		return "请保留农庄设施，换一块地试试"
	if not _spend(3):
		return TIRED
	var id = "wood" if feature in TREES else feature
	var n = 6 if id == "wood" else (2 if id == "crystal" else 4)
	var edit = {"h": World.elev(s, x, z), "type": World.terrain(s, x, z)}
	if id in DEPOSITS:
		edit.deposit = id
	s.edits[k] = edit
	_gain(id, n)
	stat("mine", 1, 6)
	stat("mine_" + id, n, 0)
	dirty.emit(k)
	return "%s +%d" % [items[id].name, n]

func _mineral(x: int, z: int, h: int) -> String:
	if h >= World.base(s, x, z):
		return World.terrain(s, x, z)
	var t = World.rand_at(x, z, h * 7 + int(s.planet))
	if t < 0.055:
		return "crystal"
	if t < 0.25:
		return "ore"
	if t < 0.42:
		return "copper"
	return "coal" if t < 0.57 else "stone"

func _dig(x: int, z: int, k: String, h: int) -> String:
	if h <= -3 or World.water(s, x, z):
		return "已到基岩或水面"
	var edit = s.edits.get(k, {})
	var stack = edit.get("stack", [])
	var reclaim = not stack.is_empty()
	if not reclaim and not _spend(3):
		return TIRED
	var id = edit.get("type", "")
	if id == "":
		id = _mineral(x, z, h)
	if id == "path":
		id = "sand"
	edit.h = h - 1
	edit.type = stack.pop_back() if reclaim else ""
	# Dismantling a bridge over open water must restore the river.
	if edit.h < 0 and edit.h == World.base(s, x, z):
		s.edits.erase(k)
	else:
		s.edits[k] = edit
	_gain(id, 1)
	if not reclaim:
		stat("mine")
		stat("mine_" + id, 1, 0)
	dirty.emit(k)
	return "%s +1" % items[id].name

func _place_block(k: String, h: int, tool: String) -> String:
	if s.inv.get(tool, 0) <= 0:
		return "没有这种方块了"
	if h >= 17:
		return "已达建造上限"
	var edit = s.edits.get(k, {})
	var stack = edit.get("stack", [])
	stack.append(edit.get("type", ""))
	edit.stack = stack
	edit.h = h + 1
	edit.type = tool
	s.edits[k] = edit
	_gain(tool, -1)
	stat("block", 1, 0)
	dirty.emit(k)
	return "放置" + items[tool].name

func _deploy(x: int, z: int, k: String, tool: String, dir: int, remote: bool = false) -> String:
	if s.inv.get(tool, 0) <= 0:
		return "库存不足，请前往工坊制作"
	if not remote and roundi(s.player.x) == x and roundi(s.player.z) == z:
		return "脚下不能放置设备"
	if tool == "fence":
		s.props[k] = tool
	else:
		s.machines[k] = factory.create_machine(tool, x, z, dir & 3)
	_gain(tool, -1)
	stat("build", 1, 8)
	dirty.emit(k)
	return "已放置 " + items[tool].name

func act(x: int, z: int, tool: String, crop_id: String = "", dir: int = -1, remote: bool = false) -> String:
	if abs(x) > LIMIT or abs(z) > LIMIT:
		return "超出地图范围"
	var k = _key(x, z)
	if Decor.busy(s,x,z):return "请在花园营造中编辑此处"
	if s.machines.has(k):
		var m = s.machines[k]
		if tool != "pick":
			return items[m.id].name + " · " + m.status
		factory.take(m, s.inv, true)
		_gain(m.id, 1)
		s.machines.erase(k)
		dirty.emit(k)
		return "已回收 " + items[m.id].name
	if s.props.has(k):
		if tool != "pick":
			return "使用矿镐收起木篱笆"
		_gain(s.props[k], 1)
		s.props.erase(k)
		dirty.emit(k)
		return "已收起木篱笆"
	if World.protected_tile(s, x, z) or k == "0,1":
		return "请保持这里畅通"
	var feature = World.feature(s, x, z)
	if feature != "":
		return _gather(x, z, k, feature)
	if s.plots.has(k):
		if tool.begins_with("seed_"):
			crop_id = tool.substr(5)
		return _tend(x, z, k, tool, s.seed if crop_id == "" else crop_id)
	var h = World.elev(s, x, z)
	if tool == "pick":
		return _dig(x, z, k, h)
	if tool in BLOCKS:
		return _place_block(k, h, tool)
	if World.water(s, x, z):
		return "水面上需要先铺方块"
	if factory.machines.has(tool) or tool == "fence":
		return _deploy(x, z, k, tool, int(s.dir) if dir < 0 else dir, remote)
	if tool == "can":
		return "先用铜锄开垦农田"
	if tool == "axe":
		return "点击树干可采集原木"
	if World.terrain(s, x, z) not in ["grass", "sand", "path"]:
		return "请在松软的土地上开垦"
	if not _spend(1):
		return TIRED
	s.plots[k] = _plot()
	stat("hoe")
	dirty.emit(k)
	return "农田已开垦 · 再点播种"

# JSON has one numeric type. Accept integral floats, but never coerce strings,
# booleans, nonfinite values, unknown inventory IDs or mismatched tile keys.
func _bounded(value: Variant, low: float, high: float) -> bool:
	return (value is int or value is float) and value >= low and value <= high

func _integer(value: Variant, low: int = 0, high: int = 9007199254740991) -> bool:
	return _bounded(value, low, high) and int(value) == value

func _valid_genes(genes: Variant) -> bool:
	if not genes is Array or genes.size() != 3:
		return false
	for allele in genes:
		if not _integer(allele, 0, 2):
			return false
	return true

func _valid_key(k: Variant) -> bool:
	if not k is String or k.length() > 17:
		return false
	var parts = k.split(",")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return false
	var x = parts[0].to_int()
	var z = parts[1].to_int()
	return absi(x) <= LIMIT and absi(z) <= LIMIT and k == _key(x, z)

func _valid_block(id: Variant) -> bool:
	return id is String and (id == "" or id == "path" or id in BLOCKS)

func _valid_landscape(data: Dictionary) -> bool:
	for layer in LAYERS:
		if not data.get(layer) is Dictionary:
			return false
		for k in data[layer]:
			if not _valid_key(k):
				return false
	for k in data.machines:
		var m = data.machines[k]
		if not factory.valid_machine(m) or k != _key(m.x, m.z):
			return false
		if data.plots.has(k) or data.props.has(k):
			return false
	for k in data.props:
		if not data.props[k] is String or data.props[k] != "fence" or data.plots.has(k):
			return false
	for k in data.edits:
		var e = data.edits[k]
		if not e is Dictionary or not _integer(e.get("h"), -3, 17) or not _valid_block(e.get("type")):
			return false
		if e.has("deposit") and e.deposit not in DEPOSITS:
			return false
		if e.has("stack"):
			if not e.stack is Array or e.stack.size() > e.h + 3:
				return false
			for block in e.stack:
				if not _valid_block(block):
					return false
	for k in data.plots:
		var p = data.plots[k]
		if not p is Dictionary or not p.get("id") is String:
			return false
		if p.id != "" and not crops.has(p.id):
			return false
		if not _bounded(p.get("wet"), 0, 80) or not _bounded(p.get("growth"), 0, 1):
			return false
		if not _valid_genes(p.get("genes")):
			return false
	return true

func validate(data: Variant) -> bool:
	if not data is Dictionary or not _integer(data.get("v"), 3, 3):
		return false
	for field in ["inv", "stats", "player", "worlds", "bank", "strains", "orders"]:
		if not data.get(field) is Dictionary:
			return false
	var player = data.player
	if not _bounded(player.get("x"), -LIMIT, LIMIT) or not _bounded(player.get("z"), -LIMIT, LIMIT):
		return false
	if not _bounded(player.get("face"), -1e30, 1e30):
		return false
	if not _integer(data.get("planet"), 0, regions.size() - 1) or not _integer(data.get("dir"), 0, 3):
		return false
	if not _integer(data.get("day"), 1) or not _bounded(data.get("hour"), 0, 24) or data.hour >= 24:
		return false
	if not _integer(data.get("energy"), 0, 100) or not _integer(data.get("tech"), 0, 3):
		return false
	if not _integer(data.get("money")) or not _integer(data.get("level"), 1):
		return false
	if not _integer(data.get("xp")) or data.xp >= data.level * 65:
		return false
	if not _integer(data.get("rng"), 1, 2147483646) or not _bounded(data.get("step_time"), 0.0, STEP):
		return false
	if not _integer(data.get("rest_ticks"), 0, 39) or not crops.has(data.get("seed")):
		return false
	for id in data.inv:
		if not items.has(id) or not _integer(data.inv[id]):
			return false
	for id in data.stats:
		if not id is String or not _integer(data.stats[id]):
			return false
	Seasons.migrate(data)
	for collection in [data.bank, data.strains]:
		if collection.size() != crops.size():
			return false
		for id in crops:
			if not collection.get(id) is Array:
				return false
			for genes in collection[id]:
				if not _valid_genes(genes):
					return false
	for id in data.bank:
		if data.bank[id].size() > 8:
			return false
	if not Decor.valid(data):return false
	if not Fauna.valid(data):return false
	if not Garden.valid(data):return false
	if not Social.valid(data):return false
	if not Galley.valid(data):return false
	if not Routes.valid(data):return false
	if not Chronicle.valid(data) or not program.valid(data, items) or not clockwork.valid(data) or not tram.valid(data):
		return false
	if not _valid_landscape(data) or not Seasons.valid(data) or not Works.valid(data) or not Cosmos.valid(data) or not Neighbors.valid(data):
		return false
	for id in data.worlds:
		var world = data.worlds[id]
		if not id is String or not id.is_valid_int() or str(int(id)) != id:
			return false
		if int(id) < 0 or int(id) >= regions.size() or int(id) == data.planet:
			return false
		if not world is Dictionary or world.size() != LAYERS.size() or not _valid_landscape(world):
			return false
	return true
