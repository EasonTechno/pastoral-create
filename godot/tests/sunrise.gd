extends SceneTree
## Regenerate the boot splash directly from the title's 3D scene.
## godot --path godot --fixed-fps 30 --script res://tests/sunrise.gd

func _initialize():
 render.call_deferred()

func render():
 root.size=Vector2i(1440,810)
 var a=preload("res://main.tscn").instantiate()
 a.storage._root="user://boot-preview/"
 DirAccess.make_dir_recursive_absolute(a.storage._root)
 root.add_child(a)
 for i in 12:await process_frame
 a.base.modulate.a=1.
 var column=a.base.get_child(1)
 var mark=column.get_child(0)
 mark.reparent(a.base,false)
 column.hide()
 a.base.get_child(2).hide()
 a.ui.anchor(mark,.035,.23,.475,.64)
 var title=a.outline(a.ui.label(a.base,"正在前往星穗谷",25,"fff0c4"),8,"233439",2)
 title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 a.ui.anchor(title,.035,.65,.475,.65,0,0,0,54)
 for i in 3:await process_frame
 await RenderingServer.frame_post_draw
 var path=OS.get_environment("SUNRISE")
 if path.is_empty():path="res://assets/sunrise.png"
 var status=root.get_texture().get_image().save_png(path)
 quit(status)
