extends SceneTree
## godot --path godot --headless --script res://tests/blueprints.gd
const Farm = preload("res://src/farm.gd")
const CW = preload("res://src/clockwork.gd")
const Tram = preload("res://src/tram.gd")
const SHEETS = [
	[[3,3,"water"],[4,3,"small"],[5,3,"large"],[6,3,"press"],[5,2,"bell",3]],
	[[3,3,"water"],[4,3,"sensor",0,60],[5,3,"mill"]],
	[[3,3,"water"],[4,3,"junction"],[5,3,"drum",0,85],[6,3,"saw"],
		[4,4,"elbow",3],[5,4,"drum",0,170],[6,4,"saw"]],
	[[3,3,"wind"],[4,3,"sensor",0,1],[5,3,"speed"],[6,3,"reaper"]],
	[[3,3,"water"],[4,3,"clutch"],[5,3,"spring"],[6,3,"bell"],[5,4,"brake",1],[5,5,"bell",1]],
	[[2,3,"water"],[3,3,"junction"],[4,3,"drum",0,85],[5,3,"speed"],[6,3,"traction"],
		[3,4,"elbow",3],[4,4,"drum",0,170],[5,4,"bell"]]
]
var failed := 0
var checks := 0

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failed += 1
		push_error(label)

func command(f, op, code="", x=0, y=0):
	f.clockwork.execute(f,[op,code,x,y,0,f.clockwork.state(f.s).rev])

func _initialize():
	var path = ProjectSettings.globalize_path("res://").path_join("../docs/v5/blueprints.md").simplify_path()
	var codes := []
	for line in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with("PC5-"):
			codes.append(line.strip_edges())
	check(codes.size() == SHEETS.size(), "Six published blueprints")
	var runs = [_press,_shelf,_saws,_rain,_chimes,_shuttle]
	for i in SHEETS.size():
		var plan := {}
		for p in SHEETS[i]:
			plan["%d,%d" % [p[0],p[1]]] = CW._part(p[2],p[3] if p.size()>3 else 0,p[4] if p.size()>4 else -1)
		if i >= codes.size():
			continue
		var code = codes[i]
		check(CW.decode(code) == plan, "Sheet %d layout" % (i+1))
		var f = Farm.new()
		f.start()
		command(f,"import",code)
		check(f.s.clock.books[0] == plan and f.s.clock.cells.is_empty(), "Import keeps board intact")
		command(f,"load")
		check(CW.encode(f.s.clock.cells) == code and f.validate(f.s), "Load and validate")
		if CW._draft(f.s.clock.cells) == plan:
			runs[i].call(f)
	print("Blueprints: %d checks, %d failures" % [checks,failed])
	quit(1 if failed else 0)

func _press(f):
	f.s.inv.iron = 1
	f.s.inv.copper = 1
	f.s.inv.gear = 0
	f.tick(8)
	check(f.s.clock.cells["5,2"].count == 2 and f.s.inv.gear == 0,"Second chime precedes first gear")
	f.tick(4)
	check(f.s.clock.cells["5,2"].count == 3 and f.s.inv.gear == 1,"Third chime marks a gear")

func _shelf(f):
	f.s.inv.flour = 0
	f.s.inv.wheat = 12
	f.tick(12)
	check(f.s.inv.flour == 4 and f.s.inv.wheat == 4,"Stock stops at four")
	f.s.inv.flour -= 1
	f.tick(4)
	check(f.s.inv.flour == 4 and f.s.inv.wheat == 2,"Restock exactly one")

func _saws(f):
	f.s.inv.wood = 8
	f.s.inv.plank = 0
	for i in range(1,9):
		f.tick(2)
		var cells = f.s.clock.cells
		check(cells["6,3"].count == ceili(i/2.0) and cells["6,4"].count == floori(i/2.0), "Alternating saws at beat %d" % i)
	check(f.s.inv.wood == 0 and f.s.inv.plank == 16,"Saw output")

func _rain(f):
	f.tick(2)
	check(f.s.stats.get("clock_reaper",0) == 0,"No harvest in dry weather")
	f.s.day = 3
	f.tick(2)
	check(f.s.stats.get("clock_reaper",0) == 2,"Rain drives two harvests")

func _chimes(f):
	f.tick(4)
	var charge = f.s.clock.cells["5,3"].charge
	command(f,"toggle","",4,3)
	f.tick(4)
	var cells = f.s.clock.cells
	check(cells["5,3"].charge < charge and not cells["4,3"].engaged,"Discharge after disconnecting")
	check(cells["6,3"].count == 4 and cells["5,5"].count == 2,"Chime ratio holds on stored power")

func _shuttle(f):
	for x in [-6,-2]:
		Tram.execute(f,["add","",x,1,Tram.state(f.s).rev])
	f.tick(2)
	check(f.s.tram.index == 4 and f.s.clock.cells["5,4"].count == 0,"Four tiles to station")
	f.tick(2)
	check(f.s.tram.index == 4 and f.s.clock.traction == 0 and f.s.clock.cells["5,4"].count == 1,"Stop and chime")
	f.tick(2)
	check(f.s.tram.index == 0 and f.s.tram.laps == 1,"Return to origin")
