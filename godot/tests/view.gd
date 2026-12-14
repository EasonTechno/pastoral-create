extends SceneTree
var farm=preload("res://src/farm.gd").new()
var look=0
var tool="hoe"
var net={"peers":{}}
var packs=null
func _initialize():go.call_deferred()
func go():
 farm.start()
 var view=preload("res://src/valley.gd").new()
 root.add_child(view)
 view.title=false
 view.setup(self)
 for i in 4:
  view.advance(.12)
  await process_frame
 root.get_texture().get_image().save_png(OS.get_environment("SCREEN")+".png")
 view.title=true
 for i in 3:
  view.advance(.12)
  await process_frame
 root.get_texture().get_image().save_png(OS.get_environment("SCREEN")+"-title.png")
 quit()
