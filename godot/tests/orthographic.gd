extends SceneTree
## Reproducible input demo. Only the touch rings and instructions are added.
## godot --path godot --fixed-fps 30 --write-movie /tmp/touch.avi --script res://tests/orthographic.gd
var app
var marks=Contacts.new()
var label
var panel
var temp="user://board-demo-%d/"%Time.get_ticks_usec()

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
 app.settings.survey=true
 app.settings.detail=0
 app.settings.touch=true
 app.start_play()
 app.timer=-9999.
 panel=app.ui.panel(app.notices,app.ui.frame("142e37ed","ffdc8b",21,2,3,8))
 app.ui.anchor(panel,.5,0,.5,0,-174,111,174,163)
 label=app.ui.center(app.ui.label(panel,"",22,"fff3c8"))
 panel.hide()
 app.layer.add_child(marks)
 marks.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var finger=Vector2(471,356)
 var left=Vector2(487,360)
 var right=Vector2(793,360)
 var start=Vector2.ZERO
 var finish=Vector2.ZERO
 for frame in 442:
  marks.clock=frame/30.
  marks.queue_redraw()
  match frame:
   9:caption("拖动地图，自由经营")
   22:contact(1,finger)
   60:lift(1)
   67:caption("双指拉近，仔细看看")
   72:
    contact(1,left)
    contact(2,right)
   103:
    lift(2)
    lift(1)
   108:caption("按住麦穗，沿田垄划过")
   170:
    caption("切换种子，再种一垄")
    contact(3,center("slot2"))
   177:lift(3)
   232:
    caption("换上水壶，划过新苗")
    contact(3,center("slot1"))
   240:lift(3)
   295:caption("点框选，拖出一片田")
   303:contact(1,center("area"))
   310:lift(1)
   320:
    start=bed(-6,1,.45)
    finish=bed(-3,2,.45)
    contact(2,start)
   358:
    caption("")
    print("Field preview: ",app.board.cells.size())
    lift(2)
   389:
    if not app.confirm.get_child_count():push_error("Missing preview")
    for button in app.confirm.find_children("*","Button",true,false):
     if button.text=="确定":marks.active[1]=button.get_global_rect().get_center()
   398:
    marks.active.clear()
    app.accept_ask()
   417:caption("星穗谷   ·   自由经营")
  if frame>22 and frame<60:
   slide(1,finger+Vector2(139,52)*smoothstep(22.,59.,frame))
  if frame>72 and frame<103:
   var shift=Vector2(142,0)*smoothstep(72.,102.,frame)
   slide(1,left-shift)
   slide(2,right+shift)
  for first in [115,180,244]:
   if frame==first:
    var height=.46 if first==115 else .105
    start=bed(-6,0,height)
    finish=bed(-3,0,height)
    contact(1,start)
   if frame>first+12 and frame<first+45:
    slide(1,start.lerp(finish,smoothstep(first+12.,first+44.,frame)))
   if frame==first+45:lift(1)
  if frame>320 and frame<358:slide(2,start.lerp(finish,smoothstep(320.,352.,frame)))
  await process_frame
 print("Demo outcome ",app.farm.s.stats)
 var result=OK
 for job in ["harvest","plant","water"]:
  if app.farm.s.stats.get(job,0)!=(12 if job=="harvest" else 4):
   push_error("Unexpected number of actions for "+job)
   result=FAILED
 app.playing=false
 for file in DirAccess.get_files_at(temp):DirAccess.remove_absolute(temp+file)
 DirAccess.remove_absolute(temp)
 print("Orthographic demo: ","PASS" if result==OK else "FAIL")
 quit(result)
