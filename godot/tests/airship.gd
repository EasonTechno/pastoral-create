extends SceneTree
const Boat=preload("res://src/airship.gd")
const Farm=preload("res://src/farm.gd")
const UI=preload("res://src/ui.gd")
var farm=Farm.new()
var ui=UI.new()
var ship=Boat.new()
var body=VBoxContainer.new()
var checks:=0
var issues:=0
var shots:=OS.get_environment("AIRSHIP_SCREEN")

func _initialize():_run.call_deferred()

func check(ok,message):
	checks+=1
	if not ok:
		issues+=1
		if issues<16:push_error(str(message))

func refresh(_keep:=false):
	ui.clear(body)
	ship.render(self,"airship",body)

func do(_op,args):
	ship.perform(self,args)
	refresh()

func _snap(tab:int,name_:String):
	ship._tab=tab
	body.size=Vector2(944,510)
	refresh()
	for i in 4:await process_frame
	var minimum:=body.get_combined_minimum_size()
	check(minimum.x<=944 and minimum.y<=530,"panel overflow "+name_+" "+str(minimum))
	if shots:
		print(name_," ",minimum)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().get_region(Rect2i(0,0,944,510)).save_png(shots+name_+".png")

func reject(args):
	var before=farm.s.duplicate(true)
	ship.perform(self,args)
	check(farm.s==before,"unsafe command "+str(args))

func act(op,id=""):
	var rev=int(Boat.state(farm.s).rev)
	var args=[op,id,rev,int(farm.s.day)%Boat.REV]
	var result=ship.perform(self,args)
	check(Boat.state(farm.s).rev==(rev+1)%Boat.REV,"unexpected rejection "+str(args)+" "+result)
	check(farm.validate(farm.s),"farm rejected state")
	check(ship.validate(farm.s),"ship rejected state")
	check(ship.validate(JSON.parse_string(JSON.stringify(farm.s))),"JSON round trip")
	reject(args)

func _run():
	root.size=Vector2i(1280,720)
	root.add_child(body)
	farm.start()
	var initial=farm.s.duplicate(true)
	check(ship.validate(initial),"old save")
	await _snap(0,"yard")
	await _snap(1,"route")
	await _snap(2,"manual")
	check(initial==farm.s,"viewing changed farm")
	for args in [[],["dock","",0,1],["launch","0",0,1],["fit","2p",0,1],["fit","4e",0,1],["fit","0?",0,1],["fit","0d",-1,1],["launch","5",0,1],["fit","0d",0,2],["fit","0d",INF,1],["fly","0",0,1]]:
		reject(args)
	act("fit","0d")
	check(farm.s.inv==initial.inv,"free spare")
	var stats=Boat.profile(farm.s.airship.deck)
	check(stats.drill==1 and stats.weight==21,"drill and mass")
	act("reset")
	for id in ["glass","plank","cotton","copper","iron","crystal","coal","wood","gear","juice","stew","bread","wheat"]:
		farm.s.inv[id]=90
	farm.s.stats["clock_work"]=16
	farm.s.district={"works":{"sky":1}}
	act("launch","0")
	check(farm.s.inv.wheat==87 and farm.s.airship.wound==12,"payment")
	check(Boat._replay(farm.s.airship.trip,Boat.profile(Boat.ORIGINAL)).power==14,"tower and wind")
	reject(["fit","0d",farm.s.airship.rev,1])
	reject(["fly","2",farm.s.airship.rev,1])
	reject(["dock","",farm.s.airship.rev,1])
	act("fly","1")
	await _snap(1,"flight")
	act("fly","1")
	act("fly","0")
	reject(["fly","0",farm.s.airship.rev,1])
	await _snap(1,"arrival")
	var harvest=farm.s.inv.seed_berry
	act("dock")
	check(farm.s.inv.seed_berry>=harvest+4,"greenhouse harvest")
	for key in ["2p","8e","0d","9h"]:act("fit",key)
	check(farm.s.inv.glass==86 and farm.s.inv.crystal==89 and farm.s.inv.gear==89,"materials")
	var supplies=farm.s.inv.duplicate(true)
	act("fit","8.")
	act("fit","8e")
	check(supplies==farm.s.inv,"refit charged twice")
	var deck=farm.s.airship.deck
	check(deck=="dlpg..eseh","assembly "+deck)
	var profile=Boat.profile(deck)
	check(profile.thrust==22 and not Boat._gate(farm.s.airship,profile,1),"power routing")
	check(Boat.profile("....e....e").moment==12,"moment")
	check(Boat.profile("eeeee.....").weight>Boat.profile("eeeee.....").lift,"overweight")
	check(Boat.profile(".....sdh..").rig==1 and Boat.profile(".....sdh..").drill==2,"adjacency")
	ship._slot=2
	ship._module="p"
	await _snap(0,"built")
	for zone in range(1,6):
		farm.s.day+=1
		act("launch",str(zone))
		act("fly","2")
		act("fly","3")
		if zone==5:
			reject(["fly","2",farm.s.airship.rev,farm.s.day])
			await _snap(1,"final")
		for i in Boat.PORT[zone][2]-2:act("fly","0")
		act("dock")
	check(farm.s.inv.get("rocket",0)==1 and farm.s.stats.airship==6,"world link")
	check(farm.s.airship.wound==16,"work consumed once")
	check(farm.s.airship.wins==[1,1,1,1,1,1],"every port reached")
	ui.reduced=true
	await _snap(2,"album")
	act("launch","5")
	for i in 6:act("fly","0")
	act("dock")
	check(farm.s.inv.get("rocket",0)==1,"duplicate reward")
	for field in ["deck","stock","rev","wound","wins","trip","last"]:
		var invalid=farm.s.duplicate(true)
		invalid.airship[field]=null
		check(not ship.validate(invalid),"malformed "+field)
	for path in ["999999","111","222222","---","01234567"]:
		var invalid=farm.s.duplicate(true)
		invalid.airship.last.path=path
		check(not ship.validate(invalid),"malformed course")
	print("Airship: %d checks, %d failures"%[checks,issues])
	quit(1 if issues else 0)
