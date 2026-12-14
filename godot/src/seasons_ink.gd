extends Control
## Reusable panoramic relief, inspection map and four-session price board.
## Every inspection button is mapped directly to its coordinate in the farm.
const FONT=preload("res://assets/Valley.otf")
const PALETTES=[
	["489fc5","f4f1bf","74b8a2","459677","337257","91be4d","bbe151","ffe7af"],
	["2874ae","a9eed8","47a8ad","2c8e7d","18634d","69b94f","b1dc4a","f6cf4e"],
	["688db7","ffdf95","ce8b53","a64e37","834c29","db9f41","f2c84d","fff09a"],
	["527eb1","e0f3ff","7dadd2","52789f","315378","bce4eb","eefbff","ffdda3"],
]
const GOLD=Color("ffe491")
const INK=Color("3f2e26")
const CHALK=Color("fff8db")
const MINT=Color("a2efc4")
const WIDTH=480
const STEP=Vector2(58,48)
var _sky="sun"
var _season=0
var _time=0.
var _delta=0.
var _mode=""
var _cells=[]
var _active=""
var _path=[]
var _current=0
var _images=[]
var _variant=0
var _styles={}
var _colors=[]

func start(season,sky,reduced,mode):
	_season=season
	for code in PALETTES[_season]:_colors.append(Color(code))
	_sky=sky
	_mode=mode
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	size_flags_vertical=Control.SIZE_SHRINK_CENTER
	custom_minimum_size=Vector2(WIDTH,329) if mode=="map" else (Vector2(364,172) if mode=="price" else Vector2(200,84))
	set_process(not reduced and mode!="price")

func inspect(s,center,active,images,select):
	_active=active
	for y in 5:
		for x in 8:
			var key="%d,%d"%[center.x+x-3,center.y+y-2]
			var p=s.plots.get(key)
			var where=Vector2(8,80)+Vector2(x,y)*STEP
			var square=Rect2(where,STEP)
			if not p:
				_cells.append([square,key,null,false])
				continue
			var loam=p.get("loam",{})
			_cells.append([square,key,images.get(p.id),p.wet>0,p.growth,loam.get("rich",60),loam.get("bee",false),loam.get("straw",false)])
			var b=Button.new()
			b.flat=true
			b.focus_mode=Control.FOCUS_NONE
			b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
			for state in ["normal","hover","pressed","focus"]:b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
			b.pressed.connect(select.bind(key),CONNECT_DEFERRED)
			b.position=where
			b.size=STEP
			add_child(b)

func forecast(path,current):
	_path=path
	_current=current

func herbs(images,view:=0):
	_images=images
	_variant=view

func _process(dt):
	_delta+=dt
	if _delta<.065:return
	_time+=_delta
	_delta=0.
	queue_redraw()

func _line(a,b,c,w:=1.6):
	draw_line(a,b,c,w,true)

func _dot(q,r,c):
	draw_circle(q,r,c,true,-1,true)

func _poly(points,c):
	draw_colored_polygon(PackedVector2Array(points),c)

func _edge(points,c,w:=1.6):
	draw_polyline(PackedVector2Array(points),c,w,true)

func _box(r,col,rounding=7):
	if not _styles.has(col):
		var shade=StyleBoxFlat.new()
		shade.bg_color=col
		shade.set_corner_radius_all(rounding)
		_styles[col]=shade
	draw_style_box(_styles[col],r)

func _text(q,value,color,sz=17,width=56):
	draw_string(FONT,q,str(value),HORIZONTAL_ALIGNMENT_CENTER,width,sz,color)

func _grove(q,hue,top,scale):
	var p=q
	_line(p,p-Vector2(0,10*scale),Color("72452d"),3.5*scale)
	for k in 3:
		p=q-Vector2(0,(8+4*k)*scale)
		var r=Vector2(8-1.4*k,10)*scale
		_poly([p-Vector2(r.x,0),p-Vector2(0,r.y),p+Vector2(r.x,0)],hue)
		_poly([p-Vector2(r.x,0),p-Vector2(0,r.y),p-Vector2(0,-1)],top)

func _mill(q,spin):
	var dark=Color("713b28")
	var red=Color("cb5531")
	var pale=Color("fff0bf")
	var p=q-Vector2(0,32)
	_poly([p-Vector2(12,0),q+Vector2(-16,0),q+Vector2(17,0),p+Vector2(11,0)],dark)
	_poly([p-Vector2(8,0),q+Vector2(-13,-1),q+Vector2(13,-1),p+Vector2(9,0)],Color("e69758"))
	_poly([p-Vector2(8,0),q+Vector2(-13,-1),q+Vector2(0,-1),p+Vector2(3,0)],pale)
	draw_rect(Rect2(q-Vector2(4,11),Vector2(9,11)),dark)
	_dot(q-Vector2(0,11),4.5,dark)
	_poly([p-Vector2(17,0),p-Vector2(0,17),p+Vector2(17,0)],dark)
	_poly([p-Vector2(13,2),p-Vector2(0,15),p+Vector2(12,-2)],red)
	for i in 4:
		var r=Vector2.from_angle(PI*.5*i+.56+spin)
		var side=r.orthogonal()
		var tip=p+r*31.
		_line(p,tip,dark,2.8)
		_poly([p+r*9,tip,tip+side*8,p+r*10+side*4],dark)
		_poly([p+r*11+side,tip-r+side,tip-r+side*6,p+r*11+side*3],pale)
		_line(tip-r*5+side,tip-r*5+side*5,red,1.6)
	_dot(p,4,dark)
	_dot(p,2.35,GOLD)

func _cottage(q):
	var roof=Color("2e6575")
	var blue=Color("569599")
	var oak=Color("84452e")
	var plaster=Color("ffe3a8")
	for i in 4:
		var t=fmod(_time*.31+i*.25,1.)
		_dot(q+Vector2(-20.+t*14,-39-t*31),2+6*t,Color(CHALK,.86-.7*t))
	draw_rect(Rect2(q+Vector2(-33,-24),Vector2(58,26)),oak)
	draw_rect(Rect2(q+Vector2(-31,-22),Vector2(54,23)),plaster)
	draw_rect(Rect2(q+Vector2(-24,-42),Vector2(8,16)),oak)
	_poly([q+Vector2(-39,-20),q+Vector2(-26,-37),q+Vector2(18,-37),q+Vector2(31,-20)],roof)
	_poly([q+Vector2(-35,-25),q+Vector2(-25,-36),q+Vector2(18,-36),q+Vector2(26,-25)],blue)
	for i in 4:
		var p=q+Vector2(-24+11*i,-34)
		_line(p,p+Vector2(-10,11),Color("8ec3bb"))
	_poly([q+Vector2(-7,-21),q+Vector2(10,-37),q+Vector2(26,-20)],plaster)
	_edge([q+Vector2(-7,-20),q+Vector2(10,-38),q+Vector2(29,-19)],oak,3.)
	_dot(q+Vector2(10,-26),4,roof)
	draw_rect(Rect2(q+Vector2(5,-15),Vector2(10,17)),oak)
	for x in [-24,-9]:
		draw_rect(Rect2(q+Vector2(x,-15),Vector2(9,10)),roof)
		draw_rect(Rect2(q+Vector2(x+1,-14),Vector2(7,8)),Color("ffc867"))
		_line(q+Vector2(x+4,-15),q+Vector2(x+4,-5),plaster)
	var pole=q+Vector2(57,-23)
	_line(pole,pole+Vector2(0,24),oak,2.)
	_line(q+Vector2(21,-19),pole,oak)
	for i in 3:
		var p=q+Vector2(24+i*10,-18-i)
		var loose=p+Vector2(1.8*sin(_time+i),10)
		_poly([p,p+Vector2(7,0),loose+Vector2(7,0),loose],[Color("f58463"),CHALK,Color("79dfd7")][i])

func _river(w):
	var river=Color("368da0")
	var water=Color("6bd4cd")
	_poly([Vector2(w*.58,61),Vector2(w,61),Vector2(w,100),Vector2(w*.23,100)],river)
	_poly([Vector2(w*.59,63),Vector2(w,63),Vector2(w,97),Vector2(w*.38,97)],water)
	for i in 12:
		var a=Vector2(w*(.64+i%3*.12)+sin(i+_time)*4,65+i*17%27)
		_line(a,a+Vector2(10,0),CHALK,1.4)
	var q=Vector2(w*.72,72+sin(_time*1.35))
	_line(q,q+Vector2(0,-47),Color("5e3f35"),2.)
	_poly([q+Vector2(-3,-9),q+Vector2(-3,-43),q+Vector2(-23,-8)],CHALK)
	_poly([q+Vector2(2,-8),q+Vector2(2,-38),q+Vector2(21,-8)],Color("ffbf47"))
	_poly([q+Vector2(-26,-5),q+Vector2(24,-5),q+Vector2(17,3),q+Vector2(-17,3)],INK)
	_line(q+Vector2(-24,-4),q+Vector2(22,-4),Color("e6663c"),3.)
	_poly([q+Vector2(0,-47),q+Vector2(16,-42),q+Vector2(0,-39)],Color("e65430"))

func _basket(w):
	if not _images:return
	var p=Vector2(w*.36,87)
	var r=20.+_images.size()*7
	var oak=Color("88402a")
	draw_arc(p-Vector2(0,11),r,PI,TAU,30,oak,6,true)
	draw_arc(p-Vector2(0,11),r,PI,TAU,30,GOLD,2,true)
	for i in _images.size():
		var q=p+Vector2((i-(_images.size()-1)*.5)*26,-25.-i%2*8.)
		var d=38. if _images.size()==1 else 29.
		draw_texture_rect(_images[i],Rect2(q-Vector2(d,d),Vector2(2*d,2*d)),false)
	_poly([p+Vector2(-r,-13),p+Vector2(r,-13),p+Vector2(r-6,4),p+Vector2(6-r,4)],oak)
	for j in 3:_line(p+Vector2(5-r+j*2,-10+j*5),p+Vector2(r-5-j*2,-10+j*5),Color("e59d43"),3.)
	for j in 5:
		var x=r*(j-2)*.33
		_line(p+Vector2(x,-12),p+Vector2(x*.9,2),GOLD,2.)
	_line(p+Vector2(-r-2,-13),p+Vector2(r+2,-13),Color("8c492a"),4.)

func _horizon(w):
	var c=_colors
	for row in 40:
		draw_rect(Rect2(0,row*2,w,2),c[0].lerp(c[1],minf(row/31.,1.)))
	var sun=Vector2(w*[.21,.59,.48][_variant],34)
	_dot(sun,26,Color(CHALK,.25))
	_dot(sun,19,Color("ffcf56"))
	_dot(sun-Vector2(1.4,1.8),18,Color("fff9af"))
	for i in 7:
		var p=Vector2(fposmod(i*151.+_time*3.,w+80.)-40,11.+i*17%28)
		var cream=Color(CHALK,.7)
		for j in 4:_dot(p+Vector2(j*9,4-sin(j)*5),5+2*sin(j),cream)
		_line(p-Vector2(9,-6),p+Vector2(40,6),cream,2.)
	for row in 3:
		var ridge=[Vector2(0,98)]
		for i in 52:
			var x=i*w/51.
			var y=43+row*14+sin(x*.026+row*6.)*8.+cos(x*.064+row*.84)*4.
			ridge.append(Vector2(x,y))
		ridge.append(Vector2(w,98))
		_poly(ridge,c[2+row])
	for i in 26:
		var x=fmod(i*67.799,w)
		_grove(Vector2(x,69.+6*sin(i)),c[4],c[3],.58+(i%6)*.09)
	if not _variant:
		for i in 2:
			var q=Vector2(w*.52+i*27,75-i*3)
			draw_rect(Rect2(q-Vector2(12,16),Vector2(25,18)),Color("f5c580"))
			draw_rect(Rect2(q-Vector2(4,11),Vector2(7,13)),Color("7c442f"))
			_poly([q-Vector2(16,14),q-Vector2(2,26),q+Vector2(15,-15)],Color("c64827"))
		_mill(Vector2(w*.73,78),_time*.5)
	elif _variant==1:_cottage(Vector2(w*.675,77))
	draw_rect(Rect2(0,77,w,380),c[5])
	for i in 12:
		var x=i*w/10.
		_poly([Vector2(x,77),Vector2(x+w*.03,77),Vector2(x*1.3-w*.1,98),Vector2(x*1.3-w*.14,98)],c[6])
	for i in 28:
		var p=Vector2(fmod(i*109.,w),83.+3*sin(i*6.))
		_dot(p,2.1,Color("fcff9f"))
		_dot(p+Vector2(5,1),1.8,Color("ff724e"))
	if _variant==2:_river(w)
	for side in [0,1]:
		for i in 4:_grove(Vector2(12+19*i if not side else w-12-i*14,88-i*2),c[4],c[3],1.79-i*.28)
	if _sky in ["rain","snow"]:
		draw_rect(Rect2(0,0,w,83),Color("2b50603d"))
		for i in 42:
			var q=Vector2(fposmod(i*127.5-_time*5,w),fposmod(i*31.+_time*(31 if _sky=="rain" else 16),82))
			if _sky=="snow":_dot(q,1.6,CHALK)
			else:_line(q,q+Vector2(-3,6),Color(CHALK,.59),1.1)
	for i in 3:
		var q=Vector2(w*.38+i*11,22.+4.*sin(i*5.+_time))
		_edge([q-Vector2(4,2),q,q+Vector2(4,-3)],c[4],1.6)

func _bee(q):
	var p=q+Vector2(2*cos(_time*1.8+q.x),2*sin(_time*2.+q.y))
	_dot(p-Vector2(1,4),3.2,CHALK)
	_dot(p+Vector2(4,-4),3.,CHALK)
	_line(p-Vector2(3,0),p+Vector2(3,0),INK,8)
	_dot(p-Vector2(3,0),4,INK)
	_dot(p+Vector2(3,0),4,INK)
	_line(p-Vector2(3,0),p+Vector2(3,0),Color("ffb635"),5.3)
	_line(p,p+Vector2(-1,-2),INK,2.3)

func _garden():
	var c=_colors
	draw_rect(Rect2(0,78,WIDTH,260),c[5])
	for i in 245:
		var p=Vector2(i*271%WIDTH,78+(i*173+i*i*19)%260)
		_line(p,p+Vector2(-1,-3),c[6] if i%2 else c[3],1.75)
	for i in _cells.size():
		var info=_cells[i]
		var r=info[0]
		var p=r.get_center()
		if info.size()==4:
			if i%3==0:_grove(p+Vector2(0,10),c[4],c[3],1.)
			else:
				_dot(p,2.7,CHALK)
				_dot(p+Vector2(5,6),2.3,Color("fc8443"))
			continue
		var earth=Color("7d4f3a") if info[3] else Color("b96f42")
		_box(r.grow(-1),Color("643822"))
		_box(r.grow_individual(-2,-2,-2,-5),earth)
		for j in 4:
			var start=r.position+Vector2(6,8+9*j)
			_line(start,start+Vector2(44,0),earth.lightened(.14),2.)
		if info[7]:
			for j in 4:
				var sliver=r.position+Vector2(6+j*11,7+j%2*5)
				_line(sliver,sliver+Vector2(9,4),GOLD,2.5)
		if info[2]:
			var radius=25. if info[4]>=1. else 13.+8*info[4]
			var half=Vector2.ONE*radius
			draw_texture_rect(info[2],Rect2(p-half-Vector2(0,3),2*half),false)
			if info[4]<1.:
				_line(p+Vector2(-15,12),p+Vector2(15,12),INK,4)
				_line(p+Vector2(-15,12),p+Vector2(-15+30*info[4],12),MINT,3)
		var grade=Color("f06f45") if info[5]<30 else (MINT if info[5]>=80 else Color("fed773"))
		for j in 5:
			var pos=p+Vector2(-16+j*7,18)
			_line(pos,pos+Vector2(5,0),grade if info[5]>20*j else Color("482a23"),2.8)
		if info[3]:_dot(p+Vector2(-21,-14),3.,Color("6fdefd"))
		if info[6]:_bee(p+Vector2(17,-10))
		if info[1]==_active:
			draw_rect(r.grow(-1),Color("ffec7e"),false,3.5,true)
			for x in [-1,1]:
				for y in [-1,1]:_dot(p+Vector2(x*27,y*22),3,Color("fff6cb"))

func _graph():
	var w=size.x
	draw_rect(Rect2(0,0,w,172),Color("214547"))
	for j in 4:_line(Vector2(16,38+j*31),Vector2(w-16,38+j*31),Color("386263"),1.)
	var points=[]
	var low=_path.min()
	var span=maxi(_path.max()-low,3)
	for i in 4:
		var y=121.-(_path[i]-low)*78./span
		var p=Vector2(42.+(w-84.)*i/3.,y)
		points.append(p)
		var now=i==_current
		if now:_box(Rect2(p.x-31,7,62,149),Color("efab3530"))
		_text(Vector2(p.x-33,161),["夜市","早市","午市","晚市"][i],GOLD if now else MINT,16,66)
	for i in 3:
		var start=points[i]
		var end=points[i+1]
		_poly([start,end,Vector2(end.x,137),Vector2(start.x,137)],Color("80e4d332"))
		_line(start,end,MINT,3.)
	for i in 4:
		var p=points[i]
		var ink=GOLD if i==_current else CHALK
		_dot(p,7.,INK)
		_dot(p,5.,ink)
		_text(p-Vector2(35,11),_path[i],ink,19,70)

func _draw():
	match _mode:
		"price":_graph()
		"map":
			draw_set_transform(Vector2(0,-10))
			_horizon(WIDTH)
			draw_set_transform(Vector2.ZERO)
			_garden()
		_:
			draw_set_transform(Vector2(0,-9))
			_horizon(size.x)
			_basket(size.x)
			_bee(Vector2(size.x*.23,52))
