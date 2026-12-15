extends Control
var app
var pins=[]
const Routes=preload("res://src/routes.gd")
var cached_site=-1
var beacons=[]

var clock=0.
var last=0.
var locations=[]
var planet=-1
const CREAM=Color("ffedb9")
const INK=Color("15333e")
func _init(owner_):
 app=owner_
 mouse_filter=Control.MOUSE_FILTER_IGNORE

func marker_at(point):
 for pin in pins:
  if point.distance_to(pin.at)<32.:return pin.id
 return -1

func refresh():
 var v=app.world
 visible=app.playing and v.survey and not app.page and not app.confirm.get_child_count()
 if not visible:return
 if v.s.planet!=planet or v.time-last>.35 or v.time<last or locations.is_empty():
  planet=v.s.planet
  locations=app.expedition.markers(v.s)
  last=v.time
 clock=v.time
 pins.clear()
 if not app.board.boxing and app.journey.available(v.s,"expedition"):
  for m in locations:
   if m.done and not m.ready:continue
   var at=v.camera.unproject_position(Vector3(m.x,app.W.height(v.s,m.x,m.z)+.45,m.z))
   if not get_viewport_rect().grow(80).has_point(at):continue
   pins.append({"id":m.id,"at":at-Vector2(0,50+sin(clock*2.6)*3.),"icon":"chest" if m.ready else "expedition"})
  _trails(v)
 queue_redraw()

func _trails(v):
 if v.survey_center.length_squared()<50000.:return
 var id=-1
 for i in Routes.PLACES.size():
  var p=Routes.PLACES[i]
  if p[1]==v.s.planet and v.survey_center.distance_squared_to(Vector2(p[2],p[3]))<46.*46.:
   id=i
   break
 if id<0:return
 var place=Routes.PLACES[id]
 if cached_site!=id:
  cached_site=id
  beacons.clear()
  for j in 3:beacons.append(Routes.I.marker(id,j)+Vector2i(place[2],place[3]))
  beacons.append(Vector2i(place[2],place[3]))
 var lights=Routes.mask(v.s,id)
 var earned=lights==7 and v.s.routes.paid.get(str(id))!=v.s.day
 for j in 4:
  if (j==3 and not earned) or (lights&(1<<j)):continue
  var xy=beacons[j]
  var flag=v.camera.unproject_position(Vector3(xy.x,2.75 if j==3 else 1.16,xy.y))
  var offset=43. if app.settings.reduced else 43.+sin(clock*3.+j)*3.
  var at=flag-Vector2(0,offset)
  if not get_viewport_rect().grow(42).has_point(at):continue
  pins.append({"id":-2-j,"at":at,"icon":"chest" if earned else place[6]})

func on_trail(index):
 if cached_site<0 or index<0 or index>=beacons.size():return
 var xy=beacons[index]
 Routes.interact(app,xy.x,xy.y)

func _draw():
 if not visible:return
 for pin in pins:
  var p=pin.at
  draw_colored_polygon([p+Vector2(-9,18),p+Vector2(9,18),p+Vector2(0,35)],INK)
  draw_circle(p,26,INK,true,-1,true)
  draw_circle(p,23,Color("ffcf69"),true,-1,true)
  draw_circle(p,20,CREAM,true,-1,true)
  if pin.id<-1:
   draw_texture_rect(app.ui.texture(pin.icon),Rect2(p-Vector2(16,16),Vector2(32,32)),false)
   continue
  draw_texture_rect(app._badges.get_badge(pin.icon,app.ui),Rect2(p-Vector2(17,17),Vector2(34,34)),false)
 var board=app.board
 if board.boxing:
  draw_rect(get_viewport_rect().grow(-2),Color("ffcc59"),false,4)
  var v=app.world
  for tile in board.cells:
   var y=app.W.height(v.s,tile.x,tile.y)
   var poly=PackedVector2Array()
   for d in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]:
    poly.append(v.camera.unproject_position(Vector3(tile.x+.48*d.x,y+.08,tile.y+.48*d.y)))
   draw_colored_polygon(poly,Color("32d39a6e"))
   draw_polyline(poly,Color("fff4bf"),2,true)
  if not board.selection.is_empty():
   var info="%s  ·  %d 格"%[board.selection.job,board.cells.size()] if board.cells else "请选择可作业的田地"
   var pt=Vector2(get_viewport_rect().size.x*.5,144)
   draw_style_box(app.ui.frame("173838ed","ffdc86",19,2,3,6),Rect2(pt-Vector2(124,26),Vector2(248,52)))
   draw_string(app.ui.FONT,pt+Vector2(-120,9),info,HORIZONTAL_ALIGNMENT_CENTER,240,23,CREAM)
 for id in board.points:
  var f=board.points[id]
  if f.role=="field" and not f.moved and f.age>.075 and not f.job and app.settings.brush:
   var p=f.pos-Vector2(0,50)
   draw_circle(p,16,INK)
   draw_arc(p,12,-PI*.5,TAU*minf(1.,(f.age-.075)/.215)-PI*.5,36,CREAM,4.,true)
