extends SceneTree
## Run with --headless for game and UI regression checks. Set KITCHEN_SNAP=1
## on a graphical display to render the plates into the Godot user folder.
const Kitchen = preload("res://src/kitchen.gd")
var errors := 0
var checks := 0

class Session:
	var farm = preload("res://src/farm.gd").new()
	var ui = preload("res://src/ui.gd").new()
	var story = preload("res://src/story.gd").new()
	var audio = Sound.new()
	var body = VBoxContainer.new()
	var kitchen = Kitchen.new()
	var guest = false
	func _init():
		farm.start()
		story.initialize(farm.s)
	func refresh(_keep = false):
		ui.clear(body)
		kitchen.build(self)
	func open(_id): pass
	func do(op,args):
		assert(op == "kitchen")
		kitchen.perform(self,args)
		refresh()
	class Sound:
		func sound(_id): pass

func _initialize():
	go.call_deferred()

func test(ok, why: String):
	checks += 1
	if not ok:
		print("FAILED: ",why)
		errors += 1

func action(a,kind,id):
	var k = a.kitchen._state(a.farm.s)
	return a.kitchen.perform(a,[kind,id,k.day,k.revision])

func reject(a,command):
	var backup = a.farm.s.duplicate(true)
	test(not a.kitchen.perform(a,command).is_empty() and backup==a.farm.s,"no changes on rejection "+str(command))

func early(a):
	var f = a.farm
	var s = f.s
	var diner = a.kitchen
	test(diner.validate(s),"legacy save")
	var backup = s.duplicate(true)
	test(diner._state(s).stars == 0 and s == backup,"read only on open")
	for cmd in [
		[],["serve/qiao","toast",1],["serve/qiao",0,1,0],
		["serve/qiao","toast",1,0.5],["serve/qiao","toast",1,INF],
		["serve/qiao","missing",1,0],["serve/qiao","nest",1,0],
		["serve/qiao","toast",2,0],["serve/qiao","toast",1,1],
		["serve/su","toast",1,0],["serve/su","slaw",1,0],["taste","toast",1,0],
		["expand","mill",1,0],["alien","toast",1,0],
	]:
		reject(a,cmd)
	a.story.talk(s,"qiao")
	var bond = s.story.people.qiao.points
	var deal = diner._quote(f,diner._state(s),0,"toast",false)
	action(a,"serve/qiao","toast")
	test(s.money==480+deal.coins and s.inv.bread==1 and s.inv.copper==5,"first service and regular gift")
	test(s.story.people.qiao.points==bond+1 and a.story.valid(s),"met regular gains one point")
	test(diner.validate(s) and s.kitchen.stars==3 and s.kitchen.orders.qiao==["toast",3],"service recorded")
	reject(a,["serve/qiao","toast",1,0])
	reject(a,["serve/qiao","toast",1,1])
	s.energy = 21
	action(a,"taste","toast")
	test(s.energy==63 and s.inv.bread==0 and diner.validate(s),"staff meal restores energy")
	s.inv.bread = 1
	reject(a,["taste","toast",1,2])
	s.inv.carrot = 2
	reject(a,["serve/su","slaw",1,1])
	action(a,"serve/su","slaw")
	test(s.kitchen.orders.size()==2 and s.inv.carrot==0 and s.kitchen.stars==6,"fresh seat after stale action")
	test(s.story.people.su.points==0,"does not skip introduction")
	f.sleep()
	test(diner.validate(s) and diner._state(s).orders.is_empty(),"orders roll over tomorrow")
	reject(a,["taste","toast",1,3])
	s.inv.koi = 1
	for field in ["meal","tier","revision","sold","stars","day","orders","made","regulars"]:
		var bad = s.duplicate(true)
		bad.kitchen[field] = null
		test(not diner.validate(bad),"reject bad "+field)
	for orders in [{"su":["toast",3]}, {"ghost":["toast",3]}, {"su":{}},{"su":["slaw",2.5]}]:
		var bad = s.duplicate(true)
		bad.kitchen.orders = orders
		test(not diner.validate(bad),"invalid receipt")
	var bad = s.duplicate(true)
	bad.kitchen.made["alien"] = 1
	test(not diner.validate(bad),"reject unknown dish")

func buying(a):
	var f = a.farm
	var kitchen = a.kitchen
	f.start()
	a.story.initialize(f.s)
	var s = f.s
	s.inv.carrot = 1
	var quote = kitchen._basket(f,Kitchen.BOOK.slaw[1])
	test(quote.total==f.price("carrot",true) and quote.goods=={"carrot":1},"purchase only shortfall")
	test(not kitchen._basket(f,{"rare_grape":1}),"no premium stock shortcut")
	var cmd = "buy:serve/su:"+str(quote.total)
	reject(a,["buy:serve/su:1","slaw",1,0])
	reject(a,["buy:serve/qiao:"+str(quote.total),"slaw",1,0])
	s.inv.carrot = 0
	reject(a,[cmd,"slaw",1,0])
	s.inv.carrot = 1
	action(a,cmd,"slaw")
	test(s.money==480-quote.total and s.inv.carrot==2 and kitchen.validate(s),"validated restock")
	reject(a,[cmd,"slaw",1,0])
	action(a,"serve/su","slaw")
	test(s.kitchen.orders.has("su") and s.inv.carrot==0 and kitchen.validate(s),"cook purchased ingredients")

func progression(a):
	var f = a.farm
	var diner = a.kitchen
	f.start()
	a.story.initialize(f.s)
	f.s.money = 5000
	for item in f.items:
		f.s.inv[item] = 400
	for id in Kitchen.BOOK:
		var entry = Kitchen.BOOK[id]
		test(entry[2] > 0 and entry[2] <= 100,"restoration value")
		for item in entry[1]:
			test(f.items.has(item) and entry[1][item]>0,"valid recipe ingredient")
	var days = 30
	var extra_count = 0
	var skipped = 0
	for i in days:
		var day = int(f.s.day)
		for seat in 4:
			var k = diner._state(f.s)
			var style = diner._style(day,seat)
			var person = Kitchen.GUESTS[seat]
			var id = diner._menu(style)[int(k.tier)]
			var wish = diner._request(day,seat)
			test(f.items.has(wish),"known seasonal request")
			var normal = diner._quote(f,k,seat,id,false)
			var premium = diner._quote(f,k,seat,id,true)
			var extra = i%5 != 4 and not premium.natural
			if extra:
				extra_count += 1
				test(premium.stars==3 and premium.coins>normal.coins,"premium sale")
			elif not premium.natural:skipped += 1
			var before = f.s.inv[wish]
			action(a,("extra/" if extra else "serve/")+person,id)
			if extra:
				test(f.s.inv[wish]==before-1,"extra ingredient charged")
			test(diner.validate(f.s),"seat "+person+" day "+str(day))
			test(f.s.kitchen.revision==k.revision+1,"revision advances")
		f.s.energy = 0
		for id in Kitchen.BOOK:
			if diner._tier(id)<=f.s.kitchen.tier and not f.s.kitchen.made.has(id):
				action(a,"taste",id)
				break
		var oldlevel = f.s.kitchen.tier
		if oldlevel < 4:
			var step = Kitchen.EXPAND[int(oldlevel)]
			if step[0] <= f.s.kitchen.stars and step[1] <= f.s.kitchen.made.size():
				var money = f.s.money
				f.s.money = 0
				reject(a,["expand","mill",day,f.s.kitchen.revision])
				f.s.money = money
				action(a,"expand","mill")
				test(f.s.kitchen.tier==oldlevel+1 and f.s.money==money-step[2],"paid upgrade")
		f.s = JSON.parse_string(JSON.stringify(f.s,"",false,true))
		test(f.validate(f.s) and a.story.valid(f.s) and diner.validate(f.s),"save and load day "+str(day))
		f.sleep()
	test(extra_count>0 and skipped>0 and f.s.kitchen.sold==days*4,"base and personalized orders")
	test(f.s.kitchen.tier==4 and f.s.kitchen.made.size()==30,"all recipes reachable")
	for id in Kitchen.GUESTS:
		test(f.s.kitchen.regulars[id]>=7,"all gifts reachable "+id)

func view(a,title,snap=false):
	a.refresh()
	for i in 2:await process_frame
	var min_size = a.body.get_combined_minimum_size()
	test(min_size.x<=946 and min_size.y<=520,"layout "+title+" "+str(min_size))
	if snap and OS.get_environment("KITCHEN_SNAP"):
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://kitchen-"+title+".png")
		print(title," ",min_size)

func go():
	root.size = Vector2i(1280,720)
	var a = Session.new()
	var shell = a.ui.panel(root,a.ui.frame("f9d691","f9d691",1,0,0,0))
	shell.position = Vector2(158,100)
	shell.size = Vector2(964,520)
	var scroll = ScrollContainer.new()
	shell.add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(a.ui.fill(a.body))
	await view(a,"fresh",true)
	early(a)
	await view(a,"receipt",true)
	buying(a)
	progression(a)
	a.kitchen.reset()
	await view(a,"late",true)
	a.kitchen._tab = 2
	await view(a,"all",true)
	a.farm.s.kitchen.tier = 2
	await view(a,"expand",true)
	a.farm.s.kitchen.tier = 4
	a.kitchen._tab = 1
	for id in Kitchen.BOOK:
		a.kitchen._family = a.kitchen._group(id)
		a.kitchen._chosen = id
		await view(a,id,id in ["garden","tureen","cake","bento","chips"])
	a.kitchen.reset()
	a.farm.s.inv.clear()
	for guest in 4:
		a.kitchen._guest = guest
		a.kitchen._extra = true
		for id in a.kitchen._menu(a.kitchen._style(a.farm.s.day,guest)):
			a.kitchen._chosen = id
			await view(a,"missing-"+id,id=="jewel")
	a.ui.clear(a.body)
	shell.queue_free()
	await process_frame
	print("Kitchen: %d checks, %d failures" % [checks,errors])
	quit(1 if errors else 0)
