extends SceneTree
## Headless by default. Set SEASONS_SCREEN to an existing directory (trailing
## slash) in graphical mode for five menu snapshots and the selected seed.
const Farm=preload("res://src/farm.gd")
const Season=preload("res://src/seasons.gd")
const Ink=preload("res://src/sheaves.gd")
const Botany=preload("res://src/seasons_botany.gd")
const UI=preload("res://src/ui.gd")
var farm=Farm.new()
var ui=UI.new()
var page=Season.new()
var body=VBoxContainer.new()
var checks=0
var failures=0
var shots=OS.get_environment("SEASONS_SCREEN")

func _initialize():run.call_deferred()

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		if failures<16:push_error(label)

func refresh(_keep=true):
	ui.clear(body)
	page.render(self,"seasons",body)

func do(op,args):
	if op=="seasons":Season.execute(farm,args)
	else:farm.trade(args[0],args[1],bool(args[2]))
	refresh()

func close():pass

func snap(tab,name_):
	page._tab=tab
	body.size=Vector2(944,510)
	refresh()
	for i in 4:await process_frame
	var minimum=body.get_combined_minimum_size()
	check(minimum.x<=944,"overflow "+name_+" "+str(minimum))
	if tab!=0:check(minimum.y<=547,"oversized "+name_+" "+str(minimum))
	if shots:
		print(name_," ",minimum)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().get_region(Rect2i(0,0,944,560)).save_png(shots+name_+".png")

func reject(args):
	var before=farm.s.duplicate(true)
	var msg=Season.execute(farm,args)
	check(msg and before==farm.s,"changed on invalid command "+str(args))

func act(op,id="",key="",n=0):
	var args=Season.args_for(farm.s,op,id,key,n)
	var msg=Season.execute(farm,args)
	check(Season.ledger(farm.s).rev==(int(args[4])+1)%Season.REV,"action failed "+str(args)+" "+msg)
	check(farm.validate(farm.s),"rejected save "+op)
	check(farm.validate(JSON.parse_string(JSON.stringify(farm.s))),"rejected JSON "+op)
	reject(args)
	return msg

func test_species():
	var ink=Ink.new()
	var f=farm
	f.start()
	var legacy=f.s.duplicate(true)
	var inv=legacy.inv.duplicate(true)
	for id in Season.MORE.keys()+Season.Catalog.IDS:
		legacy.bank.erase(id)
		legacy.strains.erase(id)
		check(f.items.has("seed_"+id) and f.items.has("rare_"+id),"catalog "+id)
		check(id in f.factory.ITEMS and "rare_"+id in f.factory.ITEMS,"warehouse "+id)
		check(ui.texture(id)!=ui.texture("star") and ui.texture(id)==ui.texture("rare_"+id),"icon "+id)
		check(ink._make(id)!=null,"survey cutout "+id)
		for stage in 4:
			var mesh=Botany.new().shape(id,stage,null)
			check(mesh.surface_get_array_len(0)>20,"walk mesh "+id)
	check(f.validate(legacy) and legacy.bank.size()==108 and legacy.inv==inv,"legacy migration")
	var bad=legacy.duplicate(true)
	bad.bank.erase("pepper")
	check(not f.validate(bad),"do not repair partial journal")
	for id in Season.MORE:
		f.s.plots["-6,1"]=f._plot()
		act("sow",id,"0/-6,1")
		act("water",id,"0/-6,1")
		f.tick(67)
		check(f.s.plots["-6,1"].growth==1,"not ripe "+id)
		act("reap",id,"0/-6,1")
		check(f.s.inv[id]>=2 and f.s.bank[id].size()==1,"real harvest "+id)
	check(f.s.stats.eco_crop==8 and Season._stat(f.s,"variety")==8,"crop tracker")
	act("learn","","",5)
	check(Season._skill(f.s,5),"new species mastery")

func test_garden():
	var f=farm
	f.start()
	var s=f.s
	var k="0/-5,0"
	var key="-5,0"
	var count=Season.patch(s,key,"feed").size()
	check(count==9,"center + eight")
	reject(Season.args_for(s,"tend","feed",k,count))
	reject(Season.args_for(s,"tend","mulch","1/-5,0",count))
	reject(Season.args_for(s,"tend","mulch",k,count-1))
	reject(Season.args_for(s,"sow","pea",k))
	reject(Season.args_for(s,"water","wheat",k))
	reject(Season.args_for(s,"learn","","",0))
	for nonsense in [[],null,[{},1],["reap","wheat",k,NAN,0,1],["tend","feed",k,INF,0,1],["sow","pea",k,-1,0,1],["book","0","",2,0.5,1],["unknown","",k,0,0,1]]:
		reject(nonsense)
	s.inv.wheat=6
	act("tend","feed",k,count)
	act("tend","mulch",k,count)
	act("tend","pollinate",k,count)
	check(s.inv.wheat==4 and s.inv.wood==13 and s.money==466,"care cost once")
	reject(Season.args_for(s,"tend","pollinate",k,count))
	var p=s.plots[key]
	check(p.loam.rich==95 and p.loam.straw and p.loam.bee,"tended state")
	var base=2+int(p.genes[0]>0)
	act("reap","wheat",k)
	check(s.inv.wheat==4+base+2,"fertile + pollinated")
	check(s.plots[key].loam.last=="wheat" and s.plots[key].loam.rich==87 and not s.plots[key].loam.straw and not s.plots[key].loam.bee,"one crop effects")
	act("sow","pea",k)
	check(Season.rate(f,s.plots[key],"sun")>1.35,"crop rotation + soil")
	f.sleep()
	act("reap","pea",k)
	check(s.plots[key].loam.rich==100 and s.stats.eco_rotate==1 and s.stats.eco_pollinate==1,"legume")
	act("learn","","",0)
	check(Season._cost(s,"feed")==1,"reduced cost")
	s.inv.rocket=1
	f.travel(2)
	check(f.validate(s) and not s.plots,"preserved parked planet")
	var bad=s.duplicate(true)
	bad.worlds["0"].plots[key].loam.rich=101
	check(not f.validate(bad),"invalid parked plot")
	f.travel(0)
	check(s.plots[key].loam.rich==100,"preserved soil")
	s.plots[key]=f._plot("pumpkin",1.)
	for i in 3:
		s.plots[key].growth=1.
		var out=f._auto_harvest(-5,0)
		check(out=={"pumpkin":2},"machine harvest batch invariant")
	check(Season.rate(f,s.plots[key],"sun")<.8,"continuous cropping penalty")
	check(f.validate(s),"soil after machine")
	for field in Season.SOIL:
		var copy=s.duplicate(true)
		copy.plots[key].loam[field]=null
		check(not f.validate(copy),"reject "+field)
	for field in Season.BLANK:
		var copy=s.duplicate(true)
		copy.seasons[field]=null
		check(not f.validate(copy),"reject "+field)

func test_ecology():
	var f=farm
	f.start()
	f.s.machines.clear()
	var s=f.s
	s.plots={"0,0":f._plot("sunflower",1.),"0,1":f._plot("radish",.6)}
	f.tick(2.)
	check(not s.plots["0,1"].has("loam"),"needs mixed garden")
	s.plots["1,1"]=f._plot("flax",.8)
	s.day=3
	f.tick(2.)
	check(not s.plots["0,1"].has("loam"),"needs flying weather")
	s.day=4
	f.tick(2.)
	check(s.plots["0,1"].loam.bee,"natural pollination reaches neighbor")
	s.stats.neighbor_ecology=1
	check(Season.rate(f,s.plots["0,1"],"snow")>1.4,"town weather and pollination")
	s.plots["0,1"].loam.bee=false
	s.plots.erase("1,1")
	s.apiary={"hive":1}
	f.tick(2.)
	check(s.plots["0,1"].loam.bee,"glasshouse synergy")

func test_calendar():
	var f=farm
	f.start()
	var seen={}
	for i in 140:
		f.s.day=i+1
		var term=Season.term(i+1)
		seen[term[0]]=true
		check(f.weather()==Season.outlook(i+1),"forecast "+str(i+1))
		for crop in Season.GROUP:
			if Season.GROUP[crop]==term[1]:
				check(is_equal_approx(Season.rate(f,f._plot(crop),"other"),1.15),"term bonus "+crop)
	check(seen.size()==12,"all terms")
	f.s.chronicle={"lens":3}
	for slot in 4:
		f.s.hour=6*slot
		for id in f.crops:check(f.price(id)==Season._price(f,id,slot),"night fair quote")
	f.start()
	f.expand_farm()
	var stops={}
	page._focus="-4,1"
	for i in 5:
		page._next_field(f.s)
		stops[page._focus]=true
		check(page._visible(page._point(page._focus),page._center),"focus visible")
	check(stops.size()==5,"all five plots reachable")

func test_market():
	var f=farm
	f.start()
	var s=f.s
	for i in 4:
		s.hour=6*i
		for id in f.crops:
			check(Season._price(f,id,i)==f.price(id),"displayed auction "+id)
			check(f.price(id,true)>f.price(id) and f.price("rare_"+id)==3*f.price(id),"pricing "+id)
	var before=f.price("sunflower")
	var free=f.price("pea")
	var original=s.money
	s.inv.sunflower=65
	f.trade("sunflower",65,false)
	check(s.inv.sunflower==0 and s.money==original+65*before,"batch quote")
	check(f.price("sunflower")<before and f.price("pea")==free,"local supply")
	check(Season.ledger(s).sold.sunflower==60,"supply cap")
	f.sleep()
	check(Season.ledger(s).sold.is_empty(),"next day price reset")
	s.day=7
	var q=Season.order(f,7,0)
	reject(Season.args_for(s,"deliver",str(q.coins),"",0))
	act("book",str(q.coins),"",0)
	var bid=s.seasons.book.coins
	for id in q.cost:s.inv[id]=q.cost[id]
	reject(Season.args_for(s,"fulfil"))
	reject(Season.args_for(s,"deliver",str(q.coins),"",0))
	f.sleep()
	f.act(-6,0,"hand")
	var other=Season.order(f,8,2)
	for id in other.cost:s.inv[id]=s.inv.get(id,0)+other.cost[id]
	act("deliver",str(other.coins),"",2)
	check(s.seasons.book.coins==bid,"locked quote survives new season and other order")
	var money=s.money
	act("fulfil")
	check(s.money>=money+bid and s.stats.eco_order==2 and not s.seasons.book,"fulfil once")
	reject(Season.args_for(s,"fulfil"))
	var offer=Season.order(f,8,0)
	act("book",str(offer.coins),"",0)
	s.day=11
	reject(Season.args_for(s,"fulfil"))
	check(not Season.ledger(s).book,"expired reservation")
	for d in range(1,29):
		f.start()
		f.s.day=d
		for i in 3:
			var r=Season.order(f,d,i)
			for id in r.cost:f.s.inv[id]=r.cost[id]
			act("deliver",str(r.coins),"",i)
			reject(Season.args_for(f.s,"deliver",str(r.coins),"",i))
		check(f.s.stats.eco_order==3,"daily orders")

func run():
	root.size=Vector2i(1280,720)
	var bg=ColorRect.new()
	bg.color=Color("f9d691")
	bg.size=Vector2(1280,720)
	root.add_child(bg)
	root.add_child(body)
	farm.start()
	farm.expand_farm()
	var before=farm.s.duplicate(true)
	await snap(0,"map")
	await snap(1,"calendar")
	await snap(2,"market")
	await snap(3,"orders")
	await snap(4,"skills")
	check(farm.s==before,"preview mutated farm")
	page._tab=0
	page._go(self,"inspect","-4,1")
	do("seasons",Season.args_for(farm.s,"reap","wheat","0/-4,1"))
	page._go(self,"seed","kale")
	await snap(0,"tend")
	var quote=Season.order(farm,1,0)
	act("book",str(quote.coins),"",0)
	await snap(3,"booking")
	test_species()
	test_garden()
	test_ecology()
	test_market()
	test_calendar()
	print("Seasons: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
