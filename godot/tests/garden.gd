extends SceneTree
## Real Farm actions and ticking for 108 base crops and three generations.
## GARDEN_SCREEN=/existing/path/ also captures the two editor views in GL.
const Farm=preload("res://src/farm.gd")
const Garden=preload("res://src/garden.gd")
const Catalog=Garden.Catalog
const Ink=preload("res://src/sheaves.gd")
const UI=preload("res://src/ui.gd")
var farm=Farm.new()
var ui=UI.new()
var body=VBoxContainer.new()
var page=Garden.new()
var failures=0
var checks=0
var shots=OS.get_environment("GARDEN_SCREEN")

func _initialize():_run.call_deferred()

func check(ok,what):
	checks+=1
	if ok:return
	failures+=1
	if failures<24:push_error(what)

func reload_farm(f):
	var saved=JSON.stringify(f.s,"",false,true)
	var next=Farm.new()
	next.s=JSON.parse_string(saved)
	check(next.validate(next.s),"JSON resume")
	return next

func reject(f,args):
	var before=f.s.duplicate(true)
	var msg=Garden.execute(f,args)
	check(msg and before==f.s,"Invalid command changed farm "+str(args))

func apply(f,op,id,line:=0):
	var args=Garden.args_for(f,op,id,line)
	var result=Garden.execute(f,args)
	check(f.s.get("garden",{}).get("rev",-1)==(int(args[5])+1)%Garden.REV,str(args)+" "+result)
	return result

func refresh(_keep=true):
	ui.clear(body)
	page.render(self,"garden",body)

func equip(id):farm.s.seed=id.trim_prefix("seed_")

func do(op,args):
	if op=="garden":Garden.execute(farm,args)
	else:farm.trade(args[0],args[1],bool(args[2]))
	refresh()

func snap(name_):
	var before=farm.s.duplicate(true)
	body.size=Vector2(944,510)
	refresh()
	for i in 5:await process_frame
	var minimum=body.get_combined_minimum_size()
	check(minimum.x<=944 and minimum.y<=516,"Overflow "+name_+" "+str(minimum))
	check(before==farm.s,"UI preview must be pure")
	if shots:
		print(name_," ",minimum)
		await RenderingServer.frame_post_draw
		var file=root.get_texture().get_image().get_region(Rect2i(0,0,944,512))
		check(file.save_png(shots+name_+".png")==OK,"write "+name_)

func preview():
	root.size=Vector2i(1280,720)
	var bg=ColorRect.new()
	bg.color=Color("f9d691")
	bg.size=Vector2(1280,720)
	root.add_child(bg)
	root.add_child(body)
	farm.start()
	await snap("garden-start")
	for x in range(-6,-3):
		for z in range(-1,2):farm.act(x,z,"hand")
	apply(farm,"register","wheat")
	farm.act(-6,0,"seed_wheat")
	farm.act(-6,0,"can")
	farm.tick(60)
	farm.act(-6,0,"hand")
	await snap("garden-registered")
	page._go(self,"parents",0)
	await snap("garden-parents")
	page._go(self,"line",1)
	await snap("garden-second")
	page._go(self,"filter",3)
	page._go(self,"page",2)
	await snap("garden-winter")
	page._go(self,"filter",1)
	page._go(self,"page",2)
	await snap("garden-summer")
	page._go(self,"filter",4)
	await snap("garden-banked")
	page.requested=["truffle",2]
	page.reset()
	await snap("garden-direct")
	check(page._tier==2 and page._id=="truffle" and page.requested.is_empty(),"registry direct cultivar")
	page.requested=["oysterfungus",-1]
	page.reset()
	await snap("garden-mycology")
	check(page._filter==3 and page._page==2 and page._id=="oysterfungus","registry direct species")
	page.reset()

func catalog():
	var f=Farm.new()
	f.start()
	var names={}
	var weather=[0,0,0,0]
	var cutouts={}
	for id in Catalog.ALL:
		var name=f.crops[id].name
		check(not names.has(name),"duplicate crop name "+name)
		names[name]=true
		weather[int(f.crops[id].season)]+=1
		check(id in f.factory.ITEMS and "rare_"+id in f.factory.ITEMS,"supply chain "+id)
		check(id in f.Seasons.GROUP and id in f.items and "seed_"+id in f.items,"registered "+id)
		if id in Catalog.IDS:check(not f.s.inv.has("seed_"+id),"No free seeds for "+id)
		var svg=Ink.new()._svg(id)
		check(svg and not cutouts.has(hash(svg)),"unique plate "+id)
		cutouts[hash(svg)]=true
		for i in 3:
			var title=Catalog.NAMES[id][i]
			check(title and not names.has(title),"duplicate strain "+title)
			names[title]=true
			check(Ink.new().icon(id,i)!=null,"painted "+title)
			var partner=Garden.partner(id,i)
			if i:check(partner!=id and partner in f.crops,"pair "+title)
	check(names.size()==432 and weather==[27,27,27,27],"108+324 "+str(weather))
	for line in 3:
		check(Ink.Botany.new().crest(line,null).surface_get_array_len(0)>0,"survey marker "+str(line))
	var legacy=f.s.duplicate(true)
	legacy.seasons=f.Seasons.ledger(f.s)
	for id in Catalog.IDS:
		legacy.bank.erase(id)
		legacy.strains.erase(id)
	legacy.bank.wheat=[[2,0,2]]
	check(f.validate(legacy) and legacy.bank.size()==108 and legacy.strains.size()==108 and legacy.bank.wheat==[[2,0,2]],"20 species migration preserves journal")
	check(f.validate(legacy) and f.s.inv==legacy.inv,"migration grants no inventory")

func edge_cases():
	var f=Farm.new()
	f.start()
	var s=f.s
	for bad in [null,true,{},[],["sell","wheat"],["register","wheat",0,0,1,-1,0,0],["register","wheat",0,"0",1,0,0,0],["select","INVALID",0,0,0,0,0,0]]:
		reject(f,bad)
	reject(f,Garden.args_for(f,"register","wheat",0))
	f.act(-6,0,"hand")
	f.act(-5,0,"hand")
	reject(f,Garden.args_for(f,"register","wheat",1))
	reject(f,Garden.args_for(f,"register","wheat",0,0,0))
	var stale=Garden.args_for(f,"register","wheat",0)
	f.act(-4,0,"hand")
	reject(f,stale)
	var args=Garden.args_for(f,"register","wheat")
	var json_copy=reload_farm(f)
	var first=Garden.execute(f,args)
	var received=Garden.execute(json_copy,JSON.parse_string(JSON.stringify(args)))
	check(first==received and f.s.garden==json_copy.s.garden,"wire determinism")
	reject(f,args)
	var total=s.inv.seed_wheat
	s.strains.wheat=[[0,2,2]]
	f.act(-6,0,"seed_wheat")
	check(s.plots["-6,0"].get("cultivar",-1)==0 and s.inv.seed_wheat==total and s.strains.wheat.size()==1,"named seed priority")
	f.act(-6,0,"pick")
	check(Garden.entry(s,"wheat",0).seeds==3 and s.inv.seed_wheat==total,"recover unsprouted cultivar")
	f.act(-6,0,"hoe")
	apply(f,"clear","wheat")
	f.act(-6,0,"seed_wheat")
	check(not s.plots["-6,0"].has("cultivar") and not s.strains.wheat,"ordinary elite seed priority")
	apply(f,"select","wheat")
	f.act(-5,0,"seed_wheat")
	f.act(-5,0,"can")
	f.tick(64)
	var rec=Garden.entry(s,"wheat",0)
	check(f._auto_harvest(-5,0).has("wheat") and rec.fruit==0 and rec.picks==0,"machines keep physical batches")
	var copy=s.duplicate(true)
	copy.plots["-5,0"].cultivar=-1
	check(not f.validate(copy),"reject unknown planted hybrid")
	copy=s.duplicate(true)
	copy.garden.books["wheat/0"].genes=[2,0,-1]
	check(not f.validate(copy),"reject malformed genotype")
	copy=s.duplicate(true)
	copy.garden.active["wheat"]=1
	check(not f.validate(copy),"reject forged equipment")
	copy=s.duplicate(true)
	copy.garden.books["wheat/1"]={}
	check(not f.validate(copy),"reject damaged record")
	copy=s.duplicate(true)
	copy.garden.books["wheat/0"].fruit=500
	check(not f.validate(copy),"reject forged stock")
	check(f.validate(s),"valid edge flow")

func at(f,key,tool):
	return f.act(int(key.get_slice(",",0)),int(key.get_slice(",",1)),tool)

func wave(f,ids,tier):
	var s=f.s
	var keys=s.plots.keys()
	for i in ids.size():
		var id=ids[i]
		var key=keys[i]
		if tier<0:
			f.trade("seed_"+id,1,true)
		else:
			var donor=Garden.partner(id,tier)
			if donor:f.trade(donor,1,true)
			var prev=s.bank[id]
			var child=Garden.cross(prev[0],prev[1],tier)
			apply(f,"register",id,tier)
			check(Garden.chosen(s,id)==tier and Garden.entry(s,id,tier).genes==child,"inherit "+id+str(tier))
		# Budget and energy are fixtures. All item acquisition is routed via
		# normal trading, sowing, tending, harvesting and named registration.
		s.energy=100
		var result=at(f,key,"seed_"+id)
		var bed=s.plots[key]
		check(bed.id==id,"Plant "+id+" "+result)
		if tier>=0:
			check(bed.get("cultivar",-1)==tier and Catalog.NAMES[id][tier] in result,"named "+id)
			check(Garden.rate(f,bed,f.weather())>1.,"trait applied "+id)
		at(f,key,"can")
	check(f.validate(s),"planted wave "+str(tier))
	for i in 3:
		f.tick(67)
		for j in ids.size():
			var k=keys[j]
			s.energy=100
			if s.plots[k].growth<1:at(f,k,"can")
	for i in ids.size():
		var id=ids[i]
		var k=keys[i]
		check(s.plots[k].growth>=1,"Growth "+id+" "+str(tier))
		s.energy=100
		var before=s.inv.get(id,0)
		var result=at(f,k,"hand")
		check(s.inv.get(id,0)>=before+f.crops[id]["yield"]+int(tier==1)*2,"Yield "+id+" "+str(tier)+" "+result)
		if tier<0:continue
		var b=Garden.entry(s,id,tier)
		check(b.fruit>=1 and b.seeds==2 and b.picks==1 and Catalog.NAMES[id][tier] in result,"reserve "+id)
		if tier!=2:
			apply(f,"save",id,tier)
			check(b.seeds==4,"seed extraction "+id)
		else:
			var balance=int(s.money)
			var price=Garden.quote(f,id,tier)*int(b.fruit)
			apply(f,"sell",id,tier)
			check(s.money>=balance+price and b.fruit==0,"sale "+id)
	check(f.validate(s),"harvested wave "+str(tier))

func all_cultivars():
	var f=Farm.new()
	f.start()
	for k in f.s.plots:f.s.plots[k]=f._plot()
	f.s.money=200000
	for start in [0,54]:
		var ids=Catalog.ALL.slice(start,start+54)
		for tier in [-2,-1,0,1,2]:
			wave(f,ids,tier)
			f=reload_farm(f)
	check(f.s.garden.books.size()==324,"actual lineage count")
	check(f.s.stats.garden_pick==324 and f.s.stats.garden_breed==324,"actual picks count")
	print("Garden: ",f.s.garden.books.size()," registered and harvested; ledger ",JSON.stringify(f.s.garden).length()," characters")

func _run():
	await preview()
	catalog()
	edge_cases()
	all_cultivars()
	print("Garden: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
