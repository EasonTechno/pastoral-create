extends SceneTree
const Atlas=preload("res://src/cosmos.gd")
const Farm=preload("res://src/farm.gd")
const UI=preload("res://src/ui.gd")
var cosmos=Atlas.new()
var ui=UI.new()
var body=VBoxContainer.new()
var farm=Farm.new()
var page="cosmos"
var shots=OS.get_environment("COSMOS_SCREEN")
var checks:=0
var issues:=0

func _initialize():start.call_deferred()

func check(ok,reason:String):
	checks+=1
	if not ok:
		issues+=1
		if issues<16:push_error(reason)

func do(op,args):
	if op=="cosmos":Atlas.execute(farm,args)
	refresh()

func refresh(_keep:=true):
	ui.clear(body)
	cosmos.render(self,page,body)

func snap(tab:int,name_:String):
	cosmos._tab=tab
	body.size=Vector2(944,510)
	refresh()
	for i in 4:await process_frame
	var span=body.get_combined_minimum_size()
	check(span.x<=944 and span.y<=520,"panel overflow "+name_+" "+str(span))
	if shots:
		print(name_," ",span)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().get_region(Rect2i(0,0,944,510)).save_png(shots+name_+".png")

func reject(args):
	var before=farm.s.duplicate(true)
	Atlas.execute(farm,args)
	check(farm.s==before,"unsafe command "+str(args))

func rev()->int:return int(Atlas.state(farm.s).rev)

func act(op:String,z:=0,n:=0):
	var args=[op,z,n,rev()]
	var msg=Atlas.execute(farm,args)
	check(rev()==(args[3]+1)%Atlas.REV,"rejected "+str(args)+" "+msg)
	check(Atlas.valid(farm.s),"invalid cosmos after "+str(args))
	check(Atlas.valid(JSON.parse_string(JSON.stringify(farm.s))),"JSON rejected "+str(args))
	check(farm.validate(farm.s),"farm rejected "+str(args))
	reject(args)

func shifts(amount:int):
	for j in amount:
		for i in Atlas.PERIOD:Atlas.tick(farm)
		check(Atlas.valid(farm.s),"invalid shift")

func stock():
	for id in ["glass","bread","plank","carrot","wool","cotton","plate","chip","iron","crystal","coal","wood","copper","gear","juice","stew","wheat","rocket","potato","stone"]:
		farm.s.inv[id]=900

func initial():
	farm.start()
	var old=farm.s.duplicate(true)
	await snap(0,"start")
	shifts(3)
	check(old==farm.s,"opening star map changed old save")
	for cmd in [[],["found",true,0,0],["found",0,1,0],["found",1,0,0],["found",0,0,1],["found",0,0,INF],["found",.1,0,0],["bad",0,0,0],["build",0,1,0],["era",0,0,0]]:
		reject(cmd)
	act("found")
	check(farm.s.inv.wood==10 and farm.s.inv.copper==2 and farm.s.inv.bread==1,"first port costs")
	check(farm.s.stats.colony==1,"settlement hook")
	for cmd in ["found","build","mod","route","barter","supply","order","charter","era","law","pause","stop","invalid"]:
		reject([cmd,0,0,rev()])
		reject([cmd,-1,0,rev()])
		reject([cmd,0,-1,rev()])
		reject([cmd,0,28,rev()])
		reject([cmd,0,0,INF])
	var d=farm.s.cosmos
	check(d.cycle==0 and d.phase==0,"bad initial phase")
	var t=d.towns[0]
	for i in 59:Atlas.tick(farm)
	check(t.stock==[8,4,0,0],"premature work")
	Atlas.tick(farm)
	check(t.stock==[12,5,0,0] and t.growth==1,"production or hunger")
	farm.s=JSON.parse_string(JSON.stringify(farm.s))
	shifts(3)
	check(farm.s.cosmos.towns[0].pop==5,"growth after reload")
	await snap(4,"letter")
	act("charter",0,1)
	reject(["charter",0,0,rev()])
	act("law",0,2)
	act("route",0,24)
	var money=farm.s.money
	shifts(2)
	check(farm.s.money-money==10 and farm.s.stats.star_trade==1 and farm.s.cosmos.freight==1,"household trade")
	act("stop")
	stock()
	act("found",1)
	act("route",0,4)
	var receiver=farm.s.cosmos.towns[1]
	shifts(2)
	check(receiver.stock[0]==15,"interplanetary trade")
	act("stop")
	act("build",0,2)
	act("pause",0,2)
	var gears=farm.s.cosmos.towns[0].stock[2]
	shifts(1)
	check(farm.s.cosmos.towns[0].stock[2]==gears,"paused factory consumed material")
	act("pause",0,2)
	shifts(1)
	check(farm.s.cosmos.towns[0].stock[2]>gears,"resume production")
	act("supply",1,3)
	check(receiver.stock[2]==5,"industrial freight input")
	act("supply",1,0)
	var bread=farm.s.inv.bread
	var copper=farm.s.inv.copper
	act("barter",1,0)
	check(farm.s.inv.bread==bread+1 and farm.s.inv.copper==copper+1,"local specialty")
	var discount=Atlas._refit(farm.s,farm.s.cosmos,0)
	farm.s.stats.works_produce=1
	check(Atlas._refit(farm.s,farm.s.cosmos,0).gear==discount.gear-1 and Atlas.MOD[0][3][0].gear==2,"workshop discount")
	var profile=Atlas._ship(farm.s,farm.s.cosmos)
	farm.s.airship={"deck":".........."}
	check(profile==[1,3,1] and Atlas._ship(farm.s,farm.s.cosmos)==[0,2,0],"ship plan")
	farm.s.erase("airship")
	farm.s.stats.neighbor_cosmos=1
	var rate=Atlas._rates(farm.s,farm.s.cosmos,receiver,1,profile)
	check(rate[0]==4,"neighborhood food")
	farm.s.stats.erase("neighbor_cosmos")
	var sample={"pop":17,"stock":[0,40,8,1],"growth":0,"halt":0,"build":[0,1,1,1,3]}
	Atlas._work(sample,[1,4,2,2,5])
	check(sample.stock==[1,40,8,1],"no rations should idle industry")
	sample.stock=[110,4,2,2]
	Atlas._work(sample,[2,4,3,2,5])
	check(sample.stock==[107,2,1,4],"assembly chain accounting")

func establish(z:int):
	act("found",z)
	for b in [0,0,1,1,2,4,4]:act("build",z,b)
	if z%2:act("build",z,3)
	act("route",z,24)

func endgame():
	farm.start()
	cosmos.reset()
	stock()
	# Use only the same API as the host. No manually granted local stock,
	# population, charters, freight counters or geographical unlock flags.
	for z in 3:establish(z)
	var d=farm.s.cosmos
	for z in [3,4,5]:reject(["found",z,0,rev()])
	for n in 3:act("mod",0,n)
	shifts(7)
	for z in 3:act("charter",z,z%2)
	await snap(5,"project")
	act("era",0,0)
	reject(["found",5,0,rev()])
	for z in [3,4]:establish(z)
	shifts(11)
	for z in [3,4]:act("charter",z,z%2)
	act("era",0,1)
	establish(5)
	shifts(22)
	act("charter",5,1)
	for i in 3:act("mod",0,i)
	act("build",0,3)
	check(Atlas._totals(d).pop>=66,"population goal")
	await snap(0,"map")
	await snap(1,"city")
	for i in range(1,6):
		cosmos._zone=i
		await snap(1,"city"+str(i))
	cosmos._zone=0
	await snap(2,"routes")
	cosmos._sub=1
	await snap(2,"supply")
	cosmos._sub=2
	await snap(2,"barter")
	cosmos._sub=3
	await snap(2,"order")
	await snap(3,"craft")
	await snap(4,"council")
	await snap(5,"finish")
	act("era",0,2)
	check(d.era==3 and farm.s.stats.star_age==3 and farm.s.stats.colony==6,"civilization reached")
	check(farm.s.inv.rocket==899,"starship consumed")
	var control=Farm.new()
	control.s=farm.s.duplicate(true)
	control.s.erase("cosmos")
	var target="-2,2"
	var growth=farm.s.plots[target].growth
	control.tick(.2)
	farm.tick(.2)
	check(is_equal_approx(farm.s.plots[target].growth-growth,1.25*(control.s.plots[target].growth-growth)),"star wheel crop bonus")
	reject(["era",0,2,rev()])
	ui.reduced=true
	await snap(5,"complete")
	await snap(1,"fixed")
	check(farm.validate(farm.s) and Atlas.valid(JSON.parse_string(JSON.stringify(farm.s))),"endgame save")

func orders():
	farm.start()
	stock()
	act("found")
	var d=farm.s.cosmos
	var t=d.towns[0]
	reject(["order",0,5,rev()])
	farm.s.inv.carrot=0
	reject(["order",0,0,rev()])
	farm.s.inv.carrot=4
	for i in 6:
		var q=Atlas.ORDERS[i]
		check(Atlas._order_id(d,0)==i,"wrong contract rotation")
		match i:
			1:act("supply",0,2)
			2,5:
				for n in 2:act("supply",0,3)
			3:act("supply",0,4)
		var before=farm.s.duplicate(true)
		act("order",0,i)
		check(t.stock[q[3]]==before.cosmos.towns[0].stock[q[3]]-q[4],"local contract payment")
		for id in q[2]:check(farm.s.inv[id]==before.inv[id]-q[2][id],"farm contract payment")
		check(farm.s.inv[q[5]]==before.inv.get(q[5],0)+q[6],"contract reward")
		check(farm.s.stats.star_order==i+1,"contract hook")
		reject(["order",0,i,rev()])
		shifts(8)
		reject(["order",0,i,rev()])
	check(Atlas._order_id(d,0)==0,"contract did not wrap")

func farm_steps():
	farm.start()
	stock()
	act("found")
	var d=farm.s.cosmos
	var t=d.towns[0]
	farm.tick(11.8)
	check(d.phase==59 and d.cycle==0,"wrong farm step cadence")
	farm.tick(.2)
	check(d.cycle==1 and d.phase==0,"production unattached to farm")
	act("route",0,24)
	farm.tick(24.)
	check(t.sent==1 and t.last==[3,6,0,3,3],"first delivery ticket")
	farm.sleep()
	check(d.cycle==3,"sleep advanced shipments")
	farm.s=JSON.parse_string(JSON.stringify(farm.s))
	farm.tick(24.)
	check(farm.s.cosmos.towns[0].sent==2,"save/reload interrupted trade")
	check(farm.validate(farm.s),"network-compatible state")
	farm.s.cosmos.rev=Atlas.REV-1
	act("stop")
	check(rev()==0,"revision wrap")
	farm.s.money=Atlas.MAXIMUM
	act("route",0,24)
	farm.tick(36.)
	check(farm.s.cosmos.freight==2,"wallet overflow consumed goods")
	farm.s.money=100
	farm.tick(12.)
	check(farm.s.cosmos.freight==3,"delivery retry")
	var before=farm.s.cosmos.towns[0].stock[0]
	act("stop")
	check(farm.s.cosmos.towns[0].stock[0]==before,"stop duplicated cargo")

func ask(_message,command):
	command.call()

func click(where:Vector2):
	for pressed in [true,false]:
		var event=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=where
		event.global_position=where
		event.pressed=pressed
		root.push_input(event,true)
		await process_frame
	for i in 3:await process_frame

func choose(label:String):
	for button in body.find_children("*","Button",true,false):
		if button.text==label:
			await click(button.get_global_rect().get_center())
			return
	check(false,"missing button "+label)

func point(local:Vector2):
	for node in body.find_children("*","Control",true,false):
		if node is Atlas.ATLAS:
			await click(node.get_global_rect().position+local)
			return
	check(false,"missing atlas")

func controls():
	farm.start()
	cosmos.reset()
	ui.defer_buttons=true
	stock()
	await snap(0,"interactive")
	for z in [1,2,3,4,5,0]:
		await point(Atlas.ATLAS.POS[z])
		check(cosmos._zone==z,"planet hit box %d"%z)
	await choose("在麦灯星建港")
	check(farm.s.has("cosmos"),"settle button")
	if not farm.s.has("cosmos"):return
	await choose("营建")
	await point(Atlas.ATLAS.SITES[2])
	check(cosmos._lot==2,"foundry hit box")
	await choose("开工")
	check(farm.s.cosmos.towns[0].build[2]==1,"build button")
	await choose("船坞")
	await point(Vector2(368,250))
	check(cosmos._module==2,"greenhouse module hit box")
	await choose("全舰队改装")
	check(farm.s.cosmos.mods[2]==1,"refit button")
	shifts(4)
	await choose("议会")
	await choose("守住麦田  ·  每班粮食 +2")
	check(farm.s.cosmos.towns[0].charter==1,"charter confirmation")
	await choose("商路")
	await choose("矿砂")
	await choose("开通自动航线")
	check(farm.s.cosmos.towns[0].route==[6,1,2],"manifest buttons")
	await choose("停航")
	check(not farm.s.cosmos.towns[0].route,"route stop")
	ui.defer_buttons=false
	cosmos.reset()

func malformed():
	for field in farm.s.cosmos:
		for bad in [null,-1,INF,false,[],{},.5]:
			var fake=farm.s.duplicate(true)
			fake.cosmos[field]=bad
			check(not Atlas.valid(fake),"bad global "+field+" "+str(bad))
	for field in farm.s.cosmos.towns[0]:
		for bad in [null,-1,INF,false,{},.5]:
			var fake=farm.s.duplicate(true)
			fake.cosmos.towns[0][field]=bad
			check(not Atlas.valid(fake),"bad town "+field+" "+str(bad))
	for route in [[0,1,2],[6,0,0],[7,0,1],[1,9,3],[4,0,8],[1,null,1]]:
		var fake=farm.s.duplicate(true)
		fake.cosmos.towns[0].route=route
		check(not Atlas.valid(fake),"bad route "+str(route))
	var missing=farm.s.duplicate(true)
	missing.cosmos.towns[1]={}
	check(not Atlas.valid(missing),"missing port at era three")
	var broken=farm.s.duplicate(true)
	broken.cosmos.freight+=1
	check(not Atlas.valid(broken),"mismatched freight")

func start():
	root.size=Vector2i(1280,720)
	root.add_child(body)
	await controls()
	orders()
	farm_steps()
	await initial()
	await endgame()
	malformed()
	print("Cosmos: %d checks, %d failures"%[checks,issues])
	quit(1 if issues else 0)
