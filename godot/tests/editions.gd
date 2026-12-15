extends SceneTree
var a
var failures=0
var output=OS.get_environment("PRINTS")
func _initialize():run.call_deferred()
func run():
 root.size=Vector2i(1564,720) if not OS.get_environment("PHONE_PROOFS") else Vector2i(2608,1200)
 a=preload("res://main.tscn").instantiate()
 a.storage._root="user://edition-%d/"%Time.get_ticks_usec()
 DirAccess.make_dir_recursive_absolute(a.storage._root)
 root.add_child(a)
 a.settings.reduced=true
 a.ui.reduced=true
 a.settings.touch=true
 a.new_farm({"text":"日光试版"})
 a.set_process(false)
 a.base.hide()
 a.notices.hide()
 a.arrival.hide()
 a.world.detail=int(OS.get_environment("ART_DETAIL")) if OS.has_environment("ART_DETAIL") else 1
 a.world.apply_detail()
 for i in 4:await process_frame
 var previous=[]
 for setup in [["folio",10.,22.,Vector2(0,-8.5)],["wide",10.,17.,Vector2(0,-1.8)],["town",10.,19.5,Vector2(0,-7.3)],["mill",17.75,11.7,Vector2(3,-12.8)],["forge",15.5,7.3,Vector2(2,-5.)],["night",22.,12.,Vector2(0,-7)],["portrait",12.,6.,Vector2.ZERO],["horizon",16.,8.,Vector2.ZERO]]:
  if OS.get_environment("PROOF_SCENE") and not setup[0] in OS.get_environment("PROOF_SCENE").split(","):continue
  if setup[0] in ["portrait","horizon"]:
   a.world.survey=false
   a.world.zoom=4.5
   a.world.yaw=.095
   a.world.pitch=.18 if setup[0]=="portrait" else .045
   if setup[0]=="horizon":a.world.yaw=-.34
   a.world.reset()
  a.farm.s.hour=setup[1]
  a.world.survey_size=setup[2]
  a.world.survey_center=setup[3]
  a.world.advance(.01)
  previous.clear()
  for i in a.medium.NAMES.size():
   a.medium.apply(i,1,a.farm.daylight())
   a.world.advance(0.)
   a.medium.plate.visible=not OS.has_environment("NO_SURFACE")
   a.medium.study(OS.has_environment("PROOF_VALUES"),a.farm.daylight())
   if a.medium.plate.material.shader!=(a.medium.VALUE_STUDY if a.medium.values else a.medium.PLATES[i]):failures+=1
   for j in 2:await process_frame
   if not output:continue
   await RenderingServer.frame_post_draw
   var frame=root.get_texture().get_image()
   var tag=setup[0]+str(i)
   frame.save_png(output+tag+".png")
   frame.resize(96,48,Image.INTERPOLATE_LANCZOS)
   var print_hash=hash(frame.get_data())
   if print_hash in previous:failures+=1
   previous.append(print_hash)
   print(tag," ",print_hash)
 a.queue_free()
 await process_frame
 print("Five editions: ",failures," failures")
 quit(int(failures>0))
