extends SceneTree
## Exercise the live viewport dispatch. Step gameplay with a controlled clock
## so long presses are independent of headless CI's frame rate.
var app
var failures=0
var temp="user://test-survey-%d/"%Time.get_ticks_usec()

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

func tile(x,z,height=.45):
 var pt=app.world.camera.unproject_position(Vector3(x,height,z))
 check(app.world.pick(pt).get("k","")==app.W.key(x,z),"tile %d,%d"%[x,z])
 return pt

func box(y,accept=true):
 tap(1,center("area"))
 check(app.board.boxing,"arm rectangular work")
 var left=tile(-5,0,y)
 var right=tile(-3,1,y)
 touch(4,left,true)
 drag(4,right)
 advance()
 check(app.board.cells.size()==6,"six eligible plots in preview")
 touch(4,right,false)
 check(app.confirm.get_child_count()>0 and not app.board.boxing,"ask before spending")
 if accept:app.accept_ask()
 else:app.cancel_ask()
 advance(2)

func go():
 root.size=Vector2i(1280,720)
 app=preload("res://main.tscn").instantiate()
 DirAccess.make_dir_recursive_absolute(temp)
 app.storage._root=temp
 app.ui.defer_buttons=true
 root.add_child(app)
 app.set_process(false)
 app.settings.touch=true
 app.start_play()
 for i in 5:await process_frame
 var v=app.world
 check(v.survey and not v.hero.visible and v.camera.projection==Camera3D.PROJECTION_ORTHOGONAL,"actor-free orthographic default")
 for id in app.hud_targets:
  check(app.hud_touch_at(center(id))==id,"hit target "+id)
 var p=tile(-4,1)
 var offset=Vector2(150,83)
 touch(3,p,true)
 drag(3,p+offset)
 check(tile(-4,1).distance_to(p+offset)<.1,"pan follows contact immediately")
 advance(9)
 touch(3,p+offset,false)
 check(harvest()==0,"drag never harvests")
 var middle=Vector2(575,321)
 var ground=v.survey_center+v.screen_delta(middle-Vector2(640,360))
 var spread=Vector2(112,0)
 touch(0,middle-spread,true)
 touch(1,middle+spread,true)
 drag(0,middle-spread*1.6)
 drag(1,middle+spread*1.6)
 check(is_equal_approx(v.survey_size,12.5),"pinch zoom ratio")
 check(ground.distance_to(v.survey_center+v.screen_delta(middle-Vector2(640,360)))<.001,"pinch anchored to terrain")
 touch(1,middle+spread*1.6,false)
 advance(9)
 touch(0,middle-spread*1.6,false)
 check(harvest()==0,"last pinch contact cannot trigger brush")
 app.home_view()
 box(.45,false)
 check(harvest()==0,"cancel is free")
 box(.45)
 check(harvest()==6,"six harvested")
 var seeds=app.farm.s.inv.seed_wheat
 app.execute("field",[-5,0,-3,1,"收获","hoe","wheat",0],"")
 check(app.farm.s.inv.seed_wheat==seeds,"stale harvest never turns into planting")
 check(app.zone_tiles(Vector2i.ZERO,Vector2i(8,0),"开垦","hoe").is_empty(),"bounded work")
 tap(1,center("slot2"))
 box(.09)
 check(app.farm.s.inv.seed_wheat==seeds-6,"one seed per plot")
 tap(1,center("slot1"))
 box(.09)
 check(app.farm.s.stats.get("water",0)==6,"six watered")
 tap(1,center("slot0"))
 touch(2,tile(-5,-1),true)
 advance(8)
 drag(2,tile(-3,-1))
 touch(2,tile(-3,-1),false)
 check(harvest()==9,"brush interpolates fast strokes")
 touch(4,tile(-2,1),true)
 app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 advance(8)
 touch(4,tile(-2,1),false)
 check(harvest()==9 and app.board.points.is_empty(),"focus loss drops pointer ownership")
 var far=app.zone_tiles(Vector2i(27,0),Vector2i(33,6),"开垦","hoe")
 check(not far.is_empty(),"fixture contains remote terrain")
 if far:
  var loc=far[0]
  app.survey_to(loc.x,loc.y)
  for i in 3:await process_frame
  var k=app.W.key(loc.x,loc.y)
  var pt=v.camera.unproject_position(Vector3(loc.x,app.W.height(v.s,loc.x,loc.y)+.04,loc.y))
  tap(2,pt)
  check(v.s.plots.has(k),"tap works more than 16 tiles from the farmhouse")
  app.rotate_view()
  var angle=v.survey_yaw
  check(app.save_now(),"save camera")
  app.reset_camera()
  check(v.survey_center.distance_to(Vector2(loc))<.01 and is_equal_approx(angle,v.survey_yaw),"restore saved position and heading")
 # Commands in free mode belong to the map. Keep validating distance on
 # the walking path, with identical inventories and coordinates.
 if far.size()>1:
  var target=far[1]
  var key=app.W.key(target.x,target.y)
  var job=[target.x,target.y,"chest","wheat",1,app.tile_signature(key)]
  var stock=v.s.inv.chest
  check("走近" in app.execute("act",job,""),"walking retains its action radius")
  app.execute("place",job,"")
  check(v.s.machines.has(key) and v.s.inv.chest==stock-1,"distant building spends one machine")
  app.execute("place",job,"")
  check(v.s.inv.chest==stock-1,"replayed placement cannot spend twice")
 var river=[]
 for z in range(22,48):
  if river:break
  for x in range(-18,30):
   if app.W.water(v.s,x,z):
    river=[x,z,0]
    break
 check(not river.is_empty(),"fixture has distant fishing water")
 if river:
  var saved_player=v.s.player.duplicate()
  var energy=v.s.energy
  check("走近" in app.execute("fish",river,""),"roaming fishing requires proximity")
  app.do("fish",river)
  check(v.s.stats.get("fish",0)==1 and v.s.energy==energy-2,"survey fishing resolves without walking")
  check(saved_player==v.s.player,"farming never moves a hidden character")
 app.open("more")
 app.change_mode()
 await process_frame
 check(not v.survey and v.hero.visible and not app.hud.has("area_label"),"switch to walking")
 app.open("map")
 app.survey_to(26,17)
 for i in 3:await process_frame
 check(v.survey and not v.hero.visible and v.survey_center==Vector2(26,17) and app.hud.has("area_label"),"map switch replaces old HUD")
 for size in [Vector2i(1560,720),Vector2i(1024,768),Vector2i(960,540)]:
  root.size=size
  for i in 4:await process_frame
  for id in app.hud_targets:
   var rect=app.hud_targets[id].get_global_rect()
   check(app.get_viewport().get_visible_rect().encloses(rect) and app.hud_touch_at(rect.get_center())==id,"hit target "+id+" at "+str(size))
 app.playing=false
 for file in DirAccess.get_files_at(temp):DirAccess.remove_absolute(temp+file)
 DirAccess.remove_absolute(temp)
 print("Survey failures: ",failures)
 quit(failures)
