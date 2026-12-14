extends SceneTree
## Run under Godot 4.4 with --headless --script res://tests/story.gd

const Story = preload("res://src/story.gd")
const Farm = preload("res://src/farm.gd")
var journal := Story.new()
var checks := 0
var failed := 0

func _initialize() -> void:
	var tests := [_fresh, _campaign, _companions, _festivals, _daily, _routes, _mods, _reject_bad_saves]
	if DirAccess.dir_exists_absolute("res://.godot/imported"):
		tests.append(_journal_ui)
	for test in tests:
		var before := failed
		if test.call() != true:
			failed += 1
		print("PASS " if before == failed else "FAIL ", test.get_method())
	print("Story: %d tests, %d checks, %d failures" % [tests.size(), checks, failed])
	quit(1 if failed else 0)

func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(reason)

func _state() -> Dictionary:
	var s := {"money": 0, "day": 1, "hour": 8, "stats": {}, "inv": {}, "tech": 0, "level": 1}
	journal.initialize(s)
	return s

func _stock(s: Dictionary) -> void:
	for key in Story.CROPS.keys() + Story.MATERIALS.keys():
		s.inv[key] = 500

func _find(s: Dictionary, id: String) -> Dictionary:
	for c in journal.cards(s):
		if c.id == id:
			return c
	return {}

func _reload(s: Dictionary) -> Dictionary:
	var copy: Dictionary = JSON.parse_string(JSON.stringify(s, "", true, true))
	_check(journal.valid(copy), "Journal lost data during JSON round trip")
	_check(journal.cards(s) == journal.cards(copy), "Reading a save changed its journal")
	journal.initialize(copy)
	_check(journal.cards(s) == journal.cards(copy), "Initialize failed to preserve save")
	return copy

func _once(s: Dictionary, id: String) -> void:
	var before := _find(s, id)
	_check(not before.is_empty() and before.ready and not before.done, id + " should be ready")
	var old := int(s.money)
	var msg := journal.claim(s, id)
	_check(s.money > old and "星币" in msg, id + " should pay exactly once")
	_check(journal.valid(s), id + " invalidated save")
	var copy := s.duplicate(true)
	journal.claim(s, id)
	_check(s == copy, id + " repeated claim")

func _fresh() -> bool:
	var s := _state()
	var before := s.duplicate(true)
	var ids := {}
	var categories := {}
	var cards := journal.cards(s)
	_check(journal.npc_ids.size() == 4 and journal.valid(s), "Bad fresh journal")
	_check(journal.focus(s) == cards[0] and cards[0].category == "主线", "Initial objective")
	for c in cards:
		_check(c.id not in ids and not c.done, "Repeated ID or already done")
		for k in ["id", "title", "desc", "category", "reward", "npc", "progress"]:
			_check(c.get(k) is String, "Bad label " + k)
		_check(c.ready is bool and c.done is bool, "Bad flags")
		_check(c.npc == "" or c.npc in journal.npc_ids, "Bad NPC")
		ids[c.id] = true
		categories[c.category] = true
	_check(categories.size() == 5, "Missing category")
	_check(journal.profile(s, "missing") == {}, "Invalid profile")
	journal.talk(s, "missing")
	journal.gift(s, "missing", "axe")
	journal.track(s, "clock.8")
	for id in ["clock.1", "clock.8", "partner.qiao.3", "daily.0.1", "bogus"]:
		journal.claim(s, id)
	_check(before == s, "Read or unearned claim changed the game")
	_reload(s)
	return true

func _campaign() -> bool:
	# A real run through the farm API, including the rocket, without editing balances or stats.
	var f := Farm.new()
	f.start()
	var s := f.s
	journal.initialize(s)
	for key in s.plots.keys():
		if s.plots[key].growth >= 1.0:
			var coords: PackedStringArray = key.split(",")
			f.act(int(coords[0]), int(coords[1]), "hand")
	_once(s, "clock.1")
	for npc in journal.npc_ids:
		journal.talk(s, npc)
	_once(s, "clock.2")
	for x in range(-6, -3):
		for z in range(-1, 1):
			f.act(x, z, "seed", "wheat")
			f.act(x, z, "can")
	_once(s, "clock.3")
	for i in 2:
		f.craft("iron")
		f.craft("gear")
	_once(s, "clock.4")
	_check(s.inv.gear == 0 and s.inv.glass == 1, "Gear delivery")
	for x in range(-6, -3):
		f.act(x, 1, "pick")
		f.act(x, 1, "belt")
	f.research()
	_once(s, "clock.5")
	f.research()
	f.craft("chip")
	_once(s, "clock.6")
	_check(not _find(s, "clock.7").ready, "Campaign skipped friendships")
	f.trade("fish", 1, true)
	for gift in [["qiao", "copper"], ["su", "carrot"], ["lu", "pumpkin"], ["yu", "fish"]]:
		journal.gift(s, gift[0], gift[1])
	_once(s, "clock.7")
	for crop in f.crops:
		for key in [crop, "rare_" + crop]:
			if s.inv.get(key, 0) > 0:
				f.trade(key, s.inv[key], false)
	f.research()
	for part in f.crafts.rocket.cost:
		var need := int(f.crafts.rocket.cost[part]) - int(s.inv.get(part, 0))
		if need > 0:
			f.trade(part, need, true)
	f.craft("rocket")
	f.travel(1)
	_once(s, "clock.8")
	_check(s.story.chapter == 8 and not journal.focus(s).done, "Postgame focus")
	_check(f.validate(_reload(s)), "Story damaged farm state")
	var earned := int(s.stats.harvest)
	s.stats.harvest = 160
	_once(s, "fleet.1")
	_once(s, "fleet.2")
	_check(not _find(s, "fleet.3").ready, "Shipment replay")
	s.stats.harvest = earned
	return true

func _companions() -> bool:
	var s := _state()
	_stock(s)
	s.inv.hoe = 1
	s.inv.rare_carrot = 1
	var before := s.duplicate(true)
	for key in ["hoe", "seed_carrot", "rare_trout", "missing"]:
		journal.gift(s, "su", key)
	_check(s == before, "Invalid gift charged")
	journal.gift(s, "su", "rare_carrot")
	_check(s.inv.rare_carrot == 0 and journal.profile(s, "su").hearts == 1, "Premium favorite")
	_check(not _find(s, "partner.su.1").ready, "Gift bypassed meeting")
	s.stats = {"fish": 4, "mine": 10, "breed": 3, "craft": 5}
	for day in range(1, 8):
		s.day = day
		for npc in journal.npc_ids:
			var p := journal.profile(s, npc)
			var line := journal.talk(s, npc)
			_check("在呢" in line if day == 1 else not line.is_empty(), "Missing dialogue")
			journal.gift(s, npc, p.likes[0])
			var after := s.duplicate(true)
			journal.talk(s, npc)
			journal.gift(s, npc, p.likes[0])
			_check(after == s, "Repeat same-day interaction rewarded")
			if day == 1:
				journal.track(s, "partner." + npc + ".1")
				_once(s, "partner." + npc + ".1")
				_check(journal.focus(s).id == "partner." + npc + ".2", "Chain not followed")
			elif day == 2:
				_once(s, "partner." + npc + ".2")
			elif day == 4:
				_once(s, "partner." + npc + ".3")
		s = _reload(s)
	for npc in journal.npc_ids:
		var p := journal.profile(s, npc)
		_check(p.stage == 3 and p.hearts == 5 and p.points == 20, "Missing cap or ending")
	_once(s, "badge.5")
	return true

func _festivals() -> bool:
	var s := _state()
	_stock(s)
	for season in 4:
		var id := "festival.1.%d" % (season + 1)
		s.day = 4 + 7 * season
		var before := s.duplicate(true)
		journal.claim(s, id)
		_check(s == before and not _find(s, id).ready, "Early festival")
		s.day += 1
		_check(_find(s, id).ready, "Missing festival opening")
		if season == 0:
			s.inv.carrot = 1
			before = s.duplicate(true)
			journal.claim(s, id)
			_check(s == before, "Partial festival charge")
			s.inv.carrot = 2
		s.day += 2
		_once(s, id)
		_check(s.story.stamps[season] == 1 and _find(s, id).done, "Missing stamp")
		s = _reload(s)
	_once(s, "badge.4")
	s.day = 33
	s.inv.carrot = 2
	_once(s, "festival.2.1")
	_check(s.story.stamps.map(func(year): return int(year)) == [2, 1, 1, 1], "New year stamps")
	var late := s.duplicate(true)
	journal.claim(s, "festival.1.1")
	_check(s == late, "Stale festival charged")
	return true

func _daily() -> bool:
	var s := _state()
	_stock(s)
	var variants := {}
	for day in range(1, 15):
		s.day = day
		var offered := journal.cards(s)
		var n := 0
		for c in offered:
			if c.id.begins_with("daily."):
				n += 1
				variants[c.title] = true
				journal.track(s, c.id)
				_check(journal.focus(s) == c, "Daily focus")
				if n < 3:
					_once(s, c.id)
		_check(n == 3, "Expected three daily orders")
		s = _reload(s)
		var old: String = s.story.track
		s.day = day + 1
		var before := s.duplicate(true)
		journal.claim(s, old)
		_check(s == before and journal.focus(s).id == "clock.1", "Stale order charged or tracked")
	_check(variants.size() > 10 and s.story.delivered == 28, "Rotation or order count")
	return true

func _routes() -> bool:
	var s := _state()
	_stock(s)
	s.level = 5
	s.stats = {"sell": 20, "fish": 4, "mine": 10, "breed": 3, "rare": 5, "travel": 2}
	for key in Story.CROPS:
		s.stats["harvest_" + key] = 3
	for day in range(1, 5):
		s.day = day
		_once(s, "daily.%d.1" % day)
		for npc in journal.npc_ids:
			journal.talk(s, npc)
			journal.gift(s, npc, journal.profile(s, npc).likes[0])
	for key in ["field", "square", "map"]:
		for stage in range(1, 4):
			_once(s, "route.%s.%d" % [key, stage])
	for i in range(1, 4):
		_once(s, "badge.%d" % i)
	_reload(s)
	return true

func _mods() -> bool:
	var s := _state()
	var spec := {"id": "orchard.jam", "title": "[丰收]", "desc": "收购葡萄", "item": "grape", "count": 3, "coins": 80}
	var broken := spec.duplicate()
	broken.count = -2
	var reserved := spec.duplicate()
	reserved.id = "clock.2"
	journal.extra = [null, {}, broken, reserved, spec, spec]
	s.inv.grape = 3
	var matches := 0
	for c in journal.cards(s):
		if c.id == spec.id:
			matches += 1
			_check(c.title == "［丰收］" and c.ready, "Mod label")
	_check(matches == 1 and _find(s, "clock.2").is_empty(), "Duplicate or collision")
	s.inv.grape = 2
	journal.claim(s, spec.id)
	_check(s.inv.grape == 2 and s.money == 0, "Stale stock")
	s.inv.grape = 3
	_once(s, spec.id)
	_check(s.inv.grape == 0 and s.money == 80, "Mod balance")
	journal.extra.clear()
	s = _reload(s)
	journal.extra = [spec]
	_check(_find(s, spec.id).done, "Reloading mod duplicated payout")
	journal.extra.clear()
	return true

func _reject_bad_saves() -> bool:
	var s := _state()
	for change in [
		func(j): j.chapter = 8.1,
		func(j): j.fleet = -1,
		func(j): j.people.lu.points = INF,
		func(j): j.people.su.gift = 2,
		func(j): j.people.yu.visits = "0",
		func(j): j.people.qiao.stage = 2,
		func(j): j.track = [],
		func(j): j.orders = [1],
		func(j): j.orders[2] = 1,
		func(j): j.done = {"a": 1},
		func(j): j.routes = {},
		func(j): j.stamps = [1, 0, 0, 0],
		func(j): j.seed = NAN,
	]:
		var bad := s.duplicate(true)
		change.call(bad.story)
		_check(not journal.valid(bad), "Accepted corrupt data")
	_check(not journal.valid({}) and journal.valid(s), "Save boundary")
	return true

# The UI smoke test is available after the project's font and atlas import.
# All other tests work on a fresh checkout, before any asset import.
class JournalHost:
	var ui = load("res://src/ui.gd").new()
	var farm := Farm.new()
	var story := Story.new()
	var npc := ""
	var feedback := ""
	var page := "book"

	func open(value: String) -> void:
		page = value

	func refresh(_keep: bool = true) -> void:
		pass

	func do(op: String, args: Array) -> void:
		match op:
			"claim": feedback = story.claim(farm.s, args[0])
			"track": feedback = story.track(farm.s, args[0])
			"talk": feedback = story.talk(farm.s, args[0])
			"gift": feedback = story.gift(farm.s, args[0], args[1])

func _click(body: Control, text: String) -> void:
	for node in body.find_children("*", "Button", true, false):
		if node.text == text and not node.disabled:
			node.pressed.emit()
			return
	_check(false, "Missing button " + text)

func _render(host, view, body: VBoxContainer) -> void:
	for old in body.get_children():
		old.free()
	view.render(host, host.page, body)
	var size := body.get_combined_minimum_size()
	_check(size.x <= 874 and size.y > 0, "%s needs %d units of width" % [host.page, size.x])

func _journal_ui() -> bool:
	var host := JournalHost.new()
	host.farm.start()
	var s := host.farm.s
	host.story.initialize(s)
	_stock(s)
	var view = load("res://src/journal.gd").new()
	var body := VBoxContainer.new()
	root.add_child(body)
	for name in view.TABS:
		view.tab = name
		_render(host, view, body)
	view.reset()
	_render(host, view, body)
	_click(body, "下一页")
	_check(view.sheet == 1, "Journal failed to page")
	_render(host, view, body)
	_click(body, "主线")
	_render(host, view, body)
	_click(body, "固定目标")
	_check(s.story.track == "clock.1", "Target button")
	_render(host, view, body)
	_click(body, "取消追踪")
	_check(s.story.track == "", "Restore default target")
	s.stats.harvest = 3
	_render(host, view, body)
	_click(body, "领取")
	_check(s.story.chapter == 1, "Campaign button")
	_render(host, view, body)
	_click(body, "找桥叔")
	_check(host.page == "friends" and host.npc == "qiao", "NPC link")
	view.reset()
	_render(host, view, body)
	_check(view.selected == "qiao" and host.npc == "", "NPC link consumed")
	_click(body, "苏芽 · 0 心")
	_render(host, view, body)
	_click(body, "聊聊 +1")
	_render(host, view, body)
	_click(body, "更多礼物")
	_render(host, view, body)
	_click(body, "胡萝卜 ×500")
	_check(s.inv.carrot == 500, "Choosing a gift shouldn't send it")
	_render(host, view, body)
	_click(body, "送出 ×1")
	_check(s.inv.carrot == 499 and host.story.profile(s, "su").hearts == 1, "Gift button")
	_render(host, view, body)
	_click(body, "交付")
	_check(s.inv.carrot == 497 and host.story.profile(s, "su").stage == 1, "Personal quest button")
	_render(host, view, body)
	_click(body, "查看手记")
	_check(host.page == "book", "Return to journal")
	view.reset()
	view.tab = "回忆"
	_render(host, view, body)
	body.free()
	return true
