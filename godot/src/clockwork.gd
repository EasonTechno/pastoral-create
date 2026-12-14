extends RefCounted
## Riverside machine bench. Configurations are blueprints. The moving state
## belongs to each physical part, never to the undo stack or the clipboard.
## All time comes from Farm's fixed 5 Hz authority tick, including pin changes.

const W := 12
const H := 8
const DIR := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const HISTORY := 12
const MAX_NUMBER := 9007199254740991
# A turn at 30 RPM takes 10 ticks. Carry twelve binary reductions exactly.
const TURN := 81920
const CAPACITY := 5400 # W·ticks, or 1080 J
const FUEL_TICKS := 150
const DRIVE := ["water", "wind", "steam"]
const TOOLS := ["pump", "reaper", "sower"]
const PARTS := {
	"water": {"name": "河畔水轮", "group": 0, "desc": "恒定输出 30 转/分、120 W。箭头指向出轴。"},
	"wind": {"name": "帆翼风轮", "group": 0, "desc": "稳定在 30 转/分。晴天 80 W，云天 140 W，雨天 210 W，冬雪 50 W。"},
	"steam": {"name": "蒸汽机", "group": 0, "desc": "30 转/分、360 W。接上负载自动取煤，1 块燃烧 30 秒。"},
	"spring": {"name": "盘香发条", "group": 0, "desc": "四端连通。吸收富余动力，缺力时补足至多 90 W，断轴可独立驱动。"},
	"shaft": {"name": "传动轴", "group": 1, "desc": "两端同速同向。拖动铺轴可沿直线和拐角延伸。"},
	"elbow": {"name": "直角箱", "group": 1, "desc": "连接相邻两侧，等速转向。旋转可选弯头的朝向。"},
	"junction": {"name": "分动箱", "group": 1, "desc": "四向等速传动。可分流，也可合并多个同步动力源。"},
	"small": {"name": "小齿轮", "group": 1, "desc": "12 齿。与相邻齿轮啮合必反转，大轮带小轮可加倍转速。"},
	"large": {"name": "大齿轮", "group": 1, "desc": "24 齿。小轮带大轮反转减半，传递同样的功率可带动更重的负载。"},
	"reverse": {"name": "反向箱", "group": 1, "desc": "两端转速相同，方向相反。可校正反向或消除回路卡齿。"},
	"clutch": {"name": "离合器", "group": 2, "desc": "随时接合或脱开支路。维修或过载时可切断重负载。"},
	"drum": {"name": "铜钉滚筒", "group": 2, "desc": "从尾端驱动，每圈前进一拍，八拍循环。只有插钉时出轴转动，倒转会倒序播放。"},
	"speed": {"name": "升速箱", "group": 2, "desc": "顺箭头传动升速两倍，负载也翻倍。轴速上限 120 转/分。"},
	"brake": {"name": "减速箱", "group": 2, "desc": "顺箭头降速一半，负载减半。调低末端转速可以解除过载。"},
	"sensor": {"name": "感应箱", "group": 2, "desc": "条件满足时接通传动轴。感应箱串联需同时满足，并联满足任一路即可。"},
	"traction": {"name": "牵引轮", "group": 2, "desc": "驱动农庄轨道车，可反转。多轮并行取最快一轮，额定 45 W。"},
	"mill": {"name": "磨粉机", "group": 3, "desc": "每圈将背包里 2 份小麦磨成 1 袋面粉。30 转/分消耗 30 W。"},
	"oven": {"name": "旋转烤炉", "group": 3, "desc": "每两圈用 2 袋面粉烤 1 个面包，出炉放回背包。额定 45 W。"},
	"press": {"name": "锻齿冲床", "group": 3, "desc": "每三圈用 1 铁锭和 1 赤铜冲出 1 齿轮。额定 150 W，试试减速。"},
	"saw": {"name": "往复锯", "group": 3, "desc": "每圈将 1 根原木切成 2 块木板，成品放回背包。额定 54 W。"},
	"bell": {"name": "报时铜铃", "group": 3, "desc": "每圈敲响一次。配上插钉滚筒，给山谷谱一段八拍乐曲。额定 5 W。"},
	"pump": {"name": "喷灌车", "group": 3, "desc": "顺着箭头逐行往返，每圈浇灌一块干地。反转会掉头。额定 25 W。"},
	"reaper": {"name": "收割车", "group": 3, "desc": "每圈收一格成熟作物，留根再长，产物放回背包。转向可改巡田路线。额定 60 W。"},
	"sower": {"name": "播种车", "group": 3, "desc": "每圈给一格空地播下当前选中的普通种子，优选种留作手植。额定 30 W。"},
}
# Rated watts at 30 RPM. A tool's torque is constant, so watts scale with RPM.
const TORQUE := {"mill":30, "oven":45, "press":150, "saw":54, "bell":5, "pump":25, "reaper":60, "sower":30, "traction":45}
const PRODUCT := {"mill":"flour", "oven":"bread", "press":"gear", "saw":"plank"}
const WORK := {"mill":"研磨中", "oven":"烘焙中", "press":"锻造中", "saw":"锯切中", "bell":"报时中",
	"traction":"牵引中", "pump":"喷灌中", "reaper":"收割中", "sower":"播种中"}
const SENSE_NAMES := ["白昼","下雨","成熟","缺水","面粉","小麦","列车到站","发条"]
const WIND := {"sun":80, "cloud":140, "rain":210, "snow":50}
const ERROR := "无效的机械指令"

var _last := {}
var _meters := {}
# The connectivity graph changes on an edit or an actual gate transition.
# Keep it out of the save. A replica replaces the entire cells dictionary.
var _parts := {}
var _order := []
var _openings := {}
var _drums := []
var _gates := ""
var _links := {}
var _groups := []
var _ratios := {}
var _graphs := {}
var _steam := []
var _sensors := []
var _sense_mask := 0
var _sweeps := {"plots":[], "paths":{}}

func state(s: Dictionary) -> Dictionary:
	if s.has("clock"):
		return s.clock
	# Merely browsing the bench does not change a legacy farm or its save.
	return {"cells":{}, "books":[{}, {}, {}], "undo":[], "redo":[], "running":true, "rev":0, "power":0, "traction":0.0}

static func _key(x: int, y: int) -> String:
	return "%d,%d" % [x, y]

static func _pos(k: String) -> Vector2i:
	return Vector2i(k.get_slice(",", 0).to_int(), k.get_slice(",", 1).to_int())

static func _inside(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < W and y < H

static func _part(id: String, d: int, pins: int = -1, engaged: bool = true) -> Dictionary:
	if pins < 0:
		pins = 0 if id == "sensor" else 85
	return {"id":id, "dir":d, "pins":pins, "engaged":engaged}

static func _draft(cells: Dictionary) -> Dictionary:
	var draft := {}
	for k in cells:
		var t = cells[k]
		draft[k] = _part(t.id, int(t.dir), int(t.pins), t.engaged)
	return draft

static func _assemble(plan: Dictionary, previous: Dictionary) -> Dictionary:
	var cells := {}
	for k in plan:
		var t = plan[k]
		var cell = _part(t.id, int(t.dir), int(t.pins), t.engaged)
		var old: Dictionary = previous.get(k, {})
		if old.get("id") != cell.id:
			old = {}
		# The exhibition judges only this layout. Lifetime odometer, shaft
		# position, fuel and spring energy stay with surviving components.
		cell.cycles = 0
		for name in ["phase", "work", "charge", "count", "fuel", "step", "cursor"]:
			cell[name] = old.get(name, 0)
		cells[k] = cell
	return cells

static func ports(cell: Dictionary) -> Array:
	var d := int(cell.dir)
	if cell.id in DRIVE:
		return [d]
	if cell.id in TORQUE:
		return [(d + 2) & 3]
	if cell.id in ["junction", "small", "large", "spring"]:
		return [0, 1, 2, 3]
	return [d, (d + 1 if cell.id == "elbow" else d + 2) & 3]

static func demo(idx: int) -> Dictionary:
	var out := {}
	# The oven's two turns match the mill's two batches, driven by the
	# same shaft. The drum gates the little shop bell, not the town clock.
	var rows := [
		[
			[1,3,"water"], [2,3,"large"], [3,3,"small"], [4,3,"brake"],
			[5,3,"junction"], [6,3,"spring"], [7,3,"junction"], [8,3,"drum",0,17], [9,3,"bell"],
			[5,2,"shaft",3], [5,1,"mill",3], [7,4,"clutch",1], [7,5,"oven",1],
		], [
			[1,4,"water"], [2,4,"shaft"], [3,4,"junction"], [3,3,"water",1],
			[4,4,"spring"], [5,4,"junction"], [5,3,"clutch",3], [5,2,"pump",3],
			[6,4,"clutch"], [7,4,"speed"], [8,4,"reaper"],
			[5,5,"elbow",3], [6,5,"clutch"], [7,5,"sower"],
		], [
			[1,3,"wind"], [2,3,"speed"], [3,3,"junction"], [4,3,"shaft"], [5,3,"drum",0,68], [6,3,"bell"],
			[3,2,"shaft",3], [3,1,"elbow",0], [4,1,"shaft"], [5,1,"drum",0,161], [6,1,"bell"],
			[3,4,"shaft",1], [3,5,"elbow",3], [4,5,"shaft"], [5,5,"drum",0,24], [6,5,"bell"],
		]
	]
	if idx >= 0 and idx < rows.size():
		for row in rows[idx]:
			out[_key(row[0], row[1])] = _part(row[2], row[3] if row.size() > 3 else 0, row[4] if row.size() > 4 else 85)
	return out

# Mirror about the vertical axis, then rotate clockwise. A mirrored elbow
# swaps its endpoints. Normalize to the top left so sparse stamps stay intact.
static func layout(book: Dictionary, turns: int, mirror: bool) -> Dictionary:
	var result := {}
	var low := Vector2i(W, H)
	var points := {}
	for k in book:
		var t = book[k]
		var p := _pos(k)
		var d := int(t.dir)
		if mirror:
			p.x = -p.x
			d = (1 if t.id == "elbow" else 2) - d
		for unused in turns & 3:
			p = Vector2i(-p.y, p.x)
			d += 1
		low = low.min(p)
		points[p] = _part(t.id, d & 3, int(t.pins), t.engaged)
	for p in points:
		result[_key(p.x - low.x, p.y - low.y)] = points[p]
	return result

static func _line(plan: Dictionary, start: Vector2i, end: Vector2i) -> String:
	if start == end:
		return "请从起点拖到另一格"
	var path := [start]
	var cursor := start
	while cursor != end:
		cursor += Vector2i(signi(end.x - cursor.x), 0) if cursor.x != end.x else Vector2i(0, signi(end.y - cursor.y))
		path.append(cursor)
	for i in path.size():
		var p: Vector2i = path[i]
		var k := _key(p.x, p.y)
		if plan.has(k):
			if i != 0 and i != path.size() - 1:
				return "中途有零件挡住了传动轴"
			continue
		var d := DIR.find(path[i+1] - p if i+1 < path.size() else p - path[i-1])
		if i > 0 and path[i-1] - p != -DIR[d]:
			var back := DIR.find(path[i-1] - p)
			plan[k] = _part("elbow", d if (d + 1) % 4 == back else back)
		else:
			plan[k] = _part("shaft", d)
	return ""

func execute(farm, args: Array) -> String:
	if args.size() != 6 or not args[0] is String or not args[1] is String:
		return ERROR
	for i in range(2, 6):
		if not _int_ok(args[i], 1000000):
			return ERROR
	var c := state(farm.s)
	var op: String = args[0]
	var id: String = args[1]
	var x := int(args[2])
	var y := int(args[3])
	var n := int(args[4])
	if not _inside(x, y):
		return ERROR
	if int(args[5]) != c.rev:
		return "工坊图纸已有变化，请重试"
	var k := _key(x, y)
	var before := _draft(c.cells)
	var plan := before.duplicate(true)
	var action := ""
	match op:
		"play":
			c.running = not c.running
			action = "已启动" if c.running else "暂停运转 · 可继续调整"
		"import":
			if n >= 3:
				return ERROR
			var book := decode(id)
			if book.is_empty():
				return "图纸码不正确或版本不兼容"
			c.books[n] = book
			action = "已导入图纸 %d · %d 件" % [n + 1, book.size()]
		"save", "copy":
			var slot := n
			var book := before
			if op == "copy":
				if id not in ["0", "1", "2"] or n >= W * H:
					return ERROR
				slot = int(id)
				book = {}
				var end := Vector2i(n % W, floori(float(n) / W))
				for key in before:
					var p := _pos(key)
					if p.x >= mini(x,end.x) and p.x <= maxi(x,end.x) and p.y >= mini(y,end.y) and p.y <= maxi(y,end.y):
						book[key] = before[key]
				book = layout(book, 0, false)
			if slot >= 3:
				return ERROR
			if book.is_empty():
				return "这里还没有零件"
			c.books[slot] = book
			action = "图纸 %d 已收藏 · %d 件" % [slot + 1, book.size()]
		"undo", "redo":
			if c[op].is_empty():
				return "没有可以撤销的改动" if op == "undo" else "没有可以重做的改动"
			var other = c.redo if op == "undo" else c.undo
			other.append(before)
			plan = c[op].pop_back()
			action = "已撤销" if op == "undo" else "已重做"
		"demo":
			if n >= 3:
				return ERROR
			plan = demo(n)
			action = ["河岸面包房 · 收获小麦，面包自动出炉", "巡田机群 · 两台水轮合力耕种", "八音盒 · 轻点滚筒编曲"][n]
		"load", "paste":
			if (op == "load" and (n >= 3 or x > 3 or y > 1)) or n >= 24:
				return ERROR
			var slot := n % 3
			if c.books[slot].is_empty():
				return "图纸槽还是空的"
			var turns := x if op == "load" else floori(n / 3.0) % 4
			var mirror := y == 1 if op == "load" else n >= 12
			var stamp := layout(c.books[slot], turns, mirror)
			if op == "load":
				plan = {}
				if turns == 0 and not mirror:
					stamp = c.books[slot]
			for key in stamp:
				var p := _pos(key)
				if op == "paste":
					p += Vector2i(x, y)
				if not _inside(p.x, p.y):
					return "图纸超出工坊边界"
				var dest := _key(p.x,p.y)
				if plan.has(dest):
					return "这里已经有零件"
				plan[dest] = stamp[key]
			action = "已铺设图纸 %d" % (slot + 1)
		"put":
			if not PARTS.has(id) or n >= 4:
				return ERROR
			if plan.has(k) and plan[k].id == id:
				plan[k].dir = n
			else:
				plan[k] = _part(id, n)
			action = "已安装" + PARTS[id].name
		"line":
			if n >= W * H:
				return ERROR
			var error := _line(plan, Vector2i(x,y), Vector2i(n % W, floori(n / float(W))))
			if error != "":
				return error
			action = "已铺设传动轴"
		"clear":
			plan = {}
			action = "已收起全部零件"
		"turn", "erase", "toggle", "pin", "sense":
			if not plan.has(k):
				return "请先放置零件"
			var t = plan[k]
			match op:
				"turn":
					t.dir = (int(t.dir) + 1) % 4
					action = "已旋转" + PARTS[t.id].name
				"erase":
					plan.erase(k)
					action = "已收起" + PARTS[t.id].name
				"toggle":
					if t.id != "clutch":
						return ERROR
					t.engaged = not t.engaged
					action = "已接合" if t.engaged else "已脱开"
				"sense":
					if t.id != "sensor" or n > 255:
						return ERROR
					t.pins = n
					action = "接通条件 · " + condition(n)
				"pin":
					if t.id != "drum" or n > 7:
						return ERROR
					t.pins = int(t.pins) ^ (1 << n)
					action = "第 %d 拍 · %s" % [n+1, "响" if t.pins & (1 << n) else "休"]
		_:
			return ERROR
	if op not in ["save", "copy", "import", "play"]:
		if before == plan:
			return "布局未改变"
		if op not in ["undo", "redo"]:
			c.undo.append(before)
			if c.undo.size() > HISTORY:
				c.undo.pop_front()
			c.redo.clear()
		c.cells = _assemble(plan, c.cells)
	c.rev = (int(c.rev) + 1) % 1000001
	c.power = 0
	c.traction = 0.0
	farm.s["clock"] = c
	_last = {}
	return action

static func _int_ok(v, high: int) -> bool:
	return (v is int or v is float) and v >= 0 and v <= high and int(v) == v

static func _half_ok(v, high: int) -> bool:
	return (v is int or v is float) and v >= 0 and v <= high and int(v * 2) == v * 2

static func _turns(id: String) -> int:
	return 3 if id == "press" else (2 if id == "oven" else 1)

static func _check_parts(cells, live: bool) -> bool:
	if not cells is Dictionary or cells.size() > W * H:
		return false
	for k in cells:
		if not k is String or k.length() < 3 or k.length() > 4 or k.count(",") != 1:
			return false
		var p := _pos(k)
		if k != _key(p.x,p.y) or not _inside(p.x,p.y):
			return false
		var t = cells[k]
		if not t is Dictionary or t.size() != (12 if live else 4) or not t.get("id") is String or not PARTS.has(t.id):
			return false
		if not _int_ok(t.get("dir"), 3) or not _int_ok(t.get("pins"), 255) or not t.get("engaged") is bool:
			return false
		if not live:
			continue
		if not _int_ok(t.get("phase"), TURN - 1) or not _int_ok(t.get("work"), TURN * _turns(t.id) - 1):
			return false
		if not _int_ok(t.get("step"), 7) or not _half_ok(t.get("fuel"), FUEL_TICKS) or not _int_ok(t.get("cursor"), 1000000):
			return false
		if not _int_ok(t.get("cycles"), MAX_NUMBER):
			return false
		if not _half_ok(t.get("charge"), CAPACITY) or not _int_ok(t.get("count"), MAX_NUMBER):
			return false
	return true

func valid(s: Dictionary) -> bool:
	if not s.has("clock"):
		return true
	var c = s.clock
	if not c is Dictionary or c.size() != 8 or not _check_parts(c.get("cells"), true):
		return false
	if not _int_ok(c.get("rev"), 1000000) or not _int_ok(c.get("power"), W * H * 360) or not c.get("running") is bool:
		return false
	var speed = c.get("traction")
	if not (speed is int or speed is float) or not is_finite(speed) or absf(speed) > 120:
		return false
	if not c.running or c.cells.is_empty():
		if c.power != 0 or speed != 0:
			return false
	for name in ["books", "undo", "redo"]:
		var list = c.get(name)
		if not list is Array or list.size() > HISTORY or (name == "books" and list.size() != 3):
			return false
		for plan in list:
			if not _check_parts(plan, false):
				return false
	return c.undo.size() + c.redo.size() <= HISTORY

# Compact, deterministic, self-checking share code. Use a stable alphabet for
# parts so a future palette regrouping doesn't change old blueprints. No saved
# resources or Variant deserialization ever cross the clipboard.
const CODE := ["water","wind","steam","spring","shaft","elbow","junction","small","large",
	"reverse","clutch","drum","speed","brake","mill","oven","press","saw","bell","pump",
	"reaper","sower","traction","sensor"]

static func encode(book: Dictionary) -> String:
	if book.is_empty():
		return ""
	var data := PackedByteArray()
	for i in W*H:
		var cell = book.get(_key(i % W, floori(float(i) / W)))
		if cell == null:
			continue
		data.append(i)
		data.append(CODE.find(cell.id) | (int(cell.dir) << 5) | (int(cell.engaged) << 7))
		data.append(int(cell.pins))
	var code := "PC5-" + Marshalls.raw_to_base64(data)
	return code + "-" + code.sha256_text().left(8)

static func decode(text: String) -> Dictionary:
	var code := text.strip_edges()
	if not code.begins_with("PC5-") or code.length() < 17 or code.length() > 13 + W*H*4:
		return {}
	var body := code.left(-9)
	if code.right(9) != "-" + body.sha256_text().left(8):
		return {}
	var data := Marshalls.base64_to_raw(body.substr(4))
	if data.is_empty() or data.size() % 3 != 0 or data.size() > W*H*3:
		return {}
	var book := {}
	for i in range(0, data.size(), 3):
		var pos := int(data[i])
		var k := _key(pos % W, floori(float(pos) / W))
		var flags := int(data[i+1])
		if pos >= W*H or book.has(k) or (flags & 31) >= CODE.size():
			return {}
		book[k] = _part(CODE[flags & 31], (flags >> 5) & 3, data[i+2], bool(flags & 128))
	return book if encode(book) == code else {}

func report(s: Dictionary) -> Dictionary:
	if not s.has("clock") or s.clock.cells.is_empty():
		return {}
	if not is_same(s.clock, _last):
		_solve(s, null)
	return _meters

func tick(farm) -> void:
	var s = farm.s
	if not s.has("clock") or s.clock.cells.is_empty() or not s.clock.running:
		return
	_prepare(s.clock.cells)
	_sample(s)
	# A 120 rpm drum has 2.5 ticks per beat. Two equal slices prevent a
	# systematic 60:40 duty cycle and give the rail exact integrated travel.
	# No legal drive can advance more than 1/5 turn in the first half, so
	# collapse the two solves whenever the gates cannot change between them.
	var split := false
	for k in _drums:
		if s.clock.cells[k].work >= TURN * 0.8:
			split = true
			break
	for k in _steam:
		if s.clock.cells[k].fuel == 0.5:
			split = true
			break
	if split:
		_solve(s, farm, 0.5)
		var first_half: float = s.clock.traction
		_solve(s, farm, 0.5)
		s.clock.traction = (s.clock.traction + first_half) * 0.5
	else:
		_solve(s, farm)

# Low three bits choose the input, bit 3 negates the result, and the upper
# nibble encodes 1..16 units or 5%..80% of total installed spring capacity.
static func condition(pins: int) -> String:
	var mode := pins & 7
	var threshold := (pins >> 4) + 1
	var inverse := (pins & 8) != 0
	if mode in [0,1,6]:
		return [("夜晚" if inverse else "白昼"),("无雨" if inverse else "下雨"),
			("列车离站" if inverse else "列车到站")][2 if mode==6 else mode]
	return SENSE_NAMES[mode] + (" < " if inverse else " ≥ ") + (str(threshold*5)+"%" if mode==7 else str(threshold))

# Sample every relevant input exactly once before moving any shaft. Gates
# therefore see the same inventory, plots and energy even on opposite sides
# of the board. A threshold crossing takes effect at the next farm tick.
func _sample(s: Dictionary) -> void:
	if _sensors.is_empty():
		return
	var day := int(s.day)
	var raining := day%5 == 3 and floori((day-1)/7.0)%4 != 3
	var tram = s.get("tram",{})
	var at_station: bool = s.planet==0 and tram.get("route",[]).size()>=2 and int(tram.get("index",0))==0
	var input := [int(s.hour>=6 and s.hour<18), int(raining), 0, 0,
		int(s.inv.get("flour",0)), int(s.inv.get("wheat",0)), int(at_station), 0]
	if _sense_mask & 12:
		for k in s.plots:
			var plot = s.plots[k]
			if plot.id != "":
				if plot.growth >= 1.0:
					input[2] += 1
				elif plot.wet <= 0.0:
					input[3] += 1
	if _sense_mask & 128:
		var charge := 0.0
		var cap := 0
		for k in _order:
			if _parts[k].id == "spring":
				charge += _parts[k].charge
				cap += CAPACITY
		if cap > 0:
			input[7] = floori(100.0 * charge / cap)
	for k in _sensors:
		var pins := int(_parts[k].pins)
		var mode := pins & 7
		var threshold := 1 if mode in [0,1,6] else ((pins >> 4)+1) * (5 if mode==7 else 1)
		_meters[k].reading = input[mode]
		_meters[k].open = (input[mode] >= threshold) != bool(pins & 8)

static func _open(t: Dictionary) -> bool:
	if t.id == "clutch":
		return t.engaged
	if t.id == "drum":
		return (int(t.pins) & (1 << int(t.step))) != 0
	return true

func _active(k: String, direction: int) -> bool:
	var t = _parts[k]
	return _meters[k].open or (t.id == "drum" and direction != int(t.dir))

static func _output(t: Dictionary, direction: int) -> float:
	if int(t.dir) == direction:
		match t.id:
			"reverse": return -1.0
			"speed": return 2.0
			"brake": return 0.5
	return 1.0

static func _mesh(a: Dictionary, b: Dictionary, direction: int) -> float:
	if a.id in ["small", "large"] and b.id in ["small", "large"]:
		if a.id == b.id:
			return -1.0
		return -0.5 if a.id == "small" else -2.0
	# The reference speed is at each gearbox's tail. Either end can drive.
	return _output(a, direction) / _output(b, (direction+2) & 3)

static func _meter(t: Dictionary) -> Dictionary:
	return {"rpm":0.0, "load":0, "power":0, "status":"未接入", "connected":[], "open":_open(t),
		"phase":float(t.phase) / TURN, "step":int(t.step), "progress":float(t.work) / (TURN * _turns(t.id)),
		"charge":float(t.charge) / CAPACITY, "count":int(t.count)}

func _prepare(cells: Dictionary) -> void:
	if is_same(_parts, cells):
		return
	_parts = cells
	_order = cells.keys()
	_order.sort()
	_openings.clear()
	_drums.clear()
	_steam.clear()
	_sensors.clear()
	_sense_mask = 0
	_links.clear()
	_graphs.clear()
	_meters = {}
	_gates = "new"
	for k in _order:
		_openings[k] = ports(cells[k])
		_links[k] = []
		if cells[k].id == "drum":
			_drums.append(k)
		elif cells[k].id == "sensor":
			_sensors.append(k)
			_sense_mask |= 1 << (int(cells[k].pins) & 7)
		elif cells[k].id == "steam":
			_steam.append(k)
		_meters[k] = _meter(cells[k])
		_meters[k].connected = _links[k]
	for k in _order:
		var p := _pos(k)
		for d in _openings[k]:
			var q = p + DIR[d]
			var other := _key(q.x, q.y)
			if cells.has(other) and _openings[other].has((int(d)+2) & 3):
				_links[k].append(d)

# All ratios are signed integer powers of two, exactly representable in
# binary. Two paths to a common shaft must imply the same angular speed.
func _connect(cells: Dictionary) -> void:
	var gates := ""
	for k in _drums:
		gates += "1" if _open(cells[k]) else "0"
	for k in _sensors:
		gates += "1" if _meters[k].open else "0"
	if gates == _gates:
		return
	_gates = gates
	if _graphs.has(gates):
		_groups = _graphs[gates][0]
		_ratios = _graphs[gates][1]
		return
	_groups = []
	_ratios = {}
	for key in _order:
		if _ratios.has(key):
			continue
		var group := [key]
		_ratios[key] = 1.0
		var jammed := false
		var i := 0
		while i < group.size():
			var k = group[i]
			var p := _pos(k)
			i += 1
			for d in _links[k]:
				var q = p + DIR[d]
				var other := _key(q.x, q.y)
				if not _active(k, d) or not _active(other, (int(d)+2)&3):
					continue
				var ratio = _ratios[k] * _mesh(cells[k], cells[other], d)
				if not _ratios.has(other):
					_ratios[other] = ratio
					group.append(other)
				elif _ratios[other] != ratio:
					jammed = true
		_groups.append([group, jammed])
	# An eight-beat score repeats its shaft topology. Bound cache memory
	# for asynchronous drummers and nested polyrhythms with longer periods.
	if _graphs.size() >= 8:
		_graphs.erase(_graphs.keys()[0])
	_graphs[gates] = [_groups,_ratios]

# Solve components in a stable order independent of JSON map order. A null
# farm asks for read-only meters and must never spend coal or advance a drum.
func _solve(s: Dictionary, farm, slice: float = 1.0) -> void:
	var c = s.clock
	var cells: Dictionary = c.cells
	_last = c
	_prepare(cells)
	if farm == null:
		_sample(s)
	if not c.running:
		for m in _meters.values():
			m.rpm = 0.0
			m.power = 0
			m.load = 0
			m.status = "已暂停"
		return
	_connect(cells)
	var budget := {"coal":int(s.inv.get("coal",0)), "power":0, "traction":0.0, "routes":{"cache":_sweeps}}
	for component in _groups:
		_run_group(s, farm, component[0], _ratios, component[1], budget, slice)
	if farm != null:
		c.power = budget.power
		c.traction = budget.traction

static func _wind(s: Dictionary) -> int:
	var day := int(s.day)
	if floori((day - 1) / 7.0) % 4 == 3 and (day % 2 == 0 or day % 5 == 3):
		return WIND.snow
	return WIND.rain if day % 5 == 3 else (WIND.cloud if day % 4 == 2 else WIND.sun)

func _run_group(s: Dictionary, farm, group: Array, ratios: Dictionary, jammed: bool, budget: Dictionary, slice: float) -> void:
	var cells: Dictionary = s.clock.cells
	var fault := "卡齿" if jammed else ""
	var supply := 0
	var reserve := 0
	var reference := 0.0
	var steam := []
	var springs := []
	var coal := int(budget.coal)
	for k in group:
		var t = cells[k]
		match t.id:
			"water":
				supply += 120
			"wind":
				supply += _wind(s)
			"steam":
				if t.fuel <= 0:
					if coal <= 0:
						continue
					coal -= 1
				steam.append(k)
				supply += 360
			"spring":
				if t.charge > 0:
					reserve += mini(90, floori(t.charge / slice))
				springs.append(k)
				continue
			_:
				continue
		if reference == 0.0:
			reference = ratios[k]
		elif reference != ratios[k]:
			fault = "方向冲突" if reference * ratios[k] < 0 else "转速冲突"
	if reference == 0.0:
		for k in springs:
			if cells[k].charge > 0:
				reference = ratios[k]
				break
	if reference == 0.0:
		if not fault:
			fault = "缺动力"
		reference = 1.0
	var watts := 0.0
	for k in group:
		var t = cells[k]
		var rpm: float = 30.0 * ratios[k] / reference
		if absf(rpm) > 120.0 and not fault:
			fault = "超速"
		if absf(rpm) < 30.0 / 4096 and not fault:
			fault = "减速过度"
		var torque := int(TORQUE.get(t.id, 0 if t.id in DRIVE else 1))
		watts += torque * absf(rpm) / 30.0
		_meters[k].rpm = rpm
	var load := ceili(minf(watts, 1e9))
	if not fault and load > supply + reserve:
		fault = "超载"
	var live := group.size() > 1 and fault == ""
	if live:
		budget.power += supply + reserve
		budget.coal = coal
		if farm != null:
			for k in steam:
				var t = cells[k]
				if t.fuel <= 0:
					farm._gain("coal", -1)
					t.fuel = FUEL_TICKS
				t.fuel = maxf(0.0, t.fuel - slice)
			# Apply half W·ticks exactly once across all parallel springs.
			var remaining := (supply - load) * slice
			for k in springs:
				var spring = cells[k]
				var delta := clampf(remaining, -minf(90 * slice, spring.charge), minf(60 * slice, CAPACITY - spring.charge))
				spring.charge += delta
				remaining -= delta
	for k in group:
		var t = cells[k]
		var m = _meters[k]
		m.load = load
		m.power = supply + reserve
		if not live:
			m.rpm = 0.0
		if not m.open and t.id == "clutch":
			m.status = "已脱开"
		elif not m.open and t.id == "sensor":
			m.status = "条件未满足"
		elif t.id == "steam" and k not in steam:
			m.status = "缺煤"
		elif group.size() == 1:
			m.status = "未接入" if m.connected.is_empty() else "待接合"
		elif fault:
			m.status = fault
		elif t.id == "spring":
			m.status = "释能中" if supply < load else ("已上满" if t.charge == CAPACITY else "上弦中")
		elif t.id == "drum" and not m.open:
			m.status = "休止拍"
		else:
			m.status = WORK.get(t.id, "传动中")
		if not live or farm == null:
			continue
		if t.id == "traction" and absf(m.rpm) > absf(budget.traction):
			budget.traction = m.rpm
		_advance(farm, t, m, budget.routes, slice)

func _advance(farm, t: Dictionary, m: Dictionary, routes: Dictionary, slice: float) -> void:
	var delta := roundi(m.rpm * slice * (TURN / 300.0))
	# Gears turn visibly in either direction. Each complete revolution advances
	# one pin, even on reverse drive. The current tick used the previous pin.
	t.phase = posmod(int(t.phase) + delta, TURN)
	if t.id in TORQUE or t.id == "drum":
		var maximum := _turns(t.id) * TURN
		t.work = int(t.work) + absi(delta)
		if t.work >= maximum:
			t.work -= maximum
			if t.id == "drum":
				t.step = (int(t.step) + signi(delta)) & 7
			elif t.id == "traction":
				t.count = mini(MAX_NUMBER, int(t.count)+1)
				t.cycles = mini(MAX_NUMBER, int(t.cycles)+1)
			else:
				var reason := _work(farm, t, signi(delta), routes)
				if reason == "":
					t.count = mini(MAX_NUMBER, int(t.count)+1)
					t.cycles = mini(MAX_NUMBER, int(t.cycles)+1)
					_stat(farm.s, "clock_work")
					_stat(farm.s, "clock_" + PRODUCT.get(t.id,t.id))
				else:
					m.status = reason
		m.progress = float(t.work) / maximum
		if t.id in PRODUCT and not _ready(farm, PRODUCT[t.id]):
			m.status = "待研究" if farm.crafts[PRODUCT[t.id]].tech > farm.s.tech else "待原料"
	m.phase = float(t.phase) / TURN
	if t.id == "drum":
		m.step = int(t.step)
		m.open = _open(t)
	elif t.id == "spring":
		m.charge = float(t.charge) / CAPACITY
	elif t.id in TORQUE:
		m.count = int(t.count)

static func _stat(s: Dictionary, id: String, amount: int = 1) -> void:
	s.stats[id] = mini(MAX_NUMBER, int(s.stats.get(id,0)) + amount)

static func _ready(farm, product: String) -> bool:
	var recipe = farm.crafts[product]
	if recipe.tech > farm.s.tech:
		return false
	for ingredient in recipe.cost:
		if farm.s.inv.get(ingredient,0) < recipe.cost[ingredient]:
			return false
	return true

static func _work(farm, t: Dictionary, direction: int, routes: Dictionary) -> String:
	if t.id == "bell":
		return ""
	if t.id in TOOLS:
		return _tend(farm, t, direction, routes)
	var id = PRODUCT[t.id]
	if not _ready(farm, id):
		return "待原料"
	var recipe = farm.crafts[id]
	if farm.s.inv.get(id,0) > MAX_NUMBER - recipe.count:
		return "背包已满"
	for part in recipe.cost:
		farm._gain(part, -int(recipe.cost[part]))
	farm._gain(id, int(recipe.count))
	_stat(farm.s, "craft")
	_stat(farm.s, "craft_" + id, recipe.count)
	return ""

# A carriage visits neighboring rows in a serpentine sweep. Its direction
# chooses axis/entry side, negative input turns it around. Sort only on a
# completed cycle, once per used heading, not for every part or idle frame.
static func _route(plots: Dictionary, d: int) -> Array:
	var rows := {}
	var route := []
	var sideways := d % 2 == 1
	for k in plots:
		var p := _pos(k)
		var z := p.x if sideways else p.y
		if not rows.has(z):
			rows[z] = []
		rows[z].append(p.y if sideways else p.x)
	var keys := rows.keys()
	keys.sort()
	var backwards := d >= 2
	for z in keys:
		rows[z].sort()
		if backwards:
			rows[z].reverse()
		for x in rows[z]:
			route.append(Vector2i(z,x) if sideways else Vector2i(x,z))
		backwards = not backwards
	return route

static func _tend(farm, t: Dictionary, direction: int, routes: Dictionary) -> String:
	var s = farm.s
	if s.plots.is_empty():
		return "缺农田"
	var d := int(t.dir)
	if not routes.has("paths"):
		# Farm plots mutate in place. A key snapshot detects edits of the
		# same size as well as planet changes, without sorting every stroke.
		var names = s.plots.keys()
		if routes.cache.plots != names:
			routes.cache.plots = names
			routes.cache.paths = {}
		routes.paths = routes.cache.paths
	if not routes.paths.has(d):
		routes.paths[d] = _route(s.plots, d)
	var route = routes.paths[d]
	var seed_id: String = "seed_" + s.seed
	if t.id == "sower" and s.inv.get(seed_id,0) < 1:
		return "种子用尽"
	var n := mini(route.size(), 1000000)
	var index := int(t.cursor) % n
	# Bound the search cost on enormous farms and resume next stroke.
	for i in mini(n, 64):
		var point = route[index]
		var k := _key(point.x, point.y)
		var plot = s.plots[k]
		index = posmod(index + direction, n)
		t.cursor = index
		match t.id:
			"pump":
				if not farm._water(point.x, point.y):
					continue
				_stat(s,"water")
			"reaper":
				if plot.id == "" or plot.growth < 1.0:
					continue
				var qty := int(farm.crops[plot.id]["yield"]) + int(plot.genes[0] > 0)
				if s.inv.get(plot.id,0) > MAX_NUMBER - qty:
					return "背包已满"
				var harvest = farm._auto_harvest(point.x, point.y)
				for id in harvest:
					farm._gain(id, int(harvest[id]))
			"sower":
				if plot.id != "":
					continue
				farm._gain(seed_id, -1)
				s.plots[k] = farm._plot(s.seed, 0.0, farm._wild(), plot.wet)
				preload("res://src/seasons.gd").carry(plot,s.plots[k])
				farm.dirty.emit(k)
				_stat(s,"plant")
		return ""
	return "巡田中"
