extends SceneTree
const D=preload("res://src/decor_core.gd")
var app
var e
var failed=0

func check(ok,note):
	if not ok:
		failed+=1
		push_error(note)

func _initialize():
	go.call_deferred()

func frame():
	for i in 2:await process_frame

func input(pos,down,index=0):
	var ev=InputEventScreenTouch.new()
	ev.pressed=down
	ev.index=index
	ev.position=e._viewport(pos)
	root.push_input(ev,true)

func drag(pos,index=0):
	var ev=InputEventScreenDrag.new()
	ev.index=index
	ev.position=e._viewport(pos)
	root.push_input(ev,true)

func click(id):
	if not e.hits.has(id):
		check(false,"Missing button "+id)
		return
	var p=e.hits[id].get_center()
	input(p,true)
	input(p,false)
	await frame()

func shot(name):
	if not OS.get_environment("SCREEN"):return
	app.toast_box.hide()
	await frame()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SCREEN")+name+".png")

func layout():
	for id in e.hits:
		var hit=e.hits[id]
		check(Rect2(Vector2.ZERO,e.size).encloses(hit),"Out of bounds "+id)
		for other in e.hits:
			if other!=id:check(not e.hits[other].intersects(hit),"Overlap "+id+" "+other)

func go():
	root.size=Vector2i(1280,720)
	app=preload("res://main.tscn").instantiate()
	app.storage._root="user://decor-tests-%d/"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(app.storage._root)
	root.add_child(app)
	app.settings.survey=true
	app.settings.detail=0
	app.world.detail=0
	app.start_play()
	app.timer=-10000.
	var original=app.world.survey_center
	app.open("decor")
	e=app.modal.get_child(-1)
	await frame()
	check(app.page=="decor","Opens editor")
	if app.page!="decor":quit(1);return
	layout()
	await shot("01-decor")
	await click("notes")
	layout()
	await shot("08-journal")
	await click("back")
	await click("type:1")
	await click("shift:1")
	await click("pick:0")
	check(e.id==7,"Pick tidal wheel")
	await click("rotate")
	await click("build")
	check(e.existing and e.cell.dir==1,"Place rotated house")
	var home=e.site
	layout()
	await shot("02-wheel")
	await click("partner")
	check(e.mode==2 and D.family(e.id)==2,"Pair asters")
	layout()
	await click("build")
	await click("build")
	check(e.existing and D.mature(app.farm.s,e.cell),"Water and bloom")
	await click("build")
	check(D.state(app.farm.s).stamps>0,"Press flowers")
	await shot("03-aster")
	await click("next")
	check(e.site==home,"Locate next object")
	await click("build")
	check(app.farm.s.inv.get("fish",0)>0,"Receive gift")
	await click("type:2")
	await click("groups")
	layout()
	await click("group:14")
	await click("pick:9")
	layout()
	check(D.title(e.id)=="蓝花楹","Direct palette navigation")
	await shot("04-trees")
	await click("notes")
	layout()
	await click("back")
	await click("build")
	check(e.existing and not D.mature(app.farm.s,e.cell),"Planted tree starts small")
	var time=app.farm.s.hour
	await frame()
	await create_timer(.46).timeout
	check(app.farm.s.hour>time,"Farm clock keeps ticking in editor")
	app.farm.s.hour+=(D.remaining(app.farm.s,e.cell)-1)/60.
	await create_timer(1.68).timeout
	check(D.mature(app.farm.s,e.cell),"Ages inside editor without water")
	check(app.decor.layer.placed[D.World.key(e.site.x,e.site.y)].key==e.id,"Bud mesh automatically replaced")
	check(app.save_now(),"Save while editing")
	var saved=app.storage.read(app.slot)
	check(app.valid(saved),"Stored garden validates on disk")
	check(D.state(saved)==JSON.parse_string(JSON.stringify(D.state(app.farm.s))),"Live placements and album persisted")
	var p=e.field.get_center()
	input(p,true)
	drag(p+Vector2(-101,33))
	input(p+Vector2(-101,33),false)
	var before=app.world.survey_size
	input(p,true)
	input(p+Vector2.LEFT*55,true,1)
	drag(p+Vector2.LEFT*103,1)
	input(p+Vector2.LEFT*103,false,1)
	input(p,false)
	check(app.world.survey_size<before,"Pinch zoom")
	await click("guide")
	layout()
	await click("back")
	await click("mail")
	layout()
	await shot("06-letters")
	await click("find")
	check(e.existing and e.id==D.commission(app.farm.s),"Letter locates matching gift")
	app.fit_interfaces(Rect2(48,31,961,591))
	await frame()
	layout()
	await shot("07-safe")
	app.fit_interfaces(Rect2(0,0,1280,720))
	await frame()
	await click("next")
	await click("erase")
	layout()
	await click("confirm")
	check(not e.existing,"Dismantle")
	await click("exit")
	check(app.page=="" and app.world.survey_center==original,"Restore lens")
	app.decor.requested=1119
	app.open("decor")
	e=app.modal.get_child(-1)
	await frame()
	check(e.id==1119 and app.decor.requested==-1,"Registry")
	await shot("05-registry")
	app.close()
	check(app.farm.validate(app.farm.s),"Editor leaves valid game")
	app.load_local(app.slot)
	await frame()
	check(D.album(app.farm.s)==D.album(saved) and D.cells(app.farm.s)==D.cells(saved),"Restored from disk")
	print("Decor editor failures ",failed)
	quit(int(failed>0))
