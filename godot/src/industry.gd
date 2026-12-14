extends RefCounted
## Factory simulation. Power is in kW, energy in kJ and time in seconds.
## Only the machine dictionaries belong to the save. Plans and grids are
## rebuilt each step so dismantling or rotating a machine takes effect at once.

const INPUT := 16
const OUTPUT := 24
# A crop's entire yield goes into the last slot, even after removing a mod.
const HARVEST_LIMIT := OUTPUT - 1 + 100 + 1
const SAFE_INT := 9007199254740991
const EPS := 1e-9
const DIRS := [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]
const GardenCatalog=preload("res://src/garden_catalog.gd")
static var ITEMS = [
	"wood", "stone", "coal", "ore", "copper", "iron", "gear", "crystal",
	"plate", "chip", "glass", "sand", "brick", "plank", "flour", "bread",
	"wheat", "carrot", "beet", "potato", "pumpkin", "berry",
	"corn", "tomato", "melon", "grape", "rice", "cotton",
	"rare_wheat", "rare_carrot", "rare_beet", "rare_potato", "rare_pumpkin", "rare_berry",
	"rare_corn", "rare_tomato", "rare_melon", "rare_grape", "rare_rice", "rare_cotton",
	"pea", "flax", "sunflower", "pepper", "buckwheat", "soy", "kale", "radish",
	"rare_pea", "rare_flax", "rare_sunflower", "rare_pepper", "rare_buckwheat", "rare_soy", "rare_kale", "rare_radish",
	"stew", "juice", "fish", "trout", "koi", "milk", "egg", "wool",
]+GardenCatalog.IDS+GardenCatalog.RARE
const JOBS := {
	"miner": "采矿中", "deepMiner": "钻探中", "sprinkler": "灌溉中", "harvester": "巡田中",
}

var machines: Dictionary = {
	"miner": _machine("采矿机", 65, {"wood": 4, "stone": 5}, 0,
		"采集露天矿石后，原地建机可继续开采。每 8 秒产 1 份，普通地面产铁矿石。", {"power": 3, "time": 8}),
	"furnace": _machine("熔炉", 70, {"stone": 6, "wood": 3}, 0,
		"用电冶炼铁矿，也能烧砖、制炭、熔玻璃和烤面包。", {"power": 3}),
	"belt": _machine("传送带", 10, {"wood": 1}, 0,
		"每秒沿箭头输送 1 件物品。可以转弯、合流和导电。", {"belt": true, "time": 1, "capacity": 1}),
	"chest": _machine("木箱", 20, {"wood": 4}, 0,
		"放在生产线末端，可收存共 120 件物品。", {"store": true, "capacity": 120}),
	"solar": _machine("太阳能板", 90, {"wood": 4, "stone": 6}, 0,
		"白天最多发电 10 千瓦。机器和电缆相邻即可通电。", {"supply": 10}),
	"cable": _machine("电缆", 8, {"stone": 1}, 0,
		"连接上下左右的机器与电源。可用来跨过空地。"),
	"boiler": _machine("蒸汽锅炉", 85, {"stone": 8, "wood": 3}, 0,
		"烧煤或木材供电，最多 6 千瓦。只在电量不足时消耗燃料。", {"supply": 6, "fuel": {"coal": 270, "wood": 108}}),
	"lamp": _machine("路灯", 35, {"wood": 2, "stone": 2}, 0,
		"黄昏自动点亮，天亮自动熄灭。", {"power": 1}),
	"assembler": _machine("组装机", 165, {"iron": 3, "wood": 4}, 1,
		"加工齿轮、木板和面粉，也能组装芯片。", {"power": 4}),
	"smelter": _machine("炼铁炉", 150, {"iron": 2, "brick": 4}, 1,
		"用煤炭批量炼铁，或将细沙和煤炭熔成玻璃。", {"power": 4}),
	"ironBox": _machine("铁箱", 125, {"iron": 3, "wood": 2}, 1,
		"可收存共 500 件物品，适合大型生产线。", {"store": true, "capacity": 500}),
	"generator": _machine("发电机", 180, {"iron": 3, "copper": 2, "gear": 1}, 1,
		"烧煤或木材补足电力，最多 15 千瓦，比锅炉节省燃料。", {"supply": 15, "fuel": {"coal": 600, "wood": 240}}),
	"sprinkler": _machine("洒水器", 140, {"iron": 2, "wood": 3}, 1,
		"每 6 秒浇灌周围 5 × 5 格内的农田。", {"power": 2, "time": 6}),
	"deepMiner": _machine("深层采矿机", 395, {"iron": 6, "gear": 3, "copper": 2}, 2,
		"每 5 秒采出 2 份当地矿物，普通地面产铁矿石。", {"power": 6, "time": 5}),
	"fastBelt": _machine("高速传送带", 30, {"iron": 1}, 2,
		"每 0.4 秒向前输送 1 件物品。可接普通传送带。", {"belt": true, "time": 0.4, "capacity": 1}),
	"compressor": _machine("压缩机", 205, {"iron": 4, "gear": 2}, 2,
		"将铁锭压成钢板，岩石磨成细沙，或将煤炭压成星晶。", {"power": 4}),
	"refinery": _machine("精炼机", 255, {"glass": 3, "gear": 2, "iron": 2}, 2,
		"从铁矿石提取赤铜，或精制星晶和玻璃。", {"power": 5}),
	"foundry": _machine("铸造厂", 320, {"iron": 5, "gear": 2, "brick": 6}, 2,
		"用铁锭和煤炭批量铸造齿轮，也能从铁矿石直接铸造钢板。", {"power": 6}),
	"battery": _machine("蓄电池", 210, {"iron": 3, "copper": 2, "glass": 2}, 2,
		"储存多余太阳能，最多 480 千焦。每秒充放电上限 8 千焦。", {"capacity": 480, "rate": 8}),
	"harvester": _machine("收割机", 345, {"iron": 4, "gear": 3, "plate": 2}, 2,
		"每 2 秒收割周围 5 × 5 格内的一块成熟作物，自动补种，向前输出。", {"power": 4, "time": 2}),
	"reactor": _machine("星晶反应堆", 850, {"plate": 8, "chip": 3, "glass": 6, "crystal": 2}, 3,
		"每块星晶可供满负荷运转 120 秒，最多输出 50 千瓦。", {"supply": 50, "fuel": {"crystal": 6000}}),
}

var recipes: Dictionary = {
	"furnace": [
		{"out": "iron", "qty": 1, "input": {"ore": 1}, "time": 6},
		{"out": "brick", "qty": 2, "input": {"stone": 2}, "time": 5},
		{"out": "coal", "qty": 1, "input": {"wood": 2}, "time": 7},
		{"out": "glass", "qty": 1, "input": {"sand": 2}, "time": 5},
		{"out": "bread", "qty": 1, "input": {"flour": 1}, "time": 4},
	],
	"assembler": [
		{"out": "gear", "qty": 1, "input": {"iron": 1}, "time": 7},
		{"out": "plank", "qty": 2, "input": {"wood": 1}, "time": 4},
		{"out": "flour", "qty": 1, "input": {"wheat": 1}, "time": 3},
		{"out": "chip", "qty": 1, "input": {"plate": 1, "copper": 2, "crystal": 1}, "time": 10},
	],
	"smelter": [
		{"out": "iron", "qty": 3, "input": {"ore": 2, "coal": 1}, "time": 6},
		{"out": "glass", "qty": 3, "input": {"sand": 3, "coal": 1}, "time": 5},
	],
	"compressor": [
		{"out": "plate", "qty": 1, "input": {"iron": 1}, "time": 4},
		{"out": "sand", "qty": 2, "input": {"stone": 1}, "time": 3},
		{"out": "crystal", "qty": 1, "input": {"coal": 5}, "time": 18},
	],
	"refinery": [
		{"out": "copper", "qty": 1, "input": {"ore": 2}, "time": 6},
		{"out": "crystal", "qty": 1, "input": {"coal": 2, "glass": 1}, "time": 10},
		{"out": "glass", "qty": 2, "input": {"sand": 2}, "time": 4},
	],
	"foundry": [
		{"out": "gear", "qty": 3, "input": {"iron": 2, "coal": 1}, "time": 7},
		{"out": "plate", "qty": 2, "input": {"ore": 2, "coal": 1}, "time": 6},
	],
}

var _field: Array[Vector2i] = []
var _status_pattern := RegEx.create_from_string("\\A[\\p{Han}0-9 /·]{1,32}\\z")


func _init() -> void:
	# Two rings visit the closest eight plots first, excluding the machine tile.
	for radius in [1, 2]:
		for z in range(-radius, radius + 1):
			for x in range(-radius, radius + 1):
				if maxi(absi(x), absi(z)) == radius:
					_field.append(Vector2i(x, z))


func _machine(title: String, price: int, cost: Dictionary, tech: int, desc: String,
		options: Dictionary = {}) -> Dictionary:
	return {
		"name": title, "price": price, "cost": cost, "tech": tech,
		"desc": desc, "power": 0, "supply": 0,
	}.merged(options, true)


func _empty_net() -> Dictionary:
	return {"supply": 0.0, "demand": 0, "storage": 0.0, "capacity": 0}


func create_machine(id: String, x: int, z: int, dir: int = 0) -> Dictionary:
	if not machines.has(id):
		return {}
	var m := {
		"id": id, "x": x, "z": z, "dir": dir & 3,
		"input": {}, "output": {}, "progress": 0.0,
		"powered": false, "status": "待机", "net": _empty_net(),
	}
	if recipes.has(id):
		m.recipe = "auto"
	if id == "battery":
		m.charge = 0.0
	if machines[id].has("fuel"):
		m.fuel = 0.0
	return m


func _pass_through(def: Dictionary) -> bool:
	return def.get("store", false) or def.get("belt", false)


func _active_recipes(m: Dictionary) -> Array:
	var choices: Array = recipes.get(m.id, [])
	var selected: String = m.get("recipe", "auto")
	if selected == "auto":
		return choices
	for r in choices:
		if r.out == selected:
			return [r]
	return []


func accepts(m: Dictionary) -> Array:
	var def: Dictionary = machines[m.id]
	if _pass_through(def):
		return ITEMS.duplicate()
	if def.has("fuel"):
		return def.fuel.keys()
	var ids := []
	for r in _active_recipes(m):
		for id in r.input:
			if id not in ids:
				ids.append(id)
	return ids


func _count(bag: Dictionary) -> int:
	var total := 0
	for id in bag:
		total += int(bag[id])
	return total


func _add(bag: Dictionary, id: String, qty: int) -> void:
	bag[id] = int(bag.get(id, 0)) + qty


func _remove(bag: Dictionary, id: String, qty: int) -> void:
	var left := int(bag[id]) - qty
	if left == 0:
		bag.erase(id)
	else:
		bag[id] = left


# Belts and boxes have a shared capacity. Ingredient slots are independent
# so a surplus of one component can't prevent delivery of the others.
func _room(m: Dictionary, id: String) -> int:
	var def: Dictionary = machines[m.id]
	if _pass_through(def):
		return int(def.capacity) - _count(m.output)
	if id in accepts(m):
		return INPUT - int(m.input.get(id, 0))
	return 0


func _receive(m: Dictionary, id: String, qty: int) -> void:
	var def: Dictionary = machines[m.id]
	_add(m.output if _pass_through(def) else m.input, id, qty)
	if def.get("belt", false):
		m.progress = 0.0


func feed(m: Dictionary, inv: Dictionary, id: String, amount: int = 1) -> int:
	if id not in ITEMS or is_same(inv, m.input) or is_same(inv, m.output):
		return 0
	var available := int(inv.get(id, 0))
	var qty := mini(amount, mini(available, _room(m, id)))
	if qty <= 0:
		return 0
	_receive(m, id, qty)
	inv[id] = available - qty
	return qty


## Taking inputs as well cancels any unfinished batch. Ingredients are
## consumed only when its output is ready, so cancellation loses nothing.
func take(m: Dictionary, inv: Dictionary, all: bool = false) -> int:
	if is_same(inv, m.input) or is_same(inv, m.output):
		return 0
	var total := 0
	for bag in [m.output, m.input] if all else [m.output]:
		for id in bag:
			var qty := int(bag[id])
			_add(inv, id, qty)
			total += qty
		bag.clear()
	if machines[m.id].get("belt", false) or (all and recipes.has(m.id)):
		m.progress = 0.0
		m.erase("current")
	return total


# JSON numbers may arrive as floats, including coordinates and item counts.
func _within(value: Variant, limit: float, low: float = 0.0) -> bool:
	return (value is float or value is int) and low <= value and value <= limit


func _integer(value: Variant, limit: int, low: int = 0) -> bool:
	return _within(value, limit, low) and int(value) == value


func valid_machine(m: Variant) -> bool:
	if not m is Dictionary or not m.get("id") is String or not machines.has(m.id):
		return false
	if not _integer(m.get("x"), SAFE_INT, -SAFE_INT) or not _integer(m.get("z"), SAFE_INT, -SAFE_INT):
		return false
	if not _integer(m.get("dir"), 3) or not _within(m.get("progress"), 1):
		return false
	if not m.get("powered") is bool or not m.get("status") is String:
		return false
	if not _status_pattern.search(m.status):
		return false
	if not m.get("input") is Dictionary or not m.get("output") is Dictionary or not m.get("net") is Dictionary:
		return false
	for key in _empty_net():
		if not _within(m.net.get(key), SAFE_INT):
			return false
	var def: Dictionary = machines[m.id]
	# Changing the active recipe can leave earlier ingredients in the input.
	var ingredients := [] if _pass_through(def) else accepts({"id": m.id})
	for id in m.input:
		if id not in ingredients or not _integer(m.input[id], INPUT):
			return false
	for id in m.output:
		if id not in ITEMS or not _integer(m.output[id], 500, 1):
			return false
	var limit := HARVEST_LIMIT if m.id == "harvester" else OUTPUT
	if _pass_through(def):
		limit = int(def.capacity)
	if _count(m.output) > limit or not _integer(m.get("inlet", 0), 3):
		return false
	if not _integer(m.get("scan", 0), _field.size() - 1):
		return false
	var outputs := []
	for r in recipes.get(m.id, []):
		outputs.append(r.out)
	if m.has("recipe"):
		if outputs.is_empty() or not m.recipe is String:
			return false
		if m.recipe != "auto" and m.recipe not in outputs:
			return false
	if m.has("current") and m.current not in outputs:
		return false
	if m.has("nextRecipe") and not _integer(m.nextRecipe, outputs.size() - 1):
		return false
	if m.id == "battery" and not _within(m.get("charge"), def.capacity):
		return false
	if def.has("fuel"):
		if m.has("fuelCap"):
			if not _integer(m.fuelCap, SAFE_INT) or int(m.fuelCap) not in def.fuel.values():
				return false
		if not _within(m.get("fuel"), m.get("fuelCap", 0)):
			return false
	return true


func _ready_to_make(m: Dictionary, recipe: Dictionary) -> bool:
	for id in recipe.input:
		if m.input.get(id, 0) < recipe.input[id]:
			return false
	return true


func _choose_recipe(m: Dictionary, space: int) -> Dictionary:
	var choices := _active_recipes(m)
	for r in choices:
		if r.out == m.get("current", "") and _ready_to_make(m, r):
			if space >= r.qty:
				return r
			m.status = "成品已满"
			return {}
	m.progress = 0.0
	m.erase("current")
	m.status = "等待原料"
	# In automatic mode, rotate through the recipes after each batch.
	for i in choices.size():
		var r: Dictionary = choices[(int(m.get("nextRecipe", 0)) + i) % choices.size()]
		if not _ready_to_make(m, r):
			continue
		if space >= r.qty:
			m.current = r.out
			return r
		m.status = "成品已满"
	return {}


# Only reserve power for work that can proceed this step.
func _plan(m: Dictionary, sun: float) -> Dictionary:
	var def: Dictionary = machines[m.id]
	if m.id == "lamp":
		m.status = "日间关闭"
		m.progress = 0.0
		return def if sun < 0.3 else {}
	var space := OUTPUT - _count(m.output)
	if recipes.has(m.id):
		return _choose_recipe(m, space)
	if space < (2 if m.id == "deepMiner" else 1):
		m.status = "成品已满"
		return {}
	return def


func _finish(m: Dictionary, work: Dictionary, water: Callable, harvest: Callable,
		mined: Callable) -> void:
	if work.has("out"):
		for id in work.input:
			_remove(m.input, id, work.input[id])
		_add(m.output, work.out, work.qty)
		var choices: Array = recipes[m.id]
		m.nextRecipe = (choices.find(work) + 1) % choices.size()
		m.erase("current")
	elif m.id == "sprinkler":
		if water.is_valid():
			for offset in _field:
				water.call(int(m.x) + offset.x, int(m.z) + offset.y)
	elif m.id == "harvester":
		m.status = "等待成熟"
		if not harvest.is_valid():
			return
		for i in _field.size():
			var j := (int(m.get("scan", 0)) + i) % _field.size()
			var offset := _field[j]
			var batch: Dictionary = harvest.call(int(m.x) + offset.x, int(m.z) + offset.y)
			if batch.is_empty():
				continue
			for id in batch:
				_add(m.output, id, int(batch[id]))
			m.scan = (j + 1) % _field.size()
			m.status = "已收割"
			break
	else:
		var mineral: String = mined.call(int(m.x), int(m.z)) if mined.is_valid() else ""
		_add(m.output, mineral if not mineral.is_empty() else "ore", 2 if m.id == "deepMiner" else 1)


func _operate(m: Dictionary, work: Dictionary, fraction: float, dt: float,
		water: Callable, harvest: Callable, mined: Callable) -> void:
	m.powered = fraction > 0.0
	if not m.powered:
		m.status = "缺电"
		return
	if m.id == "lamp":
		m.progress = fraction
		m.status = "照明中"
		return
	m.status = "低功率运行" if fraction < 1.0 - EPS else JOBS.get(m.id, "加工中")
	m.progress += dt * fraction / work.time
	if m.progress >= 1.0 - EPS:
		_finish(m, work, water, harvest, mined)
		m.progress = 0.0


# Report generator capacity to the grid, but consume only the energy used.
func _burn(m: Dictionary, needed: float, dt: float) -> float:
	var def: Dictionary = machines[m.id]
	var kind := ""
	for id in def.fuel:
		if m.input.get(id, 0) > 0:
			kind = id
			break
	if needed > EPS and m.fuel <= EPS and not kind.is_empty():
		m.fuelCap = def.fuel[kind]
		m.fuel = float(m.fuelCap)
		_remove(m.input, kind, 1)
	var available := 0.0
	if m.fuel > EPS:
		available = minf(def.supply, m.fuel / dt)
	elif not kind.is_empty():
		available = def.supply
	var power := clampf(needed, 0.0, available)
	m.net.supply += available
	m.fuel = maxf(0.0, m.fuel - power * dt)
	m.progress = m.fuel / float(m.get("fuelCap", 1))
	m.powered = power > 0.0
	m.status = "待机" if available > 0.0 else "缺少燃料"
	if m.powered:
		m.status = "发电中"
	return power


# Charging is negative power. Bound each direction by both the inverter
# rate and the available energy (or free space) in this simulation step.
func _battery(m: Dictionary, needed: float, dt: float) -> float:
	var capacity: float = machines.battery.capacity
	var rate: float = machines.battery.rate
	var charge_rate := minf(rate, (capacity - m.charge) / dt)
	var discharge_rate := minf(rate, m.charge / dt)
	var power := clampf(needed, -charge_rate, discharge_rate)
	m.charge = clampf(m.charge - power * dt, 0.0, capacity)
	m.net.supply += maxf(0.0, power)
	m.net.storage += m.charge
	m.progress = m.charge / capacity
	m.powered = absf(power) > EPS
	if m.powered:
		m.status = "放电中" if power > 0.0 else "充电中"
	else:
		m.status = "待机" if m.charge > EPS else "已放空"
	return power


func _run_network(group: Array, dt: float, sun: float, water: Callable,
		harvest: Callable, mined: Callable) -> void:
	var net := _empty_net()
	var tasks := []
	var batteries := []
	var engines := []
	for m in group:
		m.net = net
		m.powered = false
		var def: Dictionary = machines[m.id]
		if m.id == "solar":
			net.supply += def.supply * sun
			m.progress = sun
			m.powered = sun > 0.0
			m.status = "发电中" if m.powered else "等待日照"
		elif m.id == "battery":
			batteries.append(m)
			net.capacity += def.capacity
		elif def.has("fuel"):
			engines.append(m)
		elif def.power > 0:
			var work := _plan(m, sun)
			if not work.is_empty():
				net.demand += def.power
				tasks.append([m, work])

	# Solar first, stored energy second, combustible fuels last. All active
	# machines share any remaining shortage in proportion to their demand.
	var needed: float = net.demand - net.supply
	for m in batteries:
		needed -= _battery(m, needed, dt)
	for m in engines:
		needed -= _burn(m, needed, dt)
	var fraction := 1.0 if net.demand == 0 else minf(1.0, net.supply / net.demand)
	for task in tasks:
		_operate(task[0], task[1], fraction, dt, water, harvest, mined)
	for m in group:
		if m.id == "cable":
			m.powered = net.supply > 0.0
			m.status = "已通电" if m.powered else "无电源"
	net.storage = roundf(net.storage * 100.0) / 100.0
	net.supply = roundf(net.supply * 100.0) / 100.0


func _adjacent(m: Dictionary, dir: int) -> String:
	var offset: Vector2i = DIRS[dir]
	return "%d,%d" % [int(m.x) + offset.x, int(m.z) + offset.y]


func _move_one(sender: Dictionary, target: Dictionary) -> bool:
	var item := ""
	for id in sender.output:
		if sender.output[id] > 0 and _room(target, id) > 0:
			item = id
			break
	if item.is_empty():
		return false
	_remove(sender.output, item, 1)
	_receive(target, item, 1)
	return true


func _transport(world: Dictionary, dt: float) -> void:
	# Snapshot the senders before any transfers. Each destination can accept
	# one item per tick, rotating its preferred inlet so merges stay fair.
	var incoming := {}
	for key in world:
		var m: Dictionary = world[key]
		var def: Dictionary = machines[m.id]
		if def.get("store", false):
			continue
		var belt: bool = def.get("belt", false)
		if m.output.is_empty():
			if belt:
				m.status = "等待来料"
			continue
		if belt:
			m.progress = minf(1.0, m.progress + dt / def.time)
			if m.progress < 1.0 - EPS:
				m.status = "输送中"
				continue
			m.progress = 1.0
		var dir := int(m.dir)
		var dest := _adjacent(m, dir)
		if belt:
			m.status = "出口堵塞" if world.has(dest) else "等待接驳"
		if not world.has(dest):
			continue
		var target: Dictionary = world[dest]
		if belt and machines[target.id].get("belt", false) and ((int(target.dir) + 2) & 3) == dir:
			m.status = "方向相反"
			continue
		if not incoming.has(dest):
			incoming[dest] = ["", "", "", ""]
		incoming[dest][dir] = key

	# Propagate vacancies upstream. A just-emptied belt may receive an item
	# in the same tick, but that item must wait for its own travel time.
	var open := []
	for dest in incoming:
		var target: Dictionary = world[dest]
		if not machines[target.id].get("belt", false) or target.output.is_empty():
			open.append(dest)
	var cursor := 0
	while cursor < open.size():
		var dest: String = open[cursor]
		cursor += 1
		var target: Dictionary = world[dest]
		var senders: Array = incoming[dest]
		for i in 4:
			var dir := (int(target.get("inlet", 0)) + i) & 3
			var key: String = senders[dir]
			if key.is_empty():
				continue
			var sender: Dictionary = world[key]
			if not _move_one(sender, target):
				continue
			target.inlet = (dir + 1) & 3
			if machines[target.id].get("belt", false):
				target.status = "输送中"
			if machines[sender.id].get("belt", false):
				sender.progress = 0.0
				sender.status = "等待来料"
				if incoming.has(key):
					open.append(key)
			break

	for key in world:
		var m: Dictionary = world[key]
		var def: Dictionary = machines[m.id]
		if def.get("store", false):
			var n := _count(m.output)
			m.progress = n / float(def.capacity)
			m.status = "储存 %d/%d" % [n, def.capacity] if n < def.capacity else "箱子已满"


## Advance one farm simulation step. Callbacks receive integer (x, z) tiles.
func tick(s: Dictionary, dt: float, sun: float, water: Callable = Callable(),
		harvest: Callable = Callable(), mined: Callable = Callable()) -> void:
	if dt <= 0.0 or s.machines.is_empty():
		return
	var world: Dictionary = s.machines
	sun = clampf(sun, 0.0, 1.0)
	var seen := {}
	for start in world:
		if seen.has(start):
			continue
		var group := [world[start]]
		seen[start] = true
		var cursor := 0
		while cursor < group.size():
			var m: Dictionary = group[cursor]
			cursor += 1
			for dir in 4:
				var neighbor := _adjacent(m, dir)
				if world.has(neighbor) and not seen.has(neighbor):
					seen[neighbor] = true
					group.append(world[neighbor])
		_run_network(group, dt, sun, water, harvest, mined)
	_transport(world, dt)
