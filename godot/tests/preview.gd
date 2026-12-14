extends SceneTree
var app
var dest=OS.get_environment("SCREEN")
var failures=0
func _initialize():go.call_deferred()
func shot(id):
 for i in (4 if dest else 3):
  await process_frame
 app.base.modulate.a=1.
 if app.page:
  app.modal.get_child(-1).get_child(0).modulate.a=1.
  var width=app.body.get_combined_minimum_size().x
  if width>app.scroll.size.x or app.scroll.size.y>620:failures+=1
  print("%s min %d x %d at %s"%[id,width,app.body.get_combined_minimum_size().y,app.scroll.size])
 if dest:
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(dest+id+".png")
func go():
 root.size=Vector2i(1280,720)
 app=preload("res://main.tscn").instantiate()
 app.storage._root="user://preview/"
 DirAccess.make_dir_recursive_absolute("user://preview/")
 root.add_child(app)
 await shot("title")
 app.open("new")
 await shot("new")
 app.start_play()
 app.timer=-9999.
 await shot("play")
 app.settings.touch=true
 app.build_screen()
 await shot("touch")
 app.farm.s.hour=22.
 await shot("eve")
 app.settings.touch=false
 app.farm.s.hour=8.
 app.farm.s.day=6
 app.build_screen()
 app.machine_key=app.farm.s.machines.keys()[0]
 app.animal="cat"
 app.fish_tile=Vector2i(9,0)
 for id in ["more","journey","apiary","theatre","voyage","guild","kitchen","expedition","renovate","almanac","book","settings","saves","friends","home","animal","map","fish","mods","help","bag","seeds","craft","market","tech","machine","breed","online"]:
  app.open(id)
  await shot(id)
  app.close()
 app.playing=false
 print("Screen smoke failures: ",failures)
 quit(failures)
