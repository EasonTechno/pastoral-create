extends SceneTree
## Run with --headless --script res://tests/farm.gd

const Farm = preload("res://src/farm.gd")
const World = preload("res://src/world.gd")
var checks = 0
var failed = 0

func _initialize() -> void:
	var suite = [
		_initial, _breed, _grow, _energy, _seasons, _market, _build,
		_industry, _sprinkler, _travel, _every_crop, _economy, _validate,
	]
	for test in suite:
		var before = failed
		if test.call() != true:
			failed += 1
		print("PASS " if failed == before else "FAIL ", test.get_method())
	print("Farm: %d tests, %d checks, %d failures" % [suite.size(), checks, failed])
	quit(1 if failed else 0)

func _check(ok: bool, context: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(context)

func _new():
	var f = Farm.new()
	f.start()
	return f

func _reload(f):
	var other = Farm.new()
	other.s = JSON.parse_string(JSON.stringify(f.s, "", false, true))
	_check(other.validate(other.s), "Save must validate after JSON round trip")
	return other

func _initial() -> bool:
	var f = _new()
	var s = f.s
	_check(f.validate(s), "Validate fresh")
	_check(f.crops.size() == 108 and s.plots.size() == 54, "Crop and plot count")
	_check(s.player.x == 0 and s.player.z == 1, "Spawn")
	for k in s.plots:
		var x = k.get_slice(",", 0).to_int()
		var z = k.get_slice(",", 1).to_int()
		_check(not World.protected_tile(s, x, z) and not World.water(s, x, z), "Reachable plot at " + k)
	for id in f.factory.machines:
		_check(f.crafts.has(id) and f.items.has(id), "Machine available " + id)
	_reload(f)
	return true

func _breed() -> bool:
	var f = _new()
	var s = f.s
	s.plots["-6,0"].genes = [0, 2, 0]
	s.plots["-5,0"].genes = [2, 0, 2]
	f.act(-6, 0, "hand")
	f.act(-5, 0, "hoe")
	_check(s.inv.wheat == 5 and s.stats.harvest_wheat == 2, "Yield trait")
	f.breed("bad", 0, 1)
	f.breed("wheat", 0, 0)
	f.breed("wheat", 0, 2)
	_check(s.money == 480, "No charge on invalid crossing")
	f.breed("wheat", 0, 1)
	_check(s.money == 468 and s.stats.breed == 1, "Single charge")
	_check(s.strains.wheat.size() == 3 and f.gene_name(s.strains.wheat[0]) == "Aa Bb Cc", "Allele pairs")
	var normal = s.inv.seed_wheat
	f.act(-6, 0, "hoe")
	_check(s.strains.wheat.size() == 2 and s.inv.seed_wheat == normal, "Preferred seed first")
	_check(s.plots["-6,0"].genes == [1, 1, 1], "Seed genotype")
	for x in range(-6, -1):
		for z in range(1, 3):
			f.act(x, z, "hand")
	_check(s.bank.wheat.size() == 8, "Latest eight parents")
	_reload(f)
	return true

func _grow() -> bool:
	var f = _new()
	f.s.plots.clear()
	for x in range(4):
		f.act(x + 2, 0, "hoe")
		f.act(x + 2, 0, "seed", "wheat", 0)
		f.s.plots["%d,0" % (x + 2)].genes = [0, 0, 1]
	var s = f.s
	s.plots["2,0"].genes = [2, 2, 0]
	s.plots["4,0"].genes = [0, 0, 0]
	for x in [2, 3]:
		f.act(x, 0, "can")
		f.act(x, 0, "can")
	f.tick(10.0)
	_check(s.stats.water == 2, "Manual watering counted once")
	for x in range(2, 5):
		_check(s.plots["%d,0" % x].growth > s.plots["%d,0" % (x+1)].growth, "Early > watered > hardy > dry")
	_check(is_equal_approx(s.plots["4,0"].growth, 0.25), "Spring +25 percent")
	f.tick(8.0)
	_check(s.plots["2,0"].growth == 1, "Fast watered wheat")
	var replay = _reload(f)
	s.rng = 1
	replay.s.rng = 1
	var result = f.act(2, 0, "hand")
	_check(result == replay.act(2, 0, "hand"), "Next harvest is stable after save")
	_check(s.inv.rare_wheat == 1 and s.stats.rare == 1, "Premium hand harvest")
	_check(f.price("rare_wheat") == f.price("wheat") * 3, "Premium price")
	f.tick(62.2)
	_check(s.plots["2,0"].wet == 0, "Soil dries")
	return true

func _energy() -> bool:
	var f = _new()
	var s = f.s
	s.energy = 0
	var before = s.duplicate(true)
	for point in [[-6, 0], [-7, -1], [-2, 2], [0, 0]]:
		f.act(point[0], point[1], "hand")
	_check(s == before, "Tired player cannot spend items or harvest")
	f.tick(8)
	_check(s.energy == 1, "Live recovery")
	f.eat("bread")
	_check(s.energy == 36 and s.inv.bread == 1, "Food recovery")
	f.sleep()
	f.eat("bread")
	_check(s.energy == 100 and s.inv.bread == 1, "No waste at full energy")
	return true

func _seasons() -> bool:
	var f = _new()
	var s = f.s
	s.hour = 23.999
	s.orders.a = true
	f.tick(0.2)
	_check(s.day == 2 and s.orders.is_empty() and f.weather() == "cloud", "Midnight")
	_check(f.daylight() == 0, "Night")
	s.orders.b = true
	f.sleep()
	_check(s.day == 2 and s.orders.b and s.hour == 6, "Predawn rest")
	f.sleep()
	_check(s.day == 3 and f.weather() == "rain" and s.plots["2,3"].growth == 1, "Rainy morning")
	f.tick(0.2)
	_check(s.plots["2,3"].wet == 80 and not s.stats.has("water"), "Rain without manual credit")
	for day in range(1, 30):
		s.day = day
		_check(f.season() == floori((day - 1) / 7.0) % 4, "Season " + str(day))
	s.day = 22
	_check(f.weather() == "snow", "Winter")
	return true

func _market() -> bool:
	var f = _new()
	var s = f.s
	var before = s.duplicate(true)
	for id in ["bad", "rocket", "hoe", "rare_wheat", "assembler", "seed_bad"]:
		f.trade(id, 1, true)
	for count in [0, -1, 1.25, INF, "3", 99999]:
		f.trade("wood", count, true)
	f.trade("seed_wheat", 1, false)
	f.trade("wood", 100, false)
	f.craft("chip")
	f.craft("bad")
	f.travel(1)
	_check(s == before, "Invalid transactions are atomic")
	f.trade("wood", 1, true)
	f.trade("wood", 1, false)
	_check(s.money == before.money - f.price("wood", true) + f.price("wood"), "Two-way pricing")
	f.craft("iron")
	_check(s.inv.ore == before.inv.ore - 2 and s.inv.coal == before.inv.coal - 1 and s.inv.iron == 1, "Iron cost")
	_check(f.hot("potato"), "Day one demand")
	f.sleep()
	_check(not f.hot("potato"), "Day two demand")
	for pair in [["fish", 18], ["trout", 35], ["koi", 80], ["milk", 28], ["egg", 15], ["wool", 22]]:
		_check(f.price(pair[0]) == pair[1], "Trade " + pair[0])
	return true

func _build() -> bool:
	var f = _new()
	var s = f.s
	for point in [[8, -4], [-7, -6], [0, 1], [-2, 5], [1, -3], [1000001, 0]]:
		f.act(point[0], point[1], "pick")
	_check(s.edits.is_empty(), "Facilities protected")
	f.act(-7, 2, "axe")
	f.act(5, 6, "pick")
	_check(s.inv.wood == 20 and s.edits["5,6"].deposit == "copper", "Tree and ore")
	f.act(-3, 6, "grass")
	f.act(-3, 6, "stone")
	_check(World.elev(s, -3, 6) == 2 and World.terrain(s, -3, 6) == "stone", "Stack")
	f.act(-3, 6, "pick")
	_check(World.terrain(s, -3, 6) == "grass", "Recover upper block")
	f.act(-3, 6, "pick")
	_check(s.inv.grass == 10 and s.inv.stone == 10, "Recover all blocks")
	for i in range(4):
		f.act(-3, 6, "pick")
	_check(World.elev(s, -3, 6) == -3 and s.stats.mine == 5, "Bedrock")
	_check(World.water(s, 10, 0), "River")
	f.act(10, 0, "grass")
	_check(not World.water(s, 10, 0), "Build over river")
	f.act(10, 0, "pick")
	_check(World.water(s, 10, 0), "Restore river")
	_reload(f)
	return true

func _industry() -> bool:
	var f = _new()
	var other = _reload(f)
	for i in 1800:
		other.tick(1.0 / 60.0)
	other = _reload(other)
	other.tick(30.0)
	f.tick(60)
	_check(f.s.machines["5,-6"].output == {"iron": 6}, "Demo production")
	_check(f.s.machines["5,-6"].output == other.s.machines["5,-6"].output, "Stable across frame rate and reload")
	var s = f.s
	f.act(5, 6, "pick")
	f.trade("miner", 1, true)
	f.trade("boiler", 1, true)
	f.act(5, 6, "miner", "wheat", 1)
	f.act(4, 6, "boiler")
	_check(s.stats.build == 2 and s.machines["5,6"].dir == 1, "Placement and direction")
	f.factory.feed(s.machines["4,6"], s.inv, "coal", 3)
	f.tick(8)
	_check(s.machines["5,6"].output == {"copper": 1}, "Mined deposit")
	f.act(5, 6, "pick")
	f.act(4, 6, "pick")
	_check(s.inv.copper == 9 and s.inv.coal == 5 and s.inv.miner == 1 and s.inv.boiler == 1, "Stock recovery")
	_reload(f)
	return true

func _sprinkler() -> bool:
	var f = _new()
	var s = f.s
	s.machines.clear()
	s.plots = {"1,0": {"id":"carrot", "growth":1, "genes":[2,2,2], "wet":0}}
	for m in [["harvester",0,0], ["chest",0,1], ["solar",0,-1], ["sprinkler",1,-1]]:
		s.machines[World.key(m[1],m[2])] = f.factory.create_machine(m[0],m[1],m[2])
	f.tick(6)
	_check(s.stats.harvest == 1 and not s.stats.has("water"), "Automatic harvest")
	_check(not s.inv.has("carrot") and s.machines["0,1"].output == {"carrot":3}, "No double payout")
	_check(s.plots["1,0"].genes == [2,2,2] and s.plots["1,0"].wet > 0, "Reseeding and watering")
	_reload(f)
	return true

func _travel() -> bool:
	var f = _new()
	var s = f.s
	s.money = 4000
	for i in range(4):
		f.research()
	_check(s.tech == 3 and s.stats.research == 3, "Max tech")
	for id in f.crafts.rocket.cost:
		f.trade(id, f.crafts.rocket.cost[id], true)
	f.craft("rocket")
	var home = JSON.parse_string(JSON.stringify(s.machines))
	f.travel(2)
	_check(s.planet == 2 and s.machines.is_empty(), "Launch")
	s.machines["0,0"] = f.factory.create_machine("miner", 0, 0)
	s.machines["1,0"] = f.factory.create_machine("solar", 1, 0)
	f.tick(8)
	_check(s.machines["0,0"].output == {"crystal": 1}, "Red planet crystals")
	var resumed = _reload(f)
	resumed.travel(0)
	_check(resumed.s.machines == home and resumed.s.inv.rocket == 1, "Paused home retained")
	resumed.travel(1)
	resumed.travel(2)
	_check(resumed.s.machines["0,0"].output.get("crystal") == 1 and not resumed.s.worlds.has("2"), "Planet restoration")
	_reload(resumed)
	return true

func _every_crop() -> bool:
	var f = _new()
	var s = f.s
	# Install a test budget to visit even the rare late-season seeds.
	s.money = 10000
	for id in f.crops:
		f.act(-6, 0, "hand")
		if not s.inv.get("seed_" + id, 0):
			f.trade("seed_" + id, 1, true)
		f.act(-6, 0, "seed", id)
		f.act(-6, 0, "can")
		_check(s.plots["-6,0"].id == id, "Plant " + id)
		# Drought-sensitive crops need a second watering late in a long cycle.
		for i in 3:
			f.tick(48)
			if s.plots["-6,0"].growth >= 1:
				break
			f.act(-6, 0, "can")
		_check(s.plots["-6,0"].growth == 1, "Grow " + id)
		_check(f.price("seed_" + id, true) > 0, "Seed price " + id)
	f.act(-6, 0, "hand")
	for id in f.crops:
		_check(s.stats.get("harvest_" + id, 0) >= 1, "Harvest " + id)
	_reload(f)
	return true

func _economy() -> bool:
	# A conservative progression route without luck, quest payouts or
	# off-farm income. No cash or resources injected by this test.
	var f = _new()
	var s = f.s
	for day in range(3):
		f.sleep()
		var occupied = s.plots.keys()
		for k in occupied:
			s.plots[k].genes = [0,0,0]
			f.act(k.get_slice(",",0).to_int(), k.get_slice(",",1).to_int(), "hand")
		for id in f.crops:
			if s.inv.get(id,0) > 0:
				f.trade(id, s.inv[id], false)
		if day < 2:
			f.eat("bread")
			for k in occupied:
				if s.inv.seed_pumpkin > 0:
					f.act(k.get_slice(",",0).to_int(), k.get_slice(",",1).to_int(), "seed_pumpkin")
				else:
					f.act(k.get_slice(",",0).to_int(), k.get_slice(",",1).to_int(), "seed_wheat")
	for i in 3:
		f.research()
	for id in f.crafts.rocket.cost:
		f.trade(id, f.crafts.rocket.cost[id], true)
	f.craft("rocket")
	f.travel(1)
	_check(s.stats.harvest_pumpkin > 8, "Equipped seeds override previous crop")
	_check(s.money >= 0 and s.planet == 1, "Farm earnings can fund research and launch")
	_reload(f)
	return true

func _validate() -> bool:
	var f = _new()
	f.s.extra = {"notes": "Optional client-specific state"}
	_check(f.validate(f.s), "Allow extra top-level data")
	for value in [null, [], {}, false, 0, 3, "not a number", 2.75, INF, NAN]:
		for key in ["hour", "level", "day", "money", "rng", "energy", "step_time", "seed"]:
			var copy = f.s.duplicate()
			copy[key] = value
			var legal = (key in ["hour","money","energy","step_time"] and value is int and value == 0) \
				or (key in ["hour","level","day","money","rng","energy"] and value is int and value == 3) \
				or (key == "hour" and value is float and value == 2.75)
			_check(f.validate(copy) == legal, "Bad type for " + key + " = " + str(value))
	for mutate in [
		func(d): d.v = 2,
		func(d): d.money = -1,
		func(d): d.energy = 101,
		func(d): d.seed = "bad",
		func(d): d.player.x = INF,
		func(d): d.hour = 24,
		func(d): d.stats.mine = "five",
		func(d): d.inv.unavailable = 0,
		func(d): d.strains.wheat = [[1,-1,2]],
		func(d): d.plots["-6,1"].wet = null,
		func(d): d.machines["1,-6"].output.ore = -1,
		func(d): d.machines["1,-6"].x = 2,
		func(d): d.edits["bad"] = {},
		func(d): d.edits["0,0"] = {"h":4, "type":"bad"},
		func(d): d.props["1,-6"] = "fence",
		func(d): d.worlds["0"] = {},
		func(d): d.worlds["1"] = {"plots":{}, "edits":{}, "props":{}, "machines":{}, "inv":{}},
	]:
		var bad = f.s.duplicate(true)
		mutate.call(bad)
		_check(not f.validate(bad), "Reject invalid save")
	return true
