extends "res://tests/orthographic.gd"
## Record with --fixed-fps 30 --write-movie. The film uses real touch input
## for the harvest. The camera and sun move on a compressed timeline.
func go():
 root.size=Vector2i(1280,720)
 app=preload("res://main.tscn").instantiate()
 DirAccess.make_dir_recursive_absolute(temp)
 app.storage._root=temp
 app.audio.render_without_device=true
 root.add_child(app)
 app.settings.touch=true
 app.settings.detail=0
 app.world.detail=0
 app.settings.reduced=false
 app.new_survey=true
 app.new_farm({"text":"星穗谷"})
 app.toast_box.hide()
 app.timer=-9999.
 app.layer.add_child(marks)
 marks.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var start=Vector2.ZERO
 var finish=Vector2.ZERO
 var origin=Vector2(0,-1)
 var orchard=Vector2(-10.8,2.6)
 for frame in 396:
  marks.clock=frame/30.
  marks.queue_redraw()
  match frame:
   22:
    start=bed(-6,0,.46)
    finish=bed(-3,0,.46)
    contact(1,start)
   67:lift(1)
   116:app.open("journey")
   172:app.close()
  if frame>34 and frame<67:
   slide(1,start.lerp(finish,smoothstep(34.,66.,frame)))
  var pan=smoothstep(180.,228.,frame)*(1.-smoothstep(261.,326.,frame))
  if frame>=180 and frame<=327:
   app.world.survey_size=20.-9.1*pan
   app.world.pan_to(origin.lerp(orchard,pan))
  if frame>=250:
   app.farm.s.hour=lerpf(8.18,17.28,smoothstep(250.,310.,frame))+3.47*smoothstep(320.,378.,frame)
   app.hud_update()
  if frame>=365 and frame<=386:
   app.audio.configure(app.settings.volume*(1.-smoothstep(365.,386.,frame)),true)
  await process_frame
 var good=app.farm.s.stats.get("harvest",0)==4 and app.journey.stage(app.farm.s)==1
 print("New farm film: ",app.farm.s.stats," ",good)
 app.playing=false
 for file in DirAccess.get_files_at(temp):DirAccess.remove_absolute(temp+file)
 DirAccess.remove_absolute(temp)
 quit(0 if good else 1)
