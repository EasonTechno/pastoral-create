extends SceneTree
## Mount the real catalogue controls at the content widths used by phones.
## WORKSHOP_PREVIEW may point at a folder for reviewing rendered sheets.

var farm = preload("res://src/farm.gd").new()
var ui = preload("res://src/ui.gd").new()
var workshop = preload("res://src/workshop.gd").new()
var touch := true
var tool := "hand"
var machine_key := "1,1"
var page := ""
var width := 960
var body
var scroll
var calls := []
var failures := 0
var folder = OS.get_environment("WORKSHOP_PREVIEW")

func _initialize():
	run.call_deferred()

func open(id):
	workshop.reset()
	page = id
	refresh(false)

func close():
	page = ""

func equip(id):
	tool = id

func do(op, args):
	calls.append([op, args])

func toast(_message):
	pass

func mobile_width():
	return width

func refresh(_keep = true):
	ui.clear(body)
	workshop.render(self, page, body)

func check(ok, why):
	if not ok:
		printerr(page, " / ", width, " / ", workshop.tab, "  ", why)
		failures += 1

func press(caption):
	for b in body.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and b.text == caption:
			b.pressed.emit()
			return
	check(false, "missing action " + caption)

func inspect(tag = ""):
	for i in 2:
		await process_frame
	check(body.size.x <= width, "horizontal overflow to %d" % body.size.x)
	for b in body.find_children("*", "Button", true, false):
		if b.is_visible_in_tree():
			check(b.get_global_rect().end.x <= width + 1, "right edge of " + b.text)
			if touch:
				check(b.size.y >= 52, "small hit area for " + b.text)
	if folder != "" and tag != "":
		await RenderingServer.frame_post_draw
		print(tag, " content ", body.size, " available ", width)
		root.get_texture().get_image().save_png(folder.path_join("%d_%s.png" % [width, tag]))

func command(caption, expected):
	calls.clear()
	press(caption)
	check(calls == [expected], caption + " submitted " + str(calls))

func tap(caption):
	# Android delivers an emulated left click to Godot's Control nodes.
	await inspect()
	for b in body.find_children("*", "Button", true, false):
		if b.text != caption or b.disabled or not b.is_visible_in_tree():
			continue
		var point = b.get_global_rect().get_center()
		for down in [true, false]:
			var event = InputEventMouseButton.new()
			event.position = point
			event.global_position = point
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			root.push_input(event, true)
			await process_frame
		await process_frame
		return
	check(false, "missing tap target " + caption)

func actions():
	ui.defer_buttons = true
	open("bag")
	await tap("工具")
	check(workshop.tab == 1, "switch category via viewport")
	await tap("装备")
	ui.defer_buttons = false
	open("bag")
	check(tool == "hoe", "equip")
	press("物资")
	workshop._shop_at(self, 0, "coal")
	check(page == "market" and workshop._market_goods(farm)[0] == "coal", "sale focus")
	press("×5")
	command("出售 ×5 · %d 星币" % (5 * farm.price("coal")), ["trade", ["coal", 5, 0]])
	press("种子")
	check(workshop.quantity == 1, "clear amount between tabs")
	press("上页")
	var last = workshop.offsets.market2
	check(last > 1, "wrap to final seed page")
	press("下页")
	check(workshop.offsets.market2 == 0, "wrap to first seed page")
	press("×10")
	command("买入 ×10 · %d 星币" % (10 * farm.price("seed_wheat", true)), ["trade", ["seed_wheat", 10, 1]])
	open("craft")
	command("制作", ["craft", ["plank"]])
	press("研究科技")
	command("开始研究", ["research", []])
	open("seeds")
	press("背包里有")
	press("选用")
	check(tool == "seed_wheat", "equip available seed")
	press("当季适种")
	press("去育种")
	press("选择")
	press("选择")
	check(workshop.parents == [0, 1], "two distinct parents")
	command("育种 3 粒 · 12 币", ["breed", ["wheat", 0, 1]])
	farm.s.bank.wheat[0] = [2, 2, 2]
	calls.clear()
	press("育种 3 粒 · 12 币")
	check(calls.is_empty() and workshop.parents.is_empty(), "stale parents rejected")
	farm.s.machines[machine_key] = farm.factory.create_machine("chest", 1, 1)
	open("machine")
	command("放入 14", ["feed", [machine_key, "wood", 14]])
	for id in farm.factory.ITEMS:
		farm.s.inv[id] = 1
	workshop.tick(self)
	check(workshop.live.rows.size() == 7, "limit storage controls")
	press("下页")
	check(workshop.offsets.storage == 1, "storage pages")
	await inspect()
	farm.s.inv = {}
	workshop.tick(self)
	check(workshop.live.empty.visible, "live empty storage")
	farm.s.inv.wheat = 2
	workshop.tick(self)
	command("放入 2", ["feed", [machine_key, "wheat", 2]])
	farm.s.machines.erase(machine_key)
	workshop.tick(self)
	check(page == "", "close after peer dismantles machine")

func run():
	root.content_scale_size = Vector2i.ZERO
	var back = ColorRect.new()
	back.color = Color("f3d299")
	root.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	back.add_child(scroll)
	body = ui.fill(ui.v(scroll, 10))
	ui.reduced = true
	ui.defer_buttons = false
	farm.start()
	for i in 8:
		farm.s.bank.wheat.append([i % 3, 1, 0])
	farm.s.machines[machine_key] = farm.factory.create_machine("solar", 1, 1)
	touch = false
	width = 946
	scroll.size.x = width
	for id in ["bag", "market", "craft", "seeds", "tech", "breed", "machine"]:
		open(id)
		await inspect()
	touch = true
	for w in [960, 1190, 1472, 1710]:
		width = w
		root.size = Vector2i(w, 572)
		scroll.size = Vector2(width, 572)
		for id in ["bag", "market", "craft", "seeds", "tech", "breed"]:
			open(id)
			await inspect(id)
			var tabs = {
				"bag": ["工具", "物资", "种子", "建造", "食物"],
				"market": ["采购", "种子", "设备"],
				"craft": ["生产设备", "工业与航天"],
				"seeds": ["背包里有", "当季适种", "育种成果"]
			}
			for caption in tabs.get(id, []):
				press(caption)
				await inspect(id + str(workshop.tab))
		for id in ["chest", "furnace", "assembler", "boiler", "solar"]:
			farm.s.machines[machine_key] = farm.factory.create_machine(id, 1, 1)
			open("machine")
			await inspect(id)
			if id == "furnace":
				if width < 1220:
					press("加工配方")
				command("指定", ["recipe", [machine_key, "iron"]])
				await inspect()
			press("拆除设备")
			await inspect()
			press("取消")
	width = 1220
	scroll.size.x = width
	await actions()
	print("Workshop touch failures: ", failures)
	quit(int(failures > 0))
