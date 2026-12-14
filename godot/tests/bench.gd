extends SceneTree
## Exercises the real modal, coordinate transforms, host commands and gestures.
var app
var b
var failures = 0
var screen = OS.get_environment("SCREEN")

func _initialize():
	go.call_deferred()

func verify(ok, what):
	if not ok:
		print("FAILED: ",what)
		failures += 1

func frame():
	await process_frame
	await process_frame

func shot(id):
	if not screen: return
	app.toast_box.hide()
	await frame()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(screen+"bench_"+id+".png")

func touch(p, down, index=0):
	var e = InputEventScreenTouch.new()
	e.index = index
	e.position = b.get_global_transform_with_canvas()*p
	e.pressed = down
	root.push_input(e,true)

func mouse(p,which):
	for down in [true,false]:
		var e = InputEventMouseButton.new()
		e.position = b.get_global_transform_with_canvas()*p
		e.button_index = which
		e.pressed = down
		root.push_input(e,true)
	await frame()

func shortcut(code,ctrl=false):
	for down in [true,false]:
		var e = InputEventKey.new()
		e.pressed = down
		e.ctrl_pressed = ctrl
		e.keycode = code
		e.physical_keycode = code
		root.push_input(e,true)
	await frame()

func drag(p,index=0):
	var e = InputEventScreenDrag.new()
	e.index = index
	e.position = b.get_global_transform_with_canvas()*p
	root.push_input(e,true)

func click(id):
	verify(id in b.hits,"missing button "+id)
	if not b.hits.has(id): return
	var p = b.hits[id].get_center()
	touch(p,true)
	touch(p,false)
	await frame()

func at(x,y):
	return b.board.position+b.board.center(Vector2i(x,y))

func tile(x,y):
	touch(at(x,y),true)
	touch(at(x,y),false)
	await frame()

func check_layout():
	for id in b.hits:
		verify(Rect2(Vector2.ZERO,b.size).encloses(b.hits[id]),"hit inside safe area "+id)
		for other in b.hits:
			if id!=other: verify(not b.hits[id].intersects(b.hits[other]),"non-overlap "+id+", "+other)

func go():
	root.size = Vector2i(1280,720)
	app = preload("res://main.tscn").instantiate()
	app.storage._root = "user://bench-%d/"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(app.storage._root)
	root.add_child(app)
	app.start_play()
	app.timer = -1.e4
	app.farm.s.inv.wheat = 48
	app.open("bench")
	b = app.modal.get_child(-1)
	await frame()
	check_layout()
	await shot("draft")
	await click("try")
	verify(b.c.cells.size()>10,"install bakery")
	if not b.c.cells:
		quit(1)
		return
	await tile(8,3)
	var pins = b.c.cells["8,3"].pins
	await click("pin:1")
	verify(b.c.cells["8,3"].pins==(pins^2),"live roll edit")
	check_layout()
	await shot("drum")
	await click("part:sensor")
	await tile(1,1)
	await tile(1,1)
	await click("sensor")
	check_layout()
	await click("when:5")
	await click("threshold:8")
	await click("polarity:1")
	check_layout()
	await shot("sensor")
	await click("apply_sensor")
	verify(b.c.cells["1,1"].pins==141 and not b.report["1,1"].open,"sensor below nine wheat")
	await click("sensor")
	await click("polarity:0")
	await click("apply_sensor")
	verify(b.report["1,1"].open,"sensor threshold met")
	await click("remove")
	await tile(7,4)
	await click("toggle")
	verify(not b.c.cells["7,4"].engaged,"open clutch")
	await click("undo")
	verify(b.c.cells["7,4"].engaged,"undo")
	await click("redo")
	verify(not b.c.cells["7,4"].engaged,"redo")
	await click("play")
	verify(not b.c.running,"pause")
	await click("books")
	await click("save")
	check_layout()
	await shot("folio")
	verify(not b.c.books[0].is_empty(),"save blueprint")
	await click("back")
	await click("inspect")
	await click("clear")
	await click("clear_ok")
	verify(not b.c.cells,"clear")
	await click("group:0")
	await click("part:water")
	await tile(1,3)
	await click("group:3")
	check_layout()
	await shot("parts")
	var mp = b.hits["part:mill"].get_center()
	touch(mp,true)
	drag(at(6,3))
	touch(at(6,3),false)
	await frame()
	verify(b.c.cells.has("6,3"),"drag in from palette")
	await click("line")
	touch(at(1,3),true)
	drag(at(6,3))
	touch(at(6,3),false)
	await frame()
	verify(b.c.cells.size()==6,"draw transmission")
	await click("play")
	app.farm.tick(.21)
	await frame()
	verify(b.report.get("6,3",{}).get("rpm",0)>0,"transmission powered")
	touch(at(1,3),true)
	touch(at(3,3),true,1)
	drag(at(6,3),1)
	touch(at(2,3),false)
	touch(at(6,3),false,1)
	await frame()
	verify(b.board.zoom>1.5 and b.c.cells.size()==6,"pinch cancels stroke")
	await click("fit")
	await click("books")
	await click("slot:1")
	await click("copy")
	touch(at(1,3),true)
	drag(at(2,3))
	touch(at(2,3),false)
	await frame()
	verify(b.c.books[1].size()==2,"copy region")
	await click("book_turn")
	await click("flip")
	await click("paste")
	await tile(9,4)
	verify(b.c.cells.size()==8 and b.c.cells.has("9,5"),"rotate and paste")
	await click("books")
	await click("slot:0")
	await click("load")
	await click("load_ok")
	verify(b.c.cells.size()>10,"restore plan")
	await click("help")
	for i in b.HELP.size(): await click("next")
	await shot("guide")
	await click("back")
	app.fit_interfaces(Rect2(81,12,1032,666))
	await frame()
	await tile(8,3)
	await click("group:3")
	check_layout()
	await shot("inset")
	app.fit_interfaces(Rect2(Vector2.ZERO,root.get_visible_rect().size))
	await frame()
	root.size = Vector2i(2608,1200)
	await frame()
	await tile(5,1)
	await click("group:3")
	check_layout()
	await shot("wide")
	await click("books")
	await click("demo:2")
	await click("try")
	await click("try_ok")
	await frame()
	await tile(5,3)
	await shot("bells")
	await shortcut(KEY_ESCAPE)
	verify(not b.focus and app.page=="bench","escape cancels inspector")
	await mouse(at(3,3),MOUSE_BUTTON_LEFT)
	verify(b.focus=="3,3","mouse selection")
	var old_dir = b.c.cells["3,3"].dir
	await shortcut(KEY_R)
	verify(b.c.cells["3,3"].dir==(old_dir+1)%4,"rotate shortcut")
	await shortcut(KEY_Z,true)
	verify(b.c.cells["3,3"].dir==old_dir,"undo shortcut")
	await mouse(at(3,3),MOUSE_BUTTON_WHEEL_UP)
	verify(b.board.zoom>1.,"wheel zoom")
	await shortcut(KEY_0)
	verify(b.board.zoom==1.,"reset view shortcut")
	await mouse(at(3,3),MOUSE_BUTTON_RIGHT)
	await click("clear")
	app.do("clock",["play","",0,0,0,int(b.c.rev)])
	await click("clear_ok")
	verify(not b.c.cells.is_empty(),"ignore stale confirmation after peer edit")
	await click("close")
	verify(app.page=="" and not root.disable_3d,"return to farm and restore 3D")
	verify(app.valid(app.farm.s),"save validation")
	app.playing = false
	print("Bench interaction failures: ",failures)
	quit(failures)
