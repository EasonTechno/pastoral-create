extends RefCounted
## Pack definitions and bounded farm event scripts. Only known data fields are read. A save carries a
## copy of the selected definitions, so it never depends on local installs.

const Farm = preload("res://src/farm.gd")
const Story = preload("res://src/story.gd")
const MAX_BYTES = 64 * 1024
const MAX_PACKS = 16
const MAX_ENABLED = 8
const MAX_LIBRARY = MAX_BYTES * MAX_PACKS + 4096
const HEADERS = ["id", "name", "version", "author", "desc", "depends", "conflicts"]
const SECTIONS = ["colors", "crops", "crafts", "quests", "script", "buttons"]
const PALETTE = ["grass", "water", "wood"]
const QUEST_KEYS = ["id", "title", "desc", "item", "count", "coins"]
const BUILTINS = {
	"river_kitchen": {
		"id": "river_kitchen", "name": "渡口早餐铺", "author": "莉露", "version": "1.0",
		"desc": "清早沿薄荷色的河岸收稻。留种、烤牛奶面包，再把两份早餐送去渡口。",
		"colors": {"water": "#42b7b0"},
		"crops": {
			"rice": {"name": "河湾稻", "seconds": 51, "yield": 4, "price": 12},
			"tomato": {"seconds": 58, "price": 18},
		},
		"crafts": {
			"seed_rice": {"cost": {"rice": 1}, "count": 3, "tech": 0},
			"bread": {"cost": {"milk": 1, "flour": 1}, "count": 2, "tech": 0},
		},
		"quests": [
			{"id": "porridge", "title": "头班船的热粥", "item": "rice", "count": 8, "coins": 155,
				"desc": "第一班船还没靠岸，莉露就支起了灶。送一小袋河湾稻，趁雾还没散。"},
			{"id": "rolls", "title": "写着名字的纸袋", "item": "bread", "count": 4, "coins": 290,
				"desc": "船长记得四个夜班船员的口味。用牛奶和面粉烤一炉面包，一人装一袋。"},
		],
	},
	"clock_lights": {
		"id": "clock_lights", "name": "钟楼守夜人", "author": "桥叔", "version": "1.0",
		"desc": "采棉、烧炭，试做一盏暖光路灯。钟楼修好以后，夜班邮船也有了路标。",
		"colors": {"wood": "#915339"},
		"crops": {
			"cotton": {"name": "灯芯棉", "seconds": 82, "yield": 4},
			"beet": {"price": 20, "yield": 3},
		},
		"crafts": {
			"coal": {"cost": {"wood": 3}, "count": 1, "tech": 0},
			"lamp": {"cost": {"cotton": 1, "glass": 1, "coal": 1}, "count": 2, "tech": 0},
		},
		"quests": [
			{"id": "wick", "title": "会发光的棉线", "item": "cotton", "count": 6, "coins": 195,
				"desc": "桥叔把灯芯搓得又细又长。还差一把棉花，塔楼的旧油灯就能重新亮起来。"},
			{"id": "signal", "title": "两盏灯的暗号", "item": "lamp", "count": 2, "coins": 125,
				"desc": "桥头一盏，桥尾一盏。阿屿说从邮船上看，灯影恰好连成一条回家的路。"},
		],
	},
}
const EXAMPLE = {
	"id": "vineyard", "name": "晚霞葡萄园", "author": "星穗谷", "version": "1.0",
	"desc": "葡萄熟得更早。调一壶果汁，在日落前送到邮局。",
	"depends": [], "conflicts": [],
	"colors": {"grass": "#a1c968"},
	"crops": {"grape": {"name": "晚霞葡萄", "season": 2, "seconds": 85, "price": 28, "yield": 4}},
	"crafts": {"juice": {"cost": {"grape": 2, "berry": 1}, "count": 3, "tech": 0}},
	"quests": [
		{"id": "mail", "title": "最后一班邮船", "desc": "给忙着分拣信件的阿屿捎去三瓶果汁。",
			"item": "juice", "count": 3, "coins": 135},
	],
}

var colors: Dictionary = {}
var last_error = ""
var _path: String
var _base = Farm.new()
var _catalog = BUILTINS.duplicate(true)
var _enabled: Array = []
var _identifier = RegEx.create_from_string("^[a-z][a-z0-9_]{0,23}\\z")
var _version = RegEx.create_from_string("^[0-9][a-zA-Z0-9._+-]{0,19}\\z")
var _hex = RegEx.create_from_string("^#[a-fA-F0-9]{6}\\z")
var _bad_text = RegEx.create_from_string("[\\p{C}\\[\\]<>]")

func _init(path: String = "user://mods.json") -> void:
	_path = path
	if _path != "" and FileAccess.file_exists(_path):
		_read_settings()

func list_all() -> Array:
	var rows = []
	for id in _catalog:
		var pack = _catalog[id]
		rows.append({
			"id": id, "name": pack.name, "version": pack.get("version", "1.0"),
			"author": pack.get("author", "本地作者"), "desc": pack.get("desc", ""),
			"enabled": id in _enabled, "builtin": BUILTINS.has(id),
		})
	return rows

func _definitions(catalog: Dictionary, ids: Array) -> Array:
	var result = []
	for id in ids:
		result.append(catalog[id])
	return result

func active() -> Array:
	return _definitions(_catalog, _enabled).duplicate(true)

func definition(id: String) -> Dictionary:
	return _catalog.get(id, {}).duplicate(true)

func valid(packs: Variant) -> bool:
	return _check_set(packs) == ""

func export_pack(id: String) -> String:
	if not _catalog.has(id):
		return ""
	return JSON.stringify(_catalog[id], "  ", false)

func example() -> String:
	return JSON.stringify(EXAMPLE, "  ", false)

func _fail(message: String) -> String:
	last_error = message
	return message

func _only(data: Variant, keys: Array) -> bool:
	if not data is Dictionary or data.size() > keys.size():
		return false
	for key in data:
		if key not in keys:
			return false
	return true

func _id(id: Variant) -> bool:
	return id is String and id.length() <= 24 and _identifier.search(id) != null

func _text(value: Variant, max_chars: int) -> bool:
	return value is String and value.length() <= max_chars and not value.strip_edges().is_empty() and not _bad_text.search(value)

func _num(value: Variant, low: int, high: int) -> bool:
	return (value is float or value is int) and value >= low and value <= high and value == int(value)

func _good(id: Variant) -> bool:
	return id is String and _base.items.has(id) and _base.items[id].price > 0

func _check_recipe(output: Variant, recipe: Variant) -> bool:
	if not _good(output) or not _only(recipe, ["cost", "count", "tech"]):
		return false
	if not _num(recipe.get("count"), 1, 100) or not _num(recipe.get("tech"), 0, 3):
		return false
	if not recipe.get("cost") is Dictionary or recipe.cost.is_empty() or recipe.cost.size() > 8:
		return false
	for item in recipe.cost:
		if not _good(item) or item == output or not _num(recipe.cost[item], 1, 999):
			return false
	return true

func _check_crop(id: Variant, spec: Variant) -> bool:
	if not _base.crops.has(id) or not _only(spec, ["name", "price", "seconds", "yield", "season"]):
		return false
	return not spec.is_empty() and _text(spec.get("name", "x"), 16) and _num(spec.get("price", 1), 1, 9999) \
		and _num(spec.get("seconds", 1), 1, 86400) and _num(spec.get("yield", 1), 1, 100) \
		and _num(spec.get("season", 0), 0, 3)

func _check_quest(q: Variant) -> bool:
	if not _only(q, QUEST_KEYS) or not _id(q.get("id")) or not _good(q.get("item")):
		return false
	return _text(q.get("title"), 32) and _text(q.get("desc"), 160) \
		and _num(q.get("count"), 1, 999) and _num(q.get("coins"), 1, 99999)

func check_pack(pack: Variant) -> String:
	if not _only(pack, HEADERS + SECTIONS):
		return "只支持示例中的 JSON 数据字段"
	if not _id(pack.get("id")):
		return "扩展包 ID 需以小写字母开头，只含小写字母、数字或下划线，最多 24 位"
	if pack.id in Story.CATEGORIES:
		return "该 ID 已用于内置手记，请更换扩展包 ID"
	if not _text(pack.get("name"), 32):
		return "扩展包名称需为 1 至 32 个可见字符"
	if pack.has("version") and (not pack.version is String or not _version.search(pack.version)):
		return "版本号请填写以数字开头的字符串，如 1.0"
	if pack.has("author") and not _text(pack.author, 32):
		return "作者姓名格式有误"
	if pack.has("desc") and not _text(pack.desc, 180):
		return "简介需为 1 至 180 个可见字符"
	var listed = [pack.id]
	for group in ["depends", "conflicts"]:
		var ids = pack.get(group, [])
		if not ids is Array or ids.size() > MAX_PACKS:
			return "依赖与冲突列表格式有误"
		for id in ids:
			if not _id(id) or id in listed:
				return "依赖或冲突 ID 无效、重复或指向自身"
			listed.append(id)
	var palette = pack.get("colors", {})
	if not _only(palette, PALETTE):
		return "可修改的颜色为 grass、water、wood"
	for key in palette:
		if not palette[key] is String or not _hex.search(palette[key]):
			return "颜色请使用 #RRGGBB 格式"
	var crops = pack.get("crops", {})
	if not crops is Dictionary or crops.size() > _base.crops.size():
		return "作物列表格式有误"
	for id in crops:
		if not _check_crop(id, crops[id]):
			return "作物 ID、名称、价格、生长秒数、产量或季节有误"
	var crafts = pack.get("crafts", {})
	if not crafts is Dictionary or crafts.size() > 16:
		return "每包最多 16 个配方"
	for id in crafts:
		if not _check_recipe(id, crafts[id]):
			return "配方有误，请使用已有物品并检查用量和科技等级"
	var quests = pack.get("quests", [])
	if not quests is Array or quests.size() > 12:
		return "每包最多 12 份委托"
	var names = []
	for q in quests:
		if not _check_quest(q) or q.id in names:
			return "委托字段错误或委托 ID 重复"
		names.append(q.id)
	if pack.has("script") or pack.has("buttons"):
		var program = _base.program.compile(pack.get("script"),pack.get("buttons",{}),_base.items)
		if program.error: return "发条谱 · "+program.error
	elif palette.is_empty() and crops.is_empty() and crafts.is_empty() and quests.is_empty():
		return "扩展包没有可用内容"
	if JSON.stringify(pack).to_utf8_buffer().size() > MAX_BYTES:
		return "单个扩展包不能超过 64 KiB"
	return ""

# Check the dependency graph separately from value conflicts. Installed packs
# may refer to a missing dependency, but an enabled set must be self-contained.
func _cycle(catalog: Dictionary) -> bool:
	var pending = catalog.keys()
	while not pending.is_empty():
		var before = pending.size()
		for id in pending.duplicate():
			var ready = true
			for other in catalog[id].get("depends", []):
				if other in pending:
					ready = false
					break
			if ready:
				pending.erase(id)
		if before == pending.size():
			return true
	return false

func _check_set(packs: Variant) -> String:
	if not packs is Array or packs.size() > MAX_ENABLED:
		return "一个农庄最多启用 8 个扩展包"
	var catalog = {}
	for pack in packs:
		var error = check_pack(pack)
		if error != "":
			return error
		if catalog.has(pack.id):
			return "扩展包 ID 重复 · " + pack.id
		catalog[pack.id] = pack
	if _cycle(catalog):
		return "扩展包存在循环依赖"
	var written = {}
	for pack in packs:
		for id in pack.get("depends", []):
			if not catalog.has(id):
				return "%s 依赖 %s，请先启用依赖包" % [pack.name, id]
		for id in pack.get("conflicts", []):
			if catalog.has(id):
				return "%s 与 %s 不能同时启用" % [pack.name, catalog[id].name]
		var targets = []
		for id in pack.get("colors", {}):
			targets.append("colors." + id)
		for id in pack.get("crafts", {}):
			targets.append("crafts." + id)
		for id in pack.get("crops", {}):
			for field in pack.crops[id]:
				targets.append("crops." + id + "." + field)
		for key in targets:
			if written.has(key):
				return "%s 与 %s 都修改了 %s" % [written[key], pack.name, key]
			written[key] = pack.name
	return ""

func _read_settings() -> void:
	var file = FileAccess.open(_path, FileAccess.READ)
	if not file or file.get_length() > MAX_LIBRARY:
		last_error = "本地扩展配置无法读取，已使用内置列表"
		return
	var parser = JSON.new()
	if parser.parse(file.get_as_text()) != OK or not _load_catalog(parser.data):
		last_error = "本地扩展配置损坏，已使用内置列表"
	file.close()

func _load_catalog(saved: Variant) -> bool:
	if not _only(saved, ["format", "installed", "enabled"]) or not _num(saved.get("format"), 1, 1):
		return false
	if not saved.get("installed") is Array or saved.installed.size() > MAX_PACKS - BUILTINS.size():
		return false
	if not saved.get("enabled") is Array or saved.enabled.size() > MAX_ENABLED:
		return false
	var catalog = BUILTINS.duplicate(true)
	for pack in saved.installed:
		if check_pack(pack) != "" or catalog.has(pack.id):
			return false
		catalog[pack.id] = pack
	for id in saved.enabled:
		if not _id(id) or not catalog.has(id):
			return false
	if _cycle(catalog) or _check_set(_definitions(catalog, saved.enabled)) != "":
		return false
	_catalog = catalog
	_enabled = saved.enabled
	return true

func _persist(catalog: Dictionary, enabled: Array) -> bool:
	if _path == "":
		return true
	var installed = []
	for id in catalog:
		if not BUILTINS.has(id):
			installed.append(catalog[id])
	var data = JSON.stringify({"format": 1, "installed": installed, "enabled": enabled})
	var temp = _path + ".tmp"
	var file = FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(data)
	file.flush()
	var ok = file.get_error() == OK
	file.close()
	if ok and DirAccess.rename_absolute(temp, _path) == OK:
		return true
	DirAccess.remove_absolute(temp)
	return false

func _commit(catalog: Dictionary, enabled: Array, message: String) -> String:
	var error = _check_set(_definitions(catalog, enabled))
	if error != "":
		return _fail(error)
	if not _persist(catalog, enabled):
		return _fail("扩展配置保存失败，已保留原设置")
	_catalog = catalog
	_enabled = enabled
	last_error = ""
	return message

func install(text: String) -> String:
	if text.length() > MAX_BYTES or text.to_utf8_buffer().size() > MAX_BYTES:
		return _fail("单个扩展包不能超过 64 KiB")
	var parser = JSON.new()
	if parser.parse(text.trim_prefix("\ufeff")) != OK:
		return _fail("JSON 格式有误，请检查第 %d 行" % parser.get_error_line())
	var pack = parser.data
	var note = ""
	# The original browser edition exported anonymous v1 crop/colour files.
	# Convert those fields explicitly and never evaluate or decode image data.
	if _only(pack, ["version", "crops", "colors", "icons"]) and _num(pack.get("version", 1), 1, 1):
		if not pack.get("icons", {}) is Dictionary or not pack.get("icons", {}).is_empty():
			return _fail("旧版 PNG 图标无法导入，请移除 icons 后重试")
		pack.erase("icons")
		pack.id = "legacy_" + text.sha256_text().left(12)
		pack.name = "旧版农庄 · " + pack.id.right(4)
		pack.version = "1.0"
		if pack.get("colors") is Dictionary:
			for field in ["foliage", "path", "sand", "soil"]:
				if pack.colors.erase(field):
					note = " · 已略过旧版专用颜色"
	var error = check_pack(pack)
	if error != "":
		return _fail(error)
	if _catalog.has(pack.id):
		return _fail("已存在同名 ID，请先移除旧包或更换 ID")
	if _catalog.size() >= MAX_PACKS:
		return _fail("扩展包已达 16 个，请移除不用的扩展包")
	var catalog = _catalog.duplicate()
	catalog[pack.id] = pack
	if _cycle(catalog):
		return _fail("扩展包存在循环依赖")
	return _commit(catalog, _enabled, "已导入%s · 尚未启用%s" % [pack.name, note])

func toggle(id: String) -> String:
	if not _catalog.has(id):
		return _fail("找不到扩展包")
	var enabled = _enabled.duplicate()
	var adding = id not in enabled
	if adding:
		enabled.append(id)
	else:
		enabled.erase(id)
	return _commit(_catalog, enabled, ("已启用" if adding else "已停用") + _catalog[id].name)

func remove_pack(id: String) -> String:
	if not _catalog.has(id):
		return _fail("找不到扩展包")
	if BUILTINS.has(id):
		return _fail("内置扩展包可以停用，不能移除")
	var enabled = _enabled.duplicate()
	enabled.erase(id)
	var catalog = _catalog.duplicate()
	catalog.erase(id)
	return _commit(catalog, enabled, "已移除" + _catalog[id].name)

func apply(farm, story, packs: Variant) -> bool:
	last_error = _check_set(packs)
	if last_error != "":
		return false
	# Rebuild from a pristine catalog each time. No reference to a peer's
	# dictionary survives in the applied data and no file is written here.
	var crops = _base.crops.duplicate(true)
	var items = _base.items.duplicate(true)
	var crafts = _base.crafts.duplicate(true)
	var palette = {}
	var quests = []
	for pack in packs:
		palette.merge(pack.get("colors", {}))
		for id in pack.get("crops", {}):
			for key in pack.crops[id]:
				var value = pack.crops[id][key]
				crops[id][key] = value if key == "name" else int(value)
		for id in pack.get("crafts", {}):
			var recipe = pack.crafts[id]
			var cost = {}
			for item in recipe.cost:
				cost[item] = int(recipe.cost[item])
			crafts[id] = {"cost": cost, "count": int(recipe.count), "tech": int(recipe.tech)}
		for q in pack.get("quests", []):
			var card = q.duplicate()
			card.id = pack.id + "." + q.id
			card.count = int(q.count)
			card.coins = int(q.coins)
			quests.append(card)
	for id in crops:
		var c = crops[id]
		items[id] = c
		items["seed_" + id] = {"name": c.name + "种子", "price": ceili(c.price * 0.52)}
		items["rare_" + id] = {"name": "精品" + c.name, "price": c.price * 3}
	for card in quests:
		card.item_name = items[card.item].name
	farm.crops = crops
	farm.items = items
	farm.crafts = crafts
	story.extra = quests
	colors = palette
	return true
