extends SceneTree
## Observable mechanical achievements, speed integration and field operation.
const Farm = preload("res://src/farm.gd")
const Tram = preload("res://src/tram.gd")
const Gallery = preload("res://src/inventions.gd")
var checks := 0
var failed := 0

func _initialize():
	for test in [_trips, _reversal, _carriages, _edits, _validation, _badges, _workshop]:
		var before := failed
		if test.call() != true:
			failed += 1
		print("PASS " if before == failed else "FAIL ",test.get_method())
	print("Rail & gallery: %d checks · %d failures" % [checks,failed])
	quit(1 if failed else 0)

func check(ok: bool, message: String):
	checks += 1
	if not ok:
		push_error(message)
		failed += 1

func clock(f, op, id="", x=0, y=0, value=0):
	return f.clockwork.execute(f, [op,id,x,y,value,f.clockwork.state(f.s).rev])

func rail(f, op, id="", x=0, z=0):
	return Tram.execute(f,[op,id,x,z,Tram.state(f.s).rev])

func fresh(parts: Array = []):
	var f = Farm.new()
	f.start()
	for x in parts.size():
		clock(f,"put",parts[x],x)
	return f

func line(f):
	rail(f,"add","",-6,1)
	rail(f,"add","",-2,1)

func position(d):
	return float(d.index) + (Tram.next(d) - int(d.index)) * float(d.phase) / 150.0

func _trips():
	var f = fresh(["water","reverse","traction"])
	line(f)
	f.tick(2)
	check(f.s.clock.traction == -30 and f.s.tram.index == 2 and f.s.tram.laps == 0, "negative motor starts inward")
	f.tick(2)
	check(f.s.tram.index == 4 and f.s.tram.step == -1 and f.s.tram.laps == 0, "arrive far end")
	rail(f, "toggle")
	var parked = f.s.tram.duplicate(true)
	f.tick(10)
	check(parked == f.s.tram, "parking brake")
	rail(f,"toggle")
	f.tick(4)
	check(f.s.tram.laps == 1 and f.s.tram.index == 0 and f.s.tram.worked >= 6, "one complete out and back")
	check(Gallery.awards(f)[7], "rail badge")
	var g = fresh(["water","brake","brake","brake","brake","brake","traction"])
	line(g)
	g.tick(16)
	check(g.s.clock.traction == .9375 and position(g.s.tram) == .5,"sub-rpm movement")
	var h = fresh()
	h.s = JSON.parse_string(JSON.stringify(g.s, "", true, true))
	check(h.validate(h.s), "fractional rpm reload")
	h.tick(16)
	check(h.s.tram.index == 1 and h.s.tram.phase == 0, "precise arrival")
	return true

func _reversal():
	var f = fresh(["water","shaft","traction"])
	line(f)
	f.tick(.4)
	check(position(f.s.tram) == .4, "advance into span")
	clock(f,"put","reverse",1)
	f.tick(.2)
	check(is_equal_approx(position(f.s.tram),.2) and f.s.tram.worked == 0, "reverse in place")
	f.tick(.2)
	check(f.s.tram.index == 0 and f.s.tram.laps == 0, "early return never counts as a lap")
	check(f.s.plots["-5,1"].growth == 1 and f.s.plots["-6,1"].growth == 0, "only service tiles actually reached")
	f.tick(3.6)
	clock(f,"put","shaft",1)
	f.tick(3.6)
	check(f.s.tram.laps == 0, "reversing just before the terminal")
	f.tick(8)
	check(f.s.tram.laps == 1, "normal round trip after multiple reversals")
	rail(f,"back")
	f.tick(3.2)
	rail(f,"back")
	check(Tram.valid(f.s) and f.s.tram.index == 2 and f.s.tram.step == -1, "shortening resets partial edge")
	return true

func _carriages():
	var f = fresh(["water","traction"])
	f.expand_farm()
	rail(f,"add","",-4,8)
	rail(f,"add","",-1,8)
	rail(f,"job","reap")
	rail(f,"job","seed")
	rail(f,"job","music")
	rail(f,"job","reap")
	check(f.s.tram.jobs == ["water","seed","music"], "three-car capacity and service order")
	f.tick(1)
	var bed=f.s.plots["-3,8"]
	check(bed.id == "wheat" and bed.wet == 80 and f.s.inv.seed_wheat == 15, "sowing preserves freshly watered soil")
	check(f.s.stats.rail_chime == 1 and f.s.tram.worked == 2,"music chimes but does not inflate work")
	f.s.inv.rocket=1
	f.travel(1)
	var index=f.s.tram.index
	f.tick(3)
	check(f.s.tram.index == index and Tram.speed(f.s) == 0,"rail stays home")
	f.travel(0)
	f.tick(1)
	check(f.s.tram.index == 2, "rail resumes on return")
	var g = fresh(["water","traction"])
	line(g)
	g.s.inv.wheat = Tram.LIMIT-80
	g.crops.wheat["yield"] = 100
	g.tick(1)
	check(g.s.plots["-5,1"].growth == 1 and g.validate(g.s), "modded yield cannot overflow stock")
	return true

func _edits():
	var f = fresh()
	rail(f,"add","",-15,-3)
	for y in 4:
		if y>0: rail(f,"add","",7 if y%2 else -15,y-3)
		rail(f,"add","",-15 if y%2 else 7,y-3)
	check(f.s.tram.route.size() == 92 and Tram.valid(f.s), "continuous serpentine")
	rail(f,"add","",-15,5)
	rail(f,"add","",8,1)
	check(f.s.tram.route.size() == 92, "oversize or off-map edit is atomic")
	rail(f,"add","",-15,4)
	check(f.s.tram.route.size()==96, "maximum rail")
	var snapshot=f.s.tram.duplicate(true)
	Tram.execute(f,["erase","",0,0,0])
	check(snapshot==f.s.tram, "stale guest edit rejected")
	rail(f,"erase")
	check(f.s.tram.route.is_empty() and Tram.valid(f.s), "clear line")
	rail(f,"demo")
	check(Tram.valid(f.s) and f.s.tram.route.size()>20, "example is contiguous")
	return true

func _validation():
	var f = fresh(["water","traction"])
	line(f)
	for field in Tram.BLANK:
		var s=f.s.duplicate(true)
		s.tram[field]=null
		check(not f.validate(s), "malformed rail field " + field)
	for plan in [["0"],["0,0","0,2"],["0,0","0,0"],["7,1","8,1"],["-15,1","-16,1"],[5]]:
		var s=f.s.duplicate(true)
		s.tram.route=plan
		check(not Tram.valid(s), "reject bad coordinate or disconnected rail")
	for phase in [150, -1, NAN, INF, "0"]:
		var s=f.s.duplicate(true)
		s.tram.phase=phase
		check(not Tram.valid(s), "reject rail phase outside interval")
	return true

func _badges():
	var f = fresh()
	check(not Gallery.awards(f).has(true), "blank desk wins no awards")
	clock(f,"demo")
	f.s.inv.wheat=8
	f.tick(10)
	check(Gallery.awards(f)[0] and Gallery.awards(f)[5],"working bakery")
	var old=f.s.money
	Gallery.claim(f,5)
	Gallery.claim(f,5)
	check(f.s.money == old+125 and f.s.stats.invention_5 == 1,"one reward per badge")
	clock(f,"demo","",0,0,1)
	f.tick(4)
	check(Gallery.awards(f)[8],"three farm tools run together")
	clock(f,"demo","",0,0,2)
	f.tick(8)
	check(Gallery.awards(f)[6],"polyphonic score")
	var g=fresh(["water","junction","reverse","bell"])
	clock(g,"put","bell",1,1,1)
	g.tick(2)
	check(Gallery.awards(g)[2],"opposed motion")
	var h=fresh(["water","speed","speed","bell"])
	h.tick(1)
	check(Gallery.awards(h)[3],"120 rpm")
	var j=fresh(["water","clutch","spring","bell"])
	j.tick(2)
	clock(j,"toggle","",1)
	j.tick(1)
	check(Gallery.awards(j)[4],"spring-only transmission")
	return true

func _workshop():
	var f=fresh(["steam","brake","press"])
	f.s.inv.iron=2
	f.tick(12)
	check(not Gallery.awards(f)[1],"steam not eligible for water-only badge")
	clock(f,"put","water")
	f.tick(.2)
	check(not Gallery.awards(f)[1],"cannot reuse production count from previous design")
	f.tick(12)
	check(Gallery.awards(f)[1],"water-only press")
	var g=fresh(["steam","junction","junction","mill"])
	clock(g,"put","press",1,1,1)
	clock(g,"put","oven",2,1,1)
	g.s.inv.iron=3
	g.s.inv.wheat=8
	g.tick(14)
	check(Gallery.awards(g)[9],"compact all-in-one manufacturing")
	return true
