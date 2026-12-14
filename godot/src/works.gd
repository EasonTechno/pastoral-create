extends "res://src/works_core.gd"
## The editor is disposable. The 3D mechanism layer stays in the live world.
const SceneParts=preload("res://src/works_models.gd")
const Designer=preload("res://src/works_editor.gd")
var layer

func install(a):
	if is_instance_valid(layer):return
	layer=SceneParts.new()
	layer.app=a
	a.world.add_child(layer)

func reset():
	if is_instance_valid(layer):layer.reset()

func mount(a):
	install(a)
	Designer.new().mount(a,layer)

func render(a,_page,_body):
	mount(a)
