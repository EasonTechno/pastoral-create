extends "res://src/touch.gd"
## Free camera. All gesture positions are in viewport units, independent of
## hardware resolution, screen safe area and 3D render scale.
var boxing=false
var selection={}
var cells=[]
var selection_end=""
var zoom_anchor=Vector2.ZERO
var ink

func reset(a):
 super.reset(a)
 boxing=false
 selection={}
 cells.clear()
 if is_instance_valid(ink):ink.queue_redraw()

func zoom(a,next,at,prev):
 var v=a.world
 var middle=a.get_viewport().get_visible_rect().get_center()
 var anchor=v.survey_center+v.screen_delta(prev-middle)
 var ratio=middle.x/maxf(1.,middle.y)
 v.survey_size=clampf(next,5.5,minf(23.,49./maxf(1.,ratio)))
 v.pan_to(anchor-v.screen_delta(at-middle))

func _down(a,idx,pos):
 if points.has(idx):_up(a,idx,pos,true)
 if a.hud_touch_at(pos):
  super._down(a,idx,pos)
  return
 var p={"role":"field","key":"","start":pos,"pos":pos,"age":0.,"moved":false,
  "job":"","seen":{},"tool":a.tool,"seed":a.farm.s.seed,"marker":-1}
 points[idx]=p
 for peer in points.values():
  if peer.role in ["brush","area"]:
   peer.role="field"
   peer.moved=true
   selection={}
   cells.clear()
 var cams=_cameras()
 if cams.size()>2:
  p.role="ignore"
  return
 if cams.size()==2:
  pinch_start=maxf(26.,points[cams[0]].pos.distance_to(points[cams[1]].pos))
  pinch_zoom=a.world.survey_size
  zoom_anchor=(points[cams[0]].pos+points[cams[1]].pos)*.5
  for i in cams:points[i].moved=true
  a.world.focus={}
  return
 if boxing:
  var t=a.world.pick(pos)
  if t:
   p.role="area"
   p.job=a.world.verb(t,a.tool)
   selection={"from":Vector2i(t.x,t.z),"to":Vector2i(t.x,t.z),"job":p.job,"tool":a.tool,"seed":a.farm.s.seed}
   selection_end=""
   _stretch(a,t)
  return
 if ink:p.marker=ink.marker_at(pos)
 a.world.focus={}

func _stretch(a,t):
 if not t or selection_end==t.k or selection.is_empty():return
 selection_end=t.k
 var start=selection.from
 selection.to=start+(Vector2i(t.x,t.z)-start).clamp(Vector2i(-7,-7),Vector2i(7,7))
 cells=a.zone_tiles(selection.from,selection.to,selection.job,selection.tool)
 if ink:ink.queue_redraw()

func _move(a,idx,pos):
 var p=points.get(idx)
 if not p:return
 if p.role=="button":
  super._move(a,idx,pos)
  return
 var prev=p.pos
 p.pos=pos
 if p.role in ["brush","area"]:
  p.dirty=true
  return
 if p.role!="field":return
 var cams=_cameras()
 if cams.size()==2:
  var left=points[cams[0]].pos
  var right=points[cams[1]].pos
  var mid=(left+right)*.5
  zoom(a,pinch_zoom*pinch_start/maxf(26.,left.distance_to(right)),mid,zoom_anchor)
  zoom_anchor=mid
  return
 if not p.moved:
  if pos.distance_to(p.start)<=SLOP:return
  p.moved=true
  prev=p.start
 a.world.pan_to(a.world.survey_center-a.world.screen_delta(pos-prev))

func _up(a,idx,pos,canceled):
 var p=points.get(idx)
 if not p:return
 if p.role=="area":
  points.erase(idx)
  if not canceled and selection:
   _stretch(a,a.world.pick(pos))
   if cells:
    var start=selection.from
    var end=selection.to
    var args=[start.x,start.y,end.x,end.y,selection.job,selection.tool,selection.seed,int(a.farm.s.planet)]
    var note="%s %d 格 · 最多消耗 %d 体力"%[selection.job,cells.size(),cells.size()]
    if selection.job=="播种":note+="\n需要 %d 份%s种子"%[cells.size(),a.farm.crops[selection.seed].name]
    note+="\n材料或体力不足时自动停下。"
    a.ask(note,a.do.bind("field",args))
   else:a.toast("从成熟作物、空田、干田或可开垦的土地开始")
  selection={}
  cells.clear()
  return
 if p.role=="field" and not p.moved and not canceled and p.start.distance_to(pos)<=SLOP and p.marker!=-1:
  points.erase(idx)
  a.expedition.select(p.marker)
  a.open("expedition")
  return
 if p.role=="field" and boxing:
  points.erase(idx)
  return
 super._up(a,idx,pos,canceled)

func tick(a,dt):
 flash-=dt
 for p in points.values():
  p.age+=dt
  if p.role=="area" and p.get("dirty",false):
   p.dirty=false
   _stretch(a,a.world.pick(p.pos))
  if p.role=="field" and not p.moved and p.age>=BRUSH_DELAY and not p.job and p.marker==-1 and not boxing:
   var target=a.world.pick(p.pos)
   p.job=a.world.verb(target,a.tool)
   if p.job in SAFE_JOBS and a.settings.brush:
    p.role="brush"
    p.last=p.pos
    p.dirty=false
    _apply(a,p,target)
   else:p.job="locked"
  elif p.role=="brush" and p.dirty:_paint(a,p)
  if a.page or not a.playing:return
 if a.touch and flash<=0. and not points:a.world.focus={}
