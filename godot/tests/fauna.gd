extends SceneTree
const Life=preload("res://src/fauna.gd")
const Farm=preload("res://src/farm.gd")
const UI=preload("res://src/ui.gd")
var field=Life.new()
var ui=UI.new()
var body=VBoxContainer.new()
var farm=Farm.new()
var page="fauna"
var shots=OS.get_environment("FAUNA_SCREEN")
var checks=0
var issues=0

func _initialize():start.call_deferred()
func check(ok,reason):
	checks+=1
	if not ok:
		issues+=1
		if issues<21:push_error(reason)

func do(op,args):
	if op=="fauna":Life.execute(farm,args)
	refresh()

func toast(_msg):pass

func refresh(_keep=true):
	ui.clear(body)
	field.render(self,page,body)

func snap(tab,i,label):
	field._tab=tab
	if tab<3:field._at[tab]=i
	body.size=Vector2(944,510)
	refresh()
	for _frame in 4:await process_frame
	var span=body.get_combined_minimum_size()
	check(span.x<=944 and span.y<=510,"panel overflow "+label+" "+str(span))
	if shots:
		print(label," ",span)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().get_region(Rect2i(0,0,944,510)).save_png(shots+label+".png")

func reject(args):
	var before=farm.s.duplicate(true)
	Life.execute(farm,args)
	check(farm.s==before,"unsafe command "+str(args))

func act(op,i,opt=0,value=0):
	var args=Life.args_for(farm.s,op,i,opt,value)
	var result=Life.execute(farm,args)
	check(Life.state(farm.s).rev==(args[4]+1)%Life.REV,"rejected "+str(args)+" "+result)
	check(Life.valid(farm.s),"corrupt after "+str(args))
	reject(args)

func reload_game():
	var s=JSON.parse_string(JSON.stringify(farm.s))
	check(Life.valid(s),"JSON round-trip failure")
	check(farm.validate(s),"Farm validation failure")
	farm.s=s

func click(prefix):
	for button in body.find_children("*","Button",true,false):
		if button.text.begins_with(prefix) and not button.disabled:
			button.pressed.emit()
			await process_frame
			await process_frame
			return true
	check(false,"missing enabled button "+prefix)
	return false

func controls():
	farm.start()
	field.reset()
	ui.defer_buttons=true
	body.size=Vector2(944,510)
	refresh()
	await process_frame
	await click("领养荷兰乳牛")
	await click("照护")
	await click("混合粮")
	await click("取走牛奶")
	check(farm.s.inv.get("milk",0)==3,"button feed or collection failed")
	await click("寻踪")
	var q=Life.track(farm.s.day,24)
	await click(Life.TRACE[(q[0]+1)%4])
	check(field._steps.is_empty() and farm.s.fauna.wild.is_empty(),"wrong cue accepted")
	for k in q:await click(Life.TRACE[k])
	check(farm.s.fauna.wild.has("24"),"button tracking failed")
	await click("垂钓")
	await click("小虾")
	check(field._bait==1,"lure selector")
	await click("稳钓")
	check(farm.s.fauna.school.has("0"),"button catch failed")
	await click("在潮汐馆展出")
	await click("潮汐馆")
	check(farm.s.fauna.tank==[0] and field._tab==3,"gallery controls")
	await click("收回")
	await click("垂钓")
	var lens
	for c in body.find_children("*","Control",true,false):
		if c is Life.Lens:lens=c
	if lens:
		lens.hand=Life.target(farm.s.fauna,0,farm.s.day)
		lens.get_child(0).pressed.emit()
		lens.get_child(0).pressed.emit()
		await process_frame
		await process_frame
		check(farm.s.fauna.school["0"][0]==2,"touch release must produce one catch")
	else:check(false,"missing lens")
	for tab in 3:
		field._map=true
		await snap(tab,[0,24,0][tab],"map%d"%tab)
		field._map=false
	field._map=true
	refresh()
	await click("后八种")
	check(field._at[2]==8 and not field._map,"jump to next set")
	field.reset()
	ui.defer_buttons=false

func initial():
	farm.start()
	var old=farm.s.duplicate(true)
	await snap(0,0,"adoption")
	await snap(1,24,"forest")
	await snap(2,112,"locked")
	await snap(3,0,"closed")
	Life.tick(farm)
	check(old==farm.s,"reading a journal changed a legacy save")
	var ids={}
	check(Life.BEASTS.size()>=60 and Life.FISH.size()>=120,"content target")
	for i in Life.BEASTS.size()+Life.FISH.size():
		var q=Life.BEASTS[i] if i<64 else Life.FISH[i-64]
		check(not ids.has(q[0]) and q[-1].length()>8,"duplicate or incomplete species "+q[0])
		ids[q[0]]=true
		field.requested=i
		field.reset()
		check(field._at[field._tab]==(i if i<64 else i-64) and field.requested==-1,"deep link "+q[0])
		if i<64:
			check(farm.items.has(q[4]) and farm.items.has(q[5]),"missing food / output "+q[0])
		else:check(q[5] in range(4) and q[6] in range(4) and q[7] in range(4) and q[8]>0,"bad fishing behavior")
	for a in [[],{},["unknown",0,0,0,0,1],["adopt",true,0,0,0,1],["cast",0,0,INF,0,1],["cast",0,0,-1,0,1],["cast",0,0,.5,0,1],["show",128,0,0,0,1]]:
		reject(a)
	for op in ["adopt","brush","collect","feed","birth","show","track","trail","cast","slow"]:
		for k in range(1,6):
			var bad=Life.args_for(farm.s,op,0)
			bad[k]=1000000
			reject(bad)
	reject(Life.args_for(farm.s,"slow",64))
	reject(Life.args_for(farm.s,"track",24,0,105))
	reject(Life.args_for(farm.s,"birth",0))

func ranch():
	farm.s.money=30000
	for i in 24:
		var b=Life.BEASTS[i]
		var old=farm.s.money
		var level=farm.s.level
		act("adopt",i)
		check(farm.s.money==old-b[6]+40*(farm.s.level-level)+(40+(i+1)/2 if (i+1)%8==0 else 0),"adoption price "+b[0])
		act("brush",i)
		farm.s.inv[b[4]]=10
		act("feed",i)
		check(farm.s.inv[b[4]]==9,"feed quantity "+b[0])
		var qty=farm.s.fauna.stock[str(i)][5]
		check(qty==2+int(b[7]==Life.watch(farm.s)),"milk production "+b[0])
		var output=farm.s.inv.get(b[5],0)
		act("collect",i)
		check(farm.s.inv[b[5]]==output+qty,"collection "+b[0])
		for op in ["adopt","brush","feed","collect","birth"]:reject(Life.args_for(farm.s,op,i))
		if i==0:await snap(0,0,"fed")
	reload_game()
	farm.s.day+=1
	Life.tick(farm)
	for i in 24:
		var b=Life.BEASTS[i]
		farm.s.inv[b[4]]=8
		act("brush",i)
		act("feed",i,1)
		if i==3:await snap(0,i,"ranch")
		act("birth",i)
		check(farm.s.fauna.stock[str(i)][0]==2,"birth "+b[0])
		if farm.s.fauna.graze!=i:act("graze",i)
		check(farm.s.fauna.graze==i,"graze "+b[0])
	reload_game()

func wildlife():
	for i in range(24,64):
		var b=Life.BEASTS[i]
		var trail=Life.track(farm.s.day,i)
		reject(Life.args_for(farm.s,"track",i,0,Life.encode(trail)+1))
		reject(Life.args_for(farm.s,"trail",i))
		farm.s.energy=100
		act("track",i,0,Life.encode(trail))
		reject(Life.args_for(farm.s,"track",i,0,Life.encode(trail)))
		farm.s.inv[b[4]]=2
		act("offer",i)
		act("trail",i)
		check(farm.s.fauna.trail==i and farm.s.energy==98,"wild encounter "+b[0])
	await snap(1,59,"visitor")
	reload_game()

func fishing():
	farm.s.energy=10
	act("cast",0,0,0)
	check(farm.s.energy==8 and farm.s.fauna.school.is_empty(),"failed fishing still costs energy")
	act("slow",0)
	check(farm.s.energy==3 and farm.s.fauna.school.size()==1,"accessible auto fishing")
	reject(Life.args_for(farm.s,"slow",1))
	for i in 128:
		var q=Life.FISH[i]
		farm.s.energy=100
		act("cast",i,q[5],Life.target(farm.s.fauna,i,farm.s.day))
		check(farm.s.fauna.school[str(i)][1]==q[8],"record length "+q[0])
		if i in [17,64,109,115]:act("show",i)
		if i==64:await snap(2,i,"fishing")
	await snap(2,127,"deep")
	await snap(3,0,"gallery")
	check(farm.s.stats.fauna_record==192 and farm.s.stats.fauna_badge==24,"all-species awards")
	reject(Life.args_for(farm.s,"show",6))
	reload_game()
	act("show",17)
	act("show",4)
	var balance=farm.s.money
	var gift=Life.BEASTS[int(farm.s.fauna.trail)][5]
	var old=farm.s.inv.get(gift,0)
	farm.s.day+=1
	Life.tick(farm)
	Life.tick(farm)
	check(farm.s.money==balance+24,"ticket double credit or missing")
	check(farm.s.inv[gift]==old+1,"visitor double credit or missing")
	reload_game()

func malformed():
	for k in Life.BLANK:
		var s=farm.s.duplicate(true)
		s.fauna[k]=null
		check(not Life.valid(s),"missing field accepted "+k)
	for k in ["stock","wild","school"]:
		for name_ in ["01","str","-1","999","0.0"]:
			var s=farm.s.duplicate(true)
			s.fauna[k][name_]=[0,0,0,0]
			check(not Life.valid(s),"bad key accepted "+name_)
	for tank in [[1,1],[1,2,3,4,5],[1,null],[-1],[true],[128]]:
		var s=farm.s.duplicate(true)
		s.fauna.tank=tank
		check(not Life.valid(s),"bad tank accepted "+str(tank))

func plates():
	for i in 192:
		field.requested=i
		field.reset()
		refresh()
		await process_frame
		var span=body.get_combined_minimum_size()
		check(span.x<=944 and span.y<=510,"species layout "+str(i)+" "+str(span))
		if shots:await RenderingServer.frame_post_draw

func start():
	root.size=Vector2i(1280,720)
	root.add_child(body)
	await controls()
	await initial()
	await ranch()
	await wildlife()
	await fishing()
	malformed()
	await plates()
	print("Fauna: %d checks, %d failures"%[checks,issues])
	quit(1 if issues else 0)
