extends SceneTree
## Uses a disposable preferences path. The player's mods.json is never opened.

const Packs = preload("res://src/packs.gd")
const Farm = preload("res://src/farm.gd")
const Story = preload("res://src/story.gd")
var checks = 0
var failed = 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var suite = [
		_builtins, _snapshot, _persistence, _dependencies, _overlap,
		_invalid, _limits, _legacy, _harvest_limit,
	]
	for test in suite:
		var before = failed
		if test.call() != true:
			failed += 1
		print("PASS " if failed == before else "FAIL ", test.get_method())
	if OS.get_environment("PACKS_UI") == "1":
		var before = failed
		if await _menu() != true:
			failed += 1
		print("PASS " if failed == before else "FAIL ", "_menu")
		suite.append(_menu)
	print("Packs: %d tests, %d checks, %d failures" % [suite.size(), checks, failed])
	quit(1 if failed else 0)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(message)

func _builtins() -> bool:
	var p = Packs.new("")
	var f = Farm.new()
	var story = Story.new()
	f.start()
	story.initialize(f.s)
	_check(p.list_all().size() == 2 and p.active().is_empty(), "Two optional packs")
	for row in p.list_all():
		_check(row.builtin and not row.enabled and row.desc != "", row.name)
		p.remove_pack(row.id)
		_check(p.last_error != "" and p.list_all().size() == 2, "Protect built-in")
		p.toggle(row.id)
		_check(p.last_error == "", "Enable " + row.id + " " + p.last_error)
	_check(p.apply(f, story, p.active()), "Apply built-ins")
	_check(f.items.rice.name == "河湾稻" and f.crops.rice.seconds == 51, "Crop definition")
	_check(f.items.seed_rice.name == "河湾稻种子" and f.price("seed_rice", true) == 7, "Derived items")
	_check(f.items.rare_rice.price == 36 and f.items.rare_rice.name == "精品河湾稻", "Quality items")
	_check(p.colors == {"water":"#42b7b0", "wood":"#915339"}, "Coexisting colors")
	f.s.inv.rice = 9
	f.craft("seed_rice")
	f.craft("coal")
	_check(f.s.inv.rice == 8 and f.s.inv.seed_rice == 9 and f.s.inv.coal == 7, "New recipes")
	var q = "river_kitchen.porridge"
	story.track(f.s, q)
	var card = story.focus(f.s)
	_check(card.id == q and card.ready and "河湾稻" in card.progress, "Custom quest in journal")
	var funds = f.s.money
	story.claim(f.s, q)
	story.claim(f.s, q)
	_check(f.s.money == funds + 155 and f.s.inv.rice == 0, "Exactly one quest payout")
	_check(f.validate(f.s) and story.valid(f.s), "Post-quest save valid")
	_check(p.apply(f, story, []), "Reset")
	_check(f.crops.rice.name == "水稻" and not f.crafts.has("coal"), "Restored catalog")
	_check(p.colors.is_empty() and story.extra.is_empty(), "Palette and journal reset")
	return true

func _snapshot() -> bool:
	var p = Packs.new("")
	var f = Farm.new()
	var story = Story.new()
	f.start()
	story.initialize(f.s)
	p.install(p.example())
	_check(p.last_error == "" and p.active().is_empty(), "Install disabled")
	p.toggle("vineyard")
	var snapshot = p.active()
	_check(snapshot.size() == 1 and snapshot[0].quests.size() == 1, "Snapshot carries definitions")
	var network = JSON.parse_string(JSON.stringify(snapshot))
	p.remove_pack("vineyard")
	_check(p.active().is_empty(), "Removing active custom pack")
	_check(p.apply(f, story, network), "Apply without installation")
	_check(f.items.grape.name == "晚霞葡萄" and f.crafts.juice.count == 3, "Restored recipes and names")
	network[0].crops.grape.name = "changed"
	network[0].quests[0].title = "changed"
	network[0].crafts.juice.cost.berry = 999
	_check(f.items.grape.name != "changed" and story.extra[0].title != "changed", "No reference into peer snapshot")
	_check(f.crafts.juice.cost.berry == 1, "Detached recipe")
	_check(p.apply(f, story, snapshot) and story.extra.size() == 1, "Idempotent application")
	var bad = snapshot.duplicate(true)
	bad[0].quests[0].item = "missing"
	_check(not p.apply(f, story, bad), "Reject remote unknown item")
	_check(f.items.grape.name == "晚霞葡萄" and p.colors.has("grass") and story.extra.size() == 1, "Preserve old catalog")
	return true

func _persistence() -> bool:
	var path = "user://test-packs-%d.json" % Time.get_ticks_usec()
	var p = Packs.new(path)
	p.install(p.example())
	p.toggle("vineyard")
	p.toggle("river_kitchen")
	var loaded = Packs.new(path)
	_check(loaded.list_all() == p.list_all() and loaded.last_error == "", "Stored preferences")
	_check(loaded.active().size() == 2, "Restored selections")
	var copy = loaded.active()
	copy[0].name = "changed"
	_check(loaded.active()[0].name != "changed", "Deep snapshot copy")
	var other = Packs.new("")
	other.install(loaded.export_pack("vineyard"))
	_check(other.list_all().size() == 3 and other.last_error == "", "Export and import another profile")
	loaded.remove_pack("vineyard")
	_check(Packs.new(path).list_all().size() == 2, "Removal persisted")
	var file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{")
	file.close()
	var broken = Packs.new(path)
	_check(broken.last_error != "" and broken.list_all().size() == 2 and broken.active().is_empty(), "Damaged file fallback")
	DirAccess.remove_absolute(path)
	var readonly = Packs.new(path + "/missing-directory/file.json")
	readonly.toggle("clock_lights")
	_check(readonly.last_error != "" and readonly.active().is_empty(), "Preserved state on write error")
	return true

func _dependencies() -> bool:
	var p = Packs.new("")
	var a = {"id":"orchard", "name":"果园", "crops":{"grape":{"price":31}}, "depends":["orchard_assets"]}
	var b = {"id":"orchard_assets", "name":"果园草色", "colors":{"grass":"#92AB4F"}}
	p.install(JSON.stringify(a))
	p.toggle("orchard")
	_check("orchard_assets" in p.last_error and p.active().is_empty(), "Missing dependency")
	b.depends = ["orchard"]
	p.install(JSON.stringify(b))
	_check("循环" in p.last_error, "Cycle")
	b.erase("depends")
	p.install(JSON.stringify(b))
	p.toggle("orchard_assets")
	p.toggle("orchard")
	_check(p.active().size() == 2, "Enable dependency first")
	p.toggle("orchard_assets")
	_check(p.last_error != "" and p.active().size() == 2, "Disabling required pack blocked")
	p.remove_pack("orchard_assets")
	_check(p.last_error != "" and p.active().size() == 2, "Removing required pack blocked")
	_check(not p.apply(Farm.new(), Story.new(), [a]), "Peer missing dependency")
	var c = {"id":"third", "name":"冲突", "colors":{"wood":"#123456"}, "conflicts":["orchard"]}
	p.install(JSON.stringify(c))
	p.toggle("third")
	_check(p.last_error != "" and p.active().size() == 2, "Explicit conflict")
	p.toggle("orchard")
	p.toggle("third")
	p.toggle("orchard")
	_check(p.last_error != "" and p.active().size() == 2, "Conflict is symmetric")
	return true

func _overlap() -> bool:
	var p = Packs.new("")
	var a = {"id":"one", "name":"甲", "crops":{"berry":{"price":33}}}
	var b = {"id":"two", "name":"乙", "crops":{"berry":{"seconds":35}}}
	var f = Farm.new()
	var story = Story.new()
	_check(p.apply(f,story,[a,b]), "Separate fields coexist")
	_check(f.crops.berry.seconds == 35 and f.crops.berry.price == 33, "Independent fields retained")
	b.crops.berry.price = 40
	_check(not p.apply(f,story,[a,b]) and "crops.berry.price" in p.last_error, "Overlap conflict")
	_check(not p.apply(f,story,[a,a]), "Duplicate pack ID")
	return true

func _invalid() -> bool:
	var p = Packs.new("")
	var f = Farm.new()
	var story = Story.new()
	var base = JSON.parse_string(p.example())
	for mutate in [
		func(v): v.id = "../x",
		func(v): v.id = "clock",
		func(v): v.name = "[url]name",
		func(v): v.author = "a\nb",
		func(v): v.version = 2,
		func(v): v.crops.grape["yield"] = 101,
		func(v): v.crops.grape.price = 0,
		func(v): v.crops.grape.season = 4,
		func(v): v.crops.grape.seconds = 2.5,
		func(v): v.crops.grape.name = "  ",
		func(v): v.crops.grape.x = 1,
		func(v): v.crops.zzz = {"price":8},
		func(v): v.crafts.juice.cost.grape = -1,
		func(v): v.crafts.juice.cost.juice = 2,
		func(v): v.crafts.juice.cost.hoe = 2,
		func(v): v.crafts.juice.count = "2",
		func(v): v.crafts.juice.tech = false,
		func(v): v.colors.water = "#abcdef00",
		func(v): v.quests[0].item = "missing",
		func(v): v.quests[0].coins = 0,
		func(v): v.quests.append(v.quests[0]),
		func(v): v.depends = [v.id],
		func(v): v.depends = null,
		func(v): v.script = "not a supported field",
	]:
		var bad = base.duplicate(true)
		mutate.call(bad)
		_check(not p.apply(f,story,[bad]), "Untrusted snapshot")
		p.install(JSON.stringify(bad))
		_check(p.last_error != "" and p.list_all().size() == 2, "Malformed import")
	for bad in [false, 1, "a", {}, null, [0], [{"name": null}]]:
		_check(not p.apply(f,story,bad), "Bad field type")
	for raw in ["", "{", "[]", "true", "null", "x".repeat(65537), "葡".repeat(30000)]:
		p.install(raw)
		_check(p.last_error != "", "Invalid document")
	return true

func _limits() -> bool:
	var p = Packs.new("")
	var doc = JSON.parse_string(p.example())
	doc.erase("colors")
	doc.erase("crops")
	doc.erase("crafts")
	for i in range(15):
		doc.id = "test%d" % i
		p.install(JSON.stringify(doc))
		if i < 9:
			p.toggle(doc.id)
	_check(p.list_all().size() == 16 and p.last_error != "", "Installation limit")
	_check(p.active().size() == 8, "Enabled limit")
	var story = Story.new()
	_check(p.apply(Farm.new(), story, p.active()) and story.extra.size() == 8, "Quest IDs namespaced")
	return true

func _legacy() -> bool:
	var p = Packs.new("")
	var old = {"version":1, "colors":{"grass":"#aabbcc","soil":"#112233"}, "crops":{"wheat":{"name":"晨光麦"}}}
	p.install(JSON.stringify(old))
	var rows = p.list_all()
	_check(rows.size() == 3 and rows[2].id.begins_with("legacy_"), "Browser crop pack")
	p.toggle(rows[2].id)
	var f = Farm.new()
	_check(p.apply(f,Story.new(),p.active()) and f.crops.wheat.name == "晨光麦", "Legacy values")
	old.icons = {"wheat":"unsupported"}
	p.install(JSON.stringify(old))
	_check(p.last_error != "" and p.active().size() == 1, "Unsupported icons")
	return true

func _harvest_limit() -> bool:
	var p = Packs.new("")
	var f = Farm.new()
	f.start()
	var s = f.s
	var story = Story.new()
	var doc = {"id":"harvest", "name":"大丰收", "crops":{"wheat":{"yield":100}}}
	_check(p.apply(f,story,[doc]), "Maximum yield pack")
	s.machines = {
		"-6,-2":f.factory.create_machine("harvester",-6,-2,2),
		"-6,-3":f.factory.create_machine("solar",-6,-3,0),
	}
	s.machines["-6,-2"].output = {"wheat":23}
	s.plots["-6,-1"].genes = [2,2,2]
	f.tick(2)
	_check(s.machines["-6,-2"].output.get("wheat",0) == 124, "Full final batch")
	p.apply(f,story,[])
	_check(f.validate(JSON.parse_string(JSON.stringify(s))), "Production save valid after removing pack")
	return true

# Optional interaction test for an imported project. Set PACKS_UI=1.
class MenuHarness:
	var ui = load("res://src/ui.gd").new()
	var menu = load("res://src/mod_menu.gd").new()
	var farm = Farm.new()
	var packs = Packs.new("")
	var playing = true
	var result = ""
	var body: VBoxContainer
	var confirmation: Callable

	func refresh(_keep = true):
		ui.clear(body)
		menu.render(self, "mods", body)

	func toast(text):
		result = text

	func ask(_prompt, callback):
		confirmation = callback

	func click(prefix: String) -> bool:
		for button in body.find_children("*", "Button", true, false):
			if button.text.begins_with(prefix) and not button.disabled:
				button.pressed.emit()
				return true
		return false

func _menu() -> bool:
	var a = MenuHarness.new()
	a.farm.start()
	a.packs.toggle("river_kitchen")
	a.farm.s.mods = a.packs.active()
	var bg = ColorRect.new()
	bg.size = Vector2(1280,720)
	bg.color = Color("ffe2a1")
	root.add_child(bg)
	a.body = a.ui.v(bg)
	a.body.position = Vector2(36,20)
	a.body.size = Vector2(720,0)
	a.refresh()
	await process_frame
	await process_frame
	_check(a.body.get_combined_minimum_size().x <= 720, "Catalog fits narrow view")
	_check(a.click("停用") and a.packs.active().is_empty(), "Toggle via list")
	_check(a.click("当前存档") and not a.click("停用"), "Saved snapshot read only")
	_check(a.click("详情") and not a.click("移除"), "Saved content stays immutable")
	await process_frame
	await process_frame
	_check(a.body.get_combined_minimum_size().x <= 720, "Detail fits narrow view")
	_check(a.click("导出与编辑") and "river_kitchen" in a.menu._editor.text, "Export saved definition")
	await process_frame
	await process_frame
	_check(a.body.get_combined_minimum_size().x <= 720, "Editor fits narrow view")
	_check(a.click("清空") and a.menu._editor.text.is_empty(), "Clear editor")
	_check(a.click("导入到本机") and a.packs.last_error != "", "Keep malformed document editable")
	_check(a.click("填入示例") and "vineyard" in a.menu._editor.text, "Insert template")
	var path = "user://test-mod-export-%d.pcmod" % Time.get_ticks_usec()
	a.menu._file_selected(path, a, true)
	_check(FileAccess.file_exists(path), "Save text to file")
	a.click("清空")
	a.menu._file_selected(path, a, false)
	_check("vineyard" in a.menu._editor.text, "Import file into editor")
	DirAccess.remove_absolute(path)
	_check(a.click("导入到本机") and a.packs.list_all().size() == 3, "Install from editor")
	a.menu._details_for(a,"vineyard")
	_check(a.click("移除") and a.confirmation.is_valid(), "Confirm removal")
	a.confirmation.call()
	_check(a.packs.list_all().size() == 2 and a.farm.s.mods.size() == 1, "Removed locally only")
	a.menu.reset()
	a.playing = false
	a.refresh()
	_check(not a.click("当前存档"), "Title screen has no active save")
	_check(a.click("打开示例"), "Template on title screen")
	if DisplayServer.get_name() == "headless":
		a.menu._pick(a, true)
		_check(is_instance_valid(a.menu._dialog) and a.menu._dialog.current_file == "vineyard.pcmod", "File chooser")
	a.menu.reset()
	a.confirmation = Callable()
	bg.queue_free()
	await process_frame
	return true
