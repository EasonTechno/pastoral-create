extends Control
## An illustrated pocket railway atlas. The fixed drawing is cached by the
## canvas. Only the little locomotive redraws as the route is previewed.
const FONT = preload("res://assets/Valley.otf")
const POS := {
	"s":Vector2(73,95), "g":Vector2(202,50), "m":Vector2(335,142),
	"b":Vector2(465,50), "a":Vector2(595,142), "f":Vector2(726,50), "y":Vector2(858,142),
}
const W := 930.0
const H := 216.0
const INK := Color("292d31")
const GILT := Color("edaf5e")
const PEARL := Color("fff0bd")
const FIR := Color("24494a")
const RUST := Color("b54434")
const PAPER := Color("ffe2a7")
const DUSK := Color("102e3b")
var rails : Array
var stops : Dictionary
var index : Dictionary
var built : Dictionary
var route : String
var selection : String
var selectable : String
var controls := {}

func setup(ui, parent, edges:Array, key:Dictionary, info:Dictionary, works:Dictionary, line:String, selected:String, next:String, choose:Callable) -> void:
	rails = edges
	stops = info
	index = key
	built = works
	route = "s"+line
	selection = selected
	selectable = next
	custom_minimum_size.y = H
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	parent.add_child(self)
	for letter in POS:
		var b = Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.flat = true
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.tooltip_text = stops[key[letter]].title
		for k in ["normal","focus","disabled","pressed","hover"]: b.add_theme_stylebox_override(k,StyleBoxEmpty.new())
		b.pressed.connect(choose.bind(letter),CONNECT_DEFERRED if ui.defer_buttons else 0)
		add_child(b)
		controls[letter] = b
	resized.connect(_fit_buttons)
	_fit_buttons()
	if route.length()>1:
		var loco = Locomotive.new()
		loco.mouse_filter = Control.MOUSE_FILTER_IGNORE
		loco.track = route
		add_child(loco)
		loco.set_process(not ui.reduced)

func _fit_buttons():
	for k in controls:
		var b = controls[k]
		b.size = Vector2(126*size.x/W,96)
		b.position = Vector2((POS[k].x-63)*size.x/W,POS[k].y-37)
	queue_redraw()

func _poly(points:Array,color:Color,stroke:Color=INK,w:float=1.9):
	var p = PackedVector2Array()
	for i in range(0,points.size(),2): p.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(p,color)
	if w>0:
		p.append(p[0])
		draw_polyline(p,stroke,w,true)

func _tile(x,y,w,h,bg:Color,edge:Color=INK,trim:float=1.7):
	var r = Rect2(x,y,w,h)
	draw_rect(r,bg)
	if trim>0: draw_rect(r,edge,false,trim,true)

func _seal(x,y,r,bg:Color,edge:Color=INK,t:float=1.8):
	draw_circle(Vector2(x,y),r,bg,true,-1,true)
	if t>0: draw_circle(Vector2(x,y),r,edge,false,t,true)

func _line(x,y,xx,yy,ink,w=1.4):
	draw_line(Vector2(x,y),Vector2(xx,yy),ink,w,true)

func _paper():
	_tile(0,0,W,H,Color("c8c790"),INK,0)
	for x in range(-60,1000,50):
		var dy = (absi(x*13)%73)*.64
		_poly([x,34+dy,x+54,-29,x+118,28+dy],Color("b5b780"),INK,0)
		_poly([x,209,x+52,183-dy,x+117,221],Color("b1b779"),INK,0)
	for i in 105:
		var p = Vector2((i*67+4)%928,(i*i*7+4)%216)
		draw_line(p,p+Vector2(3+i%23,0),Color("84673a28"),1.3,true)
	# Inked bend of the river, with hatch marks and flecks of reflected sky.
	var riv = PackedVector2Array()
	for x in range(-20,990,5):
		var y = 108+sin(x*.026)*41+sin(x*.009)*22
		riv.append(Vector2(x,y))
	for r in [[41,Color("958964")],[38,PAPER],[29,Color("548482")],[25,Color("79b8ab")]]:
		draw_polyline(riv,r[1],r[0],true)
	for i in range(0,riv.size(),3):
		var p = riv[i]+Vector2(0,(i*17)%18-9)
		draw_line(p,p+Vector2(5+i%10,0),Color("f5efd581"),1.5,true)
	for i in range(24):
		var x = (i*77+19)%int(W)
		var y = 186+(i*31)%19 if i%2==0 else 10+(i*47)%21
		for j in 3:
			var h = (i+j*5)%7+8
			var px = x+j*7
			_line(px,y-4,px,y+1,Color("665238"))
			_poly([px-5,y-3,px,y-h-4,px+5,y-3],Color("537d5b") if j%2==0 else Color("7b975e"),FIR,0.85)
	# Double engraved border and corner rivets.
	_tile(3,3,W-6,H-6,Color.TRANSPARENT,Color("756541"),1.2)
	draw_rect(Rect2(6,6,W-12,H-12),Color("fff0bb96"),false,1)
	for x in [7,W-7]:
		for y in [7,H-7]:
			_seal(x,y,4.2,GILT,FIR,1.5)
			_line(x-1.6,y+1.6,x+1.6,y-1.6,FIR)

func _track(link:String, lit:bool):
	var a = POS[link[0]]
	var b = POS[link[1]]
	var complete = built.has(index[link[0]]) and built.has(index[link[1]])
	if not complete:
		draw_dashed_line(a,b,Color("705c4599"),2.7,5,true,true)
		return
	var v = a.direction_to(b)
	var n = v.orthogonal()
	draw_line(a,b,Color("533f33") if not lit else Color("873525"),9,true)
	for i in range(32,int(a.distance_to(b))-22,8):
		var p = a+v*i
		draw_line(p-n*5,p+n*5,Color("594839") if not lit else Color("9e452e"),2.3,true)
	for side in [-1,1]:
		draw_line(a+side*n*2.35,b+side*n*2.35,GILT if not lit else PEARL,1.35,true)
	if lit: draw_line(a,b,Color("f27538"),3.3,true)

func _mill():
	_poly([-17,21,-9,-18,9,-18,17,21],PAPER)
	_tile(-7,8,14,13,FIR)
	_poly([-16,-9,0,-28,16,-9],RUST)
	for i in 4:
		var v = Vector2.from_angle(i*PI*.5-.57)
		var o = Vector2(0,-8)
		var n = v.orthogonal()
		var pts = PackedVector2Array([o+4*v,o+13*v+5*n,o+27*v+6*n,o+27*v,o+4*v])
		draw_colored_polygon(pts,PEARL)
		draw_polyline(pts,INK,1.8,true)
		draw_line(o,o+27*v,INK,1.6,true)
		draw_line(o+20*v,o+20*v+5*n,Color("ca7f4d"),1.2,true)
	_seal(0,-8,5,GILT)

func _shop(baker:bool):
	_tile(-23,-5,46,25,PAPER)
	_tile(-6,3,12,17,FIR)
	for x in [-17,10]:
		_tile(x,4,8,9,Color("66b4a9"))
		_line(x+4,5,x+4,12,PEARL)
		_line(x+1,8,x+7,8,PEARL)
	if baker: _tile(10,-25,7,16,Color("da8241"))
	_poly([-29,0,-18,-16,18,-16,29,0],RUST)
	_line(-17,-13,17,-13,Color("ec8c51"),2)
	if baker:
		for i in 7:
			_tile(-28+i*8,-3,8,7,RUST if i%2==0 else PEARL,INK,.85)
		_seal(0,-15,10,GILT)
		for x in [-4,0,4]: _line(x-2,-13,x+1,-18,PEARL,1.7)
	else:
		_tile(-11,-21,22,21,Color("d18b4c"))
		_poly([-13,-19,0,-29,13,-19],FIR)
		_seal(0,-10,7,PEARL)
		_line(0,-10,0,-15,INK)
		_line(0,-10,4,-8,INK)

func _picture(k:String):
	match k:
		"s","b": _shop(k=="b")
		"m": _mill()
		"g":
			_poly([-24,18,-24,-4,-15,-17,0,-21,15,-17,24,-4,24,18],Color("5cb3ac"))
			_poly([-24,-5,-15,-17,0,-21,15,-17,24,-5],Color("abe5c8"))
			for n in [-1,1]:
				_line(n*13,18,n*13,-4,FIR,2)
				_line(n*13,-4,n*7,-19,FIR,1.8)
			_line(0,-20,0,16,FIR,1.8)
			for n in 5:
				var x = n*9-18
				_seal(x,11,6,Color("3f7857"))
				_seal(x,6-n%3*3,4,PEARL if n%2 else GILT,INK,1.2)
			_tile(-25,15,50,5,Color("c47944"))
			_seal(0,-23,3,GILT)
		"a":
			for x in [-15,15]: _tile(x-3,-16,6,35,Color("c78541"))
			_line(-18,19,15,-13,INK,4)
			_line(18,19,-15,-13,INK,4)
			_poly([-24,-13,-14,-23,14,-23,24,-13],RUST)
			_seal(0,-11,10,GILT)
			_seal(0,-11,4,DUSK)
			_poly([-19,6,-9,-1,9,-1,19,6],Color("92b9a7"))
			_poly([-23,4,23,4,17,16,-17,16],FIR)
			_line(-18,7,18,7,GILT,2)
			for x in [-12,12]: _seal(x,17,4,GILT)
		"f":
			for x in [-19,-5]:
				_tile(x,-23,8,34,Color("c37746"))
				_tile(x-2,-24,12,5,Color("7a4930"))
				_tile(x,-13,8,5,PAPER)
			_poly([-24,20,-24,1,-9,-8,-9,1,7,-8,7,1,23,-8,23,20],RUST)
			_tile(-16,6,20,14,INK)
			_poly([-13,18,-8,7,-5,12,-3,10,1,18],GILT,INK,1.1)
			_seal(14,5,9,GILT)
			_seal(14,5,4,INK)
		"y":
			_seal(0,-3,19,Color("337078"))
			draw_arc(Vector2(0,-3),15,3.6,4.8,10,Color("8aded5"),2.6,true)
			_tile(-18,0,36,21,PAPER)
			_tile(-23,-2,46,6,GILT)
			for x in [-12,-2,8]: _tile(x,8,5,8,FIR)
			_poly([0,-11,23,-26,29,-17,4,-5],GILT)
			_poly([18,-24,23,-27,30,-17,25,-14],FIR)
			_seal(1,-8,5,GILT)

func _draw():
	draw_set_transform(Vector2.ZERO,0,Vector2(size.x/W,1))
	_paper()
	for link in rails: _track(link,false)
	for i in range(1,route.length()): _track(route.substr(i-1,2),true)
	for k in POS:
		var hot = selection==k or (route.length()>1 and k in route)
		var ready = k in selectable
		var done = built.has(index[k])
		draw_set_transform(Vector2(POS[k].x*size.x/W,POS[k].y))
		_seal(0,3,33,Color("6b543474"),INK,0)
		_seal(0,0,33,Color("fff5c7") if hot else (Color("fff0c0") if done else Color("dbc59a")),Color("993823") if hot else FIR,3)
		_seal(0,0,30,Color.TRANSPARENT,GILT if hot else Color("a28455"),1.2)
		_picture(k)
		if not done and not hot: _seal(0,0,31,Color("efd6b660"),INK,0)
		if ready or (done and not hot):
			_seal(25,-21,9,GILT if ready else FIR)
			if ready:
				_line(20,-21,30,-21,INK,2)
				_line(25,-26,25,-16,INK,2)
			else:
				_line(20,-21,24,-17,PEARL,2)
				_line(24,-17,30,-24,PEARL,2)
		var text = stops[index[k]].title
		var w = 17*text.length()*.5+12
		var color = Color("a63826") if hot else (FIR if done else Color("766245"))
		_poly([-w-4,41,-w,30,w,30,w+4,41,w,55,-w,55],color,INK,1.5)
		draw_string(FONT,Vector2(-w,50),text,HORIZONTAL_ALIGNMENT_CENTER,w*2,17,PEARL)

class Locomotive:
	extends Control
	var track := ""
	var elapsed := 0.0
	var delay := 0.0
	func _process(delta):
		elapsed += delta
		delay += delta
		if delay>.042:
			delay = 0.
			queue_redraw()
	func _draw():
		var n = track.length()-1
		var phase = fmod(elapsed*.72+.5,n)
		var i = int(phase)
		var a = POS[track[i]]
		var b = POS[track[i+1]]
		var p = a.lerp(b,lerpf(.32,.68,phase-i))
		p.x *= get_parent().size.x/W
		draw_set_transform(p,a.angle_to_point(b))
		draw_rect(Rect2(-13,-9,24,12),INK)
		draw_rect(Rect2(-11,-7,20,8),RUST)
		draw_rect(Rect2(-11,-12,10,14),INK)
		draw_rect(Rect2(-9,-10,6,6),PEARL)
		draw_rect(Rect2(4,-12,5,6),INK)
		draw_rect(Rect2(2,-13,9,3),GILT)
		for x in [-7,5]:
			draw_circle(Vector2(x,3),4,INK)
			draw_circle(Vector2(x,3),2,GILT)
		for j in 3:
			var t = fmod(elapsed+j/3.,1.)
			draw_circle(Vector2(6-t*15,-15-t*10),1.6+t*4,Color(1,.94,.75,1-t),true,-1,true)
