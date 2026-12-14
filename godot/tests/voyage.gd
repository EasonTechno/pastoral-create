extends SceneTree
const Sea = preload("res://src/voyage.gd")
const Farm = preload("res://src/farm.gd")
const UI = preload("res://src/ui.gd")
var voyage=Sea.new()
var farm=Farm.new()
var checks:=0
var failures:=0
var ui=UI.new()
var body=VBoxContainer.new()
var shots=OS.get_environment("VOYAGE_SCREEN")

func _initialize():begin.call_deferred()

func check(ok,why):
	checks+=1
	if not ok:
		failures+=1
		if failures<=15:push_error(why)

func fresh():
	farm.start()
	voyage.reset()

func stock():
	farm.s.money=999999
	for id in ["bread","wheat","berry","stew","juice","wood","plank","brick","iron","glass","copper","gear","plate","chip","cotton","wool"]:
		farm.s.inv[id]=2500

func revision()->int:return int(Sea._state(farm.s).rev)%Sea.REV_MOD

func reject(args):
	var previous=farm.s.duplicate(true)
	voyage.execute(farm,args)
	check(previous==farm.s,"rejected command wrote farm: %s"%str(args))

func act(cmd,tag,ix):
	var old=revision()
	var args=[cmd,str(tag),ix,old]
	var msg=voyage.execute(farm,args)
	check(revision()==(old+1)%Sea.REV_MOD,"rejected %s: %s"%[str(args),msg])
	check(Sea.valid(farm.s),"invalid after %s: %s"%[str(args),msg])
	reject(args)

func launch(zone:=0,pack:=0):
	act("launch",int(farm.s.day),zone*3+pack)

func travel(idx):
	act("sail",int(farm.s.voyage.runs),idx)

func land(idx):
	act("land",int(farm.s.voyage.runs),idx)

func back():
	act("back",int(farm.s.voyage.runs),0)

func replay()->Dictionary:return Sea._replay(farm.s.voyage)

func test_start():
	fresh()
	var untouched=farm.s.duplicate(true)
	check(Sea.valid(farm.s),"old farm")
	check(Sea._state(farm.s).trip.is_empty() and untouched==farm.s,"view must not mutate old saves")
	for cmd in [[],["launch",0,0,0],["launch","1",-1,0],["launch","1",12,0],["launch","1",0,-1],["launch","1",0,1],["launch","1",3,0],["launch","1",1,0],["refit","hold",0,0],["sail","0",0,0],["launch","1",INF,0],["launch","1",.5,0],["launch","1",0,true],["day","1",0,0]]:
		reject(cmd)
	farm.s.money=8
	reject(["launch","1",0,0])
	farm.s.money=480
	farm.s.day=2
	reject(["launch","1",0,0])
	farm.s.day=1
	launch()
	check(farm.s.inv.bread==1 and farm.s.money==468,"exact launch fee")
	reject(["launch","1",0,revision()])
	reject(["refit","hold",0,revision()])
	reject(["land","1",0,revision()])
	reject(["sail","1",10,revision()])
	reject(["sail","2",0,revision()])
	reject(["back","1",1,revision()])
	var plan=Sea._quote(farm.s.voyage,replay(),0,false)
	travel(0)
	check(replay().hull==5-plan.hit and replay().food==8-plan.food,"quoted costs")
	reject(["sail","1",0,revision()])
	reject(["land","1",3,revision()])
	var id=Sea.PORTS[plan.port][1]
	var start=int(farm.s.inv.get(id,0))
	land(0)
	var manifest=replay()
	check(start==int(farm.s.inv.get(id,0)),"cargo must stay on board")
	reject(["land","1",0,revision()])
	var json=JSON.parse_string(JSON.stringify(farm.s))
	check(Sea.valid(json) and farm.validate(json),"JSON round trip")
	farm.s=json
	farm.s.day=9
	check(manifest==replay(),"season change while at sea")
	back()
	check(int(farm.s.inv[id])==start+(manifest.goods[id]+1)/2,"partial settlement")
	check(farm.s.voyage.sea[0]==0 and farm.s.voyage.medals==0,"no completion bonus on early return")
	reject(["back","1",0,revision()])
	reject(["launch","9",3,revision()])

func test_errors():
	fresh()
	stock()
	launch()
	travel(0)
	land(0)
	for malformed in [null,{},-1,{"rev":-2}]:
		check(not Sea.valid({"day":1,"voyage":malformed}),"malformed save accepted")
	for value in [[],[1],{},null,.1,-1]:
		for field in ["ship","sea","medals","seen","relics","trip","rev"]:
			var fake=farm.s.duplicate(true)
			fake.voyage[field]=value
			if field=="trip" and value is Dictionary and value.is_empty():continue
			check(not Sea.valid(fake),"malformed %s accepted"%field)
	for path in [[0,2],[false],[0,0,0,0,0,0,0,0,0],[0,1.5],[-1]]:
		var bad=farm.s.duplicate(true)
		bad.voyage.trip.path=path
		check(not Sea.valid(bad),"illegal trail")
	for attr in [{"day":2},{"zone":-1},{"pack":6},{"day":0},{"zone":1}]:
		var bad=farm.s.duplicate(true)
		bad.voyage.trip.merge(attr,true)
		check(not Sea.valid(bad),"malformed manifest")
	var copy=farm.s.duplicate(true)
	copy.voyage.seen=0
	check(not Sea.valid(copy),"missing island")
	copy=farm.s.duplicate(true)
	copy.voyage.medals+=100
	check(not Sea.valid(copy),"unearned medals")
	copy=farm.s.duplicate(true)
	copy.voyage.relics=0xffff
	check(not Sea.valid(copy),"unearned relics")
	copy=farm.s.duplicate(true)
	copy.voyage.trip["goods"]={"chip":50}
	check(not Sea.valid(copy),"injected loot")

# Search for a safe route with the most cargo stops.
func best(v,r,trail:=[]):
	if r.wreck:return []
	if r.step==5:return [r.loads,trail]
	if r.port>=0:
		var take=r.duplicate(true)
		Sea._land(v,take,0)
		var one=best(v,take,trail+[0])
		if one and one[0]==4:return one
		var stay=r.duplicate(true)
		Sea._land(v,stay,1)
		var two=best(v,stay,trail+[1])
		return two if two and (not one or two[0]>one[0]) else one
	var found=[]
	for ix in (2 if r.step==4 else 4):
		var next=r.duplicate(true)
		if not Sea._move(v,next,ix):continue
		var result=best(v,next,trail+[ix])
		if result and (not found or found[0]<result[0]):found=result
		if found and found[0]==4:return found
	return found

func refresh(_keep:=false):
	ui.clear(body)
	voyage.render(self,"voyage",body)

func ask(_message,callback):callback.call()
func do(_action,args):
	voyage.execute(farm,args)
	refresh()

func snap(tag:String,tab:=0):
	body.size=Vector2(964,520)
	voyage._tab=tab
	refresh()
	for i in (6 if shots else 3):await process_frame
	var size=body.get_combined_minimum_size()
	check(size.x<=944,"panel overflow %s: %s"%[tag,size])
	check(size.y<=565,"panel height %s: %s"%[tag,size])
	if shots:
		print(tag," min ",size)
		await RenderingServer.frame_post_draw
		var image=root.get_texture().get_image()
		image.get_region(Rect2i(0,0,965,526)).save_png(shots+tag+".png")

func speedrun():
	fresh()
	var old=farm.s.duplicate(true)
	await snap("start")
	check(farm.s==old,"preview wrote new state")
	await snap("empty",2)
	await snap("dock",1)
	stock()
	for season in 4:
		farm.s.day=1+season*7
		for zone in 4:
			var v=Sea._state(farm.s)
			var before=Sea._cycle(v)
			launch(zone,0 if season==0 and zone==0 else 2)
			v=farm.s.voyage
			var chart=Sea._islands(Sea._key(v))
			check(chart[6]!=chart[7],"last lane choice duplicated")
			var choices=best(v,replay())
			check(choices.size()==2,"unreachable sea %d month %d"%[zone,season])
			if not choices:return
			var path=choices[1]
			for i in path.size():
				if i%2==1:land(path[i])
				else:travel(path[i])
				if zone==0 and season==0:
					match i:
						0:await snap("land")
						1:await snap("route")
						7:await snap("finish")
				if i==3 and zone==3 and season==3:
					await snap("polar")
					await snap("ledger",3)
			check(v.trip.is_empty() and v.sea[zone]==season+1,"failed completion")
			check(Sea._cycle(v)==before+int(zone==3),"loop rank")
			check(Sea._has(v.relics,zone*4+season),"seasonal relic")
			check(farm.validate(farm.s) and Sea.valid(JSON.parse_string(JSON.stringify(farm.s))),"settlement integrity")
			for part in 4:
				var level=int(v.ship[part])
				if level<3 and v.medals>=[1,3,6][level]:
					var tag=Sea.PARTS[part]
					reject(["refit",tag,(level+1)%3,revision()])
					act("refit",tag,level)
					check(v.ship[part]==level+1,"upgrade not applied")
	check(int(farm.s.voyage.relics)==65535,"all 16 relics")
	check(farm.s.voyage.ship==[3,3,3,3],"all upgrades accessible")
	# Visit any missing ports. Each is reachable within three crossings;
	# no end-of-route payment is needed to collect discovery bonuses.
	var state=farm.s.voyage
	for island in 24:
		if Sea._has(state.seen,island):continue
		var before=int(farm.s.inv.get("crystal",0))
		var silicon=int(farm.s.inv.get("chip",0))
		var zone:=island/6
		launch(zone,2)
		var idx:=Sea._islands(Sea._key(state)).find(island%6)
		for k in range(idx/2+1):
			travel((idx%2)*2+1)
			if k<idx/2:land(1)
		check(Sea._has(state.seen,island),"unreachable island")
		check(farm.s.inv.crystal==before+2*int(Sea._count(state.seen,6,zone*6)==6),"island bonus")
		check(farm.s.inv.chip==silicon+4*int(Sea._count(state.seen,24)==24),"atlas bonus")
		back()
	check(int(state.seen)==0xffffff,"all 24 islands")
	await snap("complete",1)
	ui.reduced=true
	await snap("album",2)
	ui.reduced=false
	await snap("summary",3)

func failures_at_sea():
	fresh()
	stock()
	var sunk=false
	var hungry=false
	for day in range(2,30):
		farm.s.day=day
		launch(0,0)
		var v=farm.s.voyage
		for i in 5:
			var r=replay()
			var style:=int(hungry)
			var next=Sea._quote(v,r,0,bool(style))
			if next.food>r.food:
				hungry=true
				reject(["sail",str(v.runs),style,revision()])
				back()
				break
			travel(style)
			if not v.trip:
				if v.log.outcome==0:
					sunk=true
					for k in v.log.goods:
						check(v.log.goods[k]==int(r.goods[k])/3,"wreck cargo rescue")
				break
			land(0)
		if sunk and hungry:break
	check(sunk,"hull loss")
	check(hungry,"provision shortage")

func begin():
	root.size=Vector2i(1280,720)
	root.add_child(body)
	test_start()
	test_errors()
	await speedrun()
	failures_at_sea()
	print("Voyage: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
