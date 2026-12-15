extends Control
## Drawn behind the HUD in viewport coordinates, independent of render scale.
var app
var point=Vector2.ZERO
var pulse=0.
var progress=0.
var hint=false
var active=false
var sight=false

func _init(owner_):
 app=owner_
 mouse_filter=MOUSE_FILTER_IGNORE

func refresh():
 sight=app.world.mode==1
 visible=not app.world.survey and app.playing and (app.touch or sight) and app.base.visible and not app.page and not app.confirm.get_child_count()
 if not visible:return
 var world=app.world
 var t=world.focus
 hint=false
 progress=0.
 active=false
 for finger in app.thumbs.points.values():
  if finger.role=="brush":active=true
  if finger.role=="field" and not finger.moved and finger.job=="" and app.settings.brush:
   progress=clampf((finger.age-.1)/.19,0.,1.)
   point=finger.start+Vector2(0,-62)
 if not sight and not t and progress<=0.:
  visible=false
  return
 if t and progress<=0. and not sight:
  var bed=app.farm.s.plots.get(t.k,{})
  var y=t.y+.24
  if bed and bed.id:y+=.23+.73*bed.growth
  elif t.who in world.NPC:y+=1.91
  elif t.who or app.farm.s.machines.has(t.k):y+=1.12
  elif t.building:y+=1.88
  var at=Vector3(t.x,y,t.z)
  if world.camera.is_position_behind(at):
   visible=false
   return
  point=world.camera.unproject_position(at)
  hint=true
 pulse=world.time
 queue_redraw()

func _draw():
 if sight:
  var middle=get_viewport().get_visible_rect().get_center()
  draw_circle(middle,4.,Color("16303fcc"),true,-1,true)
  draw_circle(middle,2.4,Color("fff5bf"),true,-1,true)
  for i in 4:
   var axis=Vector2.RIGHT.rotated(PI*.5*i)
   draw_line(middle+axis*7.,middle+axis*13.,Color("16303fcc"),4.,true)
   draw_line(middle+axis*7.,middle+axis*13.,Color("fffaf0"),2.,true)
 if progress>0.:
  draw_circle(point,16.,Color("14353dd9"),true,-1,true)
  draw_arc(point,12.,-PI*.5,TAU*progress-PI*.5,36,Color("ffdd72"),4.,true)
 if not hint:return
 var p=point-Vector2(0,14.+3.*sin(pulse*5.))
 var tint=Color("8affcc" if active else "ffcc51")
 var tri=PackedVector2Array([p+Vector2(-10,-4),p+Vector2(10,-4),p+Vector2(0,7)])
 draw_colored_polygon(tri,tint)
 tri.append(tri[0])
 draw_polyline(tri,Color("263236"),2.8,true)
 draw_line(p+Vector2(-6,-2),p+Vector2(6,-2),Color("fff5bf"),2.,true)
