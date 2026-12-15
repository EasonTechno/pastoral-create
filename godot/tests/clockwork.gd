extends SceneTree
## --headless --script res://tests/clockwork.gd
const Farm = preload("res://src/farm.gd")
const CW = preload("res://src/clockwork.gd")
var checks := 0
var failed := 0

func _initialize():
	var tests := [_gear_train, _loads, _loops, _energy, _timing, _recipes, _carriages, _plans, _share, _guard, _replay, _melody, _precision, _sensors, _logic]
	for test in tests:
		var before := failed
		if test.call() != true:
			failed += 1
		print("PASS " if before == failed else "FAIL ", test.get_method())
	print("Clockwork: %d suites · %d checks · %d failures" % [tests.size(), checks, failed])
	quit(1 if failed else 0)

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		push_error(label)
		failed += 1

func act(f, op: String, id: String = "", x: int = 0, y: int = 0, n: int = 0):
	return f.clockwork.execute(f, [op,id,x,y,n,f.clockwork.state(f.s).rev])

func fresh(row: Array = []):
	var f = Farm.new()
	f.start()
	for x in row.size():
		act(f, "put", row[x], x)
	return f

func reload_farm(f):
	var other = Farm.new()
	other.s = JSON.parse_string(JSON.stringify(f.s, "", true, true))
	check(other.validate(other.s), "valid after serialization")
	return other

func meter(f, k: String):
	return f.clockwork.report(f.s)[k]

func _gear_train():
	var f = fresh(["water", "large", "small", "mill"])
	f.s.inv.wheat = 6
	check(meter(f,"0,0").rpm == 30 and meter(f,"2,0").rpm == -60, "24:12 reverses and doubles")
	check(meter(f,"3,0").load == 63, "power cost scales with speed")
	f.tick(1.0)
	check(f.s.inv.wheat == 4 and f.s.inv.flour == 1, "one revolution, one batch")
	act(f,"put","small",1)
	act(f,"put","large",2)
	check(meter(f,"3,0").rpm == -15, "12:24 halves")
	act(f,"turn","",3)
	check(meter(f,"3,0").rpm == 0, "turned terminal disconnected")
	var g = fresh(["water", "reverse", "brake", "traction"])
	g.tick(.2)
	check(g.s.clock.traction == -15, "signed winding direction to farm rail")
	act(g,"turn","",2)
	act(g,"turn","",2)
	g.tick(.2)
	check(g.s.clock.traction == -60, "backdrive gearbox")
	return true

func _loads():
	var f = fresh(["water", "clutch", "shaft", "press"])
	f.s.inv.iron = 2
	f.tick(10)
	check(meter(f,"0,0").status == "超载" and not f.s.inv.has("gear"), "overload stalls all")
	act(f,"put","brake",2)
	f.tick(12.0)
	check(f.s.inv.gear == 1 and f.s.inv.iron == 1, "reduction frees press")
	act(f,"toggle","",1)
	check(not meter(f,"1,0").open and meter(f,"3,0").rpm == 0, "disengaged branch")
	act(f,"toggle","",1)
	act(f,"play")
	var snapshot = f.s.clock.duplicate(true)
	f.tick(5.0)
	check(f.s.clock == snapshot and meter(f,"0,0").rpm == 0, "pause freezes all")
	var g = fresh(["water", "speed", "speed", "speed", "bell"])
	check(meter(g,"4,0").status == "超速", "absolute speed governor")
	return true

func _loops():
	var f = fresh(["water","junction","reverse","junction"])
	act(f,"put","elbow",1,1,3)
	act(f,"put","shaft",2,1)
	act(f,"put","elbow",3,1,2)
	check(meter(f,"1,0").status == "卡齿", "inconsistent signed cycle")
	act(f,"put","reverse",2,1)
	check(meter(f,"1,0").rpm == 30, "balanced loop")
	act(f,"put","water",4,0,2)
	check(meter(f,"1,0").status == "方向冲突", "opposed source")
	act(f,"put","speed",2)
	act(f,"put","speed",2,1)
	check(meter(f,"1,0").status == "转速冲突", "geared motors out of sync")
	act(f,"put","shaft",2)
	act(f,"put","shaft",2,1)
	check(meter(f,"1,0").power == 240, "synchronous motors share drive")
	return true

func _energy():
	var f = fresh(["water","clutch","spring","spring","mill"])
	f.s.inv.wheat = 4
	f.tick(2.0)
	var a = f.s.clock.cells["2,0"]
	var b = f.s.clock.cells["3,0"]
	check(a.charge == 600 and b.charge == 270, "surplus split once between springs")
	act(f,"toggle","",1)
	f.tick(2.0)
	check(f.s.inv.flour == 2 and f.s.clock.cells["2,0"].charge == 280, "spring carries line during outage")
	f.tick(5)
	check(meter(f,"4,0").rpm == 0, "insufficient stored energy")
	var g = fresh(["steam","press"])
	g.s.inv.coal = 1
	check(meter(g,"0,0").power == 360 and g.s.inv.coal == 1, "meter never spends coal")
	g.tick(.2)
	check(g.s.inv.coal == 0 and g.s.clock.cells["0,0"].fuel == CW.FUEL_TICKS-1, "single coal reservation")
	g.tick(30)
	check(meter(g,"0,0").status == "缺煤" and meter(g,"1,0").rpm == 0, "exhaustion")
	var h = fresh(["wind","speed","saw"])
	h.tick(.2)
	check(meter(h,"2,0").rpm == 0, "still morning stalls")
	h.s.day = 3
	h.tick(.2)
	check(meter(h,"2,0").rpm == 60, "rain gusts")
	return true

func _timing():
	var f = fresh(["water","drum","bell"])
	f.tick(16.0)
	check(meter(f,"1,0").step == 0 and meter(f,"2,0").count == 4, "four beats per loop")
	act(f,"pin","",1,0,1)
	f.tick(16.0)
	check(meter(f,"2,0").count == 9, "new pin sounds")
	var g = fresh(["water","reverse","drum","bell"])
	g.tick(2.0)
	check(meter(g,"2,0").step == 7, "reverse score")
	act(g,"demo","",0,0,2)
	g.tick(8.0)
	check(g.s.clock.cells["6,1"].count == 3 and g.s.clock.cells["6,3"].count == 2 and g.s.clock.cells["6,5"].count == 2, "polyphonic clock")
	return true

func _recipes():
	var f = fresh()
	act(f,"demo")
	f.s.inv.wheat = 8
	f.tick(12)
	check(f.s.inv.bread == 4 and f.s.inv.flour == 0 and f.s.inv.wheat == 0, "bakery consumes precisely four wheat per loaf")
	check(f.s.stats.clock_bread == 2 and f.s.stats.clock_flour == 4, "linked production statistics")
	var g = fresh(["water","saw"])
	g.s.inv.wood = 1
	g.tick(10)
	check(g.s.inv.plank == 2 and g.s.inv.wood == 0, "saw limited by stock")
	g.s.inv.plank = CW.MAX_NUMBER
	g.s.inv.wood = 1
	g.tick(2)
	check(g.s.inv.wood == 1 and g.validate(g.s), "full bag preserves ingredients")
	return true

func _carriages():
	var f = fresh()
	f.expand_farm()
	act(f,"demo","",0,0,1)
	f.tick(4.0)
	check(f.s.stats.get("clock_reaper") == 4, "double speed harvester")
	check(f.s.stats.get("clock_pump") == 2, "pump visits dry rows")
	check(f.s.stats.get("clock_sower") == 2 and f.s.inv.seed_wheat == 14, "sowing costs seed")
	var g = fresh(["water","reaper"])
	g.tick(2.0)
	check(g.s.plots["-6,-1"].growth == 0, "first field follows entry direction")
	g.tick(2.0)
	check(g.s.plots["-5,-1"].growth == 0, "harvester advances one cell")
	return true

func _plans():
	var f = fresh(["water"])
	act(f,"put","bell",4,3,1)
	act(f,"line","",0,0,4+3*CW.W)
	check(f.s.clock.cells.size() == 8 and meter(f,"4,3").rpm == 30, "atomic dogleg")
	act(f,"save","",0,0,1)
	act(f,"clear")
	act(f,"load","",1,1,1)
	check(meter(f,"0,0").rpm == 30, "mirrored elbow rotates and stays connected")
	act(f,"undo")
	check(f.s.clock.cells.is_empty(), "undo restores previous design")
	act(f,"redo")
	check(f.s.clock.cells.size() == 8, "redo")
	act(f,"copy","0",0,0,3)
	check(f.s.clock.books[0].size() == 4, "selection crops blueprints")
	act(f,"paste","",6,1,0)
	check(f.s.clock.cells.size() == 12 and f.s.clock.cells.has("6,1"), "paste without overwriting")
	var rev = f.s.clock.rev
	act(f,"paste","",6,1,0)
	act(f,"paste","",11,7,0)
	check(f.s.clock.rev == rev, "collision or boundary reject entire stamp")
	for i in 22:
		act(f,"turn","",6,1)
	check(f.s.clock.undo.size() == CW.HISTORY and f.validate(f.s), "bounded edit log")
	var g = fresh(["water","spring","bell"])
	g.tick(2)
	act(g,"erase","",1)
	act(g,"undo")
	check(g.s.clock.cells["1,0"].charge == 0, "no stored energy from undo")
	return true

func _share():
	var f = fresh()
	for i in CW.W * CW.H:
		var id = CW.CODE[i % CW.CODE.size()]
		act(f,"put",id,i%CW.W,floori(float(i)/CW.W),i%4)
	var code = CW.encode(f.s.clock.cells)
	var book = CW.decode(code)
	check(book == CW._draft(f.s.clock.cells), "roundtrip every part and orientation")
	var g = fresh()
	act(g,"import",code)
	act(g,"load")
	check(CW.encode(g.s.clock.cells) == code and g.validate(g.s), "cross-farm blueprint")
	check(CW.decode(code.left(-1)).is_empty() and CW.decode("oops").is_empty(), "reject damaged share code")
	return true

func _guard():
	var f = fresh()
	check(f.validate(f.s) and f.clockwork.state(f.s).rev == 0 and not f.s.has("clock"), "legacy farm stays untouched")
	act(f,"demo")
	var before = f.s.duplicate(true)
	for args in [[],["clear","",0,0,0,0],["clear","",0,0,-1,1],["turn","",-1,0,0,1],["put","null",0,0,0,1],["pin","",8,3,8,1],["put","water",0,0,1.3,1]]:
		f.clockwork.execute(f,args)
		check(f.s == before, "stale or invalid command rejected")
	for field in ["phase","step","pins","fuel","cycles","engaged","charge","work","cursor","count","dir","id"]:
		var obj = before.duplicate(true)
		obj.clock.cells["1,3"][field] = -1
		check(not f.validate(obj), "invalid part field " + field)
	for name in ["books","undo","redo","rev","running","traction","power","cells"]:
		var obj = before.duplicate(true)
		obj.clock[name] = null
		check(not f.validate(obj), "invalid clock field " + name)
	var malformed = before.duplicate(true)
	malformed.clock.books[2] = {"1.x":{}}
	check(not f.validate(malformed), "malformed position")
	return true

func same(a, b):
	return JSON.parse_string(JSON.stringify(a, "", true, true)) == JSON.parse_string(JSON.stringify(b, "", true, true))

func _replay():
	for i in 3:
		var f = fresh()
		f.expand_farm()
		act(f,"demo","",0,0,i)
		f.tick(2.6)
		var g = reload_farm(f)
		f.tick(21)
		for j in 105:
			g.tick(.2)
		check(same(f.s.clock, g.s.clock), "deterministic telemetry and state %d" % i)
		check(same(f.s.stats, g.s.stats) and same(f.s.inv, g.s.inv), "deterministic output %d" % i)
		check(g.validate(g.s), "resumed game validates")
	return true

func _melody():
	var f = fresh()
	act(f,"demo","",0,0,2)
	var last = [0,0,0]
	var song := []
	for beat in 16:
		f.tick(1)
		var chord := []
		for i in 3:
			var y := 1 + i*2
			var now = meter(f, "6,%d"%y).count
			if now > last[i]:
				chord.append([86,81,76][i])
			last[i] = now
		song.append(chord)
	var bar = [[86],[],[81],[76],[76],[86],[81],[86]]
	check(song == bar + bar, "two exact bars with rests and pitch by row")
	# 120 RPM gives a 2.5-tick beat. Adjacent slots must have identical
	# duration and audible count even for a long alternation of notes/rests.
	for offset in 2:
		var g = fresh(["water","speed","speed","drum","bell"])
		if offset:
			for pin in 8:
				act(g,"pin","",3,0,pin)
		g.tick(40)
		check(meter(g,"4,0").count == 40, "equal 120 RPM gated duty on odd and even beats %d" % offset)
	return true

func _precision():
	# Exactly 96 parts in eight independent chains, including reverse-drive
	# pairs and a drum on each voice. No timing assertions on loaded hosts.
	var f = fresh()
	for y in CW.H:
		var row = ["water","large","small","brake","reverse","shaft","speed","clutch","shaft","drum","shaft","bell"]
		if y % 2 == 1:
			row = ["water","shaft","reverse","shaft","large","small","brake","speed","shaft","drum","shaft","bell"]
		for x in row.size():
			act(f,"put",row[x],x,y)
	for i in 3:
		act(f,"save","",0,0,i)
	check(f.validate(f.s), "96 parts, three full plans and twelve undo frames")
	var start := Time.get_ticks_usec()
	for i in 300:
		f.clockwork.tick(f)
	var elapsed := Time.get_ticks_usec() - start
	print("96 parts / 300 farm steps: %.3f ms per step, %d bytes with backing history" % [elapsed / 300000.0, JSON.stringify(f.s.clock).length()])
	for i in CW.H:
		check(meter(f, "11,%d" % i).count == 30, "no drift on line %d" % i)
	var g = reload_farm(f)
	g.tick(8)
	check(g.s.stats.clock_bell == 272, "all eight voices resume and keep time")
	return true

func _sensors():
	var f = fresh(["water","sensor","bell"])
	check(f.s.clock.cells["1,0"].pins == 0, "new sensor defaults to daylight")
	var prior = f.s.duplicate(true)
	var client = CW.new()
	check(client.report(f.s)["1,0"].open and f.s == prior, "client meters never write")
	f.s.hour = 19.0
	f.clockwork.tick(f)
	check(meter(f,"2,0").rpm == 0, "nightfall cuts the shaft")
	act(f,"sense","",1,0,8)
	check(meter(f,"2,0").rpm == 30, "inverted light gate")
	act(f,"sense","",1,0,1)
	f.s.day = 3
	f.clockwork.tick(f)
	check(meter(f,"1,0").open, "spring rain")
	f.s.day = 23
	f.clockwork.tick(f)
	check(not meter(f,"1,0").open, "snow is not rain")
	f.s.plots = {"0,0":f._plot("wheat",1.0), "0,1":f._plot("wheat",.5), "0,2":f._plot()}
	act(f,"sense","",1,0,18)
	check(not meter(f,"1,0").open and meter(f,"1,0").reading == 1, "maturity threshold")
	f.s.plots["0,1"].growth = 1
	f.clockwork.tick(f)
	check(meter(f,"1,0").open, "threshold crossing")
	f.s.plots["0,1"].growth = .5
	act(f,"sense","",1,0,3)
	check(meter(f,"1,0").reading == 1, "dry sprouts only")
	f._water(0,1)
	f.clockwork.tick(f)
	check(not meter(f,"1,0").open, "wet soil unsets")
	act(f,"sense","",1,0,6)
	check(not meter(f,"1,0").open, "no phantom arrival")
	f.tram.execute(f,["demo","",0,0,0])
	f.clockwork.tick(f)
	check(meter(f,"1,0").open, "train at station")
	f.s.tram.index = 1
	f.clockwork.tick(f)
	check(not meter(f,"1,0").open, "train away")
	act(f,"put","spring",0,4)
	act(f,"put","spring",0,5)
	f.s.clock.cells["0,4"].charge = CW.CAPACITY
	act(f,"sense","",1,0,7 + 9*16)
	check(meter(f,"1,0").reading == 50 and meter(f,"1,0").open, "average installed spring capacity")
	act(f,"sense","",1,0,7 + 10*16)
	check(not meter(f,"1,0").open, "higher spring threshold")
	var rev=f.s.clock.rev
	act(f,"sense","",1,0,256)
	act(f,"sense","",2,0,1)
	check(f.s.clock.rev == rev,"reject malformed program")
	for pins in 256:
		var part = {"1,1":CW._part("sensor",2,pins)}
		check(CW.decode(CW.encode(part)) == part and not CW.condition(pins).is_empty(),"program round trip %d" % pins)
	return true

func _logic():
	var f = fresh(["water","sensor","sensor","mill"])
	act(f,"sense","",1,0,21) # wheat >= 2
	act(f,"sense","",2,0,28) # flour < 2
	f.s.inv.wheat = 8
	f.tick(14)
	check(f.s.inv.wheat == 4 and f.s.inv.flour == 2 and meter(f,"3,0").rpm == 0, "AND control backpressure")
	f.s.inv.flour = 1
	f.tick(2.2)
	check(f.s.inv.wheat == 2 and f.s.inv.flour == 2, "resume on stock consumption")
	var g = fresh(["water","junction","sensor","junction","bell"])
	act(g,"put","elbow",1,1,3)
	act(g,"put","sensor",2,1)
	act(g,"put","elbow",3,1,2)
	act(g,"sense","",2,1,1)
	for scenario in [[8,1,30],[8,3,30],[20,1,0],[20,3,30]]:
		g.s.hour = scenario[0]
		g.s.day = scenario[1]
		g.clockwork.tick(g)
		check(meter(g,"4,0").rpm==scenario[2],"parallel daylight OR rain")
	# An earlier component consumes wheat. The later component's sensor
	# must use the same pre-actuation snapshot, even during a split beat.
	var h = fresh(["water","mill"])
	for x in 3:
		act(h,"put",["water","sensor","bell"][x],x,1)
	act(h,"sense","",1,1,5)
	h.s.inv.wheat=2
	h.tick(2)
	check(h.s.inv.wheat==0 and h.s.clock.cells["2,1"].count==1,"snapshot all gates before work")
	h.tick(.2)
	check(not meter(h,"1,1").open,"visible on the following tick")
	var j = reload_farm(h)
	j.s.inv.wheat=4
	h.s.inv.wheat=4
	h.tick(4.2)
	j.tick(4.2)
	check(same(j.s.clock,h.s.clock),"sensor replication and replay")
	return true
