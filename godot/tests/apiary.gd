extends SceneTree
## Run with --headless, or BEE_SNAP=1 on a display to capture UI states.
const Bee=preload("res://src/apiary.gd")
var checks=0
var errors=0

class Session:
	var farm=preload("res://src/farm.gd").new()
	var ui=preload("res://src/ui.gd").new()
	var apiary=Bee.new()
	var body=VBoxContainer.new()
	func _init():
		farm.start()
	func refresh(_keep=false):
		ui.clear(body)
		apiary.render(self,"apiary",body)
	func do(op,args):
		assert(op=="apiary")
		apiary.execute(farm,args)
		refresh()
	func ask(_message,cb):
		cb.call()

func _initialize():
	go.call_deferred()

func test(cond,why):
	checks+=1
	if not cond:
		print("FAIL ",why)
		errors+=1

func act(a,op,id,idx,allowed=true):
	var f=a.farm
	var before=f.s.duplicate(true)
	var k=Bee._state(f.s)
	var cmd=[op,id,idx,Bee._stamp(k)]
	var msg=a.apiary.execute(f,cmd)
	if not allowed:
		test(f.s==before and not msg.is_empty(),"unexpected action "+str(cmd)+" "+msg)
		return
	test(f.s.get("apiary",{}).get("rev",0)==k.rev+1,"action "+str(cmd)+" "+msg)
	test(Bee.valid(f.s),"valid "+str(cmd))
	var saved=JSON.parse_string(JSON.stringify(f.s,"",false,true))
	test(Bee.valid(saved) and f.validate(saved),"JSON round trip "+str(cmd))
	f.s=saved
	var copy=f.s.duplicate(true)
	a.apiary.execute(f,cmd)
	test(copy==f.s,"rejected replay "+str(cmd))

func early(a):
	var f=a.farm
	test(Bee.valid(f.s) and not f.s.has("apiary"),"empty save, pure render")
	for bad in [null,{},[],false,["spin"],["spin","all",-1,0],["spin","all",0,INF]]:
		a.apiary.execute(f,bad)
		test(not f.s.has("apiary"),"bad command")
	act(a,"gift","order",0,false)
	act(a,"plant","34",2,false)
	act(a,"plant","2",2,false)
	act(a,"cut","flower",0)
	act(a,"spin","all",0)
	act(a,"spin","all",0,false)
	act(a,"drink","honey",0,false)
	var old=f.s.money
	act(a,"gift","order",0)
	test(f.s.money==old+48 and f.s.apiary.jobs==1,"first bouquet")
	act(a,"gift","order",1,false)
	act(a,"plant","0",0)
	act(a,"cut","flower",0,false)
	act(a,"fill","0",2)
	act(a,"fill","0",3,false)
	var last=Bee._stamp(f.s.apiary)
	f.s.day+=1
	var snapshot=f.s.duplicate(true)
	a.apiary.execute(f,["cut","flower",0,last])
	test(snapshot==f.s,"old command on new day")
	var next=Bee._state(f.s)
	test(next.nectar[0]==8 and next.nectar[1]==2,"neighbour bonus")
	test(snapshot==f.s and Bee._state(f.s)==next,"no passive duplicates")
	act(a,"move","bed",1)
	act(a,"move","bed",4,false)
	act(a,"cut","flower",2)
	act(a,"flowers","spare",0)
	act(a,"flowers","spare",0,false)
	act(a,"spin","all",0)
	f.s.energy=79
	act(a,"drink","honey",0)
	test(f.s.energy==100,"clamped")
	f.s.day+=600
	act(a,"spin","all",0)
	test(f.s.apiary.jars==[2.0,2.0,0.0,0.0],"bounded catchup")
	act(a,"sell","honey",1)
	test(f.s.apiary.jars==[2.0,1.0,0.0,0.0],"sale")
	for key in f.s.apiary:
		var bad=f.s.duplicate(true)
		bad.apiary[key]=null
		test(not Bee.valid(bad),"malformed "+key)
	for row in [["beds",0,[22,0,1]],["beds",4,[0,0,1]],["beds",3,[0,8,1]],["beds",1,[0,0,99999]],["book",2,64],["book",0,33],["nectar",1,13],["jars",2,-3],["cuts",15,1],["book",0,"5"]]:
		var bad=f.s.duplicate(true)
		bad.apiary[row[0]][row[1]]=row[2]
		test(not Bee.valid(bad),"malformed "+str(row))

func stock(f):
	f.s.money=100000
	for id in f.items:f.s.inv[id]=1000

func progress(a):
	var f=a.farm
	f.start()
	stock(f)
	for i in range(2,6):
		act(a,"unlock","seed",i)
		act(a,"unlock","seed",i,false)
	for key in ["hive","wing"]:act(a,"upgrade",key,0)
	act(a,"upgrade","lamp",0,false)
	for j in range(6,24):
		if j==14:act(a,"upgrade","lamp",0)
		if j==22:act(a,"upgrade","lamp",1)
		if j>6:
			f.s.day+=1
			for slot in 2:
				act(a,"cut","flower",slot)
				act(a,"plant",str(Bee.FLOWERS[j][7+slot]*6),slot)
			f.s.day+=3
		act(a,"cross",str(j),1)
		test(f.s.apiary.book[j]>1,"known child")
		act(a,"cross",str(j),1,false)
	test(Bee._count(f.s.apiary)==24,"all species")
	for key in ["hive","wing"]:act(a,"upgrade",key,1)
	f.s.day+=1
	act(a,"cut","flower",0)
	act(a,"cut","flower",1)
	var one=6
	var two=8
	var genes=[]
	for flower in [one,two]:
		for gene in range(1,5):
			if int(f.s.apiary.book[flower])&Bee._mask(gene):
				act(a,"plant",str(flower*6+gene),genes.size())
				genes.append(gene)
	f.s.day+=3
	test(genes[0]!=genes[1],"two seasons")
	f.s.inv.crystal=0
	act(a,"cross","6",1,false)
	f.s.inv.crystal=1
	act(a,"cross","6",1)
	test(int(f.s.apiary.book[6])&32 and f.s.inv.crystal==0,"rare inherited trait")
	f.s.day+=1
	for i in range(2,12):act(a,"plant",str((12+i)*6),i)
	f.s.day+=3
	test(Bee.valid(f.s),"mature world")
	for i in range(3,12):test(Bee._bloom(Bee._state(f.s),i,f.s.day),"flower "+str(i))

func choose_pair(a):
	a.apiary.reset()
	a.apiary._switch(a,1)
	var k=Bee._state(a.farm.s)
	var preview=Bee._cross(k,0,1)
	a.apiary._sow_cross(a,k,preview)
	test(Bee.valid(a.farm.s) and a.farm.s.apiary.book[6]>1,"first flower")
	await view(a,"newborn",true)
	a.apiary._place_result(a)
	test(a.apiary._bed==2 and a.apiary._seed==6 and a.apiary._gene==1,"selection forwarded")
	await view(a,"newseed")
	var paid=a.farm.s.money
	a.farm.s.money=0
	act(a,"fill","37",2,false)
	a.farm.s.money=paid
	act(a,"fill","37",2)
	test(a.farm.s.apiary.beds[3][1]==1,"batch planting")
	a.farm.s.day+=1
	act(a,"cross","6",1,false)
	a.farm.s.day=8
	act(a,"cross","6",1)
	test(a.farm.s.apiary.book[6]==7,"summer trait")
	a.farm.s.day=15
	act(a,"cross","6",2*12+3,false)
	act(a,"cross","6",1)
	test(a.farm.s.apiary.book[6]==15,"autumn trait")
	a.farm.s.day=22
	act(a,"cross","6",1)
	test(a.farm.s.apiary.book[6]==31,"winter trait")
	a.farm.start()
	a.apiary.reset()

func deliveries(a):
	var f=a.farm
	var first=f.s.inv.crystal
	var granted=0
	for day in 36:
		f.s.day+=1
		var rank=floori(day/18.)
		var order=Bee._order(f.s.day,rank)
		if order.item=="crystal":granted+=1
		f.s.apiary.cuts[order.flower]=order.stems
		f.s.apiary.jars[order.hue]=1
		act(a,"gift","order",rank)
		act(a,"gift","order",1-rank,false)
		test(f.s.apiary.jobs==day+1,"one dispatch per day")
	test(f.s.inv.crystal==first+9+granted,"bonus for every fourth bouquet")

func view(a,title,snap=false):
	a.refresh()
	for i in 2:await process_frame
	var m=a.body.get_combined_minimum_size()
	test(m.x<=946 and m.y<=520,"layout "+title+" "+str(m))
	if snap and OS.get_environment("BEE_SNAP"):
		await create_timer(.62).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://bee-"+title+".png")
		print(title," ",m)

func go():
	root.size=Vector2i(1280,720)
	var a=Session.new()
	var shell=a.ui.panel(root,a.ui.frame("f9d691","f9d691",1,0,0,0))
	shell.position=Vector2(158,100)
	shell.size=Vector2(964,520)
	var scroll=ScrollContainer.new()
	shell.add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(a.ui.fill(a.body))
	for i in 6:
		a.apiary._tab=i
		await view(a,"fresh"+str(i),true)
	a.apiary._tab=0
	a.apiary._bed=3
	await view(a,"empty")
	await choose_pair(a)
	early(a)
	progress(a)
	a.apiary.reset()
	for i in 6:
		a.apiary._tab=i
		await view(a,"late"+str(i),i in [0,4])
	for i in 24:
		a.apiary._seed=i
		a.apiary._tab=4
		await view(a,"species"+str(i))
	deliveries(a)
	a.ui.clear(a.body)
	shell.queue_free()
	await process_frame
	print("Apiary: %d checks, %d failures"%[checks,errors])
	quit(1 if errors else 0)
