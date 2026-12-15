extends Control
## Evening cover. Only the lettering and controls use the safe rectangle.
const PRINT=preload("res://assets/clockwork_evening.png")
var reduced=false
var age=0.
var frame=0.

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _process(dt):
	if not is_visible_in_tree() or reduced:return
	age+=dt
	frame+=dt
	if frame>=1./30.:
		frame=0.
		queue_redraw()

func _draw():
	if size.x<=0 or size.y<=0:return
	var dim=PRINT.get_size()
	var scale_=maxf((size.x+6.)/dim.x,(size.y+6.)/dim.y)
	var top=(size-dim*scale_)*Vector2(.57,.48)
	draw_texture_rect(PRINT,Rect2(top,dim*scale_),false)
	if reduced:return
	for i in 58:
		var t=age*.14+i*21.41
		var pos=Vector2(fposmod(i*.061+age*.011,1.05)-.02,.8+.205*sin(t*1.6)+.08*sin(t*4.3))*size
		var a=pow(.5+.5*sin(t*8),3.)
		draw_circle(pos,4.+a*3.,Color(1.,.79,.25,a*.17),true,-1.,true)
		draw_circle(pos,1.+a*1.8,Color(1.,.97,.7,a),true,-1.,true)
		if i%4==0:
			draw_line(pos-Vector2(0,7)*a,pos+Vector2(0,7)*a,Color(1.,.97,.72,a),1.5,true)
	for i in 16:
		var t=fposmod(age*.35+i*.31,1.)
		var pos=top+dim*scale_*Vector2(.493-.031*t+.004*sin(8.*t+i),.117-.115*t)
		draw_circle(pos,scale_*(4.+t*16.),Color(1.,.94,.79,(1.-t)*.28),true,-1.,true)
