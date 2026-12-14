extends "res://src/hud.gd"
## The scene owns input and frame pacing, while Session is the single authority for commands.
const SHORTCUTS={KEY_F1:"registry",KEY_F2:"decor",KEY_F3:"garden",KEY_F5:"fauna",KEY_F4:"social",KEY_F8:"galley",KEY_F9:"routes",KEY_X:"works",KEY_O:"cosmos",KEY_F6:"program",KEY_F7:"chronicle",KEY_Z:"seasons",KEY_C:"neighbors",KEY_K:"bench",KEY_N:"district",KEY_P:"inventions",KEY_Y:"rail",KEY_L:"almanac",KEY_TAB:"bag",KEY_I:"bag",KEY_T:"craft",KEY_B:"breed",KEY_U:"tech",KEY_M:"market",KEY_J:"book",KEY_G:"map",KEY_H:"help"}

var thumbs=preload("res://src/touch.gd").new()
var reticle
var last_pointer=Vector2(-1,-1)
var inset_poll=0.

func _ready():
 if OS.has_feature("mobile"):settings.detail=0
 begin()
 interface()
 works.install(self)
 decor.install(self)
 var stops=preload("res://src/waymarks.gd").new()
 stops.app=self
 world.add_child(stops)
 var print_layer=ColorRect.new()
 print_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
 print_layer.material=ShaderMaterial.new()
 print_layer.material.shader=preload("res://assets/print.gdshader")
 layer.add_child(print_layer)
 layer.move_child(print_layer,0)
 Fit.cover(print_layer)
 living=preload("res://src/living.gd").new()
 layer.add_child(living)
 layer.move_child(living,1)
 living.setup(self)
 arrival=preload("res://src/arrival.gd").new()
 layer.add_child(arrival)
 arrival.setup(self)
 board.ink=preload("res://src/field_overlay.gd").new(self)
 layer.add_child(board.ink)
 layer.move_child(board.ink,2)
 reticle=preload("res://src/reticle.gd").new(self)
 layer.add_child(reticle)
 layer.move_child(reticle,3)
 get_viewport().size_changed.connect(_fit_touch)
 _fit_touch()
 coach.attach_editor(self)

func down(key):
 return int(Input.is_physical_key_pressed(key))

func _process(delta):
 if not initialized:return
 var dt=minf(delta,.125)
 if OS.has_feature("mobile"):
  # Gesture bars and cutouts can change without a viewport resize.
  inset_poll-=dt
  if inset_poll<=0.:
   inset_poll=.5
   var current=Fit.display(get_viewport(),settings.margin)
   if not safe_area.is_equal_approx(current):fit_interfaces(current)
 if not touch:hover_hint(dt)
 if toast_t>0.:
  toast_t-=delta
  toast_box.modulate.a=clampf(toast_t*4.,0.,1.)
  if toast_t<=0:toast_box.hide()
 if playing:
  if not page and not confirm.get_child_count():
   var axis=Vector2(down(KEY_D)-down(KEY_A)+down(KEY_RIGHT)-down(KEY_LEFT),down(KEY_S)-down(KEY_W)+down(KEY_DOWN)-down(KEY_UP))+stick_axis
   if world.survey:
    if axis:
     world.pan_to(world.survey_center+axis.limit_length().rotated(-world.survey_yaw)*world.survey_size*dt*(1.14 if down(KEY_SHIFT) else .61)*renovate.speed(farm.s))
    world.survey_yaw=wrapf(world.survey_yaw+(down(KEY_Q)-down(KEY_E))*dt*1.68,-PI,PI)
    board.tick(self,dt)
   else:
    world.yaw+=(down(KEY_Q)-down(KEY_E))*dt*1.79
    world.move_player(axis,jump_request,down(KEY_SHIFT),dt,renovate.speed(farm.s),stick_id!=-1)
    jump_request=false
    if touch:thumbs.tick(self,dt)
    if world.moving:audio.sound("step")
   focus_delay-=dt
   if focus_delay<=0 and not board.points and not drag and not touch and last_pointer.x>=0:
    focus_delay=.09
    if get_viewport().gui_get_hovered_control()==null:world.focus=world.pick(last_pointer)
    else:world.focus={}
  if not guest:
   if page in ["","machine","bench","rail","cosmos","works","program","decor","fauna"] or net.room:farm.tick(dt)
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
 if playing:
  world.advance(dt)
  living.animate(dt)
 if playing:update_journey()
 coach.tick(self,dt)
 arrival.advance(dt)
 board.ink.refresh()
 reticle.refresh()

func interact():
 act_on(world.pick(get_viewport().get_visible_rect().get_center()) if world.survey else world.nearest(tool))

func act_on(t):
 if not t:
  toast("点选地块，或切换俯视" if world.survey else "走近一点，或切换俯瞰视角")
  return
 world.focus=t
 var s=farm.s
 var x=t.x
 var z=t.z
 if not world.survey:s.player.face=atan2(x-s.player.x,z-s.player.z)
 if Farm.Routes.interact(self,x,z):return
 if str(t.who).begins_with("fair_"):
  panels.social.requested=int(str(t.who).trim_prefix("fair_"))
  open("social")
  return
 if t.who in Farm.Neighbors.PEOPLE:
  neighbors.requested=t.who
  open("neighbors")
 elif t.who in Valley.NPC:
  npc=t.who
  open("friends")
 elif t.who in ANIMAL_NAMES:
  animal=t.who
  open("animal")
 elif t.building:open({"market":"market","tower":"book","mill":"bench","cottage":"home"}[t.building])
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
 else:do("place" if world.survey else "act",[x,z,tool,s.seed,int(s.dir),tile_signature(t.k)])

func _unhandled_key_input(e):
 if not e.pressed or e.echo:return
 var k=e.physical_keycode if e.physical_keycode else e.keycode
 if k==KEY_ESCAPE:
  back()
  get_viewport().set_input_as_handled()
  return
 if confirm.get_child_count() or not playing:return
 if k==KEY_F10 and page!="school":
  coach.browse(self,page)
  get_viewport().set_input_as_handled()
  return
 if page:
  if k==KEY_SPACE and page=="fish":panels.fish.reel(self)
  elif SHORTCUTS.get(k,"")==page and not get_viewport().gui_get_focus_owner():close()
  return
 if k in SHORTCUTS:open(SHORTCUTS[k])
 elif k>=KEY_1 and k<=KEY_8:switch_slot(k-KEY_1)
 elif k==KEY_R and world.survey:rotate_view()
 elif k==KEY_R:rotate_machine()
 elif k==KEY_V:cycle_view()
 elif k==KEY_SPACE and world.survey:home_view()
 elif k==KEY_SPACE:jump()
 elif k==KEY_F:interact()
 else:return
 get_viewport().set_input_as_handled()

func orbit(vec):
 world.yaw-=vec.x*.0045*settings.sensitivity
 if world.mode==2:
  world.bird_pitch=clampf(world.bird_pitch+vec.y*.0025*settings.sensitivity,.69,1.42)
  return
 world.pitch=clampf(world.pitch+vec.y*.0035*settings.sensitivity,-1.12 if world.mode==1 else .035,1.35 if world.mode==1 else 1.18)
 world.focus={}

func zoom_by(amount):
 if world.mode==1:
  world.view_fov=clampf(world.view_fov+amount*3.,42.,86.)
  return
 world.zoom=clampf(world.zoom+amount,4.2,20.)

func _unhandled_input(e):
 if not playing or page or confirm.get_child_count():return
 if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:return
 if world.survey:
  if e is InputEventMouseMotion:last_pointer=e.position
  return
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

func _input(e):
 if world.survey and playing and not page and not confirm.get_child_count():
  if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   if e.pressed:board.zoom(self,world.survey_size*(.88 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./.88),e.position,e.position)
   get_viewport().set_input_as_handled()
   return
  if e is InputEventMouseMotion:last_pointer=e.position
  if board.route(self,e):
   get_viewport().set_input_as_handled()
   return
 elif touch and playing and not page and not confirm.get_child_count():
  if thumbs.route(self,e):
   get_viewport().set_input_as_handled()
   return
 if e is InputEventMouseButton and not e.pressed and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT] and e.device!=InputEvent.DEVICE_ID_EMULATION:
  end_drag.call_deferred()

func end_drag():
 drag=false

func clear_pointers():
 board.reset(self)
 thumbs.reset(self)
 super.clear_pointers()
 world.buffer=0.

func _fit_touch():
 clear_pointers()
 fit_interfaces(Fit.display(get_viewport(),settings.margin))
 if initialized and world.survey:world.fit_survey()

func update_journey():
 # Never replace a toolbar while it has a pointer owner. A long brush or
 # box can unlock several stops in one action, announced only on release.
 if page or has_prompt() or board.points or thumbs.points or drag:return
 var rank_now=journey.stage(farm.s)
 if rank_now==journey.previous:return
 var prior=journey.previous
 journey.previous=rank_now
 build_screen()
 if rank_now>prior and prior>=0 and arrival and not coach.active:arrival.unveil(rank_now)
