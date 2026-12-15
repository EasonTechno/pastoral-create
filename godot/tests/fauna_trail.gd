extends SceneTree
const Trail=preload("res://src/fauna_trail.gd")
const Palette=preload("res://src/pigments.gd")
const Farm=preload("res://src/farm.gd")
var wildlife=Trail.new()
var palette=Palette.new()
var shadow_nodes={}
var home=Node3D.new()
var game={"settings":{"reduced":false}}
var title=false
var s={}
var checks=0
var issues=0
var shots=OS.get_environment("FAUNA_SCREEN")

func _initialize():start.call_deferred()

func check(ok,name_):
	checks+=1
	if not ok:
		issues+=1
		if issues<10:push_error(name_)

func sheet():
	var tiles=Node3D.new()
	root.add_child(tiles)
	var camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=14.6
	camera.position=Vector3(0,4,18)
	tiles.add_child(camera)
	camera.look_at(Vector3.ZERO)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-45.,15.,0.)
	tiles.add_child(sun)
	var sky=WorldEnvironment.new()
	sky.environment=Environment.new()
	sky.environment.background_mode=Environment.BG_COLOR
	sky.environment.background_color=Color("b7d6b4")
	tiles.add_child(sky)
	for i in 64:
		var actor=wildlife.create(i,palette.figure,null)
		check(actor.get_child_count()==3,"invalid articulation "+str(i))
		for piece in actor.get_children():
			check(piece.mesh.get_surface_count()==1,"unbatched "+str(i))
			var bounds=piece.mesh.get_aabb()
			check(bounds.has_volume() and bounds.size.length()<3.,"invalid geometry "+str(i))
		tiles.add_child(actor)
		actor.position=Vector3((i%8-3.5)*1.76,(3.5-i/8)*1.8-.71,0.)
		actor.rotation.y=-.54
	if shots:
		for j in 5:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(shots+"companions.png")
	tiles.hide()
	tiles.queue_free()

func start():
	root.size=Vector2i(1260,1260)
	var farm=Farm.new()
	farm.start()
	s=farm.s
	root.add_child(home)
	wildlife.update(self,.03)
	check(home.get_child_count()==0,"old farm unexpectedly gained a visitor")
	await sheet()
	farm.s.inv.berry=2
	for cmd in [["adopt",0,0,0],["track",24,0,Farm.Fauna.encode(Farm.Fauna.track(s.day,24))],["offer",24,0,0],["trail",24,0,0]]:
		var args=Farm.Fauna.args_for(s,cmd[0],cmd[1],cmd[2],cmd[3])
		var answer=Farm.Fauna.execute(farm,args)
		check(args[4]!=Farm.Fauna.state(s).rev,"visitor action rejected "+answer)
	wildlife.update(self,.03)
	check(home.get_child_count()==2,"one of the visitors is missing")
	for j in range(home.get_child_count()):
		var actor=home.get_child(j)
		check(actor.visible,"visitor not visible")
		var old=actor.transform
		wildlife.update(self,.12)
		check(actor.transform!=old,"visitor did not move")
		game.settings.reduced=true
		old=actor.transform
		wildlife.update(self,.20)
		check(actor.transform==old,"movement with reduced animations")
		game.settings.reduced=false
	title=true
	wildlife.update(self,.03)
	for pet in home.get_children():check(not pet.visible,"visitor on title")
	title=false
	farm.start()
	s=farm.s
	wildlife.update(self,.03)
	await process_frame
	check(home.get_child_count()==0,"visitor carried across slots")
	print("Fauna trail: %d checks, %d failures"%[checks,issues])
	quit(1 if issues else 0)
