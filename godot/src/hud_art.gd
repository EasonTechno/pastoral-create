extends Control
## Scale-independent HUD ornaments. Shapes are retained by CanvasItem between
## input changes, including on the mobile compatibility renderer.
const INK=Color("193c43")
const PAPER=Color("fff7dc")
const HONEY=Color("ffc454")
const WHITE=Color("fffff0")
const SHADE=Color("11293651")

var kind:String
var held=false
var chosen=false
var axis=Vector2.ZERO
var day_phase=-1.

func _init(style:String):
 kind=style
 mouse_filter=MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func state(active:bool):
 if chosen!=active:
  chosen=active
  queue_redraw()

func press(active:bool):
 if held!=active:
  held=active
  queue_redraw()

func dial(t:float):
 if not is_equal_approx(day_phase,t):
  day_phase=t
  queue_redraw()

func steer(direction:Vector2,active:bool):
 if axis!=direction or held!=active:
  axis=direction
  held=active
  queue_redraw()

func _dot(p:Vector2,r:float,c:Color):
 draw_circle(p,r,c,true,-1,true)

func _edge(p:Vector2,r:float,c:Color,w=2.,a=0.,b=TAU):
 draw_arc(p,r,a,b,44,c,w,true)

func _line(pts:Array,c:Color,w:float):
 draw_polyline(PackedVector2Array(pts),c,w,true)

func _diamond(p:Vector2,r:float,c:Color):
 draw_colored_polygon([p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r),p+Vector2(-r,0)],c)

func _disc(p:Vector2,r:float,bg:Color,edge:Color,lift:float):
 _dot(p+Vector2(0,lift+3),r+1,SHADE)
 _dot(p+Vector2(0,lift),r,edge)
 _dot(p,r,edge)
 _dot(p,r-2.5,bg)

func _pad(p:Vector2):
 var r=p.x-5
 _dot(p,r,Color("12343d72") if not held else Color("12343da0"))
 _edge(p,r+1,Color("152f384d"),5)
 _edge(p,r,Color("ffffe3cf"),2.6)
 _edge(p,r-8,Color("fffce655"),1.4)
 var dist=axis.length()
 var a=axis.angle()
 if dist>.1:
  _edge(p,r,HONEY,5,a-.54,a+.54)
  _line([p,p+axis*54],Color("ffd57766"),33.)
 for i in 4:
  var v=Vector2.from_angle(i*PI*.5)
  var n=v.orthogonal()
  var here=p+v*66
  var lit=axis.dot(v)>.56
  _line([here-v*4+n*9,here+v*3,here-v*4-n*9],HONEY if lit else Color("fff9dfcf"),4)
  _diamond(p+v.rotated(PI*.25)*(r-8),3,Color("ffffdaab"))

func _knob(p:Vector2):
 var r=p.x-1.
 _disc(p,r,HONEY if held else Color("fff6d9ed"),Color("193c43d9"),3.)
 _edge(p,r-8,Color("fffeef"),2)
 _edge(p,r-6,Color("b9863a66"),2,.08,PI-.08)
 # A pinwheel compass that points in the actual travel direction.
 _dot(p,6,Color("527976"))
 for i in 4:
  var a=(axis.angle() if held else -PI/2.)+i*PI/2.
  var n=Vector2.from_angle(a)
  var t=n.orthogonal()
  var col=Color("c95b34") if i==0 else Color("527976")
  draw_colored_polygon([p+n*7-t*5,p+n*(24 if i==0 else 20),p+n*7+t*5],col)

func _action(p:Vector2):
 var primary=kind=="action"
 var radius=p.x-4
 var fill=HONEY if primary else Color("276965")
 var depth=Color("ae5a2e") if primary else INK
 _dot(p+Vector2(0,3),radius+3,Color("193c436e"))
 _dot(p,radius+2,Color("fff6d9f8"))
 _disc(p,radius-2,fill.darkened(.13) if held else fill,depth,2.5)
 _edge(p,radius-10,Color("fff5bca3") if primary else Color("a1eed27f"),2.)
 if held:
  _edge(p,radius+1,Color("fffdda"),5)
  _edge(p,radius+7,Color("fffddcaa"),2.)
 else:
  _edge(p,radius-7,Color("fffbdab9"),3.5,-2.66,-1.74)
 if primary:
  for side in [-1,1]:
   _diamond(p+Vector2(side*44,0),4,Color("fff5b2"))
 else:
  for j in 2:
   var c=p+Vector2(0,-20+j*10)
   _line([c+Vector2(-15,7),c+Vector2(0,-2),c+Vector2(15,7)],PAPER if j==0 else Color("a4eacf"),5.)

func _small(p:Vector2):
 var r=p.x-2.
 _dot(p+Vector2(0,3),r,SHADE)
 _dot(p,r,Color("214849ea") if not held else Color("195e58"))
 _edge(p,r-1.5,PAPER,2.4)
 if kind=="view":
  var q=p-Vector2(0,10)
  _line([q+Vector2(-17,0),q+Vector2(-8,-7),q+Vector2(0,-9),q+Vector2(8,-7),q+Vector2(17,0),q+Vector2(8,7),q+Vector2(0,9),q+Vector2(-8,7),q+Vector2(-17,0)],PAPER,2.7)
  _dot(q,5,HONEY)

func _draw():
 var p=size*.5
 match kind:
  "stick":_pad(p)
  "knob":_knob(p)
  "jump","action":_action(p)
  "side","view":_small(p)
  "nav":
   _disc(p,p.x-2,PAPER if not held else HONEY,INK,2.)
   _edge(p,p.x-7,Color("e7b669af"),1.7)
  "clock":
   var ring=Vector2(p.y,p.y)
   _disc(ring,p.y,Color("28565b"),INK,3.)
   _edge(ring,p.y-6,Color("8eae98"),2.)
   _edge(ring,p.y-6,HONEY,3.8,-PI*.5,TAU*day_phase-PI*.5)
   _dot(ring+Vector2.from_angle(TAU*day_phase-PI*.5)*(p.y-6),3.5,PAPER)
  "quest":
   var q=Vector2(size.x-18,p.y)
   _line([q+Vector2(-4,-6),q+Vector2(2,0),q+Vector2(-4,6)],HONEY,2.7)
   _dot(Vector2(32,p.y),21,Color("ffedb620"))
  "active":
   # Corners and the indicator stay inside their own slot's width.
   if chosen:
    _diamond(Vector2(p.x,-6),9,INK)
    _diamond(Vector2(p.x,-6),5.5,HONEY)
