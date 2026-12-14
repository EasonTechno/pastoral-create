extends RefCounted
## Shop, inventory and production views. All mutations go through the host's
## command dispatcher so the same panels work for solo and shared farms.

const Garden = preload("res://src/garden.gd")
const INK = "503320"
const QUIET = "78553b"
const GREEN = "31694c"
const RED = "a83e30"
const AMBER = "a05716"
const TOOLS = {
	"hand": "收获、互动", "hoe": "开垦新田", "can": "浇水催长",
	"axe": "砍树取木", "pick": "挖掘、回收",
}
const INDUSTRIAL = ["iron", "gear", "plate", "chip", "rocket"]
const FACING = ["南", "东", "北", "西"]

var tab := 0
var quantity := 1
var variety := ""
var parents := []
var bank_snapshot := []
var confirming := false
var live := {}
var offsets := {}

func reset() -> void:
	tab = 0
	quantity = 1
	variety = ""
	parents.clear()
	bank_snapshot.clear()
	confirming = false
	live.clear()
	offsets.clear()

func render(a, page: String, body: VBoxContainer) -> void:
	match page:
		"bag": _bag(a, body)
		"market": _market(a, body)
		"craft": _craft(a, body)
		"tech": _tech(a, body)
		"breed": _breed(a, body)
		"seeds": _seeds(a, body)
		"machine": _machine(a, body)

func _switch(a, index: int) -> void:
	tab = index
	quantity = 1
	a.refresh(false)

func _tabs(a, body, titles: Array) -> void:
	var row = a.ui.h(body, 6)
	for i in titles.size():
		var kind = "green" if tab == i else "plain"
		a.ui.fill(a.ui.btn(row, titles[i], _switch.bind(a, i), "", kind, 0, 48))

func _turn(a, key: String, page: int) -> void:
	offsets[key] = page
	a.refresh(false)

func _slice(a, body, key: String, values: Array, per_page: int, focus := "") -> Array:
	if values.size() <= per_page:
		return values
	var total = ceili(values.size() / float(per_page))
	var first = maxi(0, values.find(focus))
	var page = clampi(int(offsets.get(key, floori(first / float(per_page)))), 0, total - 1)
	offsets[key] = page
	var ui = a.ui
	var row = ui.h(body, 7)
	ui.btn(row, "上页", _turn.bind(a, key, posmod(page - 1, total)), "", "cream", 104, 44)
	ui.space(row)
	if total <= 7:
		for i in total:
			ui.btn(row, str(i + 1), _turn.bind(a, key, i), "", "green" if page == i else "plain", 54, 44)
	else:
		ui.label(row, "第 %d / %d 页" % [page + 1, total], 18, GREEN)
	ui.space(row)
	ui.btn(row, "下页", _turn.bind(a, key, posmod(page + 1, total)), "", "cream", 104, 44)
	return values.slice(page * per_page, (page + 1) * per_page)

func _icon(id: String) -> String:
	return id.trim_prefix("seed_").trim_prefix("rare_")

func _amount(n: int) -> String:
	if n >= 100000000:
		return "%.1f亿" % (n / 100000000.0)
	if n >= 100000:
		return "%.1f万" % (n / 10000.0)
	return str(n)

func _stock(f, id: String) -> int:
	var n = int(f.s.inv.get(id, 0))
	if id.begins_with("seed_"):
		var crop = _icon(id)
		n += f.s.strains[crop].size()
		var line = Garden.chosen(f.s, crop)
		if line >= 0:
			n += int(Garden.entry(f.s, crop, line).seeds)
	return n

func _funds(a, row) -> void:
	a.ui.sprite(row, "coin", 30)
	a.ui.label(row, "%s 星币" % _amount(a.farm.s.money), 20, INK)

func _text(ui, parent, title: String, sub: String, color: String = INK) -> void:
	var lines = ui.fill(ui.v(parent, 2))
	ui.label(lines, title, 21, color, true)
	if sub != "":
		ui.label(lines, sub, 17, QUIET, true)

func _tile(ui, grid):
	# Give both grid columns equal width regardless of their label lengths.
	return ui.card(ui.fill(ui.v(grid, 0)))

func _list_items(f, items: Dictionary) -> String:
	var result = []
	for id in items:
		if items[id] > 0:
			result.append("%s ×%s" % [f.items[id].name, _amount(items[id])])
	return "、".join(result) if not result.is_empty() else "空"

func _buildable(f, id: String) -> bool:
	return id in f.BLOCKS or id == "fence" or id in f.factory.machines

func _bag_in_tab(f, id: String) -> bool:
	match tab:
		1: return id in TOOLS
		2: return _buildable(f, id)
		3: return id.begins_with("seed_")
		4: return id in f.foods
		5: return id not in TOOLS and not _buildable(f, id) and not id.begins_with("seed_") and id not in f.foods
	return true

func _bag(a, body) -> void:
	var f = a.farm
	var ui = a.ui
	_tabs(a, body, ["全部", "工具", "建造", "种子", "食物", "物资"])
	var bar = ui.h(body)
	ui.sprite(bar, "energy", 30)
	ui.label(bar, "体力 %d / 100" % f.s.energy, 20, GREEN)
	ui.space(bar)
	ui.btn(bar, "种子袋", a.open.bind("seeds"), "seed", "plain", 120, 46)
	ui.btn(bar, "去工坊", a.open.bind("craft"), "hammer", "plain", 120, 46)
	ui.btn(bar, "去集市", a.open.bind("market"), "cart", "gold", 120, 46)
	var visible = []
	for id in f.items:
		if (_stock(f, id) > 0 or id == "hand") and _bag_in_tab(f, id):
			visible.append(id)
	var current = _slice(a, body, "bag" + str(tab), visible, 16)
	var grid = ui.grid(body, 2)
	for id in current:
		var n = _stock(f, id)
		var row = ui.h(_tile(ui, grid), 8)
		ui.sprite(row, _icon(id), 44)
		var title = f.items[id].name
		if id not in TOOLS:
			title += " ×" + _amount(n)
		if id in TOOLS or _buildable(f, id) or id.begins_with("seed_"):
			var hint = "选中后放在空地上"
			var action = "放置"
			if id in TOOLS:
				hint = TOOLS[id]
				action = "装备"
			elif id.begins_with("seed_"):
				var active = Garden.chosen(f.s, _icon(id))
				hint = "优先播下「%s」" % Garden.Catalog.NAMES[_icon(id)][active] if active >= 0 else "优选种 %d 粒" % f.s.strains[_icon(id)].size()
				action = "播种"
			elif id in f.BLOCKS:
				hint = "堆高地面、铺路搭桥"
			var active = a.tool == id or (a.tool == "seed" and id == "seed_" + f.s.seed)
			_text(ui, row, title, hint, GREEN if active else INK)
			ui.btn(row, "已装备" if active else action, a.equip.bind(id), "", "green" if active else "plain", 98, 48)
		elif id in f.foods:
			var full = f.s.energy >= 100
			_text(ui, row, title, "体力 +%d" % f.foods[id])
			var eat = ui.btn(row, "已饱" if full else "吃下", a.do.bind("eat", [id]), "", "plain" if full else "green", 98, 48)
			eat.disabled = full
		elif id == "rocket":
			_text(ui, row, title, "打开星图前往其他星球")
			ui.btn(row, "星图", a.open.bind("map"), "map", "green", 98, 48)
		else:
			var price = f.price(id)
			_text(ui, row, title, "收购价 %d 星币" % price, AMBER if id.begins_with("rare_") else INK)
			ui.btn(row, "去出售", a.open.bind("market"), "", "plain", 98, 48)
	if grid.get_child_count() == 0:
		ui.label(body, "这里还没有物品。去集市逛逛，或在工坊动手制作吧。", 20, QUIET, true)

func _set_quantity(a, n: int) -> void:
	quantity = n
	a.refresh()

func _shop_at(a, index: int) -> void:
	a.open("market")
	_switch(a, index)

func _market_goods(f) -> Array:
	var priority = []
	var premium = []
	var normal = []
	for id in f.items:
		var machine = id in f.factory.machines
		var seed = id.begins_with("seed_")
		if f.price(id, tab != 0) <= 0:
			continue
		match tab:
			0:
				if _stock(f, id) <= 0:
					continue
				if f.hot(_icon(id)):
					priority.append(id)
					continue
				if id.begins_with("rare_"):
					premium.append(id)
					continue
			1:
				if seed or machine:
					continue
			2:
				if not seed:
					continue
			3:
				if not machine:
					continue
		normal.append(id)
	return priority + premium + normal

func _market(a, body) -> void:
	var f = a.farm
	var ui = a.ui
	var buy = tab != 0
	_tabs(a, body, ["出售", "采购", "种子", "设备"])
	var info = ui.h(body, 8)
	_funds(a, info)
	ui.space(info)
	for id in f.crops:
		if f.hot(id):
			ui.sprite(info, id, 34)
			ui.label(info, "今日热卖 · %s  %d 星币" % [f.crops[id].name, f.price(id)], 20, AMBER, true)
			break
	var bar = ui.h(body, 6)
	ui.label(bar, "每次买入" if buy else "每次售出", 19)
	for n in [1, 5, 10, 20 if buy else 0]:
		ui.btn(bar, "全部" if n == 0 else "×%d" % n, _set_quantity.bind(a, n), "", "dark" if n == quantity else "plain", 80, 44)
	if not buy:
		ui.space(bar)
		ui.label(bar, "精品按当日收购价的 3 倍出售", 17, AMBER)
	var goods = _market_goods(f)
	if goods.is_empty():
		ui.label(body, "背包里还没有能出售的物品。试试收割成熟的作物。", 20, QUIET, true)
	for id in _slice(a, body, "market" + str(tab), goods, 16):
		var stock = _stock(f, id)
		var n = mini(stock, 99999) if quantity == 0 else quantity
		var price = f.price(id, buy)
		var total = n * price
		var row = ui.h(ui.card(body), 10)
		ui.sprite(row, _icon(id), 46)
		var hot = f.hot(_icon(id)) and not id.begins_with("seed_")
		var title = f.items[id].name + (" · 热卖" if hot else "")
		var details = "背包 %s 件" % _amount(stock)
		if tab == 3:
			details += "  ·  " + f.factory.machines[id].desc
		if tab == 2:
			var crop = f.crops[_icon(id)]
			details += "  ·  %s季适种  ·  基础产量 %d" % [f.seasons[crop.season], crop["yield"]]
		_text(ui, row, title, details, AMBER if hot or id.begins_with("rare_") else INK)
		ui.label(row, "%d 星币 / 件" % price, 18, QUIET)
		if buy and id in f.factory.machines and f.factory.machines[id].tech > f.s.tech:
			var level = f.factory.machines[id].tech
			ui.btn(row, "研究" + f.tech_names[level], a.open.bind("tech"), "flask", "plain", 208, 50)
			continue
		var blocked = total > f.s.money if buy else n > stock
		var all_stock = quantity == 0 and n == stock
		var verb = "买入" if buy else ("全售" if all_stock else "出售")
		var amount = "" if all_stock else " ×%d" % n
		var text = "%s%s · %s 星币" % [verb, amount, _amount(total)]
		if blocked:
			text = "还差 %s 星币" % _amount(total - int(f.s.money)) if buy else "库存不足"
		var style = "plain" if blocked else ("gold" if buy else "green")
		var action = ui.btn(row, text, a.do.bind("trade", [id, n, int(buy)]), "", style, 208, 50)
		action.disabled = blocked
		action.set_meta("tip", "%s%s ×%d · %d 星币" % [verb, f.items[id].name, n, total])

func _craft(a, body) -> void:
	var f = a.farm
	var ui = a.ui
	_tabs(a, body, ["建材与料理", "生产设备", "工业与航天"])
	var bar = ui.h(body)
	ui.sprite(bar, "flask", 30)
	ui.label(bar, f.tech_names[int(f.s.tech)], 21, GREEN)
	ui.space(bar)
	ui.btn(bar, "研究科技", a.open.bind("tech"), "flask", "gold", 140, 46)
	ui.btn(bar, "采购材料", _shop_at.bind(a, 1), "cart", "plain", 140, 46)
	for id in f.crafts:
		var recipe = f.crafts[id]
		var machine = id in f.factory.machines
		var category = 1 if machine else (2 if id in INDUSTRIAL else 0)
		if tab != category:
			continue
		var tile = ui.card(body)
		var row = ui.h(tile)
		ui.sprite(row, _icon(id), 48)
		var stock = _stock(f, id)
		var hint = "背包 %s 件" % _amount(stock)
		if machine:
			hint += "  ·  " + f.factory.machines[id].desc
		elif id in f.foods:
			hint += "  ·  每份恢复 %d 体力" % f.foods[id]
		elif id == "rocket":
			hint += "  ·  造好后从星图出发"
		_text(ui, row, "%s ×%d" % [f.items[id].name, recipe.count], hint)
		if stock > 0 and (_buildable(f, id) or id.begins_with("seed_")):
			ui.btn(row, "装备", a.equip.bind(id), "", "plain", 90, 46)
		if id == "rocket" and stock > 0:
			ui.btn(row, "星图", a.open.bind("map"), "map", "plain", 110, 46)
		var enough = true
		var parts = []
		for part in recipe.cost:
			var have = int(f.s.inv.get(part, 0))
			var need = int(recipe.cost[part])
			var line = "%s ×%d" % [f.items[part].name, need]
			if have < need:
				line += "（缺 %d）" % (need - have)
				enough = false
			parts.append(line)
		ui.label(tile, "材料  " + "  ·  ".join(parts), 18, GREEN if enough else RED, true)
		if f.s.tech < recipe.tech:
			ui.btn(row, "研究" + f.tech_names[int(recipe.tech)], a.open.bind("tech"), "flask", "plain", 160, 50)
		else:
			var action = ui.btn(row, "制作" if enough else "缺材料", a.do.bind("craft", [id]), "hammer", "green" if enough else "plain", 132, 50)
			action.disabled = not enough

func _tech(a, body) -> void:
	var ui = a.ui
	var f = a.farm
	var current = int(f.s.tech)
	var bar = ui.h(body)
	_funds(a, bar)
	ui.space(bar)
	ui.btn(bar, "去工坊", a.open.bind("craft"), "hammer", "green", 128, 48)
	for level in f.tech_names.size():
		var row = ui.h(ui.card(body))
		var done = current >= level
		ui.sprite(row, ["hammer", "iron", "chip", "reactor"][level], 48)
		var products = []
		for id in f.crafts:
			if f.crafts[id].tech == level:
				products.append(f.items[id].name)
		var title = "%d  ·  %s" % [level + 1, f.tech_names[level]]
		if not done:
			title += "   %d 星币" % f.research_prices[level - 1]
		_text(ui, row, title, "、".join(products), GREEN if done else INK)
		if done:
			ui.sprite(row, "check", 30)
			ui.label(row, "已掌握", 19, GREEN)
		elif level == current + 1:
			var missing = int(f.research_prices[current]) - int(f.s.money)
			var text = "开始研究" if missing <= 0 else "还差 %d 星币" % missing
			var action = ui.btn(row, text, a.do.bind("research", []), "flask", "gold" if missing <= 0 else "plain", 178, 50)
			action.disabled = missing > 0
		else:
			ui.label(row, "先学" + f.tech_names[level - 1], 18, QUIET)

func _seeds(a, body) -> void:
	var ui = a.ui
	var f = a.farm
	var bar = ui.h(body)
	_funds(a, bar)
	ui.space(bar)
	ui.label(bar, "播种顺序  特种 / 优选 / 普通", 17, GREEN)
	ui.btn(bar, "苗圃", a.open.bind("garden"), "leaf", "green", 112, 46)
	ui.btn(bar, "买种子", _shop_at.bind(a, 2), "cart", "plain", 116, 46)
	ui.btn(bar, "去育种", a.open.bind("breed"), "flask", "plain", 130, 46)
	var list = _slice(a, body, "seeds", f.crops.keys(), 16, f.s.seed)
	var grid = ui.grid(body, 2)
	for id in list:
		var crop = f.crops[id]
		var seed = "seed_" + id
		var n = _stock(f, seed)
		var tile = _tile(ui, grid)
		var row = ui.h(tile)
		var selected = a.tool == seed or (a.tool == "seed" and f.s.seed == id)
		var season = f.seasons[int(crop.season)]
		var in_season = f.season() == crop.season
		ui.sprite(row, id, 46)
		var details = "%s季  ·  %d 秒  ·  产量 %d" % [season, crop.seconds, crop["yield"]]
		_text(ui, row, "%s  ×%s" % [crop.name, _amount(n)], details, GREEN if in_season else INK)
		var active = Garden.chosen(f.s, id)
		if active >= 0:
			ui.label(tile, "优先播下「%s」 ×%d" % [Garden.Catalog.NAMES[id][active], Garden.entry(f.s, id, active).seeds], 17, GREEN, true)
		var strains = f.s.strains[id]
		if not strains.is_empty():
			ui.label(tile, "优选种 %d 粒  ·  %s" % [strains.size(), f.gene_name(strains[0])], 17, AMBER, true)
		var actions = ui.h(tile, 6)
		var use = ui.btn(actions, "已选中" if selected else ("用完了" if n == 0 else "选用"), a.equip.bind(seed), "", "green" if n > 0 else "plain", 100, 46)
		use.disabled = n <= 0
		var count = 5 if f.s.money >= 5 * f.price(seed, true) else 1
		var cost = f.price(seed, true) * count
		var buy = ui.fill(ui.btn(actions, "买 %d 粒 · %d 星币" % [count, cost], a.do.bind("trade", [seed, count, 1]), "", "gold" if f.s.money >= cost else "plain", 0, 46))
		buy.disabled = f.s.money < cost

func _change_crop(a, id: String) -> void:
	variety = id
	parents.clear()
	bank_snapshot.clear()
	a.refresh(false)

func _select_parent(a, i: int) -> void:
	if i in parents:
		parents.erase(i)
	else:
		if parents.size() == 2:
			parents.pop_front()
		parents.append(i)
	a.refresh()

func _cross(a) -> void:
	if parents.size() != 2:
		return
	if a.farm.s.bank[variety] != bank_snapshot:
		parents.clear()
		a.toast("亲本记录已更新，请重新选择")
		a.refresh()
		return
	a.do("breed", [variety, parents[0], parents[1]])

func _chance(left: Array, right: Array) -> String:
	# Each parent contributes one allele per gene. A and B are dominant.
	var odds = []
	for i in 3:
		var recessive = (2 - int(left[i])) * (2 - int(right[i])) * 25
		odds.append(recessive if i == 2 else 100 - recessive)
	return "后代概率  ·  丰产 %d%%   早熟 %d%%   耐旱 %d%%" % odds

func _breed(a, body) -> void:
	var ui = a.ui
	var f = a.farm
	if variety not in f.crops:
		variety = f.s.seed
		if f.s.bank[variety].size() < 2:
			for id in f.crops:
				if f.s.bank[id].size() >= 2:
					variety = id
					break
	var bank = f.s.bank[variety]
	if bank_snapshot != bank:
		parents.clear()
		bank_snapshot = bank.duplicate(true)
	var choices = _slice(a, body, "breed", f.crops.keys(), 18, variety)
	var species = ui.grid(body, 6)
	for id in choices:
		var title = f.crops[id].name
		if title.length() > 3:
			title = title.left(2) + "…"
		var label = "%s %d" % [title, f.s.bank[id].size()]
		var button = ui.fill(ui.btn(species, label, _change_crop.bind(a, id), id, "green" if id == variety else "plain", 112, 46))
		button.clip_text = true
		button.set_meta("tip", f.crops[id].name)
	var tile = ui.card(body)
	var bar = ui.h(tile)
	ui.sprite(bar, variety, 42)
	var name = f.crops[variety].name
	var hint = "从最近 8 份样本中选两份。每个亲本各传递一半基因。"
	if bank.size() < 2:
		hint = "再收获 %d 株%s，就能凑齐两个亲本。" % [2 - bank.size(), name]
	elif parents.size() == 2:
		hint = _chance(bank[parents[0]], bank[parents[1]])
	_text(ui, bar, "%s  ·  已选 %d / 2" % [name, parents.size()], hint)
	_funds(a, bar)
	var ready = parents.size() == 2 and f.s.money >= 12
	var button = ui.btn(bar, "育种 3 粒 · 12 币", _cross.bind(a), "flask", "gold" if ready else "plain", 208, 50)
	button.disabled = not ready
	var strains = f.s.strains[variety]
	if not strains.is_empty():
		var next = ui.h(tile, 6)
		ui.sprite(next, "seed", 28)
		ui.fill(ui.label(next, "待播 %d 粒  ·  下一粒 %s  ·  %s" % [strains.size(), f.gene_name(strains[0]), f.gene_info(strains[0])], 17, GREEN, true))
		ui.btn(next, "去播种", a.equip.bind("seed_" + variety), "", "green", 104, 42)
	if bank.size() < 2:
		ui.btn(body, "打开种子袋", a.open.bind("seeds"), "seed", "green", 0, 48)
	var grid = ui.grid(body, 2)
	for i in bank.size():
		var row = ui.h(_tile(ui, grid), 6)
		var index = parents.find(i)
		_text(ui, row, "%02d   %s" % [i + 1, f.gene_name(bank[i])], f.gene_info(bank[i]), GREEN if index >= 0 else INK)
		var action = "选择" if index < 0 else ["亲本甲", "亲本乙"][index]
		ui.btn(row, action, _select_parent.bind(a, i), "", "plain" if index < 0 else "green", 96, 46)
	ui.label(body, "A 丰产，B 早熟，cc 耐旱。再次点选可取消，选第三株会替换最早的一株。", 17, QUIET, true)

func _gauge(row) -> ProgressBar:
	var gauge = ProgressBar.new()
	gauge.max_value = 1.0
	gauge.step = 0.001
	gauge.show_percentage = false
	gauge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gauge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gauge.custom_minimum_size = Vector2(64, 14)
	for layer in ["background", "fill"]:
		var style = StyleBoxFlat.new()
		style.bg_color = Color("e6ceb0") if layer == "background" else Color("5aa26f")
		style.set_corner_radius_all(5)
		gauge.add_theme_stylebox_override(layer, style)
	row.add_child(gauge)
	return gauge

func _confirm(a, active: bool) -> void:
	confirming = active
	a.refresh()

func _machine(a, body) -> void:
	var ui = a.ui
	var f = a.farm
	var key = a.machine_key
	live.clear()
	if not f.s.machines.has(key):
		ui.label(body, "这台设备已回收。", 22, QUIET)
		ui.btn(body, "回到农庄", a.close, "home", "green")
		return
	var m = f.s.machines[key]
	var spec = f.factory.machines[m.id]
	var storage = spec.get("store", false) or spec.get("belt", false)
	var inputs = f.factory.accepts(m)
	live = {"key": key, "id": m.id, "recipe": m.get("recipe", ""), "storage": storage, "rows": {}}
	var tile = ui.card(body)
	var row = ui.h(tile)
	ui.sprite(row, m.id, 52)
	var info = ui.fill(ui.v(row, 2))
	live.heading = ui.label(info, "", 21, GREEN, true)
	live.desc = ui.label(info, "", 17, QUIET, true)
	ui.btn(row, "旋转 90°", a.do.bind("turn", [key]), "", "plain", 116, 48)
	var grid = ui.h(tile, 7)
	ui.sprite(grid, "energy", 28)
	live.power = ui.label(grid, "", 18, INK, true)
	if m.id != "cable":
		var progress = ui.h(tile, 8)
		live.task = ui.label(progress, "", 17, QUIET)
		live.gauge = _gauge(progress)
		live.percent = ui.label(progress, "", 18, INK)
	var has_output = storage or m.has("recipe") or m.id in ["miner", "deepMiner", "harvester"]
	if has_output or not inputs.is_empty():
		var stock = ui.card(body)
		if has_output:
			var output = ui.h(stock)
			ui.sprite(output, "chest", 30)
			live.outgoing = ui.label(output, "", 19, GREEN, true)
			live.take = ui.btn(output, "取出存货" if storage else "取出成品", a.do.bind("take", [key, 0]), "bag", "green", 144, 46)
		if not storage and not inputs.is_empty():
			var entry = ui.h(stock)
			ui.sprite(entry, "coal" if m.has("fuel") else "factory", 30)
			live.incoming = ui.label(entry, "", 19, INK, true)
			live.take_all = ui.btn(entry, "全部取回", a.do.bind("take", [key, 1]), "bag", "plain", 144, 46)
			live.take_all.set_meta("tip", "取回原料和成品，取消未完成的加工")
	if m.has("recipe"):
		_recipes(a, body, key, m)
	if not inputs.is_empty():
		_feed(a, body, key, m, inputs)
	tick(a)
	var footer = ui.h(body)
	if confirming:
		ui.fill(ui.label(footer, "设备和存货会放回背包。加工进度、剩余电量和燃烧中的燃料会清空。", 17, RED, true))
		ui.btn(footer, "取消", _confirm.bind(a, false), "", "plain", 90, 46)
		ui.btn(footer, "确认拆除", a.do.bind("dismantle", [key]), "", "red", 128, 46)
	else:
		ui.btn(footer, "查看工坊", a.open.bind("craft"), "hammer", "plain", 128, 46)
		ui.space(footer)
		ui.btn(footer, "拆除设备", _confirm.bind(a, true), "", "red", 128, 46)

func _recipes(a, body, key: String, m: Dictionary) -> void:
	var f = a.farm
	var ui = a.ui
	var panel = ui.card(body)
	var top = ui.h(panel)
	ui.fill(ui.label(top, "加工配方  ·  自动模式会轮流制作备齐原料的产品", 18, QUIET, true))
	ui.btn(top, "自动", a.do.bind("recipe", [key, "auto"]), "", "green" if m.recipe == "auto" else "plain", 110, 44)
	for r in f.factory.recipes[m.id]:
		var row = ui.h(panel, 8)
		ui.sprite(row, r.out, 34)
		var details = "%s ×%d  ·  %d 秒   /   %s" % [f.items[r.out].name, r.qty, r.time, _list_items(f, r.input)]
		ui.fill(ui.label(row, details, 18, INK, true))
		var selected = m.recipe == r.out
		ui.btn(row, "已选" if selected else "指定", a.do.bind("recipe", [key, r.out]), "", "green" if selected else "plain", 110, 44)

func _feed(a, body, key: String, m: Dictionary, inputs: Array) -> void:
	var ui = a.ui
	var panel = ui.card(body)
	var title = "存入物品" if live.storage else ("加入燃料" if m.has("fuel") else "投入原料")
	ui.label(panel, title, 21, GREEN)
	for id in inputs:
		var row = ui.h(panel, 8)
		ui.sprite(row, _icon(id), 34)
		live.rows[id] = {
			"row": row,
			"name": ui.label(row, "", 18, INK, true),
			"hint": ui.label(row, "", 17, QUIET),
			"one": ui.btn(row, "放入 1", a.do.bind("feed", [key, id, 1]), "", "plain", 104, 44),
			"many": ui.btn(row, "", _fill_batch.bind(a, key, id), "", "gold", 110, 44),
		}
	live.empty = ui.label(panel, "背包里没有可存入的物品。", 18, QUIET)

func _fill_batch(a, key: String, id: String) -> void:
	var f = a.farm
	if not f.s.machines.has(key):
		return
	var room = f.factory._room(f.s.machines[key], id)
	var count = mini(16, mini(room, int(f.s.inv.get(id, 0))))
	if count > 0:
		a.do("feed", [key, id, count])

## Keep the active controls in place as the factory runs. A peer can replace
## the entire farm snapshot, so only UI nodes are retained between updates.
func tick(a) -> void:
	if live.is_empty() or not is_instance_valid(live.heading):
		return
	var f = a.farm
	if not f.s.machines.has(live.key):
		live.clear()
		a.close()
		return
	var m = f.s.machines[live.key]
	if m.id != live.id or m.get("recipe", "") != live.recipe:
		confirming = false
		a.refresh()
		return
	var spec = f.factory.machines[m.id]
	var net = m.net
	var low = net.supply < net.demand
	live.heading.text = "%s  ·  %s" % [spec.name, m.status]
	live.heading.add_theme_color_override("font_color", Color(RED if low else GREEN))
	live.desc.text = "坐标 %s  ·  朝%s  ·  %s" % [live.key, FACING[int(m.dir)], spec.desc]
	var line = "电网供电 %.1f / 需电 %.1f 千瓦" % [net.supply, net.demand]
	if net.capacity > 0:
		line += "    储能 %.0f / %d 千焦" % [net.storage, net.capacity]
	if spec.power > 0:
		line += "    本机额定 %d 千瓦" % spec.power
	live.power.text = line
	live.power.add_theme_color_override("font_color", Color(RED if low else INK))
	if live.has("gauge"):
		var what = "工作进度"
		if spec.get("store", false):
			what = "仓储占用"
		elif m.id == "solar":
			what = "日照强度"
		elif m.id == "battery":
			what = "本机电量 %.0f 千焦" % m.charge
		elif m.has("fuel"):
			what = "剩余燃料 %.0f 千焦" % m.fuel
		elif m.has("current"):
			what = "制作" + f.items[m.current].name
		live.task.text = what
		live.percent.text = "%d%%" % roundi(100 * m.progress)
		live.gauge.value = m.progress
		live.gauge.get_theme_stylebox("fill").bg_color = Color("d67c45" if low else "5aa26f")
	if live.has("outgoing"):
		live.outgoing.text = ("存货  " if live.storage else "成品  ") + _list_items(f, m.output)
		live.take.disabled = m.output.is_empty()
	if live.has("incoming"):
		live.incoming.text = ("燃料  " if m.has("fuel") else "原料  ") + _list_items(f, m.input)
		live.take_all.disabled = m.input.is_empty() and m.output.is_empty()
	var listed = false
	for id in live.rows:
		var controls = live.rows[id]
		var n = int(f.s.inv.get(id, 0))
		controls.row.visible = n > 0 or not live.storage
		if not controls.row.visible:
			continue
		listed = true
		var room = f.factory._room(m, id)
		var count = mini(16, mini(room, n))
		var item = "%s  ·  背包 %s" % [f.items[id].name, _amount(n)]
		if not live.storage:
			item += "  ·  机内 %d / %d" % [m.input.get(id, 0), f.factory.INPUT]
		controls.name.text = item
		controls.hint.visible = count < 1
		controls.hint.text = "已装满" if room <= 0 else "背包里没有"
		controls.one.visible = count > 0
		controls.many.visible = count > 1
		controls.many.text = "放入 %d" % count
	if live.has("empty"):
		live.empty.visible = not listed
