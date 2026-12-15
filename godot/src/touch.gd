extends RefCounted
## One capture per contact. A finger never changes owner on crossing a button,
## and pinch survivors rebase without turning into a tap.
const SLOP=8.
const THROW=58.
const MOUSE=-2
const BRUSH_DELAY=.29
const HOLD_DELAY=.34
const RATE=.175
const SAFE_JOBS=["收获","播种","浇水"]

var points={}
var center=Vector2.ZERO
var pinch_start=0.
var pinch_zoom=0.
var hint_timer=0.
var pending={}
var last_hit=""
var flash=0.

func reset(a):
 for p in points.values():
  if p.key:a.hud_press(p.key,false)
 points.clear()
 pending.clear()
 last_hit=""
 flash=0.
 hint_timer=0.
 _rest(a)

func _rest(a):
 a.stick_id=-1
 a.stick_axis=Vector2.ZERO
 a.stick_draw(Vector2.ZERO,Vector2.ZERO,false)

func _cameras():
 var ids=[]
 for idx in points:
  if points[idx].role=="field":ids.append(idx)
 return ids

func _stick(a,pos):
 var scale=a.base.scale.x
 var delta=(pos-center)/scale
 var length=delta.length()
 if length>THROW+13. and a.settings.floating:
  center=pos-delta.limit_length(THROW+13.)*scale
  var r=a.base.get_global_rect()
  center=center.clamp(r.position+Vector2(70,70),r.end-Vector2(70,70))
 var amount=clampf((length-4.)/(THROW-4.),0.,1.)
 a.stick_axis=delta.normalized()*amount
 a.stick_draw(center,a.stick_axis,true)

func _down(a,idx,pos):
 if points.has(idx):_up(a,idx,pos,true)
 var key=a.hud_touch_at(pos)
 var p={"role":"field","key":key,"start":pos,"pos":pos,"age":0.,"moved":false,
  "job":"","seen":{},"wait":HOLD_DELAY,"tool":a.tool,"seed":a.farm.s.seed}
 points[idx]=p
 if key:
  p.role="button"
  for other in points:
   if other!=idx and points[other].key==key:
    p.role="ignore"
    p.key=""
    return
  a.hud_press(key,true)
  if key=="jump":a.jump()
  elif key=="action":
   var target=a.world.nearest(a.tool)
   p.job=a.world.verb(target,a.tool)
   if target:p.seen[target.k]=true
   _act(a,target)
  return
 var local=a.base.get_global_transform().affine_inverse()*pos
 var fixed=a.stick_base.get_global_rect().get_center()
 var pad=pos.distance_to(fixed)<=96.*a.base.scale.x
 if a.stick_id==-1 and (pad or (a.settings.floating and local.x<293. and local.y>a.base.size.y-313.)):
  a.stick_id=idx
  p.role="stick"
  center=fixed if pad else pos
  _stick(a,pos)
  return
 for peer in points.values():
  if peer.role=="brush":
   peer.role="field"
   peer.moved=true
 var cams=_cameras()
 if cams.size()>2:
  p.role="ignore"
 elif cams.size()==2:
  pinch_start=maxf(24.,points[cams[0]].pos.distance_to(pos))
  pinch_zoom=a.world.view_fov if a.world.mode==1 else a.world.zoom
  for i in cams:points[i].moved=true
  a.world.focus={}

func _move(a,idx,pos):
 if not points.has(idx):return
 var p=points[idx]
 var prev=p.pos
 p.pos=pos
 match p.role:
  "stick":_stick(a,pos)
  "button":
   if p.key.begins_with("slot"):
    var key=a.hud_touch_at(pos)
    if key.begins_with("slot") and key!=p.key:
     for other in points:
      if other!=idx and points[other].key==key:
       a.hud_press(p.key,false)
       return
     a.hud_press(p.key,false)
     p.key=key
   a.hud_press(p.key,_inside(a,p))
  "field":
   var cams=_cameras()
   if cams.size()==2:
    var distance=maxf(24.,points[cams[0]].pos.distance_to(points[cams[1]].pos))
    var span=pinch_zoom*pinch_start/distance
    if a.world.mode==1:a.world.view_fov=clampf(span,42.,86.)
    else:a.world.zoom=clampf(span,4.2,20.)
   elif p.moved:a.orbit(pos-prev)
   elif pos.distance_to(p.start)>SLOP:
    p.moved=true
    var d=pos-p.start
    a.orbit(d-d.normalized()*SLOP)
  "brush":
   # Sampling and picking run once per frame, not at a 240 Hz touch rate.
   p.dirty=true

func _inside(a,p):
 var button=a.hud_targets.get(p.key)
 return is_instance_valid(button) and button.get_global_rect().grow(10.).has_point(p.pos)

func _up(a,idx,pos,canceled):
 if not points.has(idx):return
 var p=points[idx]
 points.erase(idx)
 p.pos=pos
 match p.role:
  "stick":_rest(a)
  "button":
   a.hud_press(p.key,false)
   if not canceled and p.key not in ["action","jump"] and _inside(a,p):
    hint_timer=0.
    pending.clear()
    a.hud_trigger(p.key)
  "field":
   if not canceled and not p.moved and p.start.distance_to(pos)<=SLOP:
    _act(a,a.world.pick(pos))
  "brush":
   if not canceled:_paint(a,p)

func _act(a,target):
 a.act_on(target)
 flash=.24
 hint_timer=0.
 if not a.page and target and a.settings.haptic and OS.has_feature("android"):
  Input.vibrate_handheld(12)

func _same(a,p):
 return p.tool==a.tool and p.seed==a.farm.s.seed and p.job in SAFE_JOBS

func _apply(a,p,target):
 if not target or p.seen.has(target.k) or not _same(a,p):return
 if a.world.verb(target,a.tool)!=p.job:return
 p.seen[target.k]=true
 _act(a,target)

func _paint(a,p):
 p.dirty=false
 if not _same(a,p):return
 # Interpolate dropped/coalesced samples. Bound work even on a stalled frame.
 var samples=clampi(ceili(p.last.distance_to(p.pos)/22.),1,24)
 for i in range(1,samples+1):
  var at=p.last.lerp(p.pos,float(i)/samples)
  var target=a.world.pick(at)
  if target:
   a.world.focus=target
   _apply(a,p,target)
 p.last=p.pos

func tick(a,dt):
 flash-=dt
 hint_timer-=dt
 var field_busy=false
 for p in points.values():
  p.age+=dt
  if p.role=="field":
   field_busy=true
   if not p.moved and p.age>=BRUSH_DELAY and not p.job:
    var target=a.world.pick(p.pos)
    p.job=a.world.verb(target,a.tool)
    if p.job in SAFE_JOBS and a.settings.brush:
     p.role="brush"
     p.last=p.pos
     p.dirty=false
     _apply(a,p,target)
    else:p.job="locked"
  elif p.role=="brush":
   field_busy=true
   if p.dirty:_paint(a,p)
  elif p.key=="action" and a.settings.brush and _same(a,p) and _inside(a,p):
   p.wait-=dt
   if p.wait<=0.:
    p.wait=RATE
    _apply(a,p,a.world.nearest(a.tool,p.job,p.seen))
  if a.page or not a.playing:return
 if hint_timer<=0.:
  hint_timer=.045 if a.world.mode==1 else (.085 if a.world.moving else .16)
  pending=a.world.nearest(a.tool)
  a.hud_action_hint(a.world.verb(pending,a.tool))
  if not field_busy and flash<=0.:a.world.focus=pending

func route(a,e):
 if e is InputEventScreenTouch:
  if e.pressed and not e.canceled:_down(a,e.index,e.position)
  else:_up(a,e.index,e.position,e.canceled)
 elif e is InputEventScreenDrag:_move(a,e.index,e.position)
 elif e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:
  return true
 elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
  if e.pressed:_down(a,MOUSE,e.position)
  else:_up(a,MOUSE,e.position,false)
 elif e is InputEventMouseMotion and points.has(MOUSE):_move(a,MOUSE,e.position)
 else:return false
 return true
