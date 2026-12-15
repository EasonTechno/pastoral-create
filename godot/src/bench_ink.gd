extends Control
## Drawing primitives shared by the watchmaker's bench, plans and instruments.
## All parts use the same 64-unit engraving, at any UI or board zoom level.

const FACE = preload("res://assets/Valley.otf")
const INK = Color("0b232a")
const NIGHT = Color("102e36")
const TILE = Color("22505a")
const SEA = Color("226f69")
const JADE = Color("36a490")
const LIGHT = Color("99f2c5")
const PAPER = Color("f8e3b5")
const IVORY = Color("fff5d3")
const SUN = Color("ffdc84")
const GOLD = Color("e7a84d")
const BRONZE = Color("a85a32")
const RUBY = Color("d15036")
const BROWN = Color("563328")
const QUIET = Color("805333")
const FAINT = Color("a1c6bc")
const VEC = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
const DIR = ["→", "↓", "←", "↑"]

var _paints = {}
var _gears = {}

func box(r: Rect2, fill: Color, border := INK, radius := 8, weight := 2):
	var key = [fill, border, radius, weight]
	if not _paints.has(key):
		var st = StyleBoxFlat.new()
		st.bg_color = fill
		st.border_color = border
		st.set_border_width_all(weight)
		st.set_corner_radius_all(radius)
		st.corner_detail = 6
		_paints[key] = st
	draw_style_box(_paints[key], r)

func text_at(r: Rect2, s: String, px := 18, col := PAPER, align := HORIZONTAL_ALIGNMENT_CENTER):
	if s.is_empty(): return
	var width = FACE.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if width > r.size.x:
		px = maxi(10, floori(px * r.size.x / width))
	var y = r.get_center().y - FACE.get_height(px)*0.5 + FACE.get_ascent(px)
	draw_string(FACE, Vector2(r.position.x, y).round(), s, align, floori(r.size.x), px, col)

func line(a: Vector2, b: Vector2, col: Color, thick := 2.0):
	draw_line(a, b, col, thick, true)

func disc(p: Vector2, r: float, col: Color):
	draw_circle(p, r, col, true, -1, true)

func ring(p: Vector2, r: float, col: Color, thick := 2.0):
	draw_arc(p, r, 0, TAU, maxi(16, mini(72, ceili(r*2.4))), col, thick, true)

func nail(p: Vector2, r := 5.0):
	disc(p+Vector2(0,1),r+1.2,INK)
	disc(p,r,GOLD)
	disc(p-Vector2(.4,.7),r*.8,SUN)
	var d = Vector2(.56,-.46)*r
	line(p-d,p+d,QUIET,maxf(1,r*.32))

func spark(p: Vector2, r: float, col: Color):
	var pts = PackedVector2Array()
	for i in 8:
		pts.append(p+Vector2.from_angle(i*PI/4)*(r if i%2==0 else r*.26))
	draw_colored_polygon(pts,col)

func gear(p: Vector2, r: float, teeth: int, angle: float, enamel := GOLD, inner := NIGHT):
	# Cache tooth contours, including the taper at each root.
	if not _gears.has(teeth):
		var pts = PackedVector2Array()
		for i in teeth:
			for edge in [Vector2(-.33,.83),Vector2(-.2,1),Vector2(.2,1),Vector2(.33,.83)]:
				pts.append(Vector2.from_angle((i+edge.x)*TAU/teeth)*edge.y)
		_gears[teeth] = pts
	var contour = Transform2D(angle,Vector2.ZERO).scaled(Vector2.ONE*r)
	contour.origin = p
	var pts: PackedVector2Array = contour * _gears[teeth]
	draw_colored_polygon(pts,enamel)
	pts.append(pts[0])
	draw_polyline(pts,BROWN,1.6,true)
	ring(p,r*.736,SUN,1.2)
	disc(p,r*.61,inner)
	for i in 5:
		var unit = Vector2.from_angle(angle+i*TAU/5)
		line(p,p+unit*r*.62,enamel,r*.16)
	disc(p,r*.28,BRONZE)
	disc(p,r*.2,SUN)
	disc(p,r*.085,INK)

func arrow(p: Vector2, axis: Vector2, col: Color, len := 7.0):
	var tip = p + axis*len*.55
	var end = p - axis*len*.55
	draw_colored_polygon(PackedVector2Array([tip,end+axis.orthogonal()*len*.71,end-axis.orthogonal()*len*.71]),col)

func _blade(a:Vector2,b:Vector2,w:float,tone:Color):
	line(a,b,INK,w+3)
	line(a,b,tone,w)
	var d = (b-a).normalized().orthogonal()*w*.28
	line(a+d,b+d,IVORY,1.6)

func _spool(p:Vector2,angle:float,enabled:bool):
	disc(p,11,INK)
	disc(p,8,SUN if enabled else RUBY)
	line(p,p+Vector2.from_angle(angle)*6,BROWN,2.5)

func _wheel(id: String, angle: float):
	disc(Vector2.ZERO,27,INK)
	disc(Vector2.ZERO,25,SEA if id=="water" else NIGHT)
	if id=="water":
		for i in 8:
			var d = Vector2.from_angle(angle+TAU*i/8)
			line(d*3,d*22,GOLD,3.2)
			_blade(d*20+d.orthogonal()*6,d*23-d.orthogonal()*5,5.,BRONZE)
		ring(Vector2.ZERO,15.5,SUN,2.6)
		for i in 3:
			var p = Vector2(i*13-19,23)
			draw_arc(p,6.5,0,PI,9,LIGHT,2.8,true)
	else:
		for i in 4:
			var d = Vector2.from_angle(angle+TAU*i/4)
			var n = d.orthogonal()
			draw_colored_polygon(PackedVector2Array([d*6,d*24,d*24-n*14,d*11-n*7]),IVORY)
			line(d*19-n*1,d*19-n*11,RUBY,4.)
			line(d*4,d*25,GOLD,2.8)
	nail(Vector2.ZERO,6)

func _furnace(id: String, angle: float):
	var p = Vector2(0,5)
	if id=="steam":
		box(Rect2(-8,-24,16,17),BRONZE,BROWN,3)
		box(Rect2(-12,-26,24,6),SUN,INK,2)
	disc(p,22,INK)
	disc(p,20,RUBY if id=="oven" else JADE)
	disc(p,15,BRONZE)
	disc(p,12,INK)
	if id=="oven":
		var pts = PackedVector2Array([Vector2(-8,9),Vector2(-7,0),Vector2(-4,4),Vector2(1,-6),Vector2(7,2),Vector2(7,9),Vector2(0,13)])
		draw_colored_polygon(pts,GOLD)
		disc(Vector2(sin(angle)*2,8),3.5,IVORY)
	else:
		disc(p,10,PAPER)
		line(p,p+Vector2.from_angle(-PI/2+sin(angle)*1.1)*9,RUBY,2.8)
		disc(p,2.5,INK)
	box(Rect2(-21,17,42,7),GOLD,INK,3)

func _tool(id:String,angle:float):
	line(Vector2(-14,18),Vector2(14,18),INK,10)
	for s in [-1,1]:
		disc(Vector2(15*s,18),8,INK)
		nail(Vector2(15*s,18),5)
	box(Rect2(-22,-12,44,26),SEA,INK,5)
	line(Vector2(-18,10),Vector2(18,10),LIGHT,2.6)
	if id=="pump":
		_blade(Vector2(0,0),Vector2(0,-20),7,GOLD)
		for s in [-1,1]:
			draw_arc(Vector2(s*11,-13),11,PI,TAU,10,LIGHT,3.6,true)
			disc(Vector2(s*22,-8+3*sin(angle)),2.6,IVORY)
	elif id=="reaper":
		for i in range(-2,3):
			var p = Vector2(i*8+sin(angle)*3,-17)
			arrow(p,Vector2.UP,SUN,12.)
		line(Vector2(-22,-10),Vector2(22,-10),BRONZE,3)
		nail(Vector2.ZERO,6)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(-18,-20),Vector2(18,-20),Vector2(5,-2),Vector2(-5,-2)]),SUN)
		for i in 4: disc(Vector2(-9+i*6,-18-(i%2)*3),4,JADE)
		disc(Vector2(0,3+2*sin(angle)),3,SUN)

func engraving(id: String, p: Vector2, diameter: float, angle := 0.0, dir := 0, active := true, pins := 85):
	# The coupling marks follow port rotation. Machinery stays upright.
	var rot = dir*PI/2 if id in ["shaft","elbow","reverse","speed","brake","clutch","drum","sensor"] else 0.
	draw_set_transform(p, rot, Vector2.ONE*diameter/64.)
	var o = Vector2.ZERO
	match id:
		"water","wind": _wheel(id,angle)
		"steam","oven": _furnace(id,angle)
		"large","small": gear(o,29 if id=="large" else 21,24 if id=="large" else 12,angle)
		"shaft","elbow","junction":
			var dirs = [0,2]
			if id=="elbow": dirs = [0,1]
			if id=="junction": dirs = [0,1,2,3]
			for d in dirs:
				_blade(o,VEC[d]*24.,10.,GOLD)
				line(VEC[d]*14.-VEC[d].orthogonal()*8.,VEC[d]*14.+VEC[d].orthogonal()*8.,BRONZE,5.0)
			_spool(o,angle,active)
		"spring":
			disc(o,25,INK)
			ring(o,24,BRONZE,3.)
			var pts = PackedVector2Array()
			for i in 80: pts.append(Vector2.from_angle(i*.239+angle)*(3.+i*.221))
			draw_polyline(pts,SUN,2.7,true)
			nail(o,4.)
		"sensor":
			# Glass eye and the copper vanes of an automatic governor.
			_blade(Vector2(-26,0),Vector2(26,0),8.,GOLD)
			for side in [-1,1]:
				_blade(Vector2(side*17,-10),Vector2(side*17,10),4.,BRONZE)
			disc(o,20,INK)
			ring(o,17,GOLD,3.2)
			disc(o,13,JADE if active else RUBY)
			var v = Vector2.from_angle(angle)
			disc(o,8,INK)
			disc(v*4.,3.,LIGHT if active else GOLD)
			disc(Vector2(-6,-6),3.,IVORY)
			for i in [-1,0,1]:
				var d = Vector2.from_angle(-PI/2+i*.48)
				line(d*21,d*27,SUN if active else BRONZE,2.8)
		"clutch":
			_blade(Vector2(-25,0),Vector2(-8,0),8.,GOLD)
			_blade(Vector2(7,0),Vector2(25,0),8.,GOLD)
			line(Vector2(-13,-14),Vector2(-13,14),BRONZE,7)
			line(Vector2(13,-14),Vector2(13,14),BRONZE,7)
			_blade(o,Vector2(9 if active else -9,-20),4.,SUN)
			disc(Vector2(9 if active else -9,-20),6,LIGHT if active else RUBY)
			_spool(o,angle,active)
		"reverse","speed","brake":
			var offset = -1. if id=="brake" else 1.
			gear(Vector2(-10*offset,3),17,12,angle)
			gear(Vector2(13*offset,-6),11,8,-angle*2,JADE)
			if id=="reverse":
				line(Vector2(-19,-19),Vector2(0,-19),IVORY,3)
				arrow(Vector2(-18,-19),Vector2.LEFT,IVORY)
				line(Vector2(0,19),Vector2(19,19),IVORY,3)
				arrow(Vector2(18,19),Vector2.RIGHT,IVORY)
		"drum":
			box(Rect2(-23,-17,46,34),BRONZE,INK,4)
			box(Rect2(-21,-14,42,13),GOLD,SUN,4,1)
			for i in 8:
				var p1 = Vector2(i%4*10-15,floori(i/4.)*13-7+sin(angle)*1.5)
				disc(p1,3.7,INK)
				if pins&(1<<i): disc(p1,2.8,IVORY)
			for s in [-1,1]: line(Vector2(s*23,-18),Vector2(s*23,18),SUN,4)
		"mill":
			disc(o,24,INK)
			disc(o,21,PAPER)
			for i in 8:
				var v = Vector2.from_angle(angle+i*TAU/8)
				line(v*7,v*17+v.orthogonal()*6,BRONZE,2.8)
			nail(o,5)
		"bell":
			var offset = Vector2(sin(angle)*4,0)
			disc(offset+Vector2(0,17),6,BRONZE)
			nail(offset+Vector2(0,-18),6.)
			disc(offset+Vector2(0,-2),17,INK)
			disc(offset+Vector2(0,-2),15,GOLD)
			draw_colored_polygon(PackedVector2Array([offset+Vector2(-15,-2),offset+Vector2(15,-2),offset+Vector2(22,14),offset+Vector2(-22,14)]),GOLD)
			_blade(offset+Vector2(-21,15),offset+Vector2(21,15),5.,SUN)
			draw_arc(offset,12,PI*.92,PI*1.31,11,IVORY,3.2,true)
		"press":
			box(Rect2(-17,-18,34,39),NIGHT,JADE,2,4)
			box(Rect2(-20,-23,40,10),BRONZE,INK,2)
			_blade(Vector2(0,-14),Vector2(0,sin(angle)*6),7.,SUN)
			box(Rect2(-11,sin(angle)*6-2,22,7),GOLD,INK,2)
			box(Rect2(-22,14,44,10),GOLD,INK,2)
		"traction":
			gear(o,22,12,angle,RUBY)
			ring(o,21,SUN,3.)
			_blade(Vector2(-22,23),Vector2(22,23),5.,GOLD)
			_blade(Vector2(0,0)+Vector2.from_angle(angle)*11.0,Vector2(-19+cos(angle)*4,0),4.,SUN)
		"saw":
			gear(o,25,16,angle,FAINT)
			box(Rect2(-23,3,46,14),BRONZE,BROWN,2)
			line(Vector2(-19,8),Vector2(18,8),GOLD,2.)
		"pump","sower","reaper": _tool(id,angle)
	draw_set_transform(Vector2.ZERO)
