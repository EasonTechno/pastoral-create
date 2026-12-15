extends SceneTree
## Exercises every production blueprint through the actual transfer graph,
## the technology gate, six-key plans and JSON round-trips. No debug crafting.
const W=preload("res://src/works_core.gd")
const Farm=preload("res://src/farm.gd")
var f
var checks=0
var failures=0

func check(ok,what):
	checks+=1
	if not ok:
		failures+=1
		push_error(what)

func edit(op,id="",x=0,z=0,n=0,r=0):
	return W.execute(f,[op,id,x,z,n,r,int(f.s.planet),int(W.state(f.s).rev)])

func reset():
	f.s.erase("works")
	f.s.tech=3
	f.s.day=1
	f.s.hour=8.
	f.s.inv={}

func advance(n):
	for i in n:W.tick(f)

func _initialize():
	f=Farm.new()
	f.start()
	var machines=W.JOBS.size()+1 # ore drill does not use a recipe
	var parts=W.PART.size()-machines
	check(parts>=100 and machines>=80,"part and machine totals, disjoint")
	check(W.CARGO.size()==W.CARGO_SET.size(),"unique cargo IDs")
	check(W.SEEDS.size()==f.crops.size() and W.SEEDS.size()>=100,"seed catalog")
	check(W.GROUPS.size()==W.LABELS.size(),"index coverage")
	var seen={}
	var labels={}
	for category in W.GROUPS:
		for id in category:
			check(not seen.has(id) and W.PART.has(id),"one physical part per key "+id)
			seen[id]=true
			reset()
			check(not labels.has(W.PART[id][0]),"unique label "+id)
			labels[W.PART[id][0]]=true
			var result=edit("put",id)
			check(result.begins_with("装上") and W.valid(f.s),"install "+id)
			advance(2)
			edit("copy","",0,0,0,0)
			edit("stamp","plan",1,0,1,1)
			check(W.land(f.s).cells.size()==2 and W.valid(JSON.parse_string(JSON.stringify(f.s))),"copy rotate mirror round trip "+id)
	check(seen.size()==W.PART.size(),"editor catalog includes all parts")
	for id in W.CARGO:
		check(f.items.has(id) and W._good_item("feed",id) and W._good_item("sort",id),"cargo "+id)
	for id in f.crops:check(W._good_item("twins",id),"sow "+id)
	products()
	planning()
	transmission()
	gates()
	logistics()
	tending()
	hinges()
	print("Works atlas: %d parts + %d machines, %d new recipes, %d cargo, %d checks, %d failures"%[parts,machines,W.PRODUCTS.size(),W.CARGO.size(),checks,failures])
	quit(1 if failures else 0)

func products():
	var prior={}
	var costs={}
	var n=0
	for item in W.PRODUCTS:
		reset()
		var r=W.PRODUCTS[item]
		check(f.items[item].name==r.name and f.price(item)>0 and not f.price(item,true),"craft-only product "+item)
		check(not costs.has(JSON.stringify(r.cost)),"unique process "+item)
		costs[JSON.stringify(r.cost)]=true
		for input in r.cost:
			check(input in W.CARGO_SET and (not input.begins_with("made_") or prior.has(input)),"acyclic ingredients "+input)
			f.s.inv[input]=r.cost[input]
		prior[item]=true
		if r.tech:
			f.s.tech=r.tech-1
			edit("stamp",r.machine)
			check(not f.s.has("works"),"cannot install locked line "+item)
			var locked=W._install(W.spec(r.machine))
			locked.bag=r.cost.duplicate()
			check(not W._craft(f,locked) and locked.bag==r.cost and not locked.out,"recipe tech checked "+item)
			f.s.tech=r.tech
		f.s.day=22 # weakest snow winds
		var result=edit("stamp",r.machine,0,0,n%4,(n/4)%2)
		check(result.begins_with("已铺设"),"install dedicated factory "+item)
		if not f.s.has("works"):continue
		advance(13)
		var loaded=JSON.parse_string(JSON.stringify(f.s))
		check(f.validate(loaded),"reload while feeding "+item)
		f.s=loaded
		advance(125)
		check(f.s.inv.get(item)==r.count and W.land(f.s).cells["0,0"].count==1,"made exact batch "+item)
		edit("clear","",-4,-4,4,4)
		for input in r.cost:check(not f.s.inv[input],"recipe consumes exact stock "+input)
		var cash=f.s.money
		f.trade(item,r.count,false)
		check(not f.s.inv.get(item) and f.s.money>=cash+r.count*f.price(item),"sell "+item)
		n+=1
	check(n>=80,"all industrial lines")
	reset()
	edit("stamp","forge_brass")
	f.s.inv.copper=2
	advance(50)
	edit("clear","",-4,-4,4,4)
	check(f.s.inv.copper==2 and not f.s.inv.get("made_brass"),"incomplete batch fully recovered")

func transmission():
	for id in W.Atlas.TEETH:
		reset()
		edit("put","wind",-1)
		edit("put",id)
		edit("put","small",1)
		check(is_equal_approx(W.report(f)["1,0"].rpm,-30.*W.TEETH[id]/12.),"teeth "+id)
	for id in W.Atlas.RATIOS:
		reset()
		edit("put","wind",-1)
		edit("put",id)
		edit("put","shaft",1)
		check(is_equal_approx(W.report(f)["1,0"].rpm,30.*W.Atlas.RATIOS[id]),"ratio "+id)
		edit("turn")
		edit("turn")
		check(is_equal_approx(W.report(f)["1,0"].rpm,30./W.Atlas.RATIOS[id]),"inverse ratio "+id)
	for id in W.Atlas.SOURCES:
		reset()
		if id=="rainwheel":f.s.day=3
		if id=="frostwheel":f.s.day=22
		if id=="cloudwheel":f.s.day=2
		if id=="lunar":f.s.hour=21.
		edit("put",id)
		edit("put","shaft",1)
		if id in W.Atlas.FUEL:
			var item=W.Atlas.FUEL[id][0]
			check(not W.report(f)["1,0"].rpm,"fuel shortage "+id)
			f.s.inv[item]=1
			advance(1)
			check(not f.s.inv[item] and W.land(f.s).cells["0,0"].stock==W.Atlas.FUEL[id][1]-1,"fuel debited once "+id)
		check(W.report(f)["1,0"].rpm!=0 and W.valid(f.s),"active source "+id)
	for id in W.Atlas.CAMS:
		reset()
		edit("put","wind",-1)
		edit("put",id)
		edit("put","shaft",1)
		var turns=0
		for j in W.Atlas.CAMS[id][2]:
			turns+=int(W.report(f)["1,0"].rpm>0)
			advance(10)
		check(turns==W.Atlas.CAMS[id][1] and W.land(f.s).cells["0,0"].step==0,"exact cam duty "+id)

func gates():
	for id in W.Atlas.TIMERS:
		reset()
		edit("put","wind",-1)
		edit("put",id)
		edit("put","shaft",1)
		var truth=[]
		for i in 96:
			f.s.day=1+i/48
			f.s.hour=float(i%48)*.5
			truth.append(W.report(f)["1,0"].rpm>0)
		check(true in truth and false in truth,"open and closed "+id)
	for id in W.Atlas.LOGIC:
		reset()
		edit("put","wind",-1)
		edit("put",id)
		edit("put","shaft",1)
		edit("put","bin",0,1)
		edit("put","bin",0,-1)
		var expected={"reserve":12,"shortage":3,"batch":10,"hungry":5,"both":8,"either":14,"xor":6,"equal":9}
		var bits=0
		for i in 4:
			f.s.inv.wheat=4 if i&2 else 0
			W.land(f.s).cells["0,1"].out={"coal":4} if i&1 else {}
			W.land(f.s).cells["0,-1"].out={"wood":4} if i&2 else {}
			if W.report(f)["1,0"].rpm>0:bits|=1<<i
		check(bits==expected[id],"truth table "+id)

func logistics():
	var samples={"produce":"carrot","premium":"rare_kale","rock":"sand","goods":"made_foil","seafood":"trout","flock":"egg","value":"chip","reject":"milk"}
	for id in samples:
		var t=W.spec(id)
		t.level=40
		check(W.routes(f,t,samples[id],30)==[0] and W.routes(f,t,"wheat" if id=="reject" else "wood",30)==[1],"both exits "+id)
	for id in W.Atlas.ROUTERS:
		reset()
		edit("put","wind",-1)
		edit("put",id)
		var span=2 if id=="bridge" else 3 if id=="chute" else 1
		edit("put","bin",span)
		edit("put","bin",0,1)
		edit("put","bin",0,-1)
		var cells=W.land(f.s).cells
		for i in 12:
			W._accept(cells["0,0"],"wood")
			advance(5)
		var front=W.qty(cells[W.key(Vector2i(span,0))].out)
		var side=W.qty(cells["0,1"].out)
		var left=W.qty(cells["0,-1"].out)
		check(front+side+left==12 and W.valid(f.s),"conserve cargo "+id)
		if id=="fanout":check(front==4 and side==4 and left==4,"three-way")
		if id=="crosswise":check(front==0 and side==6 and left==6,"sideways")
		if id=="quota":check(front==8 and side==4,"batch size")
		if id=="bypass":
			edit("toggle","",1,0)
			W._accept(cells["0,0"],"coal")
			advance(5)
			check(cells["0,1"].out.has("coal"),"overflow")

func tending():
	reset()
	var origin=Vector2.ZERO
	var sample=Vector2(2,0)
	var paths={}
	for id in W.Atlas.TRAVEL:
		var t=W.spec(id)
		var path=[]
		for i in 17:
			path.append(W.body_point(origin,sample,t,i/16.).snapped(Vector2(.01,.01)))
		check(path[0]==sample and path.back()==sample and not paths.has(str(path)),"distinct closed path "+id)
		paths[str(path)]=true
		check(W._good_opt(id,16) and not W._good_opt(id,17),"throw bounds "+id)
	var hub=W._install(W.spec("rover"))
	var cargo=W._install(W.spec("bin"))
	var dest=W._install(W.spec("drop"))
	var p=Vector2i.ZERO
	f.s.plots={}
	for i in range(-1,2):f.s.plots[W.key(Vector2i(0,i))]=f._plot("wheat",1.)
	check(W._operate_head(f,{},p,W.spec("rainbar"),hub) and f.s.plots["0,1"].wet>0 and f.s.plots["0,-1"].wet>0,"irrigation coverage")
	check(not W._operate_head(f,{},p,W.spec("picker",0,"rice"),hub),"picker excludes unwanted crop")
	check(W._operate_head(f,{},p,W.spec("arch"),hub) and W.qty(hub.out)==3*f.crops.wheat["yield"],"three-row harvest")
	for i in range(-1,2):f.s.plots[W.key(Vector2i(0,i))]=f._plot()
	f.s.inv.seed_wheat=3
	check(W._operate_head(f,{},p,W.spec("twins"),hub) and f.s.inv.seed_wheat==1,"two-row seeder")
	check(W._operate_head(f,{},Vector2i(0,-1),W.spec("nurse"),hub) and f.s.plots["0,-1"].wet>0,"watering planter")
	cargo.out={"iron":3,"wheat":1}
	hub.out={}
	check(W._operate_head(f,{"0,0":cargo},p,W.spec("selectfork"),hub) and hub.out=={"wheat":1},"selective loader")
	check(W._operate_head(f,{"0,0":dest},p,W.spec("selectpalm"),hub) and dest.out=={"wheat":1},"selective unloader")
	check(W._operate_head(f,{"0,0":cargo},p,W.spec("shuttle"),hub) and W._operate_head(f,{"0,0":dest},p,W.spec("shuttle"),hub) and dest.out.has("iron"),"shuttle")


func planning():
	reset()
	for invalid in ["forge_foil@0","forge_foil@abc","forge_foil@121","forge_unknown@20","forge_foil@1@2"]:
		edit("stamp",invalid)
		check(not f.s.has("works"),"invalid order "+invalid)
	f.s.inv={"copper":27,"ore":13}
	edit("stamp","forge_brass@3")
	advance(18)
	f.s=JSON.parse_string(JSON.stringify(f.s))
	advance(145)
	check(f.s.inv.copper==18 and f.s.inv.ore==10 and f.s.inv.made_brass==6,"finite line meters each input")
	check(f.validate(f.s),"finite order after load")
	edit("refill","",-1,0)
	edit("refill","",0,-1)
	advance(150)
	check(f.s.inv.made_brass==12 and f.s.inv.copper==9,"refill limits preserve the original bill")
	for id in W.ADJUST:
		reset()
		edit("put",id)
		edit("set","",0,0,0,1)
		edit("copy","",0,0,0,0)
		var mirrored=W.stamp(f.s,"plan",Vector2i.ZERO,0,1)["0,0"]
		check(mirrored.level==1 and W.side_exit(mirrored)==1,"mirror preserves threshold "+id)
	reset()
	for item in W.PRODUCTS:
		var manifest=W.manifest(f,item,3,false)
		var goods=manifest.cost.duplicate()
		for line in manifest.lines:
			var recipe=W.PRODUCTS[line[0]]
			for input in recipe.cost:
				goods[input]-=line[1]*recipe.cost[input]
				check(goods[input]>=0,"manifest order "+item)
			goods[line[0]]=line[1]*recipe.count
		check(goods[item]==3*W.PRODUCTS[item].count,"manifest yield "+item)
	f.s.inv={"made_engine":1,"made_gondola":1,"made_bladder":2}
	var ready=W.manifest(f,"made_airship",1)
	check(ready.lines.size()==1 and not ready.cost,"stock avoids redundant intermediates")
	check(W.manifest(f,"made_airship",1,false).lines.size()>20,"multi-stage airship process")
	edit("stamp","forge_airship@1")
	advance(100)
	check(f.s.inv.get("made_airship")==1,"starship assembled")
	f.s.tech=2
	edit("commission","made_airship")
	check(f.s.inv.made_airship==1 and not f.s.inv.get("rocket"),"requires astronautics")
	f.s.tech=3
	var rev=W.state(f.s).rev
	edit("commission","made_airship")
	edit("commission","made_airship")
	check(W.state(f.s).rev==rev+1 and f.s.inv.rocket==1 and f.s.inv.made_airship==0,"one item for one vessel")
	check(f.validate(f.s),"commissioned farm save")


func hinges():
	reset()
	edit("put","wind",-1)
	edit("put","bearing")
	edit("put","arm",1)
	edit("put","pump",2)
	edit("set","",1,0,2,4)
	var a=W.report(f)["0,0"]
	check(not a.issue and a.body.paths["2,0"].size()==1,"arm is the pivot")
	var hub=W.land(f.s).cells["0,0"]
	var q=W.body_point(Vector2.ZERO,Vector2(2,0),hub,.25,a.body.paths["2,0"])
	check(q.is_equal_approx(Vector2(1,1)),"counter-rotation cancels the distal spin")
	f.s.plots={"1,1":f._plot("wheat")}
	advance(20)
	check(f.s.plots["1,1"].wet>0,"watering follows the articulated path")
	edit("put","arm",2,1)
	edit("put","arm",1,1)
	edit("put","arm",0,1)
	check(W.report(f)["0,0"].body.jam,"reject a rigid loop across a moving hinge")
	edit("erase","",0,1)
	edit("erase","",2,0)
	edit("put","pump",3,1)
	edit("set","",2,1,6,4)
	var b=W.report(f)["0,0"].body
	check(not b.jam and b.paths["3,1"].size()==2,"nested pivot and telescope")
	check(W.valid(JSON.parse_string(JSON.stringify(f.s))),"articulated save")
	reset()
	edit("put","bearing")
	for i in 7:
		edit("put","arm",i+1)
		edit("set","",i+1,0,1,4)
	check(W.report(f)["0,0"].body.jam,"nesting limit")
