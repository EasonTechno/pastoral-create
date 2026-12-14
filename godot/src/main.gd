extends "res://src/hud.gd"
## The scene owns input and frame pacing, while Session is the single authority for commands.
const SHORTCUTS={KEY_L:"almanac",KEY_TAB:"bag",KEY_I:"bag",KEY_T:"craft",KEY_B:"breed",KEY_U:"tech",KEY_M:"market",KEY_J:"book",KEY_G:"map",KEY_H:"help"}

var action_touches={}
var last_pointer=Vector2(-1,-1)

func _ready():
 if OS.has_feature("mobile"):settings.detail=0
 begin()
 interface()

func down(key):
 return int(Input.is_physical_key_pressed(key))

func _process(delta):
 if not initialized:return
 var dt=minf(delta,.125)
 if not touch:hover_hint(dt)
 if toast_t>0.:
  toast_t-=delta
  toast_box.modulate.a=clampf(toast_t*4.,0.,1.)
  if toast_t<=0:toast_box.hide()
 if playing:
  if not page and not confirm.get_child_count():
   var axis=Vector2(down(KEY_D)-down(KEY_A)+down(KEY_RIGHT)-down(KEY_LEFT),down(KEY_S)-down(KEY_W)+down(KEY_DOWN)-down(KEY_UP))+stick_axis
   world.yaw+=(down(KEY_Q)-down(KEY_E))*dt*1.79
   world.move_player(axis,jump_request,down(KEY_SHIFT) or stick_axis.length()>.88,dt,renovate.speed(farm.s))
   jump_request=false
   if world.moving:audio.sound("step")
   focus_delay-=dt
   if focus_delay<=0 and not drag and not touch and last_pointer.x>=0:
    focus_delay=.09
    if get_viewport().gui_get_hovered_control()==null:world.focus=world.pick(last_pointer)
    else:world.focus={}
  if not guest:
   if page in ["","machine"] or net.room:farm.tick(dt)
   timer+=delta
   if timer>=12.:
    save_now()
    timer=0.
  if net.room:
   var p=farm.s.player
   net.move(p.x,p.z,p.face,look,int(farm.s.planet))
   net_timer+=dt
   if net.is_host and net_timer>.43:
    net.publish(farm.s)
    net_timer=0.
  if page=="fish":panels.fish.update(self)
  ui_timer+=dt
  if ui_timer>.32:
   hud_update()
   if page=="machine":panels.machine.tick(self)
   ui_timer=0.
 audio.set_night(1.-farm.daylight())
 world.advance(dt)

func interact():
 act_on(world.nearest(tool))

func act_on(t):
 if not t:
  toast("走近一点，或切换俯瞰视角")
  return
 world.focus=t
 var s=farm.s
 var x=t.x
 var z=t.z
 s.player.face=atan2(x-s.player.x,z-s.player.z)
 if t.who in Valley.NPC:
  npc=t.who
  open("friends")
 elif t.who in ANIMAL_NAMES:
  animal=t.who
  open("animal")
 elif t.building:open({"market":"market","tower":"book","mill":"craft","cottage":"home"}[t.building])
 elif W.feature(s,x,z)=="sign":open("help")
 elif W.water(s,x,z) and tool not in Farm.BLOCKS:
  if s.energy<2:
   toast("垂钓需要 2 点体力")
   return
  fish_tile=Vector2i(x,z)
  cast_started=Time.get_ticks_msec()
  open("fish")
 elif s.machines.has(t.k) and tool!="pick":
  machine_key=t.k
  open("machine")
 else:do("act",[x,z,tool,s.seed,int(s.dir),tile_signature(t.k)])

func _unhandled_key_input(e):
 if not e.pressed or e.echo:return
 var k=e.physical_keycode if e.physical_keycode else e.keycode
 if k==KEY_ESCAPE:
  back()
  get_viewport().set_input_as_handled()
  return
 if confirm.get_child_count() or not playing:return
 if page:
  if k==KEY_SPACE and page=="fish":panels.fish.reel(self)
  elif SHORTCUTS.get(k,"")==page and not get_viewport().gui_get_focus_owner():close()
  return
 if k in SHORTCUTS:open(SHORTCUTS[k])
 elif k>=KEY_1 and k<=KEY_8:switch_slot(k-KEY_1)
 elif k==KEY_R:rotate_machine()
 elif k==KEY_V:cycle_view()
 elif k==KEY_SPACE:jump()
 elif k==KEY_F:interact()
 else:return
 get_viewport().set_input_as_handled()

func joystick(e):
 if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:return
 var idx=e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else -2
 if e is InputEventScreenTouch or e is InputEventMouseButton:
  if e.pressed:stick_id=idx
  elif idx==stick_id:
   stick_id=-1
   stick_axis=Vector2.ZERO
   stick_tip.position=Vector2(46,46)
 if idx==stick_id and (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):
  var v=(e.position-Vector2(90,90)).limit_length(61.)
  stick_tip.position=Vector2(46,46)+v
  stick_axis=v/61. if v.length()>6. else Vector2.ZERO

func orbit(vec):
 world.yaw-=vec.x*.0045*settings.sensitivity
 world.pitch=clampf(world.pitch+vec.y*.0035*settings.sensitivity,-1.12 if world.mode==1 else .035,1.35 if world.mode==1 else 1.18)
 world.focus={}

func zoom_by(amount):
 world.zoom=clampf(world.zoom+amount,4.2,20.)

func _unhandled_input(e):
 if not playing or page or confirm.get_child_count():return
 if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:return
 if e is InputEventMouseMotion:
  last_pointer=e.position
  if drag:
   if e.position.distance_to(hit_point)>6:moved=true
   if moved:orbit(e.relative)
 elif e is InputEventMouseButton:
  if e.button_index==MOUSE_BUTTON_WHEEL_UP:zoom_by(-.9)
  elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom_by(.9)
  elif e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
   if e.pressed:
    drag=true
    moved=false
    hit_point=e.position
   else:
    var act=drag and not moved and e.button_index==MOUSE_BUTTON_LEFT
    drag=false
    if act:act_on(world.pick(e.position))
 elif e is InputEventScreenTouch:
  if e.pressed:
   fingers[e.index]=e.position
   hit_point=e.position
   moved=fingers.size()>1
  elif fingers.has(e.index):
   fingers.erase(e.index)
   if not moved and fingers.is_empty():act_on(world.pick(e.position))
 elif e is InputEventScreenDrag and fingers.has(e.index):
  if fingers.size()==2:
   var other=fingers.values()[1 if fingers.keys()[0]==e.index else 0]
   zoom_by((other.distance_to(fingers[e.index])-other.distance_to(e.position))*.018)
  else:
   if e.position.distance_to(hit_point)>10:moved=true
   if moved:orbit(e.relative)
  fingers[e.index]=e.position

# Clear drags that were released over a UI element.
func _input(e):
 if e is InputEventMouseButton and not e.pressed and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT] and e.device!=InputEvent.DEVICE_ID_EMULATION:
  end_drag.call_deferred()
 if e is InputEventScreenTouch:
  if not e.pressed:
   release_touch.call_deferred(e.index)
   if action_touches.has(e.index):
    action_touches.erase(e.index)
    get_viewport().set_input_as_handled()
  elif stick_id>=0 and e.index!=stick_id and playing and not page and not confirm.get_child_count():
   # Godot maps only the primary touch to a mouse press. A second thumb
   # must still be able to jump or work while the first holds the stick.
   for id in ["jump","action"]:
    if hud[id].get_global_rect().has_point(e.position):
     action_touches[e.index]=true
     get_viewport().set_input_as_handled()
     if id=="jump":jump()
     else:interact()
     return

func end_drag():
 drag=false

func release_touch(idx):
 fingers.erase(idx)
