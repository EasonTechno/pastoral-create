extends SceneTree
## Exercise both approaches and day rollover through the same host API as guests.
const Atlas = preload("res://src/expedition.gd")
const UI = preload("res://src/ui.gd")
const Farm = preload("res://src/farm.gd")
var book=Atlas.new()
var farm=Farm.new()
var world={"survey_center":Vector2.ZERO}
var body=VBoxContainer.new()
var ui=UI.new()
var fail:=0
var checks:=0
var shots=OS.get_environment("EXPEDITION_SCREEN")

func _initialize():
	begin.call_deferred()

func check(ok: bool,why: String):
	checks+=1
	if not ok:
		fail+=1
		push_error(why)

func open(_screen):pass
func survey_to(x,z):world.survey_center=Vector2(x,z)
func refresh(_focus:=false):
	ui.clear(body)
	book.build(self)

func do(op,args):
	check(op=="expedition","wrong command")
	return book.perform(self,args)

func snap(id):
	body.size=Vector2(964,520)
	refresh()
	for _frame in (7 if shots else 4):await process_frame
	var layout=body.get_combined_minimum_size()
	check(layout.x<=944,"overflow in %s: %s"%[id,layout])
	if not shots:return
	print(id," min size ",layout)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots+id+".png")

func fresh():
	farm.start()
	book.reset()

func stock():
	for site in Atlas.SITES:
		for choice in [site[6],site[7]]:
			farm.s.inv[choice[1]]=500
	farm.s.energy=100

func reject(args: Array):
	var before=farm.s.duplicate(true)
	book.perform(self,args)
	check(farm.s==before,"action should not mutate shared farm: %s"%str(args))

func record(spot: int,option: int):
	var data: Array=Atlas.SITES[spot]
	var path: Array=data[option+6]
	var before=int(farm.s.inv[path[1]])
	var received=int(farm.s.inv.get(path[3],0))
	var energy=int(farm.s.energy)
	var args=["record",spot,option,int(farm.s.day)%1000000]
	book.perform(self,args)
	check(book._has(farm.s,spot),"missing specimen %s"%spot)
	check(farm.s.inv[path[1]]==before-path[2],"wrong cost")
	check(farm.s.inv[path[3]]==received+path[4],"wrong return")
	check(farm.s.energy==energy-3,"record energy")
	check(book.validate(farm.s) and farm.validate(farm.s),"save after record")
	reject(args)

func solve(planet: int):
	var s=farm.s
	var h=book._hunt(s,planet)
	var clue=book._trail(h[0],h[1])
	var args=["dig",h[1],clue.answer,int(s.day)%1000000]
	check(h[1]/7==planet and clue.answer!=clue.start,"trail")
	var p=Vector2i(int(clue.start)%3,int(clue.start)/3)
	for step in clue.steps.split("  ·  "):
		p+=Atlas.DIRECTIONS[Atlas.COMPASS.find(step)]
		check(p.x>=0 and p.y>=0 and p.x<3 and p.y<3,"trail out of bounds")
	check(clue.answer==p.y*3+p.x,"trail points at wrong tile")
	var count=int(s.stats.get("survey_cache",0))
	var seal=int(s.get("expedition",{}).get("seals",{}).get(str(planet),0))
	var reward=book._prize(s,h[1])
	var old=s.inv.get(reward[0],0)
	book.perform(self,args)
	check(s.inv.get(reward[0],0)>=old+reward[1],"cache goods")
	check(book._solved(book._hunt(s,planet)),"cache not marked")
	check(s.stats.get("survey_cache",0)==count+1,"cache stats")
	check(s.expedition.seals[str(planet)]==seal|(1<<book._season(int(s.day))),"season stamps")
	check(book.validate(s) and farm.validate(s),"save after dig")
	reject(args)
	reject(["dig",h[1],(clue.answer+1)%9,args[3]])

func test_host():
	fresh()
	var before=farm.s.duplicate(true)
	check(book.validate(farm.s),"3.0/3.1 compatibility")
	check(book.markers(farm.s).size()==1,"initial map")
	check(farm.s==before,"reading the journal wrote to an old save")
	for invalid in [[],[{},0,0,1],["record",true,0,1],["record",0,0,1.1],["record",-1,1,1],["record",21,0,1],["record",7,0,1],["record",0,2,1],["record",0,0,2],["record",1,0,1],["dig",0,1,1],["foo",0,0,1]]:
		reject(invalid)
	farm.s.inv.wood=0
	reject(["record",0,0,1])
	farm.s.energy=0
	stock()
	farm.s.energy=0
	reject(["record",0,1,1])
	for approach in 2:
		fresh()
		stock()
		for planet in 3:
			farm.s.planet=planet
			var base=planet*7
			record(base,approach)
			record(base+1,approach)
			check(not book._hunt(farm.s,planet),"two sites should not suffice")
			reject(["record",base+6,approach,1])
			record(base+2,approach)
			var h=book._hunt(farm.s,planet)
			var path=book._trail(h[0],h[1])
			var miss=(path.answer+1)%9
			if miss==path.start:miss=(miss+1)%9
			var args=["dig",h[1],miss,1]
			var energy=farm.s.energy
			book.perform(self,args)
			check(farm.s.energy==energy-1,"miss energy")
			reject(args)
			for n in range(3,7):
				record(base+n,approach)
			check(book._hunt(farm.s,planet)[1]==h[1],"missed treasure moved")
			solve(planet)
			check(book.markers(farm.s).size()==7,"all marks unlocked")
		check(farm.s.stats.get("survey_complete",0)==1,"all route bonus")
		for day in [2,8,15,22,29,6743]:
			farm.s.day=day
			farm.s.energy=100
			for p in 3:
				farm.s.planet=p
				reject(["dig",p*7,2,day-1])
				solve(p)
		check(book._stamp_count(farm.s,2)==4,"all seasonal stamps")
		var copy=JSON.parse_string(JSON.stringify(farm.s))
		check(book.validate(copy),"JSON roundtrip")
		copy.expedition.sites.erase("1")
		check(not book.validate(copy),"orphaned prerequisites")
	for invalid in [null,{},1,{"sites":null,"seals":{},"hunts":{}},{"sites":{"0":"x"},"hunts":{},"seals":{}},{"sites":{"-1":0},"hunts":{},"seals":{}},{"sites":{"00":1},"hunts":{},"seals":{}},{"sites":{},"hunts":{"0":[0,0,0]},"seals":{}},{"sites":{},"hunts":{},"seals":{"0":1}}]:
		check(not book.validate({"day":3,"expedition":invalid}),"rejected malformed record")

func begin():
	test_host()
	root.size=Vector2i(1280,720)
	root.add_child(body)
	fresh()
	await snap("overview")
	book.select(0)
	book.reset()
	await snap("offer")
	book._picked=6
	await snap("locked")
	stock()
	for planet in 3:
		farm.s.planet=planet
		for i in 7:record(planet*7+i,0)
		book.select(planet*7)
		book.reset()
		await snap("site%d"%planet)
		var hunt=book._hunt(farm.s,planet)
		book.select(hunt[1])
		book.reset()
		await snap("treasure%d"%planet)
		solve(planet)
		await snap("found%d"%planet)
	book._tab=2
	await snap("collection")
	print("Expedition: %d checks, %d failures"%[checks,fail])
	quit(1 if fail else 0)
