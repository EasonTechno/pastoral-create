extends SceneTree
const W=preload("res://src/works_core.gd")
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
	for i in 4:await process_frame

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

func tile(x,z):
	var p=e._center(Vector2i(x,z),.35)
	input(p,true)
	input(p,false)
	await frame()

func go():
	root.size=Vector2i(1280,720)
	app=preload("res://main.tscn").instantiate()
	app.storage._root="user://works-tests-%d/"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(app.storage._root)
	root.add_child(app)
	app.settings.survey=true
	app.settings.detail=0
	app.world.detail=0
	app.start_play()
	app.timer=-10000.
	var original=app.world.survey_center
	app.open("works")
	e=app.modal.get_child(-1)
	await frame()
	check(app.page=="works","Opens editor")
	layout()
	await shot("01-welcome")
	await click("preview")
	await tile(-3,0)
	check(e.cells.size()==8,"Place starter windmill")
	await tile(-3,0)
	check(e.focus=="-3,0","Inspect bearing")
	await shot("02-wind")
	layout()
	await click("coupling")
	layout()
	await click("mask:1")
	await click("commit_ports")
	check(e.cells["-3,0"].mask==13,"Edit mechanical ports")
	await click("group1")
	await click("part:clutch")
	await tile(0,2)
	await tile(0,2)
	await click("set")
	await click("qty:10")
	await click("apply")
	check(e.cells["0,2"].level==11,"Edit program channel")
	await click("group2")
	await click("part:feed")
	await tile(-5,2)
	await tile(-5,2)
	await click("set")
	await click("forward")
	layout()
	await click("prev")
	await click("item:wood")
	await click("apply")
	check(e.cells["-5,2"].item=="wood","Pick feeder item")
	await click("group1")
	await click("part:sensor")
	await tile(0,1)
	await tile(0,1)
	await click("set")
	await click("opt:4")
	await click("polarity")
	await click("qty:1")
	await click("apply")
	layout()
	check(e.cells.get("0,1",{}).get("opt",0)==4+W.SENSE.size(),"Sensor threshold editor")
	app.do("works",["clear","",-9,-4,4,6,0,W.state(app.farm.s).rev])
	await frame()
	await click("plans")
	await click("plan:6")
	layout()
	await shot("03-factory")
	await click("preview")
	await tile(-2,2)
	await click("pilot")
	layout()
	await click("drive0")
	check(e.cells.has("-1,2"),"Drive crawler")
	await shot("04-crawler")
	await click("park")
	await click("group2")
	await click("part:belt")
	var a=e._center(Vector2i(-6,3))
	var b=e._center(Vector2i(-4,3))
	input(a,true)
	drag(b)
	input(b,false)
	await frame()
	check(e.cells.has("-5,3"),"Drag belt stroke")
	var zoom=app.world.survey_size
	input(a,true)
	input(b,true,1)
	drag(b+Vector2(92,0),1)
	input(b,false,1)
	input(a,false)
	await frame()
	check(app.world.survey_size<zoom,"Pinch zoom")
	await click("inspect")
	await click("help")
	await click("forward")
	layout()
	await click("back")
	app.fit_interfaces(Rect2(0,0,1032,666))
	await frame()
	layout()
	await click("group4")
	await click("part:bearing")
	layout()
	await click("close")
	check(app.page=="" and app.world.survey_center==original,"Restore camera")
	check(app.works.layer.visible_parts.size()>0,"3D part layer persists")
	check(app.valid(app.farm.s),"Valid full save")
	print("Works UI: ",failed," failures")
	quit(int(failed>0))
