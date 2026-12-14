extends SceneTree
## Exercises the host write path, persistent shifts, constrained rail routes,
## deterministic seam generation and mobile page widths. Never opens saves.
const District = preload("res://src/district.gd")
const Farm = preload("res://src/farm.gd")
const Story = preload("res://src/story.gd")
class Preview:
	extends RefCounted
	var farm = Farm.new()
	var story = Story.new()
	var ui = preload("res://src/ui.gd").new()
	var body
	var command = []
	func refresh(_keep=true): pass
	func do(op,args): command = [op,args]
	func toast(_msg): pass
	func ask(_msg,fn): fn.call()

var a = Preview.new()
var d = District.new()
var f = a.farm
var checks = 0
var errors = 0
var dest = OS.get_environment("SCREEN")

func _initialize():
	go.call_deferred()

func check(ok,reason):
	checks += 1
	if not ok:
		errors += 1
		printerr("FAILED ",reason)

func act(op,id):
	var args = District._args(f.s,op,id)
	var msg = d.perform(a,args)
	check(d.validate(f.s) and f.validate(f.s) and a.story.valid(f.s),"invalid after %s / %s: %s"%[op,id,msg])
	check(f.s.has("district") and f.s.district.rev==(int(args[2])+1)%District.REV_MOD,"expected change %s/%s: %s"%[op,id,msg])
	return msg

func same(args):
	var before = f.s.duplicate(true)
	var msg = d.perform(a,args)
	check(before==f.s,"unexpected change for %s: %s"%[args,msg])

func start():
	f.start()
	a.story.initialize(f.s)
	f.s.story.seed = 94313
	f.s.bank.wheat = [[1,0,2]]

func setup():
	start()
	var old = f.s.duplicate(true)
	check(d.validate(f.s) and not District._record(f.s).works,"old save")
	check(District.schedule(f.s,"qiao")==["mill","给水轮校时"],"normal morning")
	check(District.schedule(f.s,"qiao","rain")[0]=="home","rain")
	check(old==f.s,"read-only visit")
	for args in [[],["build",1,0,1],["build","station",INF,1],["build","station",0,0.5],["build","station",-1,1],["bad","op",0,1]]:
		same(args)
	for pair in [["build","unknown"],["build","sky"],["visit","qiao"],["train","s"],["train","g"],["descend",""],["pick","0"],["drill","7"],["yield","wheat.102"]]:
		same(District._args(f.s,pair[0],pair[1]))
	var stale = District._args(f.s,"build","station")
	var before = f.s.money
	act("build","station")
	check(f.s.money==before-48 and f.s.inv.wood==9 and f.s.inv.stone==7,"initial project payment")
	check(District.schedule(f.s,"yu")[0]=="station","station changes post route")
	same(stale)
	same(District._args(f.s,"build","station"))
	same(District._args(f.s,"build","garden"))
	for id in f.items: f.s.inv[id] = 20
	f.s.money = 25000
	for id in ["garden","mill","shaft","bakery"]:
		act("build",id)
	f.s.hour = 17.
	check(District.schedule(f.s,"qiao")[0]=="market","last loaf")
	f.s.hour = 9.0

func mine():
	var ledger = f.s.district
	for slot in ["-1","32","9","4."]:
		same(District._args(f.s,"pick",slot))
	for op in [["build","foundry"],["descend",""]]:
		same(District._args(f.s,op[0],op[1]))
	var c = District._exit(f.s,ledger)%8
	var start_energy = f.s.energy
	act("pick",str(c))
	check(f.s.energy==start_energy-4,"pick energy")
	same(District._args(f.s,"pick",str(c)))
	f.s.inv.gear = 0
	same(District._args(f.s,"drill",str(c+8)))
	f.s.inv.gear = 30
	act("drill",str(c+8))
	check(int(ledger.cut)&(1<<(c+16)) and f.s.energy==start_energy-4,"drill second tile")
	act("pick",str(c+24))
	var loaded = JSON.parse_string(JSON.stringify(f.s))
	check(d.validate(loaded) and loaded.district.cut==ledger.cut,"tunnel roundtrip")
	f.s = loaded
	act("descend","")
	check(f.s.district.depth==1 and f.s.district.cut==0,"fresh stratum")
	act("build","foundry")
	same(District._args(f.s,"build","sky"))

func rail():
	var ledger = f.s.district
	for invalid in ["", "s", "gbb", "ab", "y", "gg", "gmby", "gs", "gmbaa", "gmfy", "gmf?"]:
		same(District._args(f.s,"train",invalid))
	var start_ = f.s.inv.duplicate(true)
	act("train","gmb")
	var t = ledger.ticket
	var bill = District._manifest(t)
	check(bill.take=={"carrot":2} and bill.give=={"bread":3},"intermediate ingredients reused")
	check(f.s.inv.carrot==start_.carrot-2 and f.s.inv.wheat==start_.wheat,"paid only outside items")
	same(District._args(f.s,"unload","gmb"))
	same(District._args(f.s,"train","m"))
	for npc in District.BONDS:
		act("visit",npc)
		same(District._args(f.s,"visit",npc))
	var prior = District._args(f.s,"visit","yu")
	f.sleep()
	same(prior)
	same(District._args(f.s,"unload","gmb"))
	for npc in District.BONDS: act("visit",npc)
	f.sleep()
	f.s = JSON.parse_string(JSON.stringify(f.s))
	ledger = f.s.district
	check(d.validate(f.s),"in-transit JSON")
	for npc in District.BONDS:
		act("visit",npc)
		check(f.s.story.people[npc].points==3,"friend progress")
	var before = f.s.money
	act("unload","gmb")
	check(f.s.money>=before+bill.fare and f.s.inv.bread==start_.bread+1,"fare and material yield")
	check(not t.mail and District._ticket(f.s,ledger,"g",0).mail,"future-only effect on fares")
	same(District._args(f.s,"unload","gmb"))
	same(District._args(f.s,"fast","gmbaf"))
	f.s.stats["clock_work"] = 8
	act("fast","gmbaf")
	check(ledger.wound==8 and District._manifest(ledger.ticket).days==1,"wound fast train")
	f.sleep()
	act("unload","gmbaf")
	same(District._args(f.s,"fast","gmbaf"))
	act("heavy","mb")
	var cargo = District._manifest(ledger.ticket)
	check(cargo.take=={"wheat":12,"coal":2} and cargo.give=={"bread":6},"double-deck")
	f.sleep()
	f.sleep()
	act("unload","mb")
	act("build","sky")
	act("train","gmbafy")
	cargo = District._manifest(ledger.ticket)
	check(cargo.take=={"carrot":2} and cargo.give=={"gear":1,"iron":1,"chip":1,"crystal":2},"complete six-stop conversion")
	for i in 3: f.sleep()
	act("unload","gmbafy")

func seeds():
	f.s.bank.wheat = [[1,0,2]]
	same(District._args(f.s,"dry","wheat.101"))
	act("dry","wheat.102")
	same(District._args(f.s,"early","wheat.102"))
	for n in 6: f.sleep()
	same(District._args(f.s,"reap","wheat"))
	f.sleep()
	act("reap","wheat")
	check(f.s.strains.wheat.size()==3 and f.s.strains.wheat[0]==[1,0,0],"one season sample")
	same(District._args(f.s,"reap","wheat"))
	for n in 21: f.sleep()
	act("reap","wheat")
	check(f.s.strains.wheat.size()==12 and f.s.district.varieties.wheat[1]==[1,0,0],"next year seed and perk")
	act("yield","wheat.102")
	for n in 31: f.sleep()
	act("reap","wheat")
	check(f.s.strains.wheat.size()==24 and f.s.strains.wheat[0]==[2,0,2],"three late samples included")
	act("early","wheat.102")
	for n in 12: f.sleep()
	f.s = JSON.parse_string(JSON.stringify(f.s))
	check(d.validate(f.s) and f.validate(f.s) and a.story.valid(f.s),"restored year three")
	act("drill","1")
	act("pick","4")
	act("train","gmbafy")

func malformed():
	for key in f.s.district:
		var copy = f.s.duplicate(true)
		copy.district[key] = null
		check(not d.validate(copy),"null "+key)
	for what in [["cut",1<<31],["cut",-1],["cut",1<<32],["depth",0],["friends",{"qiao":[4,1]}],["varieties",{"wheat":[1,[2,2,0]]}],["seed",{"sample":true}],["trips",0],["wound",0.1]]:
		var copy = f.s.duplicate(true)
		copy.district[what[0]] = what[1]
		check(not d.validate(copy),"invalid state "+str(what))
	for what in [["day",0],["path","s"],["path","gf"],["mail","yes"],["car",4]]:
		var copy = f.s.duplicate(true)
		copy.district.ticket[what[0]] = what[1]
		check(not d.validate(copy),"invalid ticket "+str(what))

func view(title:String):
	a.ui.clear(a.body)
	var old = f.s.duplicate(true)
	d.render(a,"district",a.body)
	a.body.size = Vector2(942,508)
	for i in 4: await process_frame
	var need = a.body.get_combined_minimum_size()
	check(f.s==old,"drawing changed simulation")
	check(need.x<=942,"overflow %s %s"%[title,need])
	if dest:
		print("district ",title,"  ",need)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dest+title+".png")

func _chart_buttons(node):
	if node is District.Chart: return node.controls
	for child in node.get_children():
		var controls = _chart_buttons(child)
		if controls: return controls
	return {}

func _touches():
	a.ui.defer_buttons = true
	d._tab = 0
	d._at = "s"
	await view("interactive")
	var picks = _chart_buttons(a.body)
	check(picks.size()==7,"full map tap targets")
	if picks.size()!=7: return
	picks.g.pressed.emit()
	await process_frame
	await process_frame
	check(d._at=="g","glasshouse chart hit")
	d._tab = 1
	d._route = ""
	await view("connect")
	picks = _chart_buttons(a.body)
	for k in "gmbafy":
		picks[k].pressed.emit()
		await process_frame
		await process_frame
	check(d._route=="gmbafy","six taps assembled a route")
	picks.m.pressed.emit()
	await process_frame
	await process_frame
	check(d._route=="g","tap route to undo")
	District._cmd(a,"train","g","confirm").call()
	check(a.command==["district",District._args(f.s,"train","g")],"confirmed command captures the original quote")

func views():
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(950,520)
	var bg = ColorRect.new()
	bg.color = Color("f9d691")
	bg.size = root.size
	root.add_child(bg)
	a.body = a.ui.v(bg,10)
	a.body.position = Vector2(4,3)
	for state in ["full","new"]:
		if state=="new": start()
		d.reset()
		for i in 5:
			d._tab = i
			await view(state+str(i))
		if state=="full":
			f.s.district.ticket = {}
			f.s.district.seed = {}
			await _touches()
			d._tab = 1
			d._route = "gmbafy"
			d._car = 2
			await view("draft")
			d._tab = 4
			f.s.bank.wheat = [[1,0,2],[0,0,0],[2,2,0],[1,1,1],[0,1,0],[2,0,1],[2,0,2],[0,2,1]]
			await view("sow")
	bg.queue_free()
	await process_frame

func go():
	setup()
	mine()
	rail()
	seeds()
	malformed()
	await views()
	print("District: %d checks, %d failures"%[checks,errors])
	quit(errors)
