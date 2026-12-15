extends SceneTree
## Run from the Godot project with --headless --script res://tests/industry.gd.

const Industry := preload("res://src/industry.gd")
const DT := 0.2
var factory := Industry.new()
var checks := 0
var failed := 0


func _initialize() -> void:
	var tests: Array[Callable] = [
		_catalog_and_saves, _starter_line, _all_recipes, _auto_and_manual, _power_grid,
		_storage_and_fuel, _blocked_line, _merges, _jammed_mine, _farm_machines,
		_belt_loops, _power_loss, _large_harvest, _invalid_saves, _fuel_types,
	]
	for test in tests:
		var before := failed
		if test.call() != true:
			failed += 1
		print("PASS " if before == failed else "FAIL ", test.get_method())
	print("Industry: %d tests, %d checks, %d failures" % [tests.size(), checks, failed])
	quit(1 if failed else 0)


func _check(ok: bool, context: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(context)


func _near(value: float, expected: float) -> void:
	_check(absf(value - expected) < 1e-7, "Got %s, expected %s" % [value, expected])


func _make(id: String, x: int = 0, z: int = 0, dir: int = 0) -> Dictionary:
	return factory.create_machine(id, x, z, dir)


func _world(group: Array) -> Dictionary:
	var machines := {}
	for m in group:
		machines["%d,%d" % [m.x, m.z]] = m
	return {"machines": machines}


func _run(s: Dictionary, seconds: float, sun: float = 1.0, water: Callable = Callable(),
		harvest: Callable = Callable(), mined: Callable = Callable()) -> void:
	for i in roundi(seconds / DT):
		factory.tick(s, DT, sun, water, harvest, mined)


func _reload(data: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(data, "", false, true))


func _catalog_and_saves() -> bool:
	_check(factory.machines.size() == 21, "Machine count")
	var items := factory.accepts(_make("chest"))
	for id in factory.machines:
		var m := _make(id, -8, 4, -1)
		for item in factory.machines[id].cost:
			_check(item in items, id + " has a valid construction material")
		for item in factory.accepts(m):
			_check(item in items, id + " accepts a valid ingredient")
		_run(_world([m]), 1, 0)
		_check(m.dir == 3 and factory.valid_machine(m), id + " standalone state")
		_check(factory.valid_machine(_reload(m)), id + " save and load")
	for id in ["corn", "rare_grape", "stew", "milk", "trout", "wool"]:
		_check(id in items, "Transport " + id)
	return true


func _starter_line() -> bool:
	var line := ["solar", "miner", "belt", "furnace", "belt", "chest"]
	var cost := 0
	var group := []
	for z in line.size():
		cost += int(factory.machines[line[z]].price)
		group.append(_make(line[z], 1, z))
	_check(cost < 360, "Starter budget")
	var fresh := _world(group.duplicate(true))
	_run(fresh, 60)
	group.reverse()
	var interrupted := _world(group)
	_run(interrupted, 17.4)
	var resumed := _reload(interrupted)
	_run(resumed, 42.6)
	_check(resumed.machines["1,5"].output == {"iron": 6}, "Six ingots in first minute")
	_check(resumed.machines["1,3"].input == {"ore": 1}, "One ore in furnace")
	for key in fresh.machines:
		var a: Dictionary = fresh.machines[key]
		var b: Dictionary = resumed.machines[key]
		_near(a.progress, b.progress)
		_check(a.input == b.input and a.output == b.output and a.status == b.status,
			"Production independent of machine order and reload at " + key)
		_check(factory.valid_machine(b), "Resumed machine at " + key)
	return true


func _all_recipes() -> bool:
	var count := 0
	for id in factory.recipes:
		for r in factory.recipes[id]:
			count += 1
			var m := _make(id)
			m.recipe = r.out
			var inv: Dictionary = r.input.duplicate()
			_check(factory.accepts(m) == r.input.keys(), "Inputs for " + r.out)
			for item in r.input:
				_check(factory.feed(m, inv, item, 99) == r.input[item], "Feed " + item)
				_check(inv[item] == 0, "Remove supplied " + item)
			var s := _world([m, _make("solar", -1, 0)])
			_run(s, r.time - DT)
			_check(m.output.is_empty() and m.input == r.input, "Retain ingredients for " + r.out)
			_check(factory.valid_machine(_reload(m)), "Save pending " + r.out)
			_run(s, DT)
			_check(m.input.is_empty() and m.output == {r.out: r.qty}, "Produce " + r.out)
			_check(factory.take(m, inv) == r.qty and inv[r.out] == r.qty, "Collect " + r.out)
			_check(factory.take(m, inv) == 0, "No duplicate " + r.out)
	_check(count == 19, "Recipe count")
	return true


func _auto_and_manual() -> bool:
	var m := _make("assembler")
	var s := _world([m, _make("solar", 0, -1)])
	var inv := {"wood": 2, "iron": 3, "wheat": 10, "crystal": 20}
	for id in ["wood", "iron", "wheat"]:
		factory.feed(m, inv, id, 1 if id == "wheat" else 3)
	_check(factory.feed(m, inv, "crystal", 20) == 16, "Per-ingredient limit")
	_check(factory.feed(m, inv, "wheat", -2) == 0, "Reject negative feed")
	_run(s, 14)
	_check(m.output == {"gear": 1, "plank": 2, "flour": 1}, "Automatic rotation")
	_run(s, 6)
	m.recipe = "plank"
	_check(factory.feed(m, inv, "wheat") == 0, "Manual recipe limits inputs")
	_run(s, 1)
	_near(m.progress, 0.25)
	_check(factory.valid_machine(_reload(m)), "Previous ingredients survive recipe switch")
	_check(factory.take(m, inv) == 4, "Collect finished output")
	_check(factory.take(m, inv, true) == 19, "Cancel and reclaim ingredients")
	_check(m.input.is_empty() and m.progress == 0 and not m.has("current"), "Reset on cancel")
	_check(inv.crystal == 20 and inv.iron == 2 and inv.wood == 1, "Conserve ingredients")
	return true


func _power_grid() -> bool:
	var solar := _make("solar")
	var left := _make("miner", 1, 1)
	var right := _make("miner", 2, 1)
	var s := _world([solar, left, right])
	_run(s, 4)
	_check(left.progress == 0 and solar.net.demand == 0, "Diagonal isolation")
	s.machines["0,1"] = _make("cable", 0, 1)
	_run(s, 4, 0.3)
	_near(left.progress, 0.25)
	_near(right.progress, 0.25)
	_check(solar.net.demand == 6 and left.net.supply == 3, "Shared grid")
	s.machines.erase("0,1")
	_run(s, 2)
	_near(left.progress, 0.25)
	_check(not left.powered and left.net.supply == 0, "Disconnected grid")
	return true


func _storage_and_fuel() -> bool:
	var lamp := _make("lamp", 1)
	var battery := _make("battery", -1)
	var boiler := _make("boiler", -2)
	var s := _world([_make("solar"), lamp, battery, boiler])
	factory.feed(boiler, {"wood": 1}, "wood")
	_run(s, 10)
	_near(battery.charge, 80)
	_check(not lamp.powered, "Daylight switch")
	_run(s, 79, 0)
	_near(battery.charge, 1)
	_check(boiler.input.wood == 1 and lamp.powered, "Discharge before burning fuel")
	_run(s, 2, 0)
	_near(battery.charge, 0)
	_check(boiler.input.is_empty(), "Burn one wood")
	_near(boiler.fuel, 107)
	_check(factory.valid_machine(_reload(boiler)), "Partially spent fuel saves")
	_run(s, 109, 0)
	_check(not lamp.powered, "Exhaust fuel")
	_run(s, 70)
	_near(battery.charge, 480)
	return true


func _blocked_line() -> bool:
	var fast := _make("fastBelt", 2, 0, 3)
	var belt := _make("belt", 1, 0, 2)
	var chest := _make("chest", 1, -1)
	var s := _world([fast, belt, chest])
	var inv := {"berry": 200, "bread": 1, "gear": 1}
	_check(factory.feed(chest, inv, "berry", 200) == 120, "Wooden box capacity")
	_check(factory.feed(fast, inv, "bread") == 1, "Load fast belt")
	_run(s, 0.4, 0)
	_check(fast.output.is_empty() and belt.output == {"bread": 1} and belt.progress == 0,
		"One tile per step")
	factory.feed(fast, inv, "gear")
	_run(s, 3, 0)
	_check(fast.progress == 1 and belt.progress == 1, "Backpressure")
	_check(factory.take(chest, inv) == 120, "Empty full chest")
	_run(s, DT, 0)
	_check(chest.output == {"bread": 1} and belt.output == {"gear": 1} and belt.progress == 0,
		"Vacancy propagates immediately")
	_run(s, 1, 0)
	_check(factory.take(chest, inv) == 2, "Belt drains")
	_check(inv == {"berry": 200, "bread": 1, "gear": 1}, "Conserve blocked cargo")
	return true


func _merges() -> bool:
	var west := _make("fastBelt", -1, 0, 1)
	var north := _make("fastBelt", 0, -1)
	var middle := _make("belt", 0, 0, 1)
	var box := _make("ironBox", 1)
	var s := _world([west, north, middle, box])
	var inv := {"carrot": 100, "pumpkin": 100}
	for i in 210:
		factory.feed(west, inv, "carrot")
		factory.feed(north, inv, "pumpkin")
		_run(s, DT)
		if i == 107:
			s = _reload(s)
			west = s.machines["-1,0"]
			north = s.machines["0,-1"]
			middle = s.machines["0,0"]
			box = s.machines["1,0"]
	_check(box.output.get("carrot", 0) >= 20, "Merge throughput")
	_check(absi(box.output.get("carrot", 0) - box.output.get("pumpkin", 0)) <= 1, "Merge fairness")
	for m in [west, north, middle, box]:
		factory.take(m, inv)
	_check(inv == {"carrot": 100, "pumpkin": 100}, "Conserve merged cargo")
	return true


func _jammed_mine() -> bool:
	var m := _make("deepMiner")
	var s := _world([m, _make("solar", -1)])
	var calls := []
	var mined := func(x: int, z: int) -> String:
		calls.append(Vector2i(x, z))
		return "copper"
	_run(s, 150, 1, Callable(), Callable(), mined)
	_check(calls.size() == 12 and calls.count(Vector2i.ZERO) == 12, "Query each batch once")
	_check(m.net.demand == 0 and factory.take(m, {}) == 24, "Full bin stops draw")
	_run(s, 5, 1, Callable(), Callable(), mined)
	_check(m.output == {"copper": 2}, "Restart mining")
	return true


func _farm_machines() -> bool:
	var wet := {}
	var crops := {"-2,-2": {"beet": 2}, "2,2": {"wheat": 3}, "3,2": {"berry": 1}}
	var water := func(x: int, z: int) -> bool:
		wet["%d,%d" % [x, z]] = true
		return true
	var harvest := func(x: int, z: int) -> Dictionary:
		var key := "%d,%d" % [x, z]
		var batch: Dictionary = crops.get(key, {})
		crops.erase(key)
		return batch
	var solar := _make("solar", 0, -1)
	_run(_world([_make("sprinkler"), solar]), 6, 1, water)
	_check(wet.size() == 24 and wet.has("-2,2") and wet.has("2,-2") and not wet.has("0,0"),
		"Water square except center")
	var h := _make("harvester")
	var s := _world([h, solar])
	_run(s, 2, 1, water, harvest)
	_check(crops.size() == 2, "Harvest once per cycle")
	_run(s, 4, 1, water, harvest)
	_check(h.output == {"beet": 2, "wheat": 3} and crops.size() == 1, "Only harvest within range")
	h.output = {"potato": 23}
	crops["1,2"] = {"beet": 3}
	crops["2,1"] = {"beet": 3}
	_run(s, 6, 1, water, harvest)
	_check(h.output == {"potato": 23, "beet": 3} and crops.size() == 2, "Keep last crop whole")
	return true


func _belt_loops() -> bool:
	var loop := [
		_make("belt", 0, 0, 1), _make("fastBelt", 1, 0),
		_make("belt", 1, 1, 3), _make("fastBelt", 0, 1, 2),
	]
	var s := _world(loop)
	var inv := {"glass": 1, "crystal": 1, "plate": 1, "ore": 1}
	var original := inv.duplicate()
	for i in loop.size():
		factory.feed(loop[i], inv, inv.keys()[i])
	_run(s, 10, 0)
	for m in loop:
		_check(m.progress == 1, "Saturated loop")
	_check(factory.take(loop[1], inv) == 1, "Open gap")
	_run(s, 45, 0)
	for m in loop:
		factory.take(m, inv)
	_check(inv == original, "No loss or duplication after opening gap")
	var a := _make("belt")
	var b := _make("belt", 0, 1, 2)
	factory.feed(a, inv, "ore")
	_run(_world([a, b]), 2)
	_check(a.status == "方向相反" and b.output.is_empty(), "Opposing belts")
	return true


func _power_loss() -> bool:
	var belt := _make("belt")
	var furnace := _make("furnace", 0, 1)
	var s := _world([belt, furnace, _make("solar", 1)])
	furnace.recipe = "glass"
	factory.feed(belt, {"ore": 1}, "ore")
	_run(s, 2)
	_check(belt.output == {"ore": 1} and furnace.input.is_empty(), "Wait for compatible recipe")
	furnace.recipe = "iron"
	_run(s, 3.2)
	_near(furnace.progress, 0.5)
	_run(s, 10, 0)
	_near(furnace.progress, 0.5)
	_check(furnace.input == {"ore": 1}, "Ingredients retained without power")
	_run(s, 3)
	_check(furnace.input.is_empty() and furnace.output == {"iron": 1}, "Only consume once")
	return true


func _large_harvest() -> bool:
	var h := _make("harvester")
	h.output = {"carrot": 23}
	var s := _world([h, _make("solar", -1)])
	var harvest := func(_x: int, _z: int) -> Dictionary: return {"wheat": 101}
	_run(s, 2, 1, Callable(), harvest)
	s = _reload(s)
	h = s.machines["0,0"]
	_check(factory.valid_machine(h), "Maximum crop fits a saved batch")
	_run(s, 6, 1, Callable(), harvest)
	_check(h.net.demand == 0, "No further harvesting until unloaded")
	var inv := {}
	_check(factory.take(h, inv) == 124 and factory.take(h, inv) == 0, "Large crop collected once")
	_check(inv == {"carrot": 23, "wheat": 101}, "Preserve bonus yield")
	h.output = {"carrot": 23, "wheat": 102}
	_check(not factory.valid_machine(h), "Reject oversized crop")
	return true


func _invalid_saves() -> bool:
	for bad in [null, [], {}, "invalid", 123]:
		_check(not factory.valid_machine(bad), "Reject malformed machine")
	var changes := {
		"id": "bogus", "x": 0.1, "z": false, "dir": 4, "input": {"ore": 17},
		"output": {"iron": 25}, "status": "<invalid>", "net": {}, "powered": 1,
		"progress": -0.1, "recipe": "gear", "current": "auto", "nextRecipe": 5,
		"scan": 24, "inlet": 4,
	}
	for key in changes:
		var m := _make("furnace")
		m[key] = changes[key]
		_check(not factory.valid_machine(m), "Reject invalid " + key)
	var battery := _make("battery")
	battery.charge = 481
	_check(not factory.valid_machine(battery), "Reject excess charge")
	var boiler := _make("boiler")
	boiler.fuel = 200
	boiler.fuelCap = 108
	_check(not factory.valid_machine(boiler), "Reject excess fuel")
	var belt := _make("belt")
	belt.output = {"wood": 1, "stone": 1}
	_check(not factory.valid_machine(belt), "Reject overfilled belt")
	belt.output = {"bogus": 1}
	_check(not factory.valid_machine(belt), "Reject unknown cargo")
	var chest := _make("ironBox")
	chest.output = {"rare_cotton": 500}
	_check(factory.valid_machine(_reload(chest)), "Iron box holds 500")
	_check(factory.take(chest, chest.output) == 0, "Never extract to same inventory")
	return true


func _fuel_types() -> bool:
	for id in ["boiler", "generator", "reactor"]:
		var def: Dictionary = factory.machines[id]
		for kind in def.fuel:
			var m := _make(id)
			var inv := {kind: 1}
			_check(factory.feed(m, inv, kind) == 1, "Accept " + kind)
			var s := _world([m, _make("furnace", 1)])
			_run(s, 5, 0)
			_check(m.input == {kind: 1} and m.fuel == 0, "No fuel for idle furnace")
			s.machines["-1,0"] = _make("deepMiner", -1)
			_run(s, 1, 0)
			_near(m.fuel, def.fuel[kind] - 6)
			_check(factory.valid_machine(_reload(m)), "Reload active " + id)
	return true
