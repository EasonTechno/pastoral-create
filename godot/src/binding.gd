extends ColorRect
## The binding belongs to the physical sheet. The brass rails are independent
## of its scrollable content, including while the IME or cutout changes side.
const INK=Color("143b40")
const VELLUM=Color("f4d69f")
const BRONZE=Color("90522f")
const OCHRE=Color("c18245")
const PALE=Color("fff2c7")
const GOLD=Color("ffce6c")
var safe=Rect2()
var drafting=false

func configure(area:Rect2,dark=false):
 safe=area
 drafting=dark
 if not dark:color=INK
 queue_redraw()

func _panel(rect:Rect2,radius:float,fill:Color,edge:Color,stroke=1):
 var style=StyleBoxFlat.new()
 style.bg_color=fill
 style.border_color=edge
 style.set_border_width_all(stroke)
 style.set_corner_radius_all(roundi(radius))
 style.corner_detail=12
 style.anti_aliasing=true
 draw_style_box(style,rect)

func _diamond(at:Vector2,half_width:float,half_height:float,ink:Color):
 var x=Vector2(half_width,0)
 var y=Vector2(0,half_height)
 draw_colored_polygon(PackedVector2Array([at-x,at-y,at+x,at+y]),ink)

func _pin(at:Vector2,r:float,glaze:Color):
 draw_circle(at,r+1.4,BRONZE,true,-1.,true)
 draw_circle(at,r,glaze,true,-1.,true)
 draw_circle(at-Vector2.ONE*r*.29,r*.37,PALE,true,-1.,true)

func _wheel(at:Vector2,r:float):
 # A clock centre doubles as a seat for the round front camera. Its
 # pendants carry the same highlights as the corners of the paper.
 draw_circle(at,r,INK,true,-1.,true)
 draw_arc(at,r-1.,0,TAU,64,BRONZE,2.,true)
 draw_arc(at,r-2.8,0,TAU,64,GOLD,1.5,true)
 var n=24 if r>20. else 16
 for i in n:
  var v=Vector2.from_angle(TAU*i/n)
  draw_line(at+v*(r-4.),at+v*(r*(.64 if i%(n/4)==0 else .75)),PALE if i%(n/4)==0 else OCHRE,1.4,true)
 draw_circle(at,r*.604,Color("1e5650"),true,-1.,true)
 draw_arc(at,r*.63,0,TAU,56,Color("ca9557"),1.1,true)
 _diamond(at,r*.49,r*.141,Color("efa84a"))
 _diamond(at,r*.14,r*.53,GOLD)
 _pin(at,r*.10,PALE)

func _spine(x:float,w:float,axis:float):
 if w<25.:return
 var tint=Color("d6a161") if not drafting else Color("87674a")
 var flare=clampf(w*.10,2.2,5.8)
 var first=clampf(w*.85,28.,79.)
 var has_wheel=w>=38.
 var radius=clampf(w*.43,12.,33.)
 for side in [-1,1]:
  var end=first if side<0 else size.y-first
  var stop=axis+side*(radius+24.) if has_wheel else axis
  if (end-stop)*side<=0:continue
  draw_line(Vector2(x,end),Vector2(x,stop),tint,1.4,true)
  if not drafting:draw_line(Vector2(x+1.4,end),Vector2(x+1.4,stop),PALE,1.,true)
  if has_wheel:
   _diamond(Vector2(x,stop),flare,7.,BRONZE)
   _diamond(Vector2(x,stop),flare*.58,4.6,GOLD)
   for sign_ in [-1.,1.]:
    var leaf=Vector2(x+sign_*flare*1.1,stop+side*12.)
    _diamond(leaf,flare*.6,7.,tint)
   draw_circle(Vector2(x,stop-side*12.),2.,BRONZE,true,-1.,true)
  if w>48.:
   _pin(Vector2(x,end),3.2,GOLD)
   for i in 3:
    _diamond(Vector2(x,end-side*(13.+i*9.)),2.8-i*.51,4.1-i*.54,tint)
 if has_wheel:_wheel(Vector2(x,axis),radius)
 else:_diamond(Vector2(x,axis),flare,9.,BRONZE)

func _draw():
 if not safe.has_area():return
 var visible=get_viewport_rect().size
 var canvas=Rect2(-position,visible)
 var left=safe.position.x
 var right=visible.x-safe.end.x
 # The fillet is on the glass side of the safe area; a narrow unbroken ink
 # stroke encloses even fractional stretch pixels outside the binding.
 var rr=clampf(minf(left,right)+14.,20.,69.)
 if not drafting:
  _panel(canvas.grow(-4.25),rr,VELLUM,BRONZE,2)
  _panel(canvas.grow(-6.7),rr-2.,Color.TRANSPARENT,PALE)
  _panel(canvas.grow(-9.2),rr-5.,Color.TRANSPARENT,Color("b16e39"))
 var mid=canvas.get_center().y
 _spine(canvas.position.x+(left+18.)*.5,left,mid)
 _spine(canvas.end.x-(right+18.)*.5,right,mid)
