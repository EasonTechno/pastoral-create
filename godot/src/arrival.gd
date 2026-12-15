extends Control
## A small non-modal notice above the world. No Buttons here, so opening a
## route never captures a finger already tending the adjacent field.
var owner_app
var age=9.
var idx=0
const INK=Color("193a40")
const HONEY=Color("ffdc80")
const LIGHT=Color("fff5ca")

func setup(a):
 owner_app=a
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func unveil(level):
 idx=level-1
 age=0.
 owner_app.audio.sound("reward")
 queue_redraw()

func advance(dt):
 var a=owner_app
 if not a.playing:
  age=9.
  visible=false
  return
 visible=not a.page and not a.has_prompt()
 if not visible:return
 if age<4.:
  age+=dt
  queue_redraw()

func _draw():
 if age>3.9:return
 var a=owner_app
 var r=a.journey.STEPS[idx]
 var start=clampf(age/.32,0.,1.)
 var alpha=smoothstep(0.,.15,age)*(1.-smoothstep(3.34,3.88,age))
 var lift=(1.-pow(1.-start,3.)+sin(PI*start)*.13) if not a.settings.reduced else 1.
 var x=size.x/2.
 var pos=Vector2(x,168.-(1.-lift)*34.)
 var font=a.ui.FONT
 var bar=Rect2(pos-Vector2(210,44),Vector2(420,88))
 var shade=a.ui.frame("163c41","fadb81",23,3,4,8)
 self_modulate.a=alpha
 draw_style_box(shade,bar)
 var emblem=pos-Vector2(156,0)
 draw_circle(emblem,32,Color(HONEY,alpha),true,-1,true)
 draw_texture_rect(a.ui.texture(r[4]),Rect2(emblem-Vector2(24,24),Vector2(48,48)),false,Color(1,1,1,alpha))
 draw_string(font,pos+Vector2(-105,-6),"第 %d 站  ·  "%(idx+1)+r[0],HORIZONTAL_ALIGNMENT_LEFT,300,19,Color(HONEY,alpha))
 draw_string(font,pos+Vector2(-105,23),r[7]+"已开放",HORIZONTAL_ALIGNMENT_LEFT,305,22,Color(LIGHT,alpha))
 if a.settings.reduced:return
 for j in 22:
  var t=clampf((age-.045*(j%7))/.98,0.,1.)
  if t<=0. or t>=1.:continue
  var side=1. if j%2 else -1.
  var q=pos+Vector2(side*(188+t*(32+(j*9)%61)),t*t*116.-t*(138.+(j%5)*27.))
  var u=Vector2.from_angle(j*1.853+t*5.)*(3.+j%3)
  draw_line(q-u,q+u,Color([HONEY,LIGHT,Color("71ddc5"),Color("ffa169")][j%4],alpha*(1.-t*t)),3.,true)
