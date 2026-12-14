extends SceneTree
## Optional contact sheets for art review. Produces three 8 × 8 plates
## using the same in-game drawing code as the naturalist's journal.
const Life=preload("res://src/fauna_core.gd")
const Lens=preload("res://src/fauna_ink.gd")
var shots=OS.get_environment("FAUNA_SCREEN")
var ui={"reduced":true}
var farm={"s":{"day":3,"hour":8.0}}

func _initialize():start.call_deferred()
func refresh():pass

func start():
	if not shots or DisplayServer.get_name()=="headless":
		quit()
		return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1680,760)
	for j in 3:
		var sheet=Control.new()
		root.add_child(sheet)
		for i in 64:
			var lens=Lens.new()
			var tab=2 if j>0 else 0 if i<24 else 1
			lens.setup(self,tab,i if j<2 else i+64,0)
			lens.position=Vector2(i%8*210,i/8*95)
			lens.size=Vector2(420,190)
			lens.scale=Vector2(.5,.5)
			sheet.add_child(lens)
			lens.set_process(false)
		for k in 2:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(shots+"sheet%d.png"%j)
		sheet.queue_free()
		await process_frame
	quit()
