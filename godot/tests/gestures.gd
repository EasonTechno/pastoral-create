extends SceneTree
## Reproducible input demo. Only the touch rings and instructions are added.
## godot --path godot --fixed-fps 30 --write-movie /tmp/touch.avi --script res://tests/gestures.gd
var app
var marks=Contacts.new()
var label
var panel
var temp="user://gestures-%d/"%Time.get_ticks_usec()

class Contacts extends Control:
 var active={}
 var clock=0.
 func _draw():
  for finger in active:
   var p=active[finger]
   var hue=Color("fff7c5") if finger!=2 else Color("a1ffe7")
   draw_circle(p,24.,Color("12293548"),true,-1,true)
   draw_circle(p,19.,Color("fffce45b"),true,-1,true)
   draw_circle(p,20.,hue,false,3.,true)
   draw_circle(p,6.,Color.WHITE,true,-1,true)
   draw_arc(p,27.+fmod(clock*19.,12.),0,TAU,44,Color(hue,1.-fmod(clock*19.,12.)/12.),2.,true)

func _initialize():go.call_deferred()

func contact(id,p,down=true):
 var e=InputEventScreenTouch.new()
 e.index=id
 e.position=p
 e.pressed=down
 if down:marks.active[id]=p
 else:marks.active.erase(id)
 root.push_input(e,true)

func slide(id,p):
 var e=InputEventScreenDrag.new()
 e.index=id
 e.position=p
 marks.active[id]=p
 root.push_input(e,true)

func lift(id):
 contact(id,marks.active[id],false)

func caption(text):
 label.text=text
 panel.visible=not text.is_empty()

func center(id):
 return app.hud_targets[id].get_global_rect().get_center()

func bed(x,z,y=.42):
 return app.world.camera.unproject_position(Vector3(x,y,z))

func go():
 root.size=Vector2i(1280,720)
 app=preload("res://main.tscn").instantiate()
 DirAccess.make_dir_recursive_absolute(temp)
 app.storage._root=temp
 root.add_child(app)
 app.settings.survey=false
 app.settings.touch=true
 app.start_play()
 app.timer=-9999.
 panel=app.ui.panel(app.notices,app.ui.frame("142e37ed","ffdc8b",21,2,3,8))
 app.ui.anchor(panel,.5,0,.5,0,-174,111,174,163)
 label=app.ui.center(app.ui.label(panel,"",22,"fff3c8"))
 panel.hide()
 app.layer.add_child(marks)
 marks.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var stick=app.stick_base.get_global_rect().get_center()
 var orbit=Vector2(859,228)
 var left=Vector2(488,338)
 var right=Vector2(792,338)
 var start=Vector2.ZERO
 var finish=Vector2.ZERO
 for frame in 442:
  marks.clock=frame/30.
  marks.queue_redraw()
  match frame:
   15:caption("移动中转镜头、跳跃")
   27:contact(1,stick)
   32:contact(2,orbit)
   48:contact(3,center("jump"))
   55:lift(3)
   72:lift(1)
   83:lift(2)
   86:caption("双指拉近镜头")
   98:
    contact(1,left)
    contact(2,right)
   132:
    lift(2)
    lift(1)
   138:caption("按住麦穗，沿田垄划过")
   206:
    print("First stroke ",app.farm.s.stats)
    caption("切换种子，划过空田")
    contact(3,center("slot2"))
   214:lift(3)
   284:
    print("Second stroke ",app.farm.s.stats)
    caption("换上水壶，再浇一遍")
    contact(3,center("slot1"))
   292:lift(3)
   366:
    print("Third stroke ",app.farm.s.stats)
    caption("")
    contact(2,Vector2(876,458))
   410:lift(2)
  if frame>27 and frame<72:
   slide(1,stick+Vector2(-28,-11)*smoothstep(27.,35.,frame))
  if frame>32 and frame<83:
   slide(2,orbit+Vector2(51,226)*smoothstep(32.,82.,frame))
  if frame>98 and frame<132:
   var shift=Vector2(64,0)*smoothstep(98.,131.,frame)
   slide(1,left-shift)
   slide(2,right+shift)
  for first in [148,226,304]:
   if frame==first:
    var height=.46 if first==148 else .105
    start=bed(-6,0,height)
    finish=bed(-3,0,height)
    print("stroke at ",start," … ",finish," from ",app.farm.s.player)
    contact(1,start)
   if frame>first+13 and frame<first+48:
    slide(1,start.lerp(finish,smoothstep(first+13.,first+47.,frame)))
   if frame==first+48:lift(1)
  if frame>366 and frame<410:
   slide(2,Vector2(876,458)+Vector2(-62,-229)*smoothstep(366.,409.,frame))
  await process_frame
 var result=OK
 for job in ["harvest","plant","water"]:
  if app.farm.s.stats.get(job,0)!=4:
   push_error("Expected four successful actions for "+job)
   result=FAILED
 app.playing=false
 for file in DirAccess.get_files_at(temp):DirAccess.remove_absolute(temp+file)
 DirAccess.remove_absolute(temp)
 print("Gesture demo: ","PASS" if result==OK else "FAIL")
 quit(result)
