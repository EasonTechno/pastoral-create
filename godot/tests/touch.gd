extends SceneTree
## Exercise the live viewport dispatch. Step gameplay with a controlled clock
## so long presses are independent of headless CI's frame rate.
var app
var failures=0
var temp="user://test-touch-%d/"%Time.get_ticks_usec()

func _initialize():go.call_deferred()

func check(ok,hint):
 if not ok:
  failures+=1
  print("FAILED: ",hint)

func touch(id,pos,down,cancel=false):
 var e=InputEventScreenTouch.new()
 e.index=id
 e.position=pos
 e.pressed=down
 e.canceled=cancel
 root.push_input(e,true)

func drag(id,pos):
 var e=InputEventScreenDrag.new()
 e.index=id
 e.position=pos
 root.push_input(e,true)

func tap(id,pos):
 touch(id,pos,true)
 touch(id,pos,false)

func advance(count=1):
 for i in count:app._process(.05)

func center(key):
 return app.hud_targets[key].get_global_rect().get_center()

func harvest():
 return app.farm.s.stats.get("harvest",0)

func overhead():
 app.world.mode=2
 app.world.yaw=0.
 app.world.camera_move()

func tile(x,z):
 var pt=app.world.camera.unproject_position(Vector3(x,.45,z))
 check(app.world.pick(pt).get("k","")==app.W.key(x,z),"fixture picks %d,%d"%[x,z])
 return pt

func floating():
 var home=app.stick_base.get_global_rect().get_center()
 var pt=Vector2(268,457)
 touch(7,pt,true)
 check(app.stick_base.get_global_rect().get_center().is_equal_approx(pt),"floating pad centers on contact")
 drag(7,pt+Vector2(1,2))
 check(app.stick_axis==Vector2.ZERO,"minor jitter inside dead zone")
 drag(7,pt+Vector2(29,0))
 check(app.stick_axis.x>.3 and app.stick_axis.x<.8,"partial press walks")
 drag(7,pt+Vector2(153,0))
 check(is_equal_approx(app.stick_axis.x,1.),"full throw sprints")
 touch(7,pt,false,true)
 check(app.stick_axis==Vector2.ZERO and app.stick_base.get_global_rect().get_center().is_equal_approx(home),"cancel restores neutral pad")
 # Mirror the scaled and inset HUD used on cutout displays.
 app.base.scale=Vector2(.8,.8)
 app.base.position=Vector2(43,12)
 var scaled=app.base.get_global_transform()*pt
 touch(7,scaled,true)
 drag(7,scaled+Vector2(47,0))
 check(app.stick_axis.x>.99 and app.stick_base.get_global_rect().get_center().is_equal_approx(scaled),"scaled pad uses local throw and global center")
 touch(7,scaled,false)
 app.base.scale=Vector2.ONE
 app.base.position=Vector2.ZERO
 app.settings.floating=false
 var yaw=app.world.yaw
 touch(2,pt,true)
 drag(2,pt+Vector2(70,0))
 touch(2,pt,false)
 check(app.stick_axis==Vector2.ZERO and app.world.yaw<yaw,"fixed pad frees surrounding ground for orbit")
 app.settings.floating=true
 app.reset_camera()

func concurrent():
 var stick=app.stick_base.get_global_rect().get_center()
 var p=app.farm.s.player
 var x=p.x
 var yaw=app.world.yaw
 touch(4,stick,true)
 drag(4,stick+Vector2(55,0))
 touch(8,Vector2(830,325),true)
 drag(8,Vector2(881,327))
 touch(1,center("jump"),true)
 touch(6,center("slot1"),true)
 drag(6,center("slot3"))
 touch(6,center("slot3"),false)
 advance()
 check(p.x>x and app.world.speed_y>0 and app.world.yaw<yaw,"move, jump and orbit in one frame")
 check(app.selected==3 and app.page=="","slide selects only the final slot")
 touch(1,center("action"),false)
 touch(8,center("bag"),false)
 check(app.stick_axis.x>.8 and app.page=="" and harvest()==0,"releasing on foreign buttons cannot retarget")
 touch(4,center("book"),false)
 check(app.stick_axis==Vector2.ZERO and app.page=="","stick release over UI stops immediately")
 x=p.x
 advance(18)
 check(p.x==x and not app.world.moving,"no residual motion")
 app.reset_camera()
 tap(4,center("slot0"))

func pinch():
 overhead()
 var first=tile(-3,1)
 var other=tile(3,1)
 var yaw=app.world.yaw
 var zoom=app.world.zoom
 touch(1,first,true)
 touch(3,other,true)
 drag(3,other+Vector2(110,0))
 advance(9)
 check(app.world.zoom<zoom and app.world.yaw==yaw,"pinch zoom without orbit")
 touch(3,other+Vector2(110,0),false)
 drag(1,first+Vector2(14,0))
 var step=app.world.yaw-yaw
 drag(1,first+Vector2(28,0))
 check(step<0 and is_equal_approx(app.world.yaw-yaw,2.*step),"pinch survivor continues from its last point")
 touch(1,first,false)
 touch(8,first,true)
 touch(6,other,true)
 touch(8,first,false)
 touch(6,other,false)
 check(harvest()==0,"neither pinch release order taps or paints")
 app.reset_camera()

func first_person():
 app.world.mode=1
 var old_fov=app.world.view_fov
 var distance=app.world.zoom
 var origin=Vector2(620,330)
 touch(1,origin,true)
 touch(2,origin+Vector2(150,0),true)
 drag(2,origin+Vector2(260,0))
 touch(2,origin+Vector2(260,0),false)
 touch(1,origin,false)
 advance()
 check(app.world.camera.fov<old_fov and app.world.zoom==distance,"first person pinch only changes field of view")
 app.world.yaw=PI*.5
 app.world.pitch=atan2(.94,3.)
 app.world.camera_move()
 var aimed=app.world.nearest(app.tool)
 check(aimed.get("k","")==app.W.key(-3,1),"first person action matches the center reticle")
 app.world.pitch=-.94
 app.world.camera_move()
 check(not app.world.nearest(app.tool),"aiming at sky never harvests behind player")
 app.reset_camera()

func ownership():
 overhead()
 var spot=tile(-3,1)
 touch(3,spot,true)
 for down in [true,false]:
  var m=InputEventMouseButton.new()
  m.position=spot
  m.global_position=spot
  m.button_index=MOUSE_BUTTON_LEFT
  m.device=InputEvent.DEVICE_ID_EMULATION
  m.pressed=down
  root.push_input(m,true)
 check(harvest()==0,"synthetic mouse events do not act on a pending tap")
 touch(3,spot,false,true)
 check(harvest()==0,"canceled tap does not harvest")
 touch(1,center("bag"),true)
 tap(4,center("bag"))
 check(app.page=="","second thumb cannot release a held button")
 touch(1,center("bag"),false,true)
 check(app.page=="","cancel does not activate a button")
 touch(5,center("slot2"),true)
 touch(7,center("slot1"),true)
 drag(7,center("slot2"))
 touch(7,center("slot2"),false)
 check(app.selected==0,"sliding onto an occupied slot cannot activate it")
 touch(5,center("slot2"),false)
 check(app.selected==2 and app.page=="","seed slot owner selects once without opening seed bag")
 if app.page:app.close()
 touch(7,center("slot3"),true)
 touch(7,center("slot1"),true)
 touch(7,center("slot1"),false)
 check(app.selected==1,"reused contact id belongs to latest press")
 tap(7,center("slot0"))

func interruptions():
 var stick=app.stick_base.get_global_rect().get_center()+Vector2(50,0)
 for note in [Node.NOTIFICATION_APPLICATION_PAUSED,Node.NOTIFICATION_APPLICATION_FOCUS_OUT,Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
  touch(2,stick,true)
  touch(3,center("jump"),true)
  touch(4,center("slot1"),true)
  app.notification(note)
  touch(4,center("slot1"),false)
  advance()
  check(app.stick_axis==Vector2.ZERO and app.selected==0 and app.world.speed_y==0,"interruption clears movement, jump and toolbar")
 touch(2,stick,true)
 tap(7,center("bag"))
 check(app.page=="bag" and app.stick_axis==Vector2.ZERO,"opening a modal resets movement")
 app.close()
 drag(2,stick)
 touch(2,stick,false)
 check(app.stick_axis==Vector2.ZERO,"stale drag after modal ignored")

func farming():
 overhead()
 var a=tile(-3,1)
 var b=tile(-4,1)
 var c=tile(-5,1)
 var yaw=app.world.yaw
 touch(3,a,true)
 advance(3)
 check(harvest()==0,"pending tap leaves time for orbit or pinch")
 advance(5)
 check(harvest()==1,"stationary hold begins a brush stroke")
 drag(3,b)
 advance()
 drag(3,a)
 advance()
 touch(3,c,false)
 check(harvest()==3 and app.world.yaw==yaw,"brush visits each cell once including release point")
 check(not app.farm.s.stats.has("plant"),"backtracking never changes job")
 touch(1,center("action"),true)
 check(harvest()==4,"primary action triggers immediately on press")
 advance(15)
 var count=harvest()
 check(count>=6 and not app.farm.s.stats.has("plant"),"holding repeats only harvest")
 touch(1,center("action"),false)
 advance(12)
 check(harvest()==count,"release ends repeat")
 app.settings.brush=false
 touch(1,center("action"),true)
 advance(14)
 touch(1,center("action"),false)
 check(harvest()==count+1,"disable continuous work")
 app.settings.brush=true
 tap(2,center("slot2"))
 var seeds=app.farm.s.inv.seed_wheat
 touch(1,a,true)
 advance(8)
 drag(1,b)
 advance()
 drag(1,a)
 touch(1,c,false)
 check(app.farm.s.inv.seed_wheat==seeds-3 and app.farm.s.stats.get("plant",0)==3,"brush only spends one seed per field")
 tap(2,center("slot1"))
 touch(1,a,true)
 advance(8)
 # End the stroke two tiles away before a new frame can be sampled.
 drag(1,c)
 touch(1,c,false)
 check(app.farm.s.stats.get("water",0)==3,"fast watering stroke also covers the middle cell")

func brush_to_pinch():
 var start=tile(4,1)
 var next=tile(5,1)
 var left=Vector2(480,330)
 var zoom=app.world.zoom
 var before=harvest()
 touch(1,start,true)
 advance(8)
 touch(2,left,true)
 drag(1,next)
 advance()
 touch(2,left,false)
 touch(1,next,false)
 check(app.world.zoom<zoom and harvest()==before+1,"second finger turns brush into zoom without harvesting the next cell")

func go():
 root.size=Vector2i(1280,720)
 app=preload("res://main.tscn").instantiate()
 DirAccess.make_dir_recursive_absolute(temp)
 app.storage._root=temp
 app.ui.defer_buttons=true
 root.add_child(app)
 app.settings.survey=false
 app.set_process(false)
 app.settings.touch=true
 app.start_play()
 for i in 5:await process_frame
 for id in app.hud_targets:
  check(app.hud_touch_at(center(id))==id,"hit target "+id)
 floating()
 concurrent()
 pinch()
 first_person()
 ownership()
 interruptions()
 farming()
 brush_to_pinch()
 app.playing=false
 for file in DirAccess.get_files_at(temp):DirAccess.remove_absolute(temp+file)
 DirAccess.remove_absolute(temp)
 print("Touch failures: ",failures)
 quit(failures)
