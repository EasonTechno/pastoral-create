extends "res://src/works_core.gd"
## The editor is disposable. The 3D mechanism layer stays in the live world.
const SceneParts=preload("res://src/works_models.gd")
const Designer=preload("res://src/works_editor.gd")
var layer
var requested=""

func install(a):
	if is_instance_valid(layer):return
	layer=SceneParts.new()
	layer.app=a
	a.world.add_child(layer)

func reset():
	if is_instance_valid(layer):layer.reset()

func mount(a):
	install(a)
	var editor=Designer.new()
	editor.mount(a,layer)
	if requested in PART:
		editor.group=CHAPTER.get(requested,0)
		for i in GROUPS.size():
			if requested in GROUPS[i]:
				editor.group=i
				break
		editor._select("put",requested)
		editor.queue_redraw()
	requested=""

func render(a,_page,_body):
	mount(a)
