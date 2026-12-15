extends Control
## Small, hand-drawn moving plates in the naturalist's journal. Coordinates
## are in the plate's own space, independent of window scale and aspect.
const Life=preload("res://src/fauna_core.gd")
const DARK=Color("442e31")
const BROWN=Color("945331")
const SUN=Color("ffdd83")
const PAPER=Color("fff0c4")
const GLINT=Color("fffbdc")
const BRASS=Color("e19a48")
const BERRY=Color("c54538")
const TEAL=Color("2f7261")
const WIDTH=420.
var hand=0
var reeling=false
var clock_label
var _energy=-1
var _tab=0
var _id=0
var _bait=0
var _clock=0.
var _app
var _freeze=false
var _day=0
var _watch=0
var _accum=0.
var _height=198.

func setup(a,tab,i,bait):
	_tab=tab
	_id=i
	_bait=bait
	_app=weakref(a)
	_day=int(a.farm.s.day)
	_watch=Life.watch(a.farm.s)
	_freeze=a.ui.reduced
	_height=363. if tab==3 else 190.
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	custom_minimum_size=Vector2(WIDTH,_height)
	size_flags_vertical=Control.SIZE_SHRINK_CENTER
	_clock=Time.get_ticks_msec()*.001
	queue_redraw()

func _process(dt):
	_accum+=dt
	if _accum<1./60. and _tab==2:return
	if _accum<1./28. and _tab!=2:return
	_clock+=_accum
	_accum=0.
	if not _app:return
	var a=_app.get_ref()
	if not a or not is_inside_tree():return
	if _energy!=a.farm.s.energy and is_instance_valid(clock_label):
		_energy=int(a.farm.s.energy)
		clock_label.text="%s · 体力 %d"%[Life.WATCH[_watch],_energy]
	if _day!=a.farm.s.day or _watch!=Life.watch(a.farm.s):
		a.refresh()
	elif not _freeze or _tab==2:queue_redraw()

func _draw():
	if not _app:return
	var a=_app.get_ref()
	if not a:return
	var s=a.farm.s
	var d=Life.state(s)
	var t=0. if _freeze else _clock
	_reset()
	if _tab<2:
		_hills(t)
		_oval(210,157,87,10,Color("36523491"),false)
		_oval(210,156,57,6,Color("36433081"),false)
		draw_set_transform(Vector2(208,107+1.2*sin(t*1.75)),0,Vector2(1.03,1.03))
		_land(_id,t)
		_reset()
		_grass(t)
	else:
		_sea(t)
		if _tab==2:
			draw_set_transform(Vector2(210+8*cos(t*1.04),86+4*sin(t*1.6)),sin(t*1.2)*.037,Vector2(1,1))
			_water(_id,t)
			_reset()
			_dial(s,d)
		else:
			var n=d.tank.size()
			for j in n:
				var i=int(d.tank[j])
				var k=1.16 if n==1 else 1. if n==2 else .73
				var px=210. if n<=2 else 126.+(j%2)*169.
				var py=181. if n==1 else 100.+j*157. if n==2 else 104.+(j/2)*153.
				if j==2 and n==3:px=210.
				var w=t*.88+j*4.
				var mirror=1. if j%2==0 else -1.
				draw_set_transform(Vector2(px+17*sin(w),py+9*cos(w)),sin(w)*.065,Vector2(mirror*k,k))
				_water(i,t)
			_reset()
			if n==0:
				_wheel(210,172,52,t*.16)
				_oval(210,172,34,34,TEAL)
				_oval(210,172,27,27,Color("174c59"))
				_star(210,172,23,SUN)
			_floating(t)
	_frame()

func _reset():draw_set_transform(Vector2.ZERO,0,Vector2(size.x/WIDTH,size.y/_height))

func _line(x,y,x2,y2,col,width=2.):
	draw_line(Vector2(x,y),Vector2(x2,y2),col,width,true)

func _poly(vertices,col,width=2.):
	var list=PackedVector2Array(vertices)
	draw_colored_polygon(list,col)
	if width:
		list.append(list[0])
		draw_polyline(list,DARK,width,true)

func _oval(x,y,rx,ry,col,edge=true,angle=0.,weight=2.):
	var n=24 if maxf(rx,ry)>16. else 14
	var list=PackedVector2Array()
	for j in n:
		var a=TAU*j/n
		list.append(Vector2(x,y)+Vector2(rx*cos(a),ry*sin(a)).rotated(angle))
	_poly(list,col,weight if edge else 0.)

func _coin(x,y,r,col,edge=true):
	if edge:draw_circle(Vector2(x,y),r+1,DARK,true,-1.,true)
	draw_circle(Vector2(x,y),r,col,true,-1.,true)

func _ring(x,y,r,col,width=2.,a=0.,b=TAU):
	draw_arc(Vector2(x,y),r,a,b,36,col,width,true)

func _stroke(nodes,col,width,edge=true):
	var pts=PackedVector2Array(nodes)
	if edge:
		draw_polyline(pts,DARK,width+3,true)
		_coin(pts[0].x,pts[0].y,width/2.+1.45,DARK,false)
		_coin(pts[-1].x,pts[-1].y,width/2.+1.45,DARK,false)
	draw_polyline(pts,col,width,true)
	for p in pts:_coin(p.x,p.y,width/2.,col,false)

func _star(x,y,r,col):
	var nodes=[]
	for k in 8:
		nodes.append(Vector2(x,y)+Vector2.from_angle(k*PI*.25)*r*(1. if k%2==0 else .32))
	_poly(nodes,col,0)

func _wheel(x,y,r,turn):
	var p=Vector2(x,y)
	for k in 18:
		var axis=Vector2.from_angle(turn+k*TAU/18.)
		var a=p+axis*r*.80
		var b=p+axis*r*1.07
		draw_line(a,b,DARK,r*.21+3,true)
		draw_line(a,b,BRASS,r*.21,true)
	for k in 6:draw_line(p,p+Vector2.from_angle(turn+k*TAU/6.)*r*.83,BRASS,r*.115,true)
	_ring(x,y,r*.86,DARK,r*.22+4)
	_ring(x,y,r*.86,BRASS,r*.22)
	_ring(x,y,r*.88,SUN,2.,PI,TAU)
	_coin(x,y,r*.25,BROWN)
	_coin(x,y,r*.16,SUN)

func _frame():
	for j in 3:
		draw_rect(Rect2(1+j*2,1+j*2,WIDTH-2-j*4,_height-2-j*4),[DARK,BRASS,SUN][j],false,2.)
	for x in [9.,WIDTH-9.]:
		for y in [9.,_height-9.]:
			_coin(x,y,7.,BROWN)
			_coin(x,y,4.,BRASS)
			_line(x-2,y+2,x+2,y-2,DARK,1.5)
			_coin(x-1,y-2,1.1,GLINT,false)

func _hills(t):
	var page=_id/8
	var sky=Color(["8dd6cd","8ad0d1","ffc88c","fac885","7ebfc5","9eb9c5","8ec5ae","ecad73"][page])
	var ground=Color(["95b457","8fba6d","c7be59","c49043","7cbbac","dbe1d4","76ad60","d4a853"][page])
	var far=ground.lerp(TEAL,.62)
	var stripe=ground.lerp(SUN,.45)
	draw_rect(Rect2(0,0,WIDTH,_height),sky)
	_oval(328,39,43,43,Color("fff1be51"),false)
	_oval(328,39,35,35,SUN,false)
	_oval(328,39,30,30,GLINT,false)
	for j in 8:
		var x=38+j*47+sin(t*.28+j)*7.
		var y=28+(j*53)%45
		_oval(x,y,26.,7.,Color("ffffdabf"),false)
		_oval(x+4,y-4,12.,10.,Color("ffffdabf"),false)
	for j in 9:
		var x=j*65-56
		var y=42+abs(5-j)*4+23*(j%2)
		_poly([Vector2(x-70,130),Vector2(x,y),Vector2(x+80,130)],far.lerp(sky,.51),0)
		if page==5 or j%4==1:_poly([Vector2(x-18,y+(130-y)*.26),Vector2(x,y),Vector2(x+21,y+(130-y)*.26),Vector2(x+8,y+12),Vector2(x+3,y+16),Vector2(x-7,y+12)],PAPER,0)
	_oval(98,132,200,60,far,false)
	_oval(309,142,212,57,ground.lerp(TEAL,.32),false)
	if page<3:
		# A tiny copper-roofed mill with counter-rotating teeth.
		_poly([Vector2(47,67),Vector2(73,67),Vector2(82,123),Vector2(39,123)],PAPER)
		_poly([Vector2(43,69),Vector2(60,40),Vector2(78,69)],BERRY)
		for j in 4:
			var a=t*.36+j*PI*.5
			var w=Vector2.from_angle(a)
			var n=w.orthogonal()
			var p=Vector2(60,69)
			_poly([p+w*7,p+w*34,p+w*34+n*9,p+w*10+n*3],SUN,1.5)
		_coin(60,69,6,BROWN)
		_wheel(87,105,25,-t*.25)
		_oval(59,108,6,12,BROWN)
	else:
		for j in 13:
			var x=4+j*35
			var h=34+(j*23)%45
			_line(x,118,x,70,BROWN,5.)
			if page in [5,6]:
				for k in 3:
					var y=114-h+k*16
					_poly([Vector2(x-15-k*2,y+23),Vector2(x,y-18),Vector2(x+15+k*2,y+23)],far.darkened(.09) if k>0 else far.lightened(.14),0)
			else:
				_oval(x,112-h*.51,20,h*.51,far.darkened(.14),false)
				_oval(x-4,110-h*.58,15,h*.39,far,false)
		_wheel(53,132,39,t*.13)
	_oval(175,187,344,75,ground,false)
	_oval(269,217,282,90,stripe,false)
	for j in 37:
		var x=j*11+7
		var y=121+(j*23)%49
		_oval(x,y,2.+j%4,1.+j%2,ground.darkened(.18),false)
		if j%4==0:_coin(x,y-3,2.,GLINT,false)

func _grass(t):
	for side in [-1,1]:
		for j in 18:
			var x=210+side*(113+j*6)
			var y=190-(j*7)%26
			var h=12+(j*17)%27
			var a=side*.47*cos(j*17)+.095*sin(t*2.06+j)
			_oval(x,y,6,h,Color(["306455","4f9456","91ac44"][j%3]),false,a)
			if j%4==0:
				for k in 5:
					var p=Vector2(x,y-h)+Vector2.from_angle(k*TAU/5.)*4.
					_coin(p.x,p.y,3.7,PAPER if j%8 else Color("f47555"),false)
				_coin(x,y-h,3.,SUN)
		_oval(210+side*85,198,120,7,TEAL,false)
	for j in 9:_star(25+(j*107)%366,14+(j*29)%157,2.6+sin(t*2.+j),GLINT)

func _sea(t):
	var area=_id/16 if _tab==2 else 7
	var h=_height
	var top=Color(["44a8ad","6cbd92","6dafc4","4da9ad","43b9bf","5886b0","65bad2","526f96"][area])
	var bot=Color(["24556d","2c655c","274970","26546a","155079","263959","273b63","252a53"][area])
	for j in 18:
		draw_rect(Rect2(0,h*j/18.,WIDTH,h/18.+1.),top.lerp(bot,float(j)/17.))
	for j in 7:
		var x=j*87-22+sin(t*.3+j)*11
		_poly([Vector2(x,0),Vector2(x+29,0),Vector2(x-58,h),Vector2(x-163,h)],Color("defed91a"),0)
		_oval(x,8,60,8,Color("c5eee194"),false)
	_wheel(32,h-40,51,t*.21)
	_wheel(103,h-20,25,-t*.37)
	for j in 15:
		var x=30*j-7
		_oval(x,h-9,26,12+(j*17)%22,bot.darkened(.22),false)
	for side in [-1,1]:
		for j in 8:
			var x=210+side*(142+j*9)
			var y=h-17
			var a=side*.36*cos(j*17)+.145*sin(t*1.34+j)
			var depth=18+(j*29)%47
			_oval(x,y-depth*.5,7,depth,Color(["38c194","e87a62","278882"][j%3]),true,a)
			_line(x,y,x+depth*.66*sin(a),y-depth*.87,Color("fff4bb94"),1.7)
	if area==4:
		for side in [-1,1]:
			for j in 3:
				var cx=210+side*(156+j*15)
				var cy=h-60-j*17
				_stroke([Vector2(cx-12*side,h),Vector2(cx,cy),Vector2(cx+17*side,cy-12)],Color("e18068"),6.)
				_coin(cx+17*side,cy-12,5,Color("ffdac6"))
	elif area==6:
		for j in 6:
			var x=6+j*73
			_poly([Vector2(x-14,0),Vector2(x+35,0),Vector2(x+7,19+j%3*6)],Color("d5f2edbf"),0)
	elif area==1:
		for j in 4:_oval(57+j*107,13,43,7,Color("6eac58"),false)
	if _tab==2:_floating(t)

func _floating(t):
	for j in 23:
		var x=18+(j*83)%384+3*sin(t*1.29+j)
		var y=_height-fposmod(t*(6+j%6)+j*39,_height)
		var r=2.+j%5
		_ring(x,y,r,Color("b8efde90"),1.1)
		_coin(x-r*.44,y-r*.44,r*.26,GLINT,false)
	for j in 5:_star(30+(j*173)%380,21+(j*59)%77,3.2+sin(t*2.5+j)*1.5,GLINT)

func _dial(s,d):
	var motion=Life.FISH[_id][7]
	var v=_clock*[1.38,1.79,1.76,2.02][motion]
	if motion==2:v+=.57*sin(v*2.)
	if motion==3:v+=.49*sin(v*3.)
	var t=.5+.5*sin(v)
	hand=roundi(t*1000.)
	var m=Life.target(d,_id,s.day)*.36+30
	var r=Life.radius(s,_id,_bait)*.36
	_stroke([Vector2(26,170),Vector2(394,170)],BROWN,23.)
	_stroke([Vector2(30,170),Vector2(390,170)],Color("173f46"),15.)
	draw_rect(Rect2(m-r,162,r*2,16),BRASS)
	draw_rect(Rect2(m-r*.32,162,r*.64,16),SUN)
	for j in 37:_line(30+j*10,176,30+j*10,171 if j%3==0 else 174,PAPER,1.3)
	_line(m,161,m,178,GLINT,3.)
	for x in [21.,399.]:_coin(x,170,4,BRASS)
	var pos=30.+hand*.36
	_poly([Vector2(pos,183),Vector2(pos-8,161),Vector2(pos,150),Vector2(pos+8,161)],PAPER)
	_coin(pos,161,4,BERRY)

func _eye(x,y,r,t):
	if fposmod(t+(_id+1)*.34,4.2)<.13 and t>0:
		_line(x-r,y,x+r,y,DARK,2.7)
		return
	_coin(x,y,r+1.,PAPER)
	_coin(x-.3,y+.25,r,DARK,false)
	_coin(x-r*.3,y-r*.36,maxf(1.2,r*.37),GLINT,false)
	_coin(x+r*.38,y+r*.28,maxf(.6,r*.17),SUN,false)

func _bell(x,y):
	_coin(x,y-7,4,SUN)
	_poly([Vector2(x-5,y-6),Vector2(x+5,y-6),Vector2(x+9,y+5),Vector2(x-9,y+5)],BRASS,1.6)
	_coin(x,y+7,2,SUN)
	_line(x-6,y+1,x+6,y+1,SUN,2.)
	_coin(x-2,y-3,1.6,GLINT,false)

# Land plates. Group anatomy first, then distinct ears, muzzles, coat and
# tail details. All animals face the nameplate's left-hand brass clasp.
const BIRDS=["rooster","duck","goose","quail","guinea","turkey","ostrich","dove","crane","egret","king","swan","owl","eagle","pheasant"]
const TALL=["alpaca","giraffe","camel","deer","pony","donkey","mule","zebra"]
const HORN=["cow","yak","goat","buffalo","ibex","bharal"]
const SQUIRRELS=["squirrel","chipmunk","redpanda","raccoon"]
const CATS=["cat","cheetah","leopard","lion"]
const DOGS=["collie","fox","wolf","tfox","fennec"]
const SMALL=["bunny","hare","jerboa","squirrel","chipmunk","hedgehog","cat","otter","beaver","monkey"]
const WILD=["alpaca","cow","yak","goat","buffalo","wool","pony","donkey","mule","giraffe","camel","ibex","bharal","zebra","deer","pig","boar"]

func _land(i,t):
	var b=Life.BEASTS[i]
	var kind=b[1]
	var coat=Color(b[2])
	var trim=Color(b[3])
	var wobble=sin(t*2.+i)
	if kind in BIRDS:
		_bird(kind,coat,trim,t)
		return
	match kind:
		"bee","butterfly","firefly","silk":
			_insect(kind,coat,trim,t)
			return
		"snail":
			_snail(coat,trim,t)
			return
		"frog":
			_frog(coat,trim,t)
			return
	var small=kind in SMALL
	var fluffy=kind in ["wool","alpaca","yak","bunny"]
	var tall=kind in TALL
	var rx=42 if small else 56
	var ry=31 if small else 35
	var cy=13 if small else 3
	var hx=-30 if small else -45
	var hy=(-48 if kind=="giraffe" else -33) if tall else -13
	if kind in ["badger","hedgehog","capy","pangolin"]:hy=1
	if kind in ["bunny","hare","jerboa"]:hy=-6
	var shade=coat.darkened(.24)
	var hoof=trim if kind in WILD else shade
	_tail(kind,coat,trim,rx,cy,t)
	for foot in 4:
		var x=[-23.,39.,-14.,50.][foot]*(.73 if small else 1.)
		var y=40.+4.*(foot/2)
		if kind!="jerboa" or x>0:
			_oval(x,y-13,9 if small else 10,18,shade if foot<2 or kind=="panda" else coat,true)
			_oval(x-2,y,10,5.7,hoof if kind!="panda" and kind!="bunny" else trim)
	if kind in ["pony","donkey","mule","zebra"]:
		_oval(-17,-24,15,36,trim,true,-.48)
	if kind=="camel":
		_oval(-9,-21,20,24,coat)
		_oval(31,-21,22,23,coat)
		_oval(29,-36,12,6,shade,false)
	if kind=="hedgehog":
		for j in 15:
			var p=Vector2.from_angle(-PI*.81+PI*j*.077)
			var n=p.orthogonal()
			_poly([Vector2(17,8)+p*28.-n*13,Vector2(17,8)+p*53.+n*7,Vector2(17,8)+p*27.+n*11],trim if j%3==0 else shade,1.5)
	if tall:
		_stroke([Vector2(-14,1),Vector2(hx+10,hy+3)],coat,28)
		_stroke([Vector2(-14,7),Vector2(hx+11,hy+6)],shade,10,false)
	_oval(12,cy,rx,ry,shade)
	_oval(11,cy-4,rx-2,ry-5,coat,false)
	_oval(3,cy+14,rx*.68,ry*.42,coat.lerp(PAPER,.62),false)
	if fluffy:
		for j in 15:
			var p=Vector2(11,cy)+Vector2((rx-7)*cos(j*.42),(ry-4)*sin(j*.42))
			_coin(p.x,p.y,12.5,shade)
		for j in 15:
			var p=Vector2(11,cy)+Vector2((rx-7)*cos(j*.42),(ry-4)*sin(j*.42))
			_coin(p.x,p.y-2,11.5,coat,false)
		_oval(11,cy,rx-4,ry,coat,false)
		if kind=="yak":
			for j in 7:_oval(-22+j*13,17,9,21+j%2*5,shade,true,-.16,1.3)
		else:
			for j in 6:_ring(-6+(j%3)*19,cy-11+19*(j/3),7,shade,1.9,-.4,3.)
	match kind:
		"cow":
			_oval(12,-14,18,14,trim,false,.36)
			_oval(44,8,16,13,trim,false,-.6)
			_coin(17,16,7,trim,false)
			_oval(32,32,12,6,Color("f4a07c"))
		"leopard","cheetah","deer","giraffe":
			var spots=trim if kind!="deer" else PAPER
			for j in 17:
				var x=-10+j%6*11+(j/6)*4
				var y=-16+j/6*12+(j%3)*2
				_coin(x,y,5 if kind=="giraffe" else (2+j%3),spots,false)
				if kind=="leopard":_coin(x,y,1.8,shade,false)
			if kind=="giraffe":
				_coin(-24,-26,6,trim,false)
				_coin(-31,-34,3,trim,false)
		"panda","collie","wolf","badger","redpanda":
			_oval(-9,2,16,33,trim,false,-.23)
			_oval(46,6,14,25,trim,false,.37)
		"cat","zebra","chipmunk":
			for j in 5:
				var x=-9+12*j
				var y=cy-ry+2+abs(2-j)*3
				_poly([Vector2(x-4,y),Vector2(x+5,y+1),Vector2(x+10,y+21+9*(j%2))],trim,0)
		"pangolin":
			for k in 4:
				for j in 6:_oval(-8+j*11+4*(k%2),19-k*12,10,7,trim if j%2 else shade,true,.52,1.)
		"pony","donkey","mule","camel":
			_oval(13,-11,23,19,BERRY,true)
			_oval(13,-16,20,13,BROWN,true)
			_line(13,-8,13,9,DARK,3.)
			_ring(13,14,6,SUN,3.)
		"lion":
			for j in 12:
				var p=Vector2(hx,hy)+Vector2.from_angle(j*TAU/12.)*33.
				_coin(p.x,p.y,12.5,trim)
			_coin(hx,hy,38,trim,false)
	if i<24:
		_stroke([Vector2(hx+3,hy+20),Vector2(hx+20,hy+11)],BERRY,8.)
		_bell(hx+3+wobble*2.,hy+27)
	if kind=="deer":
		for sign_ in [-1,1]:
			var x=hx+sign_*14
			_stroke([Vector2(x,hy-18),Vector2(x+sign_*7,hy-33),Vector2(x+sign_*4,hy-50)],BROWN,5.)
			_stroke([Vector2(x+sign_*7,hy-33),Vector2(x+sign_*15,hy-40)],BROWN,4.)
	if kind in HORN:
		for sign_ in [-1,1]:
			var x=hx+sign_*15
			var r=24 if kind in ["ibex","bharal"] else 19
			if kind=="ibex" or kind=="bharal":
				_ring(x+sign_*6,hy-25,r-5,DARK,11.,-PI,1.34)
				_ring(x+sign_*6,hy-25,r-5,trim,7.,-PI,1.34)
			else:
				var tip=8. if kind=="goat" else 25.
				_stroke([Vector2(x,hy-14),Vector2(x+sign_*r,hy-r),Vector2(x+sign_*tip,hy-r-14)],PAPER,8.)
	if kind=="giraffe":
		for sign_ in [-1,1]:
			_line(hx+sign_*10,hy-19,hx+sign_*14,hy-33,trim,5.)
			_coin(hx+sign_*14,hy-33,4,trim)
	if kind=="elephant":
		for sign_ in [-1,1]:
			_oval(hx+sign_*26,hy-5,23,30,shade)
			_oval(hx+sign_*27,hy-5,16,22,Color("d39185"),false)
	elif kind in ["bunny","hare","donkey","mule","jerboa"]:
		for sign_ in [-1,1]:
			var r=29 if kind in ["bunny","hare"] else 20
			var a=.24*sign_+wobble*.06
			_oval(hx+sign_*15,hy-34,10,r,coat,true,a)
			_oval(hx+sign_*15,hy-34,6,r-6,trim,false,a)
	elif kind in DOGS or kind in CATS or kind in ["pig","boar","redpanda","raccoon"]:
		for sign_ in [-1,1]:
			var x=hx+sign_*18
			var height=58 if kind=="fennec" else 36
			_poly([Vector2(x-13,hy-16),Vector2(x+sign_*10,hy-height),Vector2(x+13,hy-14)],coat)
			_poly([Vector2(x-8,hy-14),Vector2(x+sign_*8,hy-height+7),Vector2(x+8,hy-11)],trim,0)
	elif kind in WILD or fluffy:
		for sign_ in [-1,1]:_oval(hx+sign_*26,hy-11,16,7.5,shade,true,-.21*sign_+.09*wobble)
	elif kind!="pangolin":
		for sign_ in [-1,1]:
			_coin(hx+sign_*21,hy-19,11,trim if kind=="panda" else shade)
			_coin(hx+sign_*21,hy-19,6,Color("d99073"),false)
	var face=trim if kind=="wool" else coat
	_oval(hx,hy,30,25,face)
	_oval(hx-3,hy-3,26,20,face.lightened(.14),false)
	if kind in ["cow","collie","panda","badger","raccoon","redpanda","monkey","cheetah"]:
		if kind=="monkey":_oval(hx,hy+1,21,17,trim,false)
		else:
			for sign_ in [-1,1]:
				if kind=="cow" and sign_==1:continue
				_oval(hx+sign_*13,hy,10 if kind!="cheetah" else 4,13,trim,false,-sign_*.34)
	if fluffy or kind in ["pony","donkey","mule","zebra"]:
		for j in 4:_oval(hx-13+j*9,hy-20,8,9+2*(j%2),coat if fluffy else trim,true,-.47,1.4)
	if kind=="giraffe" or kind=="deer":
		_star(hx,hy-12,6,PAPER)
	if kind=="elephant":
		for side in [-1,1]:
			_poly([Vector2(hx+side*11,hy+9),Vector2(hx+side*25,hy+31),Vector2(hx+side*17,hy+10)],trim)
		_stroke([Vector2(hx,hy+10),Vector2(hx-4,hy+31),Vector2(hx-17,hy+42),Vector2(hx-31,hy+34)],coat,13.)
		_line(hx-9,hy+24,hx-1,hy+25,shade,2.)
		_line(hx-10,hy+29,hx-2,hy+31,shade,2.)
	elif kind in ["pig","boar","cow","buffalo","camel","pony","mule","donkey","yak","zebra"]:
		if kind=="boar":
			for side in [-1,1]:
				_poly([Vector2(hx+side*10,hy+20),Vector2(hx+side*22,hy+9),Vector2(hx+side*17,hy+23)],PAPER)
		_oval(hx-4,hy+14,17,10,Color("e8967b") if kind in ["pig","cow"] else face.lerp(PAPER,.58))
		for x in [hx-10,hx+1]:_oval(x,hy+13,2.3,3.9,DARK,false,.26)
	else:
		if kind=="goat":_poly([Vector2(hx-14,hy+17),Vector2(hx-6,hy+34),Vector2(hx,hy+14)],trim)
		_oval(hx-3,hy+12,14,10,face.lerp(PAPER,.71),false)
		_oval(hx-4,hy+8,5,3,DARK,false)
		_ring(hx-2,hy+11,4,DARK,1.45,.42,2.87)
		if kind in CATS:
			for sign_ in [-1,1]:
				for j in 3:_line(hx+sign_*14,hy+9+j*3,hx+sign_*32,hy+5+j*7,DARK,1.4)
		if kind=="beaver":
			for j in 2:_oval(hx-6+j*6,hy+18,3,5,PAPER,true,0.,1.1)
	_eye(hx-14,hy-3,4.4,t)
	_eye(hx+9,hy-3,5.3,t)
	_oval(hx+18,hy+6,4.5,2.4,Color("e88574"),false)

func _tail(kind,c,d,rx,y,t):
	var x=rx+6
	var dy=sin(t*2.6)*5.
	if kind in SQUIRRELS or kind in DOGS:
		var p=Vector2(x+16,-15+dy)
		_oval(p.x,p.y,21,43,c,true,.35)
		_oval(p.x+6,p.y-22,17,18,d,true,.2)
		if kind in SQUIRRELS:
			for j in 3:_oval(p.x+6-j*4,p.y-10+j*14,19,4,d,false,.35)
	elif kind=="beaver":
		_oval(x+19,y+16,33,12,d,true,-.28)
		for j in 4:_line(x+11+j*7,y+11-j,x+17+j*7,y+19-j,PAPER,1.8)
	elif kind in ["bunny","hare","wool","alpaca","deer"]:
		_coin(x+7,y-11+dy,11,PAPER)
	elif kind=="pig":
		_ring(x+9,y-12+dy,9,DARK,6.,-1.,4.44)
		_ring(x+9,y-12+dy,9,c,3.1,-1.,4.44)
	elif kind in CATS or kind in ["jerboa","monkey","otter","pangolin"]:
		var length_=18 if kind=="pangolin" else 10
		_stroke([Vector2(x,y+9),Vector2(x+21,y+12),Vector2(x+33,y-3),Vector2(x+34,y-26+dy),Vector2(x+23,y-36+dy)],c,length_)
		_oval(x+24,y-34+dy,10,6.5,d,true,.53)
	else:
		_stroke([Vector2(x-7,y-13),Vector2(x+12,y+4),Vector2(x+18+dy,y+21)],d,5.)
		_oval(x+18+dy,y+22,5,10,d,true,-.5)

func _bird(kind,c,d,t):
	var tall=kind in ["crane","egret","ostrich","swan","goose"]
	var water=kind in ["duck","goose","swan"]
	var y=-38 if tall else -20
	var x=-38 if tall else -31
	if kind=="owl":
		x=-6
		y=-27
	for sign_ in [-1,1]:
		var fx=sign_*17+5
		_stroke([Vector2(fx,17),Vector2(fx-2,43),Vector2(fx-15,46)],BRASS,5.)
		if water:_oval(fx-12,45,16,4,BRASS)
	if kind in ["turkey","rooster","pheasant","quail"]:
		var n=7 if kind=="turkey" else 4
		for j in n:
			var a=1.3*j/(n-1)
			var p=Vector2(42,-3)+Vector2.from_angle(a-.5)*12
			var r=54 if kind=="turkey" else 44 if kind=="pheasant" else 36
			var q=p+Vector2.from_angle(a-PI*.5)*21.
			_oval(q.x,q.y,11,r,d if j%2 else c,true,a)
			_oval(q.x,q.y,4,r-8,BRASS,false,a)
	else:
		for j in 3:_oval(52,j*8-8,11,30,d if j%2 else c,true,1.16+j*.15)
	var breast=d if kind=="duck" else c
	_oval(7,6,47,32,breast.darkened(.24))
	_oval(7,1,46,26,breast,false)
	_oval(-5,17,26,15,breast.lerp(PAPER,.45),false)
	if tall:
		_stroke([Vector2(-23,2),Vector2(x+15,-18),Vector2(x+12,y+8),Vector2(x,y)],c,18.)
		_stroke([Vector2(-23,5),Vector2(x+16,-14),Vector2(x+16,y+8)],c.darkened(.2),6.,false)
	for j in 4:
		_oval(18+j*9,10-j*5,24,9,c if j%2 else d,true,-.18-j*.05)
	_oval(16,-3,25,15,c.lightened(.12),true,-.2)
	if kind in ["guinea","quail","owl"]:
		for j in 8:_coin(2+j%4*9,-7+j/4*9,2.5,d,false)
	if kind in ["rooster","turkey","crane","pheasant"]:
		for j in 3:_oval(x-12+j*9,y-20,6,7 if kind=="crane" else 10+j%2*4,BERRY)
		if kind in ["rooster","turkey"]:_oval(x-12,y+14,7,15,BERRY)
	if kind=="quail":_stroke([Vector2(x,y-19),Vector2(x+7,y-29),Vector2(x+14,y-26)],DARK,4.)
	if kind=="egret":_oval(x+18,y-14,23,4,c,true,-.17)
	if kind=="eagle":_oval(x+12,y+7,18,24,d)
	_oval(x,y,30 if kind=="owl" else 23,23,c)
	if kind=="owl":
		for sign_ in [-1,1]:
			_coin(x+sign_*13,y,12,PAPER)
			_eye(x+sign_*13,y,7,t)
		_poly([Vector2(x-5,y+7),Vector2(x+5,y+7),Vector2(x,y+16)],BRASS)
	else:
		if kind=="king":_oval(x-2,y+9,17,9,d,false)
		if water:_oval(x-23,y+7,18,7,BRASS)
		else:
			var tip=68 if kind in ["king","crane","egret"] else 38
			_poly([Vector2(x-17,y+1),Vector2(x-tip,y+8),Vector2(x-16,y+14)],BRASS)
		_eye(x-8,y-4,5.6,t)
		_oval(x+2,y+5,6,3,Color("e59076"),false)
	if _id<24:_bell(-23,11+sin(t*2.))

func _insect(kind,c,d,t):
	if kind=="silk":
		for j in 7:
			var x=66-21*j
			var h=12-9*sin(j*.84+t*2)
			_coin(x-5,h+17,7,d)
			_oval(x,h,18,24,c)
			_coin(x,h+7,3,d,false)
		_coin(-63,1,22,c)
		_eye(-70,-3,6,t)
		_oval(-56,6,5,3,Color("ea8a70"),false)
		return
	var flap=sin(t*10)
	var y=sin(t*3.7)*5-9.
	if kind=="butterfly":
		for side in [-1,1]:
			for j in 2:
				var x=side*(38+flap*5.-j*8)
				var cy=y+39*j-13
				var r=37-j*9
				_oval(x,cy,r,r*.83,d,true,.78*side)
				_oval(x-side*3,cy,r*.83,r*.74,c,true,.78*side)
				for k in 4:
					var a=.84*k-1.26
					_coin(x+side*r*.71*cos(a),cy+r*.55*sin(a),3.,GLINT,false)
				_coin(x,cy,10,d)
				_coin(x,cy,6.,SUN,false)
		_oval(0,y,9,42,d)
		_coin(0,y-29,11,d)
		for sign_ in [-1,1]:
			_stroke([Vector2(0,y-31),Vector2(9*sign_,y-48),Vector2(21*sign_,y-56)],d,2.)
			_coin(21*sign_,y-56,2.5,SUN)
		return
	for j in 3:
		_stroke([Vector2(j*15-17,y+11),Vector2(j*17-16,y+37+flap*3),Vector2(j*16-23,y+39)],DARK,3.)
	if kind=="firefly":
		_coin(43,y,45,Color("e7ff6133"),false)
		_coin(43,y,36,Color("e7ff6177"),false)
	_oval(10,y,53,31,d)
	_oval(0,y,42,31,c)
	if kind=="bee":
		for j in 2:_oval(6+j*19,y,7,31-5*j,d,false,.08)
	else:_star(50,y,11,GLINT)
	for sign_ in [-1,1]:
		_oval(9+sign_*17,y-31,15,32,Color("d9fbf3bd"),true,.42*sign_+.36*flap)
	_coin(-37,y-1,24,c)
	_stroke([Vector2(-42,y-21),Vector2(-55,y-36),Vector2(-67,y-31)],DARK,2.)
	_coin(-67,y-31,4,BRASS)
	_eye(-47,y-4,6,t)
	_oval(-32,y+5,7,3,Color("eb846f"),false)

func _snail(c,d,t):
	_oval(0,35,72,12,d)
	_oval(-51,14,21,31,d)
	_coin(16,2,43,c)
	_coin(16,2,36,c.lightened(.18),false)
	for j in 4:_ring(16-j,3,34-j*8,DARK,2.45,j*.5,j*.5+4.9)
	_coin(12,0,6,BRASS)
	for j in 2:
		var x=-66+26*j+sin(t+j)*4
		_stroke([Vector2(-54+j*9,1),Vector2(x,-32+j*6)],d,4.)
		_eye(x,-32+j*6,5.5,t)
	_ring(-56,7,5,DARK,2.,.3,2.7)

func _frog(c,d,t):
	for side in [-1,1]:
		_oval(49*side,19,17,34,c,true,.63*side)
		_oval(53*side,43,23,7,d)
	_oval(0,15,48,32,c)
	_oval(0,21,36,24,d,false)
	_oval(-4,-12,48,28,c)
	for side in [-1,1]:
		_coin(-4+side*27,-31,17,c)
		_eye(-4+side*27,-32,9,t)
		_oval(-4+side*34,-7,7,4,Color("f28d76"),false)
		_stroke([Vector2(side*29,10),Vector2(side*19,39)],c,10.)
		_oval(side*17,43,15,5,c)
	_ring(-5,-26,29,DARK,2.,.84,2.31)
	_coin(-12,-16,1.9,DARK,false)
	_coin(2,-16,1.9,DARK,false)

# Aquatic life. The silhouette, fin rays, pattern and measurements are
# properties of the actual species, never of the current catch roll.
func _water(i,t):
	var q=Life.FISH[i]
	var kind=q[1]
	var c=Color(q[2])
	var d=Color(q[3])
	var pattern=q[4]
	var w=sin(t*2.07+i)
	if i==106:
		_sea_angel(c,d,t)
		return
	match kind:
		"whale","dolphin","narwhal":_cetacean(kind,c,d,t,i)
		"hammer","shark":_shark(c,d,t,i)
		"snail":_snail(c,d,t)
		"frog":_frog(c,d,t)
		"crab","shrimp","nymph":_shellfish(kind,c,d,t,i)
		"shell","moss","anemone","starfish","urchin":_reef(kind,c,d,t,i)
		"jelly","squid","octopus":_tentacles(kind,c,d,t,i)
		"seahorse","slug":_curled(kind,c,d,t,i)
		"ray","turtle","seal":_wide(kind,c,d,t,i)
		"eel","newt","tad":_ribbon(kind,c,d,t,i)
		_:
			_fins(kind,c,d,pattern,t,i,w)
	if i>=112:
		_wheel(30,24,11.,t*.8)
		_star(51,-33,5+w*2.,GLINT)

func _dots(c,d,pattern,rx,ry):
	match pattern:
		0:
			for j in 9:
				_ring(-rx*.31+rx*.18*(j%5),ry*(j/5)*.41-ry*.29,ry*.25,d,2.,-1.14,1.14)
		1:
			_oval(5,-4,rx*.73,ry*.16,d,false)
			_oval(6,-3,rx*.65,1.5,GLINT,false)
		2:
			_oval(6,0,rx*.71,ry*.27,d,false)
			for j in 13:
				_coin(rx*(j%7-2)*.134,ry*(-.46 if j<7 else .4),1.+j%3*.7,c.darkened(.45),false)
		3:
			for j in 5:
				var x=(j-1.4)*rx*.24
				_oval(x,-2,3.9,ry*(.91-abs(j-2)*.13),d,false,-.16)
		4:
			for j in 9:
				var x=(j%5-1.5)*rx*.24
				var y=ry*((j/5)*.65-.42)
				_coin(x,y,2.5+j%3,d,false)
		5:
			for j in 3:_oval((j-1)*rx*.41,0,rx*.085,ry*(.915-abs(j-1)*.17),d,false,.11)
		_:
			for j in 10:
				var x=(j%5-1.4)*rx*.22
				var y=ry*(j/5*.63-.41)
				_star(x,y,4.+j%3,d)
				_coin(x,y,1.3,PAPER,false)

func _fins(kind,c,d,pattern,t,i,w):
	var round_=kind in ["gold","ball","disc","angel","moonfish","butterfish","reef"]
	var large=kind=="tuna"
	var rx=47 if round_ else 63 if large else 58
	var ry=46 if round_ else 31 if large else 30
	if kind in ["pike","slim","bill","sail","flat"]:ry=20
	if kind in ["trout","tuna","cat"]:ry=25
	if kind=="angler":ry=38
	var tail_x=rx-7
	var tail_h=ry*.87+w*4
	var gold=kind=="gold"
	var sway=w*9
	if kind=="moonfish":
		_oval(rx,0,11,26,d)
	else:
		_poly([Vector2(tail_x-11,0),Vector2(tail_x+46,-tail_h+sway),Vector2(tail_x+33,sway),Vector2(tail_x+44,tail_h+sway)],d)
		for j in [-1,1]:
			_line(tail_x,0,tail_x+38,sway+tail_h*.71*j,d.lightened(.5),1.9)
			if gold:_oval(tail_x+22,sway+tail_h*j*.55,32,13,d,true,j*.56)
	if kind in ["lionfish","perch","sail","angel","moonfish"]:
		var h=57 if kind!="perch" else ry+15
		var count=10 if kind=="sail" else 6
		for j in count:
			var x=-22+59.*j/count
			var tip=h-abs(j-1)*1.6
			_poly([Vector2(x-13,-6),Vector2(x,-tip),Vector2(x+19,-5)],d,1.55)
			_line(x-4,-11,x,-tip+6,SUN,1.55)
		if kind in ["angel","moonfish"]:
			_poly([Vector2(2,22),Vector2(22,64),Vector2(30,19)],d)
	elif kind!="flat" and kind!="ball":
		_poly([Vector2(-25,-ry+7),Vector2(9,-ry-18),Vector2(24,-ry+8)],d)
		_line(-7,-ry+4,8,-ry-12,d.lightened(.48),2.)
	if kind in ["bill","sail","butterfish"]:
		var y=-2
		_poly([Vector2(-rx+13,y-7),Vector2(-113 if kind!="butterfish" else -74,y-8),Vector2(-rx+3,y+6)],d)
	if kind in ["pike","goby"]:_oval(-rx,7,24,8,c,true,-.1)
	if kind=="angler":
		_ring(-53,-39,21,DARK,6.,-PI,1.3)
		_ring(-53,-39,21,d,3.,-PI,1.3)
		_coin(-74,-35,15,Color("ffee695d"),false)
		_coin(-74,-35,8,SUN)
		_coin(-75,-38,3,GLINT,false)
	if kind=="ball" and i!=18:
		for j in 23:
			var a=Vector2.from_angle(j*TAU/23.)
			var n=a.orthogonal()
			_poly([a*40.-n*7.,a*55.,a*40.+n*7.],d,1.4)
	_oval(0,0,rx,ry,c.darkened(.2))
	_oval(-1,2,rx-3,ry-4,c,false)
	_oval(-6,ry*.58,rx*.66,ry*.32,c.lerp(PAPER,.72),false)
	_dots(c,d,pattern,rx,ry)
	if kind=="tuna":
		if i==82:
			for j in 4:
				var x=26+j*8
				var y=-24+j*4
				_poly([Vector2(x,y+4),Vector2(x+6,y-5),Vector2(x+8,y+6)],d,1.3)
		else:
			for j in 3:_line(-17,7+j*4,34,6+j*3,c.darkened(.41),1.55)
	if kind=="gold" and i==17:
		_coin(-rx*.61,-8,16,c)
	if kind=="flat":_eye(-rx*.37,-10,4,t)
	if kind=="cat" or kind=="carp":
		for j in 2:
			_stroke([Vector2(-rx+8,7),Vector2(-rx-9,14+j*8),Vector2(-rx-13-j*15,19+j*15)],DARK,1.9,false)
	else:
		_ring(-rx*.67,0,ry*.53,c.darkened(.46),1.8,-1.04,1.04)
	_oval(-rx*.2,-ry*.69,rx*.23,2.7,c.lightened(.67),false,-.16)
	var eye_y=-ry*.24
	_eye(-rx*.68,eye_y,6 if kind!="slim" else 4.2,t)
	_oval(-rx*.6,8,6,3,Color("ed8673"),false)
	_ring(-rx+5,5,6,DARK,1.7,.35,1.66)
	if kind=="wing":
		_poly([Vector2(-19,7),Vector2(16,48),Vector2(69,62),Vector2(24,7)],d)
		for j in 3:_line(-9+j*6,12,17+j*18,42+j*6,SUN,1.8)
	elif kind=="lionfish":
		for j in 6:
			_oval(1+j*7,12+j*4,28,6,d,true,.82+j*.11)
	elif kind!="ball":
		_oval(6,ry*.53+3,23,9,d,true,.46+w*.14)
		_line(-10,ry*.53,17,ry*.53+8,d.lightened(.47),2.)
	else:_oval(-1,9,14,9,d,true,w*.38)

func _shellfish(kind,c,d,t,i):
	var w=sin(t*2+i)*4
	if kind=="crab":
		for sign_ in [-1,1]:
			for j in 3:
				var y=sign_*w*(j%2)
				var x=sign_*(78-11*j)
				_stroke([Vector2(sign_*30,j*7),Vector2(x,4+j*12+y),Vector2(x+5*sign_,18+j*12+y)],d,7.)
			_stroke([Vector2(31*sign_,4),Vector2(62*sign_,-10),Vector2(64*sign_,-25)],d,10.)
			var r=25 if i in [56,118] and sign_==-1 else 17
			_coin(sign_*64,-32+w,r,c)
			_poly([Vector2(sign_*64,-32+w),Vector2(sign_*59,-32+w-r-2),Vector2(sign_*76,-32+w-r+3)],Color("24556d"),1.7)
		_oval(0,2,44,28,c)
		_oval(-8,-7,28,13,c.lightened(.25),false)
		for sign_ in [-1,1]:
			_stroke([Vector2(sign_*20,-12),Vector2(sign_*25,-29)],d,6)
			_eye(sign_*25,-32,5.4,t)
			for k in 3:_coin(sign_*(26-k*6),7+k*3,2.5,d,false)
		_ring(0,-2,9,DARK,2.,.57,2.56)
	else:
		for j in 5:
			var x=-29+j*13
			_stroke([Vector2(x,0),Vector2(x+10,22),Vector2(x-2,34+w*sin(j))],d,3.5)
		for j in 3:_oval(66,12+j*9,18,6,d,true,j*.54-.8)
		var n=6 if kind=="nymph" else 8
		for j in n:
			var x=57-12*j
			var y=12.-32.*sin(PI*j/n)+w*.6
			_oval(x,y,12,10+j*1.35,c if j%2 else d)
			_coin(x-3,y-5,3,PAPER,false)
		_stroke([Vector2(-39,-13),Vector2(-64,-37),Vector2(-88,-31)],d,1.8)
		_stroke([Vector2(-39,-11),Vector2(-69,-21),Vector2(-86,-12)],d,1.8)
		_oval(-42,-6,24,21,c)
		_poly([Vector2(-59,-9),Vector2(-81,4),Vector2(-58,7)],d)
		_eye(-47,-11,6,t)
		_oval(-37,1,5,3,Color("ee8672"),false)

func _reef(kind,c,d,t,i):
	var w=sin(t+i)
	if kind=="shell":
		for j in 11:
			var angle=(j-5)*.21
			var p=Vector2(0,39)+Vector2(0,-44).rotated(angle)
			_oval(p.x,p.y,13,43,d if j%2 else c,true,angle)
			var v=p+Vector2(0,-20).rotated(angle)
			_line(p.x,p.y,v.x,v.y,PAPER,1.5)
		_oval(0,34,57,11,d)
		_coin(0,21,14,c.lerp(PAPER,.76))
		_coin(-4,17,5,GLINT,false)
	elif kind=="anemone":
		for j in 19:
			var x=-54+j*6
			var h=22+j*41%30
			var p=Vector2(x+10*cos(t*1.4+j),-h)
			_stroke([Vector2(x*.57,26),Vector2(x,-6),p],d if j%2 else c,8.)
			_coin(p.x,p.y,5,PAPER)
		_oval(0,32,46,13,c)
	elif kind=="starfish":
		var outline=[]
		for j in 10:outline.append(Vector2.from_angle(j*PI*.2-PI*.5+w*.06)*(62. if j%2==0 else 24.))
		_poly(outline,c,2.4)
		for j in 5:
			var a=Vector2.from_angle(j*PI*.4-PI*.5+w*.06)
			for k in 4:
				var p=a*(14+k*9)
				_coin(p.x,p.y,5-k,d,false)
		_coin(0,0,9,d)
		_star(0,0,8,PAPER)
	else:
		for j in 36:
			var p=Vector2.from_angle(j*TAU/36.+w*.08)
			if kind=="urchin":
				var n=p.orthogonal()
				_poly([p*33-n*6,p*(57+6*(j%2)),p*33+n*6],d if j%2 else c,1.3)
			else:
				_coin(p.x*38,p.y*38,11.,c if j%2 else d)
		_coin(0,0,38.,c)
		for j in 32:
			var p=Vector2.from_angle(j*2.4)*sqrt(j)*6.
			_coin(p.x,p.y,3.7,d,false)
			_coin(p.x-1,p.y-1,1.35,PAPER,false)

func _tentacles(kind,c,d,t,i):
	var jelly=kind=="jelly"
	for j in 8:
		var a=t*2.+i+j
		var x=(j-3.5)*12
		var pts=[Vector2(x*.54,2),Vector2(x,24),Vector2(x*1.35+8*sin(a),39),Vector2(x*1.68+9*sin(a+.7),35+12*cos(a))]
		if jelly:pts[3]=Vector2(x*1.4+10*sin(a+.7),52+7*sin(a))
		_stroke(pts,d if j%2 else c,5. if jelly else 8.)
		for k in range(1,4):_coin(pts[k].x,pts[k].y,1.8,PAPER,false)
	if jelly:
		_oval(0,-14,56,38,c)
		_oval(-5,-20,44,29,c.lightened(.31),false)
		for j in 7:_oval(-42+j*14,9,10,9,d,true)
		_oval(-21,-31,16,5,GLINT,false,-.41)
		if i==113:
			_stroke([Vector2(0,-18),Vector2(12*sin(t*3.),18)],BRASS,3.)
			_coin(12*sin(t*3.),18,7,SUN)
		else:
			for j in 4:_ring(-20+13*j,-18,5,GLINT,2.,.13,PI-.13)
	else:
		if kind=="squid":
			if i==92:
				for side in [-1,1]:
					_stroke([Vector2(16*side,4),Vector2(44*side,29),Vector2(74*side,37),Vector2(90*side,24+6*sin(t*2.))],c,5.)
			_poly([Vector2(-45,-17),Vector2(0,-65),Vector2(45,-17)],d)
			_oval(0,-19,32,44,c)
		else:
			_oval(0,-14,43,40,c)
			for j in 4:_ring(-19+14*j,-35+j%2*6,4,d,2.7)
		for sign_ in [-1,1]:_eye(sign_*18,-7,7,t)
		_oval(-1,5,8,6,d)
		_coin(-1,5,2.8,DARK,false)

func _curled(kind,c,d,t,i):
	var w=sin(t*2.3+i)
	if kind=="slug":
		if i==79:
			for j in 6:
				var p=Vector2(14,0)+Vector2.from_angle(j*TAU/6.)*14
				_coin(p.x,p.y-18,10,d)
			_coin(14,-18,9,c)
		for j in 7:
			var x=-19+j*12
			_oval(x,-8+j%3*5,9,32-j,d if j%2 else c,true,.61+w*.26)
		_oval(5,16,63,19,c)
		for j in 2:
			_oval(-60+j*21,-16,7,23,d,true,-.35+j*.59)
		_coin(-47,6,23,c)
		_eye(-56,0,5.7,t)
		for j in 6:_coin(-12+j*12,14,4,d,false)
	else:
		_ring(18,29,20,DARK,17.,-1.2,3.73)
		_ring(18,29,20,c,13.,-1.2,3.73)
		_ring(11,29,12,c,7.)
		for j in 6:_oval(18,-31+j*10,15,6,d,true,-.45+w*.17)
		_oval(0,-2,20,34,c,true,-.24)
		for j in 4:_oval(-6+j*2,-12+j*9,10,3,d,false,-.16)
		_oval(-16,-34,26,19,c)
		_oval(-45,-26,19,6,c,true,-.25)
		for j in 3:_coin(-24+j*12,-48-j%2*5,6,d)
		_eye(-23,-37,5.4,t)

func _wide(kind,c,d,t,i):
	var wobble=sin(t*1.79+i)
	if kind=="ray":
		_stroke([Vector2(18,5),Vector2(72,18),Vector2(102,7+wobble*16)],d,5.)
		for sign_ in [-1,1]:
			var edge=sign_*(57+wobble*8)
			_poly([Vector2(-65,0),Vector2(-21,edge),Vector2(8,edge*.51),Vector2(56,0)],c)
			_line(-48,sign_*5,-21,edge*.82,d,4.)
		_oval(-12,0,45,15,c,false)
		if i==117:
			for side in [-1,1]:_ring(-13,21*side,10,d,3.4,.3,5.8)
		elif i==88:
			for side in [-1,1]:_stroke([Vector2(-50,4*side),Vector2(-70,13*side),Vector2(-76,8*side)],c,8.)
		else:
			for j in 12:_coin(-25+j%6*9,-18+j/6*32,2.8,d,false)
		for sign_ in [-1,1]:_eye(-41,sign_*10,4,t)
	elif kind=="seal":
		for sign_ in [-1,1]:_oval(68,11*sign_,23,10,d,true,sign_*.57)
		_oval(6,3,64,32,c)
		_oval(-3,19,44,12,c.lerp(PAPER,.43),false)
		_oval(-37,-12,30,27,c)
		_eye(-48,-15,5,t)
		_eye(-28,-15,5,t)
		_oval(-40,-4,5,3,DARK,false)
		for j in 3:_line(-48,-2+3*j,-73,-5+7*j,DARK,1.5)
		_oval(17,24,26,7,d,true,.62+wobble*.17)
	else:
		for side in [-1,1]:
			_oval(36*side,18,25,11,d,true,.74*side+wobble*.2)
		_coin(-56,4,19,c)
		_eye(-63,0,5,t)
		_oval(5,-7,49,31,d)
		for k in 3:_oval(-18+k*24,-11,11,19,c,true,.24*k)
		_oval(5,13,52,9,d)
		_oval(-28,26,19,8,c,true,-.46+wobble*.2)

func _ribbon(kind,c,d,t,i):
	var w=sin(t*2.+i)
	var width=25 if kind!="tad" else 11
	var pts=[]
	for j in 18:pts.append(Vector2(-55+j*8,16*sin(.42*j+w)))
	_oval(pts[-1].x+9,pts[-1].y,22,10,d,true,w*.4)
	_stroke(pts,c,width)
	for j in range(2,16):
		var p=pts[j]
		_coin(p.x,p.y-3,2.5,d,false)
	if kind=="newt":
		for j in [3,12]:
			var p=pts[j]
			_stroke([p,Vector2(p.x+13,p.y+18),Vector2(p.x+4,p.y+28)],d,6.)
	var h=pts[0]
	_oval(h.x,h.y,31,27 if kind=="tad" else 19,c)
	_eye(h.x-10,h.y-6,5.2,t)
	_ring(h.x-20,h.y+3,6,DARK,1.8,.57,2.23)

func _cetacean(kind,c,d,t,i):
	var sway=sin(t*2.+i)
	var dolphin=kind=="dolphin"
	var fin=-66 if i==111 else -48
	if dolphin or i==90:
		_poly([Vector2(-23,-15),Vector2(-6,-26),Vector2(12,fin),Vector2(11,-29),Vector2(23,-9)],c)
	if i==110:
		_poly([Vector2(-48,-23),Vector2(-128,-38),Vector2(-56,-9)],d)
		for j in 5:_line(-108+j*10,-33+j*2,-100+j*10,-29+j*3,BROWN,1.6)
	var h=-13+sway*9.
	for side in [-1,1]:
		_oval(86,h+13*side,26,10,c,true,side*.82)
		_line(73,h,94,h+21*side,c.lightened(.4),1.5)
	_poly([Vector2(-8,-24),Vector2(42,-10),Vector2(72,h-5),Vector2(79,h+4),Vector2(46,16),Vector2(-8,38)],c)
	var tall=30 if dolphin else 40
	_oval(-18,3,59,tall,c)
	_oval(18,2,32,16,c,false,-.14)
	_oval(-24,5,47,tall-3,c,false)
	_oval(-26,19,45,15 if dolphin else 21,c.lerp(PAPER,.77),false)
	_oval(-41,-tall*.57,21,5,c.lightened(.42),false,-.28)
	if i==109:
		_oval(-45,-10,31,26,c,false)
		_oval(-53,-22,12,6,GLINT,false,-.38)
	if i==111:
		_oval(-24,-6,17,6,d,false,-.25)
		_oval(0,23,24,7,d,false,-.26)
	if i==90:
		for j in 6:
			_line(-63+j*5,19,-53+j*6,33+j%2*2,c.darkened(.36),1.35)
	if i==126:
		for j in 4:_star(-24+j*16,-5-(j%2)*7,4,d)
		for j in 5:_oval(-11+j*9,-27-8*sin(j*.77),9,7,d,false)
	# Dolphin rostra are distinct from the beluga's melon and the orca's
	# blunt head. A tiny exhaled bubble replaces a surface water spout.
	if i==89:
		_oval(-74,9,22,7,c,true,-.04)
		_line(-93,11,-68,11,DARK,1.6)
	else:_ring(-66,8,11,DARK,1.6,.39,1.92)
	_eye(-51,0,6.4,t)
	_oval(-42,10,7,3,Color("eea18e"),false)
	_oval(6,27,36 if i==90 else 25,10,c,true,.48+sway*.09)
	_oval(5,25,18,3,d,false,.48+sway*.09)
	for j in 3:
		_ring(-34+j*6,-44-j*6+2*sway,2.+j,Color("b8efdebf"),1.35)

func _sea_angel(c,d,t):
	for side in [-1,1]:
		var flap=side*(.47+.38*sin(t*4.))
		_oval(34*side,-10,37,15,c,true,-flap)
		_oval(37*side,-12,28,6,GLINT,false,-flap)
		_oval(12*side,-40,7,18,c,true,.3*side)
	_oval(0,13,19,41,c)
	_oval(0,-16,26,20,c)
	_oval(0,-15,17,13,d,false)
	_oval(0,16,9,19,d,false)
	_oval(-9,-19,5,3,GLINT,false)

func _shark(c,d,t,i):
	var pulse=sin(t*2.12+i)
	var incl=14*pulse
	_poly([Vector2(-20,-13),Vector2(7,-57),Vector2(27,-13)],c)
	if i==125:_wheel(8,-33,11,t*1.53)
	_poly([Vector2(66,0),Vector2(110,-45+incl),Vector2(89,1+incl),Vector2(106,23+incl)],c)
	_poly([Vector2(-91,6),Vector2(-58,-21),Vector2(-15,-27),Vector2(79,-6),Vector2(81,7),Vector2(-14,32),Vector2(-66,25)],c)
	_poly([Vector2(-88,6),Vector2(-41,13),Vector2(16,11),Vector2(69,7),Vector2(-14,30),Vector2(-65,23)],PAPER,0)
	if i==86:
		_oval(-69,0,17,40,c)
		for side in [-1,1]:_eye(-68,29*side,4.8,t)
	else:
		_eye(-61,-3,5.5,t)
		_oval(-50,6,6,2.3,Color("ee966e"),false)
	if i==87:
		for j in 17:_coin(-34+j%9*9,-15+j/9*11+(j%9),2.2,d,false)
		_oval(-71,14,15,5,DARK,false)
	else:
		for k in 3:_line(-38+k*5,-9,-35+k*5,7,DARK,2.3)
		_poly([Vector2(-78,13),Vector2(-49,13),Vector2(-58,21)],DARK)
		for k in 3:
			var x=-71+k*8
			_poly([Vector2(x,13),Vector2(x+6,13),Vector2(x+3,18)],GLINT,0)
	for j in 4:
		_poly([Vector2(22+j*10,-16+j*2),Vector2(30+j*10,-22+j*2),Vector2(30+j*10,-13+j*2)],d,1.5)
	_poly([Vector2(-21,9),Vector2(17,45+pulse*4),Vector2(10,10)],c)
	_line(-14,12,11,37+pulse*3,d,1.8)
