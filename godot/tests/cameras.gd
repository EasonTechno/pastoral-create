extends SceneTree
var app
var dest=OS.get_environment("SCREEN")
func _initialize():go.call_deferred()
func shot(id):
 for i in 4:await process_frame
 app.base.modulate.a=1.
 if dest:
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(dest+id+".png")
func go():
 root.size=Vector2i(1280,720)
 app=preload("res://main.tscn").instantiate()
 app.storage._root="user://preview/"
 DirAccess.make_dir_recursive_absolute("user://preview/")
 root.add_child(app)
 app.settings.survey=false
 await shot("home")
 app.start_play()
 app.timer=-9999.
 await shot("playing")
 app.cycle_view()
 await shot("fps")
 app.cycle_view()
 app.equip("chest")
 app.world.focus=app.world.pick(Vector2(510,250))
 app.focus_delay=90
 await shot("aerial")
 app.cycle_view()
 app.equip("can")
 app.farm.s.day=6
 await shot("festival")
 app.settings.touch=true
 app.setting("detail",0)
 app.build_screen()
 root.size=Vector2i(1560,720)
 app.farm.s.day=24
 app.farm.s.hour=17.6
 await shot("winter")
 app.farm.s.day=1
 app.farm.s.hour=9.5
 await shot("mobile")
 app.playing=false
 quit()
