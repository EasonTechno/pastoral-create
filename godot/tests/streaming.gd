extends SceneTree
## Isolate the terrain streamer so headless checks need no save or network state.
var farm=preload("res://src/farm.gd").new()
var view=preload("res://src/valley.gd").new()
var look=0
var tool="hoe"
var net={"peers":{}}
var packs=null
var failures=0

func _initialize():go.call_deferred()

func check(ok,message):
 if not ok:
  failures+=1
  print("FAILED: ",message)

func settle():
 for i in 128:
  if view.build_queue.is_empty():return
  view.stream()
 check(false,"stream did not settle")

func model_at(k,x,z):
 for obj in view.chunks[k].get_children():
  if not obj.is_queued_for_deletion() and obj.position.x==x and obj.position.z==z:
   return obj
 return null

func go():
 farm.start()
 farm.dirty.connect(view.dirty)
 root.add_child(view)
 view.title=false
 view.detail=0
 view.setup(self)
 settle()
 var player=farm.s.player
 var initial=view.chunks.duplicate()
 for i in 32:
  player.x=.02 if i%2 else -.02
  view.stream()
 check(view.build_queue.is_empty() and initial==view.chunks,"small steps across spawn rebuilt terrain")
 player.x=10.
 view.stream()
 var edge=Vector2i(-2,0)
 check(view.chunks.has(edge) and view.chunks[edge].visible,"LOD replacement left a hole")
 settle()
 check(not view.chunks[edge].get_meta("near"),"old detail not retired")
 check(view.chunks[Vector2i(3,0)].get_meta("near"),"near terrain not promoted")
 player.x=0.
 view.stream()
 settle()
 await process_frame

 var left=Vector2i(-1,0)
 var wheat=model_at(left,-3,1)
 var other=model_at(left,-4,1)
 farm.act(-3,1,"hoe")
 view.stream()
 check(wheat and wheat.is_queued_for_deletion() and not model_at(left,-3,1),"stale crop after harvest")
 check(other and other==model_at(left,-4,1),"unrelated crop rebuilt")
 farm.act(-3,1,"seed")
 view.stream()
 check(model_at(left,-3,1)!=null,"seed not rendered")
 var oak=model_at(left,-7,2)
 farm.act(-7,2,"axe")
 view.stream()
 check(oak and not view._trees.has(oak) and not model_at(left,-7,2),"cut tree still in camera pass")
 var adjacent=view._tile_batches[Vector2i.ZERO].terrain
 farm.act(-1,0,"pick")
 view.stream()
 check(adjacent.is_queued_for_deletion(),"missing sidewall update across chunk seam")

 view.yaw=0.
 view.camera_move()
 var low=view.camera.position.y
 farm.s.edits["0,3"]={"h":4,"type":"stone"}
 view.dirty("0,3")
 view.stream()
 view.camera_move()
 check(view.camera.position.y>low,"new block missing from camera collision")
 farm.s.edits.erase("0,3")
 view.dirty("0,3")
 view.stream()
 view.camera_move()
 check(is_equal_approx(view.camera.position.y,low),"removed block still in camera collision")
 view.reset()
 await process_frame
 view.camera_move()
 check(view._tile_batches.size()==21,"unexpected mobile cache size after reset")
 print("Streaming failures: ",failures)
 quit(failures)
