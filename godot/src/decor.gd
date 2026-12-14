extends "res://src/decor_core.gd"
const SceneParts=preload("res://src/decor_models.gd")
const Designer=preload("res://src/decor_editor.gd")
var layer
var requested=-1

func install(a):
	if is_instance_valid(layer):return
	layer=SceneParts.new()
	layer.app=a
	a.world.add_child(layer)

func reset():
	requested=-1
	if is_instance_valid(layer):layer.reset()

func mount(a):
	install(a)
	var screen=Designer.new()
	screen.mount(a,layer)
	if requested>=0 and requested<TOTAL:screen._pick(int(requested))
	requested=-1

func render(a,_page,_body):
	mount(a)
