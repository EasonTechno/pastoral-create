extends Control
## A painted valley in a moving paper theatre. The boot controller owns time
## and can hold on any frame, including the end pose, while a scene is loading.
var clock:float=0.
var progress:float=0.
var ready_to_play:bool=false
var reduced:bool=false
var extra_margin=0
var safe_area=Rect2()

const SKY=preload("res://assets/overture_day.webp")
const BALLOON=preload("res://assets/overture_balloon.webp")
const CUMULUS=preload("res://assets/overture_cloud.webp")
const VALLEY=preload("res://assets/overture_land.webp")
const GLOW=preload("res://assets/overture_light.webp")
const MILL=preload("res://assets/overture_tower.webp")
const SAIL=preload("res://assets/overture_sail.webp")
const WHEAT=preload("res://assets/overture_ear.webp")
const DAISY=preload("res://assets/overture_bloom.webp")
const MARK=preload("res://assets/valley_mark.png")
const LETTER=preload("res://assets/Valley.otf")
const SUN=Color("fffce6")
const GOLD=Color("ffe083")
const CENTER=Vector2(640,360)
var _unit:=1.
var _origin:=Vector2.ZERO
var _time:=0.
var _span:=1280.
var _arrival:=0.
var _shade=GradientTexture1D.new()
var _skip_plate:=StyleBoxFlat.new()

func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 _shade.gradient=Gradient.new()
 _shade.gradient.offsets=PackedFloat32Array([0.,.045,.14,.3,.7,.86,.955,1.])
 var ink=Color("103749")
 _shade.gradient.colors=PackedColorArray([Color(ink,.38),Color(ink,.20),Color(ink,.044),Color(ink,0.),Color(ink,0.),Color(ink,.044),Color(ink,.20),Color(ink,.38)])
 _skip_plate.bg_color=Color(.046,.153,.171,.83)
 _skip_plate.set_corner_radius_all(20)
 _skip_plate.set_border_width_all(1)
 _skip_plate.border_color=Color(.98,.91,.67,.53)

func _pose(at:=Vector2.ZERO,angle:=0.,factor:=1.):
 draw_set_transform(_origin+at*_unit,angle,Vector2.ONE*(_unit*factor))

func _draw():
 if size.x<1 or size.y<1:return
 # Keep the horizon at the same height. Wide screens uncover the painted wings.
 _unit=maxf((size.y+4.)/720.,(size.x+4.)/1788.)
 _span=size.x/_unit
 _origin=size*.5-CENTER*_unit
 _time=4. if reduced else maxf(clock,0.)
 _arrival=smoothstep(.03,3.48,_time)
 _pose()
 draw_texture_rect(SKY,Rect2(-300,0,1880,478),false)
 var shift=25.*sin(_time*.099)+14.*_arrival
 draw_texture_rect(CUMULUS,Rect2(-360+shift,-8.+8.*_arrival,2000,330),false)
 var sun=Vector2(749,404.-65.*_arrival)
 for i in [595.,251.]:
  draw_texture_rect(GLOW,Rect2(sun-Vector2.ONE*i*.5,Vector2.ONE*i),false,Color(1.,.95,.79,.53))
 draw_circle(sun,42.,SUN,true,-1.,true)
 # Slower movement on the distant ridges than on the foreground ears.
 var lift=10.*(1.-_arrival)
 draw_texture_rect(VALLEY,Rect2(-260,lift+80.,1800,640),false)
 var mill_scale=clampf(remap(_span,960.,1280.,.787,1.),.758,1.)
 var mill_x=640.+minf(.5*_span-194.*mill_scale,468.)
 _windmill(Vector2(mill_x,476.+lift-165.*mill_scale),mill_scale)
 _hearth(lift)
 _balloon()
 _swallows()
 _pose()
 for k in 29:
  var x=731.+sin(k*8.534)*(47.+(k%5)*9.)
  var y=439.+fmod(k*39.1,86.)+lift
  var flash=pow(.5+.5*sin(_time*2.74+k*3.),4.)
  draw_line(Vector2(x-10.*flash,y),Vector2(x+10.*flash,y),Color(1.,1.,.93,.7*flash),1.7,true)
  if k%6==1:_spark(Vector2(x,y),5.*flash,SUN)
 _ferry(lift)
 _meadow()
 # The painted scene moves and scales. The edge wash always stays in
 # screen space and extends past the last row of physical pixels.
 draw_set_transform(Vector2.ZERO)
 draw_texture_rect(_shade,Rect2(Vector2.ZERO,size).grow(3.),false)
 _pollen()
 _wordmark()
 if progress>=0.:_meter()

func _ferry(lift:float):
 # The jetty leads down from the last cottage. A little postal boat
 # keeps moving between shores even when scene loading runs long.
 _pose(Vector2(609.,443.+lift))
 draw_colored_polygon(PackedVector2Array([Vector2(-18,0),Vector2(12,-1),Vector2(32,5),Vector2(-16,17)]),Color("afc261"))
 draw_line(Vector2(-16,15),Vector2(31,5),Color("668b5a"),2.,true)
 draw_line(Vector2(4,8),Vector2(20,18),Color("cb8348"),4.,true)
 draw_line(Vector2(17,18),Vector2(37,18),Color("925640"),3.,true)
 for j in 3:
  draw_line(Vector2(18+j*9,14),Vector2(18+j*9,23),Color("996544"),1.8,true)
 var x=699.+51.*sin(.322*_time-.9)
 var float_y=486.+lift+1.23*sin(3.*_time)
 _pose(Vector2(x,float_y))
 for j in 3:
  var sway=4.*cos(j+2.*_time)
  draw_line(Vector2(-23.+sway,j*3.),Vector2(19.+sway,j*3.),Color(.57,.51,.28,.48-j*.11),1.6,true)
 _pose(Vector2(x,float_y),sin(2.14*_time)*.05,.82)
 draw_colored_polygon(PackedVector2Array([Vector2(-23,-9),Vector2(22,-9),Vector2(15,0),Vector2(-14,0)]),Color("874739"))
 draw_line(Vector2(-18,-6),Vector2(19,-6),Color("fd9e37"),2.,true)
 draw_line(Vector2(-2,-9),Vector2(-2,-43),Color("844832"),2.,true)
 draw_colored_polygon(PackedVector2Array([Vector2(-4,-38),Vector2(-19,-12),Vector2(-4,-12)]),Color("d76739"))
 draw_colored_polygon(PackedVector2Array([Vector2(0,-40),Vector2(18,-13),Vector2(0,-13)]),Color("e28a43"))
 draw_colored_polygon(PackedVector2Array([Vector2(1,-36),Vector2(14,-15),Vector2(1,-15)]),SUN)
 draw_colored_polygon(PackedVector2Array([Vector2(-2,-43),Vector2(-14,-40),Vector2(-2,-37)]),Color("ba4140"))

func _hearth(lift:float):
 _pose()
 for j in 7:
  var f=fposmod(.29*_time+j/7.,1.)
  var p=Vector2(318.+f*29.+f*10.*sin(2.4*_time+8.*f),360.+lift-73.*f)
  var tint=Color(1.,.987,.873,.72*(1.-f*f))
  var rad=3.+10.*f
  draw_circle(p,rad,tint,true,-1.,true)
  draw_circle(p+Vector2(rad*.81,-3.),rad*.73,tint,true,-1.,true)

func _balloon():
 var left=640.-minf(572.,_span*.411)
 var p=Vector2(left+18.*sin(_time*.27),208.-51.*_arrival+8.*cos(_time*.92))
 _pose(p,.069*sin(_time*1.28)-.048,.489+.048*_arrival)
 draw_texture_rect(BALLOON,Rect2(-81,-125,162,220),false)

func _windmill(hub:Vector2,scale_:float):
 _pose(hub,0.,scale_)
 draw_texture_rect(MILL,Rect2(-132,-120,264,302),false)
 var spin=.54+.42*_time+.49*_arrival
 for j in 4:
  _pose(hub,spin+j*PI*.5,scale_)
  draw_texture_rect(SAIL,Rect2(-7,-166,52,172),false)
 _pose(hub,spin*.54,scale_)
 draw_circle(Vector2.ZERO,19.,Color("663035"),true,-1.,true)
 draw_circle(Vector2.ZERO,16.,Color("ffb331"),true,-1.,true)
 draw_circle(Vector2.ZERO,12.,Color("1a5360"),true,-1.,true)
 _spark(Vector2.ZERO,11.,SUN)

func _swallows():
 for j in 5:
  var travel=fposmod(_time*62.+214.+j*29.+337.,2050.)-337.
  var altitude=62.+67.*smoothstep(132.,435.,abs(travel-640.))
  var p=Vector2(travel+13.,altitude-5.*j+8.*sin(.67*_time+j))
  var flap=sin(_time*6.+j*1.86)
  _pose(p,-.13,.58+.23*sin(j*1.49))
  for side in [-1.,1.]:
   var w=Vector2(24.*side,-7.-11.*flap)
   var elbow=Vector2(12.*side,-9.-6.*flap)
   draw_colored_polygon(PackedVector2Array([Vector2(0,1),elbow,w,elbow+Vector2(0,4),Vector2(0,6)]),Color("335770"))

func _spark(p:Vector2,r:float,tint:Color):
 if r<.35:return
 var x=Vector2.RIGHT*r*.74
 var y=Vector2.DOWN*r
 draw_colored_polygon(PackedVector2Array([p-y,p+(x-y)*.24,p+x,p+(x+y)*.24,p+y,p+(y-x)*.24,p-x,p-(x+y)*.24]),tint)

func _meadow():
 # Heads and stems turn from the root, with a phase delay across the field.
 for side in [-1.,1.]:
  for j in 38:
   var x=side*(153.+j*21.1+sin(j*19.3)*15.)
   if abs(x)>_span*.52+110.:continue
   var rise=clampf((abs(x)-153.)/394.,0.,1.)
   var height=(.51+.75*rise)*(.84+.21*cos(j*1.33))
   var angle=-.29*side+.13*sin(j*18.73)+.125*sin(_time*2.+x*.025)
   var bottom=Vector2(640.+x,730.+28.*cos(j*6.544)+12.*(1.-_arrival))
   _pose(bottom,angle,height)
   var shade=Color("f8b066") if j%3==0 else Color.WHITE
   draw_texture_rect(WHEAT,Rect2(-62,-189,122,192),false,shade)
  for k in 39:
   var off=side*(221.+k*18.84+sin(k*7.5)*48.)
   if abs(off)>_span*.5+50.:continue
   var y=719.+(36.+abs(off)*.059)*cos(k*16.37)
   var scale=.22+.54*(.5+.5*sin(k*4.52))
   var turn=.27*sin(_time*2.7+k*.36)
   _pose(Vector2(640.+off+12.*turn,y),turn,scale)
   draw_texture_rect(DAISY,Rect2(-24,-24,48,48),false)

func _pollen():
 _pose()
 for j in 46:
  var x=-221.+fposmod(j*237.81+_time*(16.+j%8),1710.)
  var y=709.-fposmod(j*93.87+_time*(17.+j%7),418.)+9.*sin(.91*_time+j)
  var flicker=.48+.43*sin(2.25*_time+.51*j)
  var tint=Color(1.,.975,.65,flicker*smoothstep(295.,342.,y))
  draw_circle(Vector2(x,y),1.2+.071*(j%22),tint,true,-1.,true)
  if j%4==0:_spark(Vector2(x,y),11.*flicker,tint)

func _wordmark():
 var reveal=smoothstep(.0,2.08,_time)
 var rise=1.-pow(1.-reveal,3.)
 var tide=.5+.5*sin(_time*2.07)
 var at=Vector2(640.,222.-41.*rise+3.7*tide)
 var w=lerpf(423.,507.,rise)+8.*sin(reveal*PI)
 w=minf(w,.509*_span)
 var h=w*MARK.get_height()/float(MARK.get_width())
 _pose(at)
 draw_texture_rect(MARK,Rect2(-w*.5,-h*.5,w,h),false)
 for j in 9:
  var theta=j*TAU/9.+.185
  var pt=Vector2(cos(theta)*w*.545,sin(theta)*h*.486)
  var f=pow(.51+.49*sin(2.71*_time-j*1.9),3.)
  _spark(pt,13.*f,SUN)

func _meter():
 var p=1. if ready_to_play else clampf(progress,0.,1.)
 var usable=safe_area if safe_area.has_area() else Rect2(Vector2.ZERO,size)
 var bottom=(usable.end.y-_origin.y)/_unit
 var right=(usable.end.x-_origin.x)/_unit
 var y=minf(635.,bottom-72.)
 _pose()
 # A fine enamel track with a brass edge and a moving star.
 for t in [[23.,Color("173841")],[18.,Color("e6b469")],[14.,Color("314946")]]:
  _rail(476.,804.,y,t[0],t[1])
 if p>.001:
  _rail(476.,476.+328.*p,y,12.,Color("ee8b30"))
  _rail(476.,476.+328.*p,y-2.,8.,Color("ffdf71"))
  var wander=fposmod(_time*.57,1.)*p
  if not reduced:_rail(476.+302.*wander,476.+328.*wander,y-2.,4.,Color(1.,1.,.96,.65))
 var tip=Vector2(476.+328.*p,y)
 draw_circle(tip,13.,Color("844134"),true,-1.,true)
 draw_circle(tip,10.8,Color("ffad38"),true,-1.,true)
 _spark(tip,9.+1.7*sin(_time*5.),SUN)
 for s in [-1.,1.]:
  var edge=Vector2(640.+188.*s,y)
  _spark(edge,7.,GOLD)
  _spark(edge+Vector2(s*14.,0),3.7,SUN)
 var status="晨风已至" if ready_to_play else "正在唤醒山谷    %d%%"%roundi(100.*p)
 var where=Vector2(440.,y+49.)
 draw_string_outline(LETTER,where,status,HORIZONTAL_ALIGNMENT_CENTER,400.,22,7,Color("173642"))
 draw_string(LETTER,where,status,HORIZONTAL_ALIGNMENT_CENTER,400.,22,Color("fff4c6"))
 if not ready_to_play:
  var skip=Vector2(minf(640.+_span*.5-137.,right-75.),y+29.)
  draw_style_box(_skip_plate,Rect2(skip-Vector2(57.,20.),Vector2(114.,40.)))
  draw_string(LETTER,skip+Vector2(-42.,7.),"轻点跳过",HORIZONTAL_ALIGNMENT_CENTER,73.,18,SUN)
  for j in 2:
   var arrow=skip+Vector2(34.+6.*j,0)
   draw_polyline(PackedVector2Array([arrow+Vector2(0,-5),arrow+Vector2(4,0),arrow+Vector2(0,5)]),GOLD,2.,true)

func _rail(a:float,b:float,y:float,w:float,tint:Color):
 draw_line(Vector2(a,y),Vector2(b,y),tint,w,true)
 draw_circle(Vector2(a,y),w*.5,tint,true,-1.,true)
 draw_circle(Vector2(b,y),w*.5,tint,true,-1.,true)
