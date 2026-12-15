extends SceneTree
## Exercise the actual entry scene and asynchronous loader. Never preload the
## main scene in this test. Cold loads and cached restarts must both work.
var failed=0
func _initialize():go.call_deferred()

func check(ok,hint):
 if not ok:
  failed+=1
  print("FAILED: ",hint)

func go():
 var path=ProjectSettings.get_setting("application/run/main_scene")
 check(path=="res://overture.tscn","animation is the exported entry scene")
 for tap in [false,true]:
  check(change_scene_to_file(path)==OK,"launch")
  await process_frame
  await process_frame
  var opening=current_scene
  if not opening:quit(1);return
  opening.skip=false
  opening.art.reduced=false
  if tap:
   var finger=InputEventScreenTouch.new()
   finger.index=0
   finger.position=Vector2(542,320)
   finger.pressed=true
   root.push_input(finger,true)
   check(opening.skip,"tap to skip")
   finger.pressed=false
   root.push_input(finger,true)
  var previous=0.
  var elapsed=0.
  var limit=Time.get_ticks_msec()+30000
  while current_scene==opening and Time.get_ticks_msec()<limit:
   if opening.stage<0:break
   check(opening.art.progress>=previous,"loading progress should never jump back")
   previous=opening.art.progress
   elapsed=opening.intro
   await process_frame
  if not current_scene or current_scene.name!="Valley":
   print("FAILED: startup timeout")
   quit(1)
   return
  check(current_scene.initialized and current_scene.is_processing_input(),"handoff")
  check(not current_scene.playing and not current_scene.page,"no tap leaks into the menu")
  check(tap or elapsed>=3.68,"ordinary animation duration")
  await process_frame
  check(root.get_node_or_null("Overture")==null,"dispose intro")
 print("Opening handoff failures: ",failed)
 quit(failed)
