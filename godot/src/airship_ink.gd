extends Control
## 512 x 320 miniature. Each cutaway compartment shares its hit box with the
## drawing, so even the outermost cells work in the landscape scroll panel.
const INK:=Color("172633")
const GOLD:=Color("ecaa48")
const LIGHT:=Color("ffe5a2")
const WOOD:=Color("984925")
const GLASS:=Color("57cfbe")
const RED:=Color("ce4f33")
const SKY:=[
	["154b61","6fb7a1","ffe3a3","eea354"],
	["49457e","b093bf","ffe9cd","ffa397"],
	["532b49","c0664f","ffc772","ffb94b"],
	["122e51","387e98","7eeacc","9ff2d7"],
	["483178","aa629f","ffd78a","fb9091"],
	["0e2944","346779","71cdc5","ffdc8d"]]
var zone:=0
var deck:=""
var selected:=-1
var leg:=0
var in_flight:=false
var weather:=-1
var elapsed:=0.
var _time:=0.
var _fresh:=0.
var _buttons:=[]
var _motion:=true

func setup(layout:String,sector:int,active:int,flight:bool,step:int,wind:int,reduced:bool,pick:Callable):
	deck=layout
	zone=sector
	selected=active
	in_flight=flight
	weather=wind
	leg=step
	_motion=not reduced
	custom_minimum_size=Vector2(512,320)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	size_flags_vertical=Control.SIZE_SHRINK_CENTER
	if active>=0:
		for i in 10:
			var b=Button.new()
			b.flat=true
			b.focus_mode=Control.FOCUS_NONE
			b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
			for state in ["normal","hover","pressed","focus"]:
				b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
			b.pressed.connect(pick.bind(i),CONNECT_DEFERRED)
			add_child(b)
			_buttons.append(b)
	resized.connect(_align)
	set_process(_motion)
	_align()

func _align():
	for i in _buttons.size():
		_buttons[i].position=Vector2((size.x-512)*.5,0)+_cell(i)-Vector2(29,24)
		_buttons[i].size=Vector2(58,48)

func _process(delta):
	_fresh+=delta
	if _fresh<.041:return
	elapsed+=_fresh
	_fresh=0.
	queue_redraw()

static func _cell(i:int) -> Vector2:
	return Vector2(144+(i%5)*58,179+(i/5)*48)

func _line(a:Vector2,b:Vector2,color:Color,w:=2.):
	draw_line(a,b,color,w,true)

func _ring(c:Vector2,r:float,color:Color,w:=2.,start:=0.,end:=TAU):
	draw_arc(c,r,start,end,32,color,w,true)

func _disk(c:Vector2,r:float,color:Color,edge:=1.5):
	if edge>0:draw_circle(c,r+edge,INK,true,-1,true)
	draw_circle(c,r,color,true,-1,true)

func _shape(points:Array,color:Color,w:=1.7,edge:=INK):
	var a:=PackedVector2Array(points)
	draw_colored_polygon(a,color)
	if w:
		a.append(a[0])
		draw_polyline(a,edge,w,true)

func _ellipse(c:Vector2,r:Vector2,color:Color,w:=0.):
	var pts:=[]
	for i in 48:
		pts.append(c+r*Vector2.from_angle(TAU*i/48.))
	_shape(pts,color,w)

func _star(c:Vector2,r:float,tint:Color):
	_line(c-Vector2(0,r),c+Vector2(0,r),tint,1.6)
	_line(c-Vector2(r*.72,0),c+Vector2(r*.72,0),tint,1.3)

func _sky():
	var pal:Array=SKY[zone]
	var hi:=Color(pal[0])
	var mid:=Color(pal[1])
	var low:=Color(pal[2])
	var sun:=Color(pal[3])
	for j in 48:
		var c:=hi.lerp(mid,minf(1.,j/29.))
		if j>29:c=mid.lerp(low,(j-29.)/18.)
		draw_rect(Rect2(-10,j*7,540,8),c)
	var speed:=12. if in_flight else 1.25
	for i in 67:
		var p:=Vector2(fposmod(i*137.4-_time*speed*.35,520),4+i*97%166)
		var t:=Color(LIGHT,.58+.35*sin(i+_time*2.4))
		if i%7:_disk(p,.55+(i%4)*.24,t,0)
		else:_star(p,3+i%4,t)
	var planet:=Vector2(446,58)
	var radius:=31.+zone*1.7
	_disk(planet,radius+8.,Color(sun,.12),0)
	_disk(planet,radius,sun,0)
	_ring(planet,radius-.7,LIGHT,1.8,2.65,5.55)
	for j in 6:
		var y:=j*9.-20.
		var x:=sqrt(radius*radius-y*y)
		_line(planet+Vector2(-x+3,y+2),planet+Vector2(x-2,y-3),Color(LIGHT if j%2 else RED,.34),2.+j%3)
	var orbit:=PackedVector2Array()
	for i in 43:
		orbit.append(planet+Vector2(61.*cos(PI*i/42.),12.*sin(PI*i/42.)).rotated(-.36))
	draw_polyline(orbit,Color(hi,.55),6.,true)
	draw_polyline(orbit,LIGHT,3.,true)
	for i in 8:
		var origin:=Vector2(fposmod(150+i*173.-_time*speed,640)-66,44+i*89%174)
		var milk:=Color(low,.27+i%2*.19)
		var w:=28.+i%4*11
		_line(origin-Vector2(w,0),origin+Vector2(w,0),milk,2.4)
		for k in 3:
			_line(origin+Vector2(-w*.65+k*9,-k*3),origin+Vector2(w*.65-k*12,-k*3),milk,2.)
	for row in 3:
		var ridge:=PackedVector2Array([Vector2(-80,410)])
		var shade:=hi.lerp(mid,.64-row*.24)
		for i in 33:
			var x:=-32.+i*19-fposmod(_time*speed*(row+1),19.)
			var y:=258+row*25.+sin(i*.6+zone)*15.+(i*113%16)
			if in_flight:y+=38.
			ridge.append(Vector2(x,y))
		ridge.append(Vector2(590,410))
		draw_colored_polygon(ridge,shade)
	# Near islands anchor the frame. The skyline doesn't loop with the clouds.
	for i in 13:
		var x:=i*37%104 if i<7 else 416+i*37%98
		var y:=295.-(i*53%55)
		var shade:=hi.darkened(.12)
		if in_flight:
			y+=25.
		var h:=6.+float(i%4)*8.
		draw_rect(Rect2(x-6,y,12,100),shade)
		_shape([Vector2(x-8,y),Vector2(x,y-h),Vector2(x+8,y)],shade,0)
		for k in 3:
			if (i+k)%3:_line(Vector2(x-2,y+5+k*7),Vector2(x-2,y+8+k*7),LIGHT,2)
	for i in 10:
		var pos:=Vector2(fposmod(97*i-_time*speed*2,540),226+i*71%95)
		_star(pos,1.8+i%3,Color(LIGHT,.7))

func _gear(c:Vector2,r:float,phase:float,n:=9):
	var pts:=[]
	for i in n*4:
		pts.append(c+Vector2.from_angle(phase+TAU*i/(n*4.))*r*(1. if i%4<2 else .78))
	_shape(pts,GOLD,1.5)
	_disk(c,r*.55,WOOD,1.)
	for i in 4:_line(c,c+Vector2.from_angle(phase+i*PI/2)*r*.5,LIGHT,1.5)
	_disk(c,r*.19,GOLD,.9)

func _blade(c:Vector2,r:float,phase:float):
	for j in 2:
		var a:=phase+j*PI
		var u:=Vector2(cos(a)*.44,sin(a))*r
		var w:=u.orthogonal().normalized()*4.2
		_shape([c,c+u*.75+w,c+u,c+u*.76-w],RED,1.4)
		_line(c+u*.55,c+u*.8,LIGHT,2.2)
	_disk(c,5.,GOLD)
	_disk(c,1.8,LIGHT,0)

func _balloon():
	# Strips share their edges. Dark embroidered gores and a diagonal key
	# light make the envelope feel hand-lacquered instead of airbrushed.
	var c:=Vector2(253,88)
	for x in [125,185,258,334,393]:
		_line(Vector2(x,100),Vector2(258+(x-258)*.88,166),INK,3)
		_line(Vector2(x-1,100),Vector2(257+(x-258)*.88,166),GOLD,1)
	var ribbon:=Vector2(91,85)
	_shape([ribbon,Vector2(38,61+sin(_time*2)*4),Vector2(48,88),Vector2(22,110+cos(_time*2)*4),Vector2(98,99)],RED,2)
	_line(Vector2(46,69),Vector2(87,86),LIGHT,2)
	_line(Vector2(39,102),Vector2(84,92),GOLD,1.6)
	_ellipse(c,Vector2(174,60),WOOD,3.)
	for i in 10:
		var pts:=[]
		var start:=PI+(i/10.)*PI
		var end:=start+PI/10.
		for k in 9:
			pts.append(c+Vector2(171,57)*Vector2.from_angle(lerpf(start,end,k/8.)))
		for k in 9:
			if (k==0 and i==9) or (k==8 and i==0):continue
			pts.append(c+Vector2(171,-47)*Vector2.from_angle(lerpf(end,start,k/8.)))
		_shape(pts,[Color("efb855"),Color("ffdf98"),RED,Color("f4aa4f"),Color("148988")][mini(i,9-i)],1.4,WOOD)
		_line(pts[3]+Vector2(0,9),pts[6]+Vector2(0,7),Color(LIGHT,.66),3)
	for i in 6:
		var x:=88+i*60.
		_line(Vector2(x,93),Vector2(x+19,93),Color("673421"),1.2)
	for y in [92,100]:
		_line(Vector2(83,y),Vector2(422,y),INK,3)
		_line(Vector2(83,y-1),Vector2(422,y-1),GOLD,2)
	for j in 22:
		_disk(Vector2(91.+j*15.4,95.5),1.45,LIGHT,0)
	for j in [1,3,7,9]:
		var ang:float=PI+PI*j/10.
		var p:=c+Vector2(171,57)*Vector2.from_angle(ang)
		var b:=c+Vector2(171,-50)*Vector2.from_angle(ang)
		_line(p,b,INK,4.8)
		_line(p,b,GOLD,2.65)
		_disk(Vector2(p.x,95.5),4,GOLD,1.5)
	_disk(c,29,WOOD,2.)
	_disk(c,26,GOLD)
	_disk(c,22,Color("165261"),1.)
	_gear(c,18,_time*.43,12)
	_star(c,9.,LIGHT)
	for i in 2:
		var end:=Vector2(82 if i==0 else 424,88)
		_disk(end,11,WOOD)
		_disk(end,7,GOLD)
		_disk(end-Vector2(2,2),2.8,LIGHT,0)
	for i in 5:
		var x:=149+i*51.
		_line(Vector2(x,133),Vector2(x,151),INK,2.)
		_disk(Vector2(x,147),4.,LIGHT,1.)

func _cabin(i:int):
	var c:=_cell(i)
	var id:=deck[i]
	var box:=Rect2(c-Vector2(27,22),Vector2(54,44))
	draw_rect(box,Color("142b34"))
	draw_rect(box.grow(-2),Color("23505a") if id!="." else Color("35464a"))
	_line(c+Vector2(-22,17),c+Vector2(23,17),Color("ba6940"),3)
	for x in [-22,22]:_disk(c+Vector2(x,-17),1.4,GOLD,0)
	match id:
		"e":
			_gear(c+Vector2(-6,2),14,_time*1.5)
			_gear(c+Vector2(12,-7),8,-_time*2.65,7)
			_line(c+Vector2(-6,2),c+Vector2(17,9+sin(_time*3)*4),LIGHT,2.7)
		"s":
			var spiral:=PackedVector2Array()
			for j in 76:
				spiral.append(c+Vector2.from_angle(_time*.52+j*.31)*(2+j*.18))
			draw_polyline(spiral,GOLD,2.,true)
			_ring(c,17,LIGHT,1.)
		"l":
			for k in [-1,1]:
				var p:=c+Vector2(0,12)
				_shape([p,p+Vector2(k*3,-26),p+Vector2(k*19,-6)],LIGHT,1.2)
				_line(p+Vector2(k*4,-16),p+Vector2(k*13,-6),RED,2.8)
			_line(c+Vector2(-18,12),c+Vector2(18,12),GOLD,2)
		"h":
			for k in [Vector2(-9,8),Vector2(9,8),Vector2(0,-7)]:
				draw_rect(Rect2(c+k-Vector2(8,7),Vector2(16,13)),Color("bd6338"))
				draw_rect(Rect2(c+k-Vector2(8,7),Vector2(16,13)),GOLD,false,1.4)
				_line(c+k-Vector2(7,6),c+k+Vector2(7,6),LIGHT,1.5)
		"g":
			_disk(c,17,Color("31868b"),1.2)
			_ring(c,16,GLASS,1.8,PI,TAU)
			for k in [-1,0,1]:
				var p:=c+Vector2(k*8,9)
				var tip:=p+Vector2(2*sin(_time*2+k),-15-k*4)
				_line(p,tip,Color("d9e791"),2)
				_disk(tip,3.,Color("ffce52"),1.)
				_line(p+Vector2(0,-3),p+Vector2(4.,-7.),GLASS,2)
			_line(c+Vector2(-15,12),c+Vector2(15,12),WOOD,5)
		"d":
			_shape([c+Vector2(-13,-7),c+Vector2(13,-7),c+Vector2(0,17)],Color("a6d4ca"))
			_line(c+Vector2(-15,-11),c+Vector2(15,-11),GOLD,5)
			for j in 3:
				var y:=fposmod(j*7+_time*8,21.)
				_line(c+Vector2(-10+y*.45,y-4),c+Vector2(10-y*.45,y-7),INK,2.)
		"p":
			_line(c+Vector2(-11,14),c,WOOD,4)
			_line(c+Vector2(9,14),c,WOOD,4)
			_line(c+Vector2(-12,6),c+Vector2(13,-9),INK,14)
			_line(c+Vector2(-12,6),c+Vector2(13,-9),GOLD,10)
			_disk(c+Vector2(12,-9),6.,GLASS,1.)
			_star(c+Vector2(15,-12),4.,LIGHT)
		"b":
			var pos:=c+Vector2(0,sin(_time*2)*2)
			_shape([pos+Vector2(0,-15),pos+Vector2(12,-3),pos+Vector2(0,14),pos+Vector2(-12,-3)],GLASS)
			_line(pos+Vector2(-9,-3),pos+Vector2(0,-13),LIGHT,2.)
			_ellipse(pos+Vector2(0,8),Vector2(18,3),Color("e1a44399"))
		_:
			_line(c-Vector2(7,0),c+Vector2(7,0),Color("96afa2"),2)
			_line(c-Vector2(0,7),c+Vector2(0,7),Color("96afa2"),2)
	if selected==i:
		draw_rect(box.grow(1),Color("ffe571"),false,3.4,true)
		for sx in [-1,1]:
			for sy in [-1,1]:_disk(c+Vector2(27*sx,22*sy),2.6,LIGHT,0)

func _keel():
	_shape([Vector2(84,190),Vector2(120,197),Vector2(402,197),Vector2(449,183),Vector2(414,254),Vector2(355,273),Vector2(173,273),Vector2(111,252)],WOOD,3.)
	for j in 5:
		_line(Vector2(135+j*8,249+j*5),Vector2(400-j*7,249+j*5),Color("603227"),1.4)
	for j in 8:
		_disk(Vector2(153+j*31,259),5.,GOLD,1.)
		_disk(Vector2(153+j*31,259),3.,Color("266678"),.8)
	for y in [152,203,251]:
		_line(Vector2(107,y),Vector2(413,y),INK,6)
		_line(Vector2(107,y-1),Vector2(413,y-1),GOLD,3)
	for j in 6:
		_line(Vector2(115+58*j,151),Vector2(115+58*j,253),WOOD,5)
	for i in 10:_cabin(i)
	# Glass pilot bubble and the manually riveted rudder.
	_shape([Vector2(407,162),Vector2(437,166),Vector2(454,184),Vector2(440,196),Vector2(407,202)],GLASS,2.5)
	for x in [414,430]:
		_line(Vector2(x,165),Vector2(x+5,197),INK,3)
		_line(Vector2(x+1,165),Vector2(x+6,195),GOLD,1.7)
	_line(Vector2(421,172),Vector2(444,182),LIGHT,2.2)
	_line(Vector2(412,203),Vector2(468,182),GOLD,4)
	_disk(Vector2(468,182),4,LIGHT)
	_shape([Vector2(112,178),Vector2(80,146),Vector2(66,150),Vector2(87,197),Vector2(113,203)],RED)
	_line(Vector2(79,154),Vector2(103,186),LIGHT,3.)
	_line(Vector2(65,210),Vector2(102,210),INK,7)
	_line(Vector2(65,210),Vector2(104,210),GOLD,3)
	_blade(Vector2(69,210),45,_time*(6.8 if in_flight else 2.6))
	_gear(Vector2(104,208),15,-_time*1.8)
	_gear(Vector2(414,222),13,_time*1.6)
	for x in [131,382]:
		_line(Vector2(x,254),Vector2(x,273),INK,2.)
		_disk(Vector2(x,275),10.,Color("ffe59c38"),0)
		_disk(Vector2(x,275),5.,LIGHT,1.6)

func _draw():
	if deck.length()!=10:return
	_time=Time.get_ticks_msec()*.001 if _motion else 0.
	var base:=Vector2((size.x-512)*.5,0)
	draw_set_transform(base)
	_sky()
	var drift:=sin(_time*1.85)*2.7 if _motion else 0.
	var enter:=-65.*pow(1.-minf(1.,elapsed*1.8),3) if in_flight and _motion else 0.
	draw_set_transform(base+Vector2(enter,drift))
	_balloon()
	_keel()
	draw_set_transform(base)
	for i in 4:
		var r:=8.
		var c:=[Vector2(r,r),Vector2(512-r,r),Vector2(r,320-r),Vector2(512-r,320-r)][i] as Vector2
		_disk(c,3.,GOLD,1.)
		_line(c-Vector2.ONE,c+Vector2.ONE,WOOD,1.)
