extends SubViewport
## A single strip for all visible swatches and another for the selected
## miniature. Render only on a page turn or a change of blueprint.
const Paint=preload("res://src/pigments.gd")
var paint=Paint.new()
var camera=Camera3D.new()
var models=[]
var previous=[]
var pixels=90

func setup(width):
	pixels=width
	own_world_3d=true
	transparent_bg=true
	handle_input_locally=false
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	msaa_3d=Viewport.MSAA_2X if pixels>128 else Viewport.MSAA_DISABLED
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.position.z=9.
	add_child(camera)
	camera.current=true
	var sun=DirectionalLight3D.new()
	sun.rotation=Vector3(-.853,-.644,0.)
	sun.light_energy=.766 if pixels>128 else .91
	add_child(sun)
	paint.plain.next_pass=paint.figure.next_pass
	paint.plain.next_pass.set_shader_parameter("nib",1.52 if pixels>128 else .52)

func arrange(kiln,ids,dir=0):
	var signature=[ids,dir]
	if previous==signature:return
	previous=signature
	size=Vector2i(pixels,pixels*ids.size())
	camera.size=float(ids.size())
	for j in range(models.size(),ids.size()):
		var model=MeshInstance3D.new()
		add_child(model)
		model.material_override=paint.plain
		models.append(model)
	for j in models.size():
		var model=models[j]
		model.visible=j<ids.size()
		if not model.visible:continue
		var m=kiln.shape(ids[j])
		model.mesh=m
		var spin=Basis(Vector3.RIGHT,.378)*Basis(Vector3.UP,-.451-dir*PI*.5)
		var hull=Transform3D(spin,Vector3.ZERO)*m.get_aabb()
		var k=.985/maxf(hull.size.x,hull.size.y)
		var center=Vector3(0,(ids.size()-1)*.5-j,0)
		model.transform=Transform3D(spin*k,center-hull.get_center()*k)
	render_target_update_mode=SubViewport.UPDATE_ONCE

func stamp(canvas,p,span,j=0):
	var dest=Rect2(p-Vector2.ONE*span*.5,Vector2.ONE*span)
	canvas.draw_texture_rect_region(get_texture(),dest,Rect2(0,pixels*j,pixels,pixels))
