extends "res://src/airship_ink.gd"
## A hand-operated brass planisphere. Uses the same engraved gears and
## compartment illustrations as the shipyard at home, in its own projection.
const MID:=Vector2(240,141)
const POS:=[Vector2(72,88),Vector2(216,46),Vector2(390,64),Vector2(402,193),Vector2(252,219),Vector2(99,202)]
const RADIUS:=[28.,21.,25.,27.,25.,24.]
const PALETTE:=[
	["125353","369876","f1c75c","fff1b8"],
	["652c3a","cd553a","f79752","ffe395"],
	["34417b","7960a7","e493c0","ffe7d4"],
	["113761","1386aa","53ddcb","bfffe0"],
	["343566","4080bd","fdcbaa","fff2d4"],
	["354376","5894bf","9ae5ec","f3ffed"]]
const DEEP:=Color("101e35")
const TEAL:=Color("136376")
const BRONZE:=Color("c5743e")
const EDGE:=Color("ffce73")
const ROOF:=Color("d75139")
const LIGHTS:=Color("ffe99c")
const SITES:=[Vector2(77,168),Vector2(160,167),Vector2(241,142),Vector2(324,160),Vector2(404,167)]
var _planet_names:=[]
var _view:=0
var _chosen:=0
var _state:={}
var _font:Font
var _path_steps:=[]

func mount(ui,s,d,z:int,view:int,chosen:int,names:Array,steps:Array,click:Callable):
	zone=z
	_state=d
	_planet_names=names
	_path_steps=steps
	deck=s.get("airship",{}).get("deck",".l.g..esh.")
	_font=ui.FONT
	_view=view
	_chosen=chosen
	_motion=not ui.reduced
	custom_minimum_size=Vector2(480,280)
	size_flags_vertical=Control.SIZE_SHRINK_CENTER
	size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	set_process(_motion)
	if _view in [0,1,2]:
		var spots=[POS,SITES,[Vector2(137,159),Vector2(271,198),Vector2(299,76)]][_view]
		for i in spots.size():
			var hit_size:Vector2=[Vector2(87,90),Vector2(78,156),Vector2(104,74)][_view]
			_hit(spots[i]+Vector2(0,11),hit_size,click.bind(i))
			if _view==2:_hit(Vector2(104+132*i,250),Vector2(123,48),click.bind(i))
			if _view==1:_hit(Vector2(spots[i].x,243),Vector2(78,48),click.bind(i))

func _hit(center:Vector2,extent:Vector2,on_click:Callable):
	var b=Button.new()
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.size=extent
	b.position=center-extent*.5
	for style in ["normal","hover","pressed","focus","disabled"]:
		b.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	b.pressed.connect(on_click,CONNECT_DEFERRED)
	add_child(b)

func _path(pts:Array,c:Color,w:=1.5):
	draw_polyline(PackedVector2Array(pts),c,w,true)

func _poly(coords:Array,c:Color,w:=1.5,edge:=INK):
	var pts:=[]
	for i in range(0,coords.size(),2):pts.append(Vector2(coords[i],coords[i+1]))
	_shape(pts,c,w,edge)

func _skyfield():
	var p:=Color(PALETTE[zone][0])
	var night:=Color("10253d")
	var tint:=Color("225876").lerp(p,.42)
	var sunset:=Color(PALETTE[zone][2])
	# Vertex colours give a continuous sunrise without a texture or shader.
	for j in 8:
		var u:=j/8.
		var v:=(j+1)/8.
		var top:=night.lerp(sunset,u*.92) if _view==1 else night.lerp(tint,sin(u*PI)*.85)
		var low:=night.lerp(sunset,v*.92) if _view==1 else night.lerp(tint,sin(v*PI)*.85)
		draw_polygon(PackedVector2Array([Vector2(0,280*u),Vector2(480,280*u),Vector2(480,280*v),Vector2(0,280*v)]),PackedColorArray([top,top,low,low]))
	for j in 5:
		var points:=[]
		for i in 31:
			points.append(Vector2(i*16,184-5*i+sin(i*.37+j*.41)*25-j*8))
		for i in range(30,-1,-1):
			points.append(Vector2(i*16,239-5*i+sin(i*.28+j*.65)*27-j*5))
		_shape(points,Color(j%2*.25+.32,.72,.83,.046),0.)
	for j in 165:
		var pt:=Vector2((j*137+j*j*7)%477+1,(19*j*j+103*j)%279)
		var opacity:=.51+.38*sin(_time*.8+j)
		_disk(pt,.5+(j%3)*.29,Color(LIGHTS if j%2 else GLASS,opacity),0.)
		if j%16==0:_star(pt,2.6+j%3,Color(PAPER_WHITE,opacity))
	for j in 48:
		var x:=5.+j*10.
		var y:=5.+3*int(j%5==0)
		_line(Vector2(x,2),Vector2(x,y),Color(EDGE,.52),1.)
		_line(Vector2(x,278),Vector2(x,280-y),Color(EDGE,.52),1.)

const PAPER_WHITE:=Color("fff9d3")

func _shell():
	draw_rect(Rect2(.5,.5,479,279),Color("181728"),false,3.)
	draw_rect(Rect2(1.8,1.8,476,276),Color("ac6435"),false,1.2,true)
	for i in 4:
		var c:=Vector2(9 if i%2 else 471,9 if i<2 else 271)
		_disk(c,5,BRONZE)
		_disk(c-Vector2.ONE,3.,GOLD,0)
		_line(c-Vector2.ONE*2,c+Vector2.ONE*2,WOOD,1.)

func _orbit(c:Vector2,w:float,h:float,phase:float,col:Color,stroke:float,start:=0.,end:=TAU):
	var pts:=PackedVector2Array()
	for j in 59:
		var a:=lerpf(start,end,j/58.)
		pts.append(c+(Vector2(w,h)*Vector2.from_angle(a)).rotated(phase))
	draw_polyline(pts,col,stroke,true)

func _sun(c:Vector2,r:float):
	for j in 7:
		_disk(c,r*(2.25-.17*j),Color(1.,.71,.17,.059),0)
	for j in 16:
		var dir:=Vector2.from_angle(j*TAU/16+_time*.06)
		var perp:=dir.orthogonal()
		_shape([c+r*dir*.85+r*.21*perp,c+dir*r*(1.83 if j%2 else 1.52),c+r*dir*.85-r*.21*perp],GOLD if j%2 else BRONZE,1.,WOOD)
	_disk(c,r*1.14,BRONZE,1.1)
	_disk(c,r,GOLD,1.)
	_disk(c-Vector2(r*.09,r*.1),r*.84,LIGHT,0.)
	_disk(c-Vector2(r*.16,r*.14),r*.67,PAPER_WHITE,0.)
	_ring(c,.75*r,Color("fff0a8"),1.)
	_star(c,r*.52,Color("e79539"))

func _globe(c:Vector2,r:float,i:int,lit:bool):
	var tint:=Color(PALETTE[i][2])
	var sea:=Color(PALETTE[i][1])
	var surf:=Color(PALETTE[i][3])
	var spin:=-.3+.24*sin(i*1.8)
	var rings:=i in [2,5]
	if rings:_orbit(c,r*1.53,r*.4,spin,Color(surf,.63),r*.11)
	if lit:
		for j in 3:_disk(c,r+12-j*3,Color(EDGE,.12),0)
	_disk(c,r,Color(PALETTE[i][0]),1.8)
	_disk(c-Vector2(.09*r,.09*r),r*.91,sea,0)
	_disk(c-Vector2(.21*r,.17*r),r*.7,sea.lerp(tint,.19),0)
	# Painted ribbons wrap around the lit hemisphere. Edge curvature follows
	# a longitudinal sweep on a sphere instead of a screen-space stripe.
	for k in 6:
		var strip:=[]
		var lat:=(-.74+.27*k)
		for j in 38:
			var sample:=j if j<19 else 37-j
			var x:=(sample-9.)/9.
			var h:=lat+.1*(1.-x*x)+.054*sin(x*(5+i)+k+i*.5)+(.09+.05*cos(k+x*3.+i))*(1. if j>=19 else 0.)
			var q:=Vector2(x*.952*sqrt(maxf(0.,1-h*h)),h)
			strip.append(c+r*q.rotated(spin))
		var tone:=tint if k%2 else surf
		_shape(strip,Color(tone,.7 if k in [1,4] else .32),0.)
	for j in 12:
		var v:=Vector2.from_angle(j*2.4+i)*(.71*(j%7)/6.)
		_disk(c+r*v,(.041+.024*(j%3))*r,Color(surf,.36),0.)
	_ring(c,r-1.4,surf,2.,PI+.18,PI*1.6)
	_ring(c,r*.85,Color(surf,.73),1.8,PI+.44,PI*1.35)
	if rings:
		_orbit(c,r*1.53,r*.4,spin,Color("582932"),r*.17,0.,PI)
		_orbit(c,r*1.53,r*.4,spin,GOLD,r*.115,0.,PI)
		_orbit(c,r*1.65,r*.46,spin,surf,1.1,0.,PI)
	if lit:
		for j in 4:
			var a:=j*PI*.5+_time*.29
			_ring(c,r+7,EDGE,2.,a,a+1.22)
			_disk(c+Vector2.from_angle(a)*(r+7),2.1,PAPER_WHITE,.7)

func _tag(c:Vector2,text:String,chosen:bool,span:=76.):
	var area:=Rect2(c-Vector2(span*.5,11),Vector2(span,23))
	draw_rect(area,EDGE if chosen else Color("102438ee"))
	_line(area.position,area.position+Vector2(span,0),EDGE if chosen else Color("b67f4e"),1.)
	draw_string(_font,area.position+Vector2(0,17.5),text,HORIZONTAL_ALIGNMENT_CENTER,span,16,DEEP if chosen else PAPER_WHITE)

func _arc_line(p:Vector2,q:Vector2,t:float)->Vector2:
	return p.lerp(q,t)+(q-p).orthogonal().normalized()*(28.*sin(t*PI))

func _route(z:int,t):
	var a:Vector2=POS[z]
	var b:Vector2=MID if t.route[0]==6 else POS[int(t.route[0])]
	var hue:Color=[GOLD,Color("eb8a63"),GLASS,Color("e7c9ff")][int(t.route[1])]
	for i in 20:
		_line(_arc_line(a,b,i/20.),_arc_line(a,b,(i+.65)/20.),hue,1.9)
	var fraction:=clampf(1.-(float(t.route[2])-_state.phase/60.)/maxf(1.,float(_path_steps[z])),0.,1.)
	var p:=_arc_line(a,b,.21+.58*fraction)
	var angle:=(_arc_line(a,b,.22+.58*fraction)-p).angle()
	draw_set_transform(p,angle)
	_poly([-12,-7,-5,-4,10,-4,17,0,9,5,-5,5,-12,8,-9,0],BRONZE)
	_poly([-7,-3,7,-3,11,0,6,2,-7,2],GOLD,.9)
	_disk(Vector2(3,0),3,GLASS,.9)
	_line(Vector2(-14,-3),Vector2(-14,3),LIGHTS,1.7)
	draw_set_transform(Vector2.ZERO)

func _map():
	for i in 3:
		_orbit(MID,80+i*57,39+i*30,-.18+.16*i,Color("b0f7ef5c"),1.05)
		_orbit(MID,76+i*57,35+i*30,-.18+.16*i,Color("fed6783b"),.8)
	for i in 50:
		var angle:=i*TAU/50.
		var point:=MID+Vector2.from_angle(angle)*Vector2(195,101)
		_disk(point,1.05,Color("ffc67783"),0)
	for i in 6:
		var t=_state.towns[i]
		if t and t.route:_route(i,t)
	_sun(MID,18.)
	_gear(MID,11.,_time*.36,12)
	_tag(MID+Vector2(0,32),"星穗谷",false,65)
	for i in 6:
		var c:Vector2=POS[i]
		var r:float=RADIUS[i]
		_globe(c,r,i,i==zone)
		var t=_state.towns[i]
		if t:
			var port:=c+Vector2(r*.82,-r*.77)
			_disk(port,8,TEAL,1.)
			_ring(port,7.,EDGE,1.4)
			_star(port,4.5,GLASS if t.charter else LIGHTS)
		_tag(c+Vector2(0,r+14),_planet_names[i][0],i==zone)

func _house(c:Vector2,h:float,roof:Color,w:=15.):
	draw_rect(Rect2(c.x-w,c.y-h,w*2,h),INK)
	draw_rect(Rect2(c.x-w+1.5,c.y-h+1.5,w*2-3.,h-3.),Color("af5e40"))
	draw_rect(Rect2(c.x-w+2,c.y-h+1,w*1.21,h-2.),Color("ffdc98"))
	for j in int(h/12):
		for k in [-1,1]:
			var o:=c+Vector2(w*.5*k,-6-j*11.)
			draw_rect(Rect2(o.x-3,o.y-4,6,7),Color("5d3432"))
			draw_rect(Rect2(o.x-2,o.y-3,3,4),LIGHTS)
	var peak:=c-Vector2(0,h+w*.75)
	_shape([c+Vector2(-w-3,-h),peak,c+Vector2(w+3,-h)],roof)
	_line(peak,c+Vector2(w+3,-h),GOLD,1.6)

func _dome(c:Vector2,r:float):
	_disk(c,r,TEAL,2.)
	_disk(c-Vector2(2,2),r*.88,Color("39a7a3"),0.)
	_ring(c,r-1,EDGE,2.,PI,TAU)
	_orbit(c,.55*r,r,0.,EDGE,1.7,PI,TAU)
	_ring(c,r*.79,Color("d2fff5"),2.6,PI+.41,PI*1.45)
	for i in 3:
		var root:=c+Vector2(r*.45*(i-1),r*.32)
		var top:=root+Vector2(sin(i+_time)*1.6,-r*(.69+.19*(i%2)))
		_line(root,top,Color("b3ed9d"),1.9)
		_disk(top,2.9,GOLD,.9)
	_line(c+Vector2(-r,0),c+Vector2(r,0),WOOD,6.)
	_line(c+Vector2(-r,-1),c+Vector2(r,-1),GOLD,2.5)

func _site(i:int,level:int):
	var c:Vector2=SITES[i]
	var h:=level*8.
	draw_set_transform(c)
	_ellipse(Vector2(0,30),Vector2(42,9),WOOD,1.3)
	_line(Vector2(-38,29),Vector2(38,29),EDGE,3.)
	if not level:
		for j in 2:
			var x:=-20.+40.*j
			_line(Vector2(x,26),Vector2(x,-17),INK,4.)
			_line(Vector2(x,22),Vector2(x,-13),BRONZE,2.)
			_line(Vector2(x,-16),Vector2(-x,19),WOOD,2.)
		_line(Vector2(-22,-16),Vector2(22,-16),GOLD,3.)
		_disk(Vector2(0,-5),12.,TEAL)
		_star(Vector2(0,-5),7.,LIGHTS)
	else:
		match i:
			0:
				_house(Vector2(0,27),20+h,TEAL,22.)
				_dome(Vector2(0,-h),29.)
				for j in level:_dome(Vector2((j-1)*19,18),10.)
			1:
				var peak:=Vector2(0,-33-h)
				for j in [-1,1]:
					_line(Vector2(j*25,22),peak,INK,7.)
					_line(Vector2(j*25,22),peak,GOLD,3.)
				for j in 3:_line(Vector2(-19+j*5,8-j*17),Vector2(19-j*5,8-j*17),BRONZE,3.)
				_line(peak,Vector2(31,0),INK)
				_gear(peak,13.,_time)
				_house(Vector2(-7,27),22.,ROOF)
				_gear(Vector2(21,8),13.,-_time)
			2:
				for j in 2:
					var p:=Vector2(-15+j*26,-54-h+j*12)
					_line(p,p+Vector2(0,61),INK,12.)
					_line(p,p+Vector2(0,61),BRONZE,9.)
					_line(p-Vector2(6,0),p+Vector2(6,0),GOLD,4.)
					for k in 4:
						var u:=fposmod(_time*.42+k*.25,1.)
						_disk(p+Vector2(sin(u*5)*7.-3,-8-u*25.),3.+u*5.,Color(PAPER_WHITE,.5-u*.44),0.)
				_house(Vector2(0,27),42+h,TEAL,25.)
				_gear(Vector2(1,-8),19.,_time*.75)
				_gear(Vector2(-20,7),11.,-_time*1.27)
			3:
				_house(Vector2(0,27),38+h,TEAL,20.)
				_dome(Vector2(0,-15-h),24.)
				var lens:=Vector2(29,-47-h)
				_line(Vector2(0,-23-h),lens,INK,15.)
				_line(Vector2(0,-23-h),lens,BRONZE,10.)
				_disk(lens,8.,GOLD)
				_disk(lens,5.,GLASS,.8)
				_star(lens,5.3,PAPER_WHITE)
			4:
				_house(Vector2(2,16),42+h,TEAL,20.)
				_house(Vector2(-17,24),31.,ROOF,14.)
				_house(Vector2(16,24),25.,GOLD,14.)
	if i==_chosen:
		_ring(Vector2.ZERO,40.,Color("ffdb80"),1.5,PI,TAU)
		_poly([-6,-53,6,-53,0,-45],LIGHT)
	draw_set_transform(Vector2.ZERO)
	_tag(Vector2(c.x,243),["暖棚","矿井","工场","镜坊","民居"][i]+" "+str(level),i==_chosen)

func _landmark():
	# A distant silhouette tells the six skies apart even before construction.
	match zone:
		0:
			# Strings of the village's first lights. The breeze bows each line.
			for j in 2:
				var cord:=[]
				for k in 25:
					var u:=k/24.
					var y:=14.+j*19+sin(PI*u)*29.-u*22.+sin(k*.2+_time)*1.5
					cord.append(Vector2(u*(232.+j*31),y))
				_path(cord,Color("542e35ba"),1.4)
				for k in range(j+2,24,4):
					var p:Vector2=cord[k]
					_line(p,p+Vector2(0,8),WOOD,1.3)
					p+=Vector2(.8*sin(_time+k),10.)
					_disk(p,10.,Color(GOLD,.14),0)
					_disk(p,5.5,BRONZE,1.)
					_disk(p-Vector2(.4,.4),3.8,LIGHTS,0.)
					_line(p-Vector2(2,-4),p+Vector2(2,4),GOLD,1.3)
		1:
			var c:=Vector2(107,84)
			_ring(c,51.,Color(EDGE,.39),2.)
			_ring(c,46.,Color(EDGE,.35),4.)
			for i in 20:
				var arm:=Vector2.from_angle(_time*.12+i*PI/10)
				_line(c+arm*45,c+arm*54,Color(EDGE,.49),4.)
				if i%4==0:_line(c,c+arm*43,Color(EDGE,.46),3.)
			_ring(c,13.,BRONZE,4.)
			for j in 3:
				var wave:=[]
				for i in 35:wave.append(Vector2(i*10,92.+j*12+sin(i*.44+_time*.5+j)*8))
				_path(wave,Color("f3b87496"),2.)
		2:
			for i in 15:
				var x:=14.+i*19.
				var y:=78.-sin(i*.48)*25.-float(i*7%13)
				var tone:=Color("514777")
				draw_rect(Rect2(x,y,15,160-y),tone)
				_ellipse(Vector2(x+7.5,y),Vector2(7.5,3.4),DEEP)
				_line(Vector2(x,y+7),Vector2(x+14,y+7),Color(EDGE,.58),2.)
				_line(Vector2(x+4,y+12),Vector2(x+4,145),Color("b691b78c"),3.)
				var u:=fposmod(_time*.45+i*.6,1.)
				if i%2==0:_orbit(Vector2(x+7,y-u*28.),6.+6.*u,3.,.12,Color(PAPER_WHITE,.63*(1.-u)),1.3)
		3:
			for i in 8:
				var x:=i*38.+5
				var h:=24.+i*41%61
				var tip:=Vector2(x+13.,115.-h)
				var left:=Vector2(x-13,106)
				var foot:=Vector2(x,139)
				var wing:=Vector2(x+28.,111)
				_shape([foot,left,tip,wing],TEAL,1.,GLASS)
				_shape([left,tip,Vector2(x+9.,114.)],Color("6cd2c8"),0.)
				_line(tip,Vector2(x+9.,114.),Color(PAPER_WHITE,.65),1.5)
				_star(tip,3.+sin(_time+i),LIGHTS)
		4:
			# A migrating garden on a cloud whale's back.
			draw_set_transform(Vector2(112.+sin(_time*.2)*15.,62.+sin(_time*.92)*4))
			var fin:=sin(_time*1.6)*6.
			_poly([-54,-6,-64,-18,-90,-19+fin,-78,-5,-93,5+fin,-68,9,-52,5],Color("489da8"),1.7)
			_poly([-72,-2,-37,-7,-18,-16,30,-17,56,-14,65,-8,67,7,56,17,19,24,-7,22,-43,8,-68,3],TEAL,2.)
			_poly([-39,6,-1,12,27,16,62,9,54,16,17,22,-6,20],Color("f3c993"),0.)
			_poly([-8,6,7,8,-1,19,-25,22],Color("4c9aa9"))
			_disk(Vector2(48,1),4.,INK,0.)
			_disk(Vector2(49,0),1.8,PAPER_WHITE,0.)
			_ellipse(Vector2(3,-16),Vector2(39,5),Color("669951"),1.1)
			for k in [-1,1]:
				_line(Vector2(k*20,-15),Vector2(k*20,-29),WOOD,2.)
				_disk(Vector2(k*20,-29),8.,Color("81bf67"))
			_house(Vector2(0,-16),14.,ROOF,10.)
			for j in 3:
				var u:=fposmod(_time*.44+j*.3,1.)
				_disk(Vector2(36+u*8,-14-u*19),u*5.+2.,Color(PAPER_WHITE,.56-u*.49),0.)
			draw_set_transform(Vector2.ZERO)
		5:
			for i in 3:
				var aurora:=[]
				for j in 37:aurora.append(Vector2(j*12,44.+i*8+16*sin(j*.24+_time*.3+i*.28)))
				_path(aurora,Color(GLASS,.18+.04*i),7.2)
			for i in 33:
				var c:=Vector2(7.+i*73%473,fposmod(i*137+_time*6,130.))
				_star(c,1.2+i%3,Color("d3fff9d1"))

func _town():
	_globe(Vector2(376,72),48.,zone,false)
	_landmark()
	for j in 3:
		var points:=[Vector2(-1,281)]
		for k in 25:
			points.append(Vector2(k*20,117.+j*30+sin(k*.91+zone+j*1.24)*18.+(k*137)%17))
		points.append(Vector2(481,281))
		_shape(points,TEAL.lerp(DEEP,.22+j*.29),0.)
	for i in 14:
		var c:=Vector2(i*37,182+sin(i*3.)*18)
		_house(c,14.+i*7%23,BRONZE,11.)
		if i%2==0:_house(c+Vector2(11,4),35.,TEAL,7.)
	for j in 3:
		var y:=192+j*16.
		_line(Vector2(6,y),Vector2(474,y),WOOD,7.)
		_line(Vector2(6,y-2),Vector2(474,y-2),GOLD,2.)
	for i in 5:_site(i,int(_state.towns[zone].build[i]))

func _brass(a:Vector2,b:Vector2,w:float):
	_line(a,b,INK,w+3.)
	_line(a,b,BRONZE,w)
	_line(a-Vector2(0,w*.23),b-Vector2(0,w*.23),LIGHT,w*.26)

func _spring(c:Vector2,r:float,dir:float):
	_disk(c,r+3.,BRONZE,2.)
	_disk(c,r,Color("40303c"))
	var coils:=PackedVector2Array()
	for j in 130:
		coils.append(c+Vector2.from_angle(j*.21+dir*_time*.43)*(r*(.13+j/154.)))
	draw_polyline(coils,GOLD,1.7,true)
	_disk(c,r*.19,LIGHT,.8)

func _shipyard():
	var mods=_state.mods
	_globe(Vector2(404,62),38.,5,false)
	for i in 4:
		_orbit(Vector2(221,150),219-i*15,117-i*8,-.12,Color("8ad4cb3c"),1.)
	# Silk stabilizers, pennants and black rigging, under the deck.
	var bob:=sin(_time*1.37)*3.8
	var off:=Vector2(0,bob)
	draw_set_transform(off)
	for x in [202,267,334]:
		var h:=28. if x==267 else 53.
		var p:=Vector2(x,h)
		_line(p,Vector2(x-81,121),INK,1.6)
		_brass(p,Vector2(x,132),4.)
		var f:=sin(_time*2.4+x)*4.
		_shape([p,p+Vector2(-46,f-2),p+Vector2(-35,5),p+Vector2(-51,11-f),p+Vector2(0,13)],ROOF)
		_disk(p,3.5,LIGHT)
		_shape([p+Vector2(-4,17),p+Vector2(-43,56),p+Vector2(-4,51)],PAPER_WHITE,1.6,WOOD)
		_line(p+Vector2(-5,24),p+Vector2(-30,51),BRONZE,1.5)
	# Plate glass panes over the nursery and pilot house.
	for j in 3:
		var c:=Vector2(222+j*55,109)
		_dome(c,26.+(6 if j==1 else 0))
		if j<mods[2]:
			for k in 3:
				var plant:=c+Vector2(-10+k*9,-16+k%2*6)
				_disk(plant,4.,Color("74ca73"))
				_disk(plant-Vector2(1,1),2.,GOLD,0.)
	_brass(Vector2(126,120),Vector2(385,120),10.)
	# Broad walnut strakes follow the keel from stern to beak.
	_poly([72,124,137,108,368,108,438,132,405,193,362,220,181,220,114,197],WOOD,3.)
	for i in 7:
		var y:=114.+14.*i
		var x:=98.+i*8.
		var q:=432.-i*6.5
		_poly([x,y,q,y,q-11,y+13,x+8,y+13],BRONZE if i%2 else Color("ab552c"),1.,Color("643126"))
		for j in 5:
			var n:=x+20+j*44.
			_line(Vector2(n,y+4),Vector2(n+23,y+4),Color("ffcf7366"),1.2)
	_brass(Vector2(146,202),Vector2(389,202),8.)
	_brass(Vector2(176,219),Vector2(362,219),6.)
	# Two rows of cutaway compartments use the live ten-cell flight plan.
	var scale_factor:=.703
	draw_set_transform(off+Vector2(95,-.5),0.,Vector2.ONE*scale_factor)
	for j in 10:_cabin(j)
	draw_set_transform(off)
	for j in 6:_brass(Vector2(175+j*40.75,108),Vector2(175+j*40.75,178),3.)
	for y in [108,142,177]:_brass(Vector2(173,y),Vector2(381,y),4.)
	for j in 8:
		var c:=Vector2(188+j*25,190)
		_disk(c,8.3,GOLD,1.4)
		_disk(c,5.9,TEAL,1.)
		_disk(c-Vector2(1.5,1.5),2.65,GLASS,0)
		_star(c-Vector2(1,1),2.,PAPER_WHITE)
	for j in int(mods[1]):
		var x:=204.+j*84
		_poly([x,206,x+51,206,x+44,229,x+4,229],BRONZE)
		_brass(Vector2(x+5,209),Vector2(x+47,223),2.5)
		_brass(Vector2(x+46,209),Vector2(x+6,223),2.5)
	# Wraparound cockpit, nose light, copper ribs.
	_poly([379,108,404,110,438,139,425,159,380,167],TEAL,2.)
	_poly([381,111,400,115,430,138,410,141,382,133],GLASS,0.)
	for j in 2:_brass(Vector2(386+j*17,111),Vector2(394+j*17,163),3.)
	_line(Vector2(411,126),Vector2(426,137),PAPER_WHITE,2.8)
	_brass(Vector2(380,173),Vector2(449,150),6.)
	_disk(Vector2(450,150),11.,Color(LIGHTS,.23),0.)
	_disk(Vector2(450,150),5.,LIGHTS)
	# Tail, flywheels and escapements share the same shaft.
	_poly([120,131,85,80,55,63,76,121,64,139,125,171],ROOF,2.5)
	_poly([92,161,67,223,97,205,122,166],TEAL,2.)
	_brass(Vector2(63,77),Vector2(88,125),4.)
	_brass(Vector2(45,150),Vector2(139,150),8.)
	_blade(Vector2(53,150),58.,_time*(3.+mods[0]*1.4))
	_disk(Vector2(134,135),42.,TEAL,2.)
	_ring(Vector2(134,135),39.,EDGE,3.)
	_spring(Vector2(131,132),24.,-1.)
	_gear(Vector2(113,164),19.,_time*.93,12)
	_gear(Vector2(145,174),15.,-_time*1.24,9)
	_gear(Vector2(165,161),10.,_time*1.86,6)
	for j in int(mods[0]):
		_gear(Vector2(131+j*25,92),14.,_time*1.2*(1 if j else -1),10)
	for x in [160,375]:
		var c:=Vector2(x,217)
		_line(c-Vector2(0,13),c,INK)
		_disk(c,10.,Color(EDGE,.22),0.)
		_disk(c,5.,LIGHTS)
	# Four tips point into the mechanism being refitted.
	var centre:Vector2=[Vector2(131,133),Vector2(264,208),Vector2(277,89)][_chosen]
	var extent:Vector2=[Vector2(43,41),Vector2(79,18),Vector2(79,23)][_chosen]
	for j in 4:
		var corner:=Vector2(1 if j%2 else -1,1 if j<2 else -1)
		var p:=centre+corner*(extent+Vector2.ONE*(2.+sin(_time*2.)*1.3))
		var path:=[p-Vector2(8*corner.x,0),p,p-Vector2(0,8*corner.y)]
		_path(path,DEEP,4.4)
		_path(path,PAPER_WHITE,2.2)
	draw_set_transform(Vector2.ZERO)
	for i in 3:
		_tag(Vector2(104+132*i,252),["擒纵机","龙骨","育种舱"][i]+" "+str(int(mods[i]))+"/2",i==_chosen,111.)

func _orrery():
	var stage:=int(_state.era)
	# Linked rings and planets appear as the three works are erected.
	for j in 7:
		var a:=TAU*j/7.
		var tip:=MID+Vector2.from_angle(a)*144.
		_line(MID,tip,Color("f7b06b20"),1.)
	for j in 3:
		var active:bool=j<stage
		var a:=-.63+j*.55+.1*sin(_time*.22+j)
		var w:=134.+j*18.
		var h:=66.+j*9.
		_orbit(MID,w,h,a,WOOD if active else Color("9fb9d262"),6. if active else 1.)
		_orbit(MID,w+1,h+1,a,EDGE if active else Color("b4d7eb73"),2. if active else 1.)
		if active:
			for i in 32:
				var p:=Vector2.from_angle(TAU*i/32.)
				_line(MID+(p*Vector2(w-3,h-3)).rotated(a),MID+(p*Vector2(w+3,h+3)).rotated(a),LIGHTS,1.4)
		for k in 2:
			var z:=j*2+k
			var v:=Vector2.from_angle(_time*.12*(1 if j%2 else -1)+j*.95+k*PI)*Vector2(w,h)
			var c:=MID+v.rotated(a)
			if _state.towns[z]:_globe(c,15.+(j%2)*3,z,false)
			else:_ring(c,14.,Color("bfdcee80"),1.8)
	_sun(MID,30.+4*stage)
	_gear(MID,23.,_time*.22,18)
	_spring(MID,12.,-1.)
	for side in [-1,1]:
		var a:=Vector2(240+210*side,143)
		_brass(a-Vector2(0,83),a+Vector2(0,83),5.)
		for j in [-1,1]:_disk(a+Vector2(0,83*j),7.,EDGE)
		_gear(a,21.,side*_time*.32,12)
		_gear(a+Vector2(0,34),14.,-side*_time*.48,8)

func _draw():
	if _state.is_empty():return
	_time=Time.get_ticks_msec()*.001 if _motion else 0.
	_skyfield()
	match _view:
		0:_map()
		1:_town()
		2:_shipyard()
		3:_orrery()
	_shell()
