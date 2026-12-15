extends Control
## Brass orrery for the living herbarium. Tick the escapement at 18 Hz;
## reduced-motion mode still shows a complete painted dial.
const INK=Color("183737")
const METAL=Color("c78b45")
const LIGHT=Color("ffe49e")
const SHADOW=Color("653b2c")
const GLASS=Color("498d76")
const DUST=Color("ffe39791")
var plate:Texture2D
var time:=0.
var step:=0.
var recorded:=false
var tier:=0

func init(tex,line,opened,reduced):
	plate=tex
	tier=line
	recorded=opened
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	custom_minimum_size=Vector2(155,143)
	size_flags_vertical=Control.SIZE_SHRINK_CENTER
	set_process(not reduced)

func _process(delta):
	step+=delta
	if step<1./18.:return
	time+=step
	step=0.
	queue_redraw()

func _ring(c,r,col,w):
	draw_arc(c,r,0,TAU,64,col,w,true)

func _glint(p,r,col):
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2(.2,-.2)*r,p+Vector2.RIGHT*r*.84,p+Vector2(.2,.2)*r,p+Vector2.DOWN*r,p+Vector2(-.2,.2)*r,p+Vector2.LEFT*r*.84,p+Vector2(-.2,-.2)*r]),col)

func _gear(p,r,angle):
	for i in 11:
		var d=Vector2.from_angle(angle+TAU*i/11.)
		draw_line(p+d*r*.78,p+d*(r+2),METAL,r*.27,true)
	draw_circle(p,r*.85,SHADOW,true,-1,true)
	_ring(p,r*.78,METAL,r*.16)
	_ring(p,r*.70,LIGHT,1.)
	for i in 5:
		var d=Vector2.from_angle(angle+TAU*i/5.)
		draw_line(p,p+d*r*.72,METAL,r*.19,true)
	draw_circle(p,r*.3,METAL,true,-1,true)
	draw_circle(p,r*.16,LIGHT,true,-1,true)

func _draw():
	var c=size/2.
	var hue=[Color("98dfef"),Color("ffb448"),Color("d5a6ee")][tier]
	_gear(Vector2(13,110),23.,-time*.28)
	_gear(Vector2(137,27),17.,time*.21)
	draw_circle(c,67.,SHADOW,true,-1,true)
	_ring(c,66.,LIGHT,2.3)
	_ring(c,63.,METAL,4.)
	draw_circle(c,61.,INK,true,-1,true)
	for i in 48:
		var a=TAU*i/48.+floorf(time*2.)*TAU/192.
		var d=Vector2.from_angle(a)
		draw_line(c+d*59.,c+d*(52.7 if i%4==0 else 55.8),LIGHT if i%4==0 else METAL,1.65,true)
	draw_circle(c,51.,GLASS,true,-1,true)
	draw_circle(c,47.,Color("30705f"),true,-1,true)
	_ring(c,51.,hue if recorded else METAL,2.)
	draw_arc(c,43.,3.62,4.54,16,Color("ffebb78e"),2.,true)
	for i in 3:
		var d=Vector2.from_angle(-PI/2.+TAU*i/3.)
		draw_circle(c+d*64.,4.6,SHADOW,true,-1,true)
		draw_circle(c+d*64.,3.35,hue if tier==i else METAL,true,-1,true)
	if plate:
		var pos=c-Vector2(56,54)+Vector2(0.,sin(time*1.6)*2.)
		draw_texture_rect(plate,Rect2(pos+Vector2(2,4),Vector2.ONE*112),false,Color("081b2370"))
		draw_texture_rect(plate,Rect2(pos,Vector2.ONE*112),false)
	for i in 6:
		var d=Vector2.from_angle(i*2.39996+time*.08)
		_glint(c+d*(45+sin(i*5.8+time)*5.),3.7+sin(i*4.+time*1.7)*1.8,LIGHT if recorded else DUST)
