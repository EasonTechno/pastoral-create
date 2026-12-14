extends "res://src/bench_ink.gd"
## A clipped, zoomable drafting table. Motion is visual interpolation only.
## Every preview lives here, edits only happen in the farm command dispatcher.

var bench
var w: int
var h: int
var zoom := 1.0
var pan := Vector2.ZERO
var origin := Vector2.ZERO
var pitch := 50.
const OUT = Vector2i(-1,-1)

func setup(parent):
	bench = parent
	w = parent.cw.W
	h = parent.cw.H
	show_behind_parent = true
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(self)

func layout(r: Rect2):
	position = r.position
	size = r.size
	_reframe()

func _reframe():
	pitch = minf((size.x-52.)/w,(size.y-60.)/h)*zoom
	var space = Vector2(w,h)*pitch
	var limits = ((space-size)*.5+Vector2(26,30)).max(Vector2.ZERO)
	pan = pan.clamp(-limits,limits)
	origin = (size-space)*.5+pan

func reset_view():
	zoom = 1.
	pan = Vector2.ZERO
	_reframe()

func navigate(from: Vector2, to: Vector2, factor: float):
	var old = zoom
	zoom = clampf(zoom*factor,1.,3.4)
	var center = position+size*.5
	pan = to-center-(from-center-pan)*(zoom/old)
	_reframe()
	queue_redraw()

func cell(p: Vector2) -> Vector2i:
	var address = Vector2i(((p-position-origin)/pitch).floor())
	if not get_rect().has_point(p) or not Rect2i(0,0,w,h).has_point(address): return OUT
	return address

func center(pt: Vector2i):
	return origin+(Vector2(pt)+Vector2(.5,.5))*pitch

func _frame():
	# Light registration lines, compass rose and punched brass corners.
	draw_rect(Rect2(Vector2.ZERO,size),NIGHT)
	for pt in [Vector2.ZERO,size]:
		for r in [68.,76.,142.,168.]:
			ring(pt,r,Color("aab78817"),1.3)
		for i in range(0,48):
			var u = Vector2.from_angle(i*TAU/48)
			line(pt+u*(134. if i%3 else 126.),pt+u*141.,Color("aab78832"),1.5)
	var r = Rect2(origin,Vector2(w,h)*pitch)
	box(r.grow(5),Color("19434a"),Color("5d8877"),8,1)
	for x in range(w+1):
		var p = origin+Vector2(x*pitch,0)
		line(p,p+Vector2(0,r.size.y),Color("6ca99849"),1.)
		if x<w:
			text_at(Rect2(p.x,p.y-26,pitch,22),"%02d"%(x+1),14,FAINT)
			line(p+Vector2(0,r.size.y+7),p+Vector2(0,r.size.y+13),FAINT,1.)
	for y in range(h+1):
		var p = origin+Vector2(0,y*pitch)
		line(p,p+Vector2(r.size.x,0),Color("6ca99849"),1.)
		if y<h: text_at(Rect2(p.x-23,p.y,18,pitch),String.chr(65+y),14,FAINT)
		for x in range(w+1):
			var q = p + Vector2(x*pitch,0)
			disc(q,1.8,Color("75a498"))
	for x in [0.,r.size.x]:
		for y in [0.,r.size.y]: nail(origin+Vector2(x,y),4.)

func _draw():
	if not bench or not bench.c: return
	_frame()
	if bench.welcome():
		_plan()
		return
	var table = bench.c.cells
	var report = bench.report
	var view = Rect2(Vector2.ZERO,size).grow(pitch)
	var visible_cells = []
	for k in table:
		var t = table[k]
		var xy = bench.xy(k)
		var p = center(xy)
		if not view.has_point(p): continue
		visible_cells.append(k)
		var m = report.get(k,{})
		var motion = absf(m.get("rpm",0.))>.01 and bench.c.running
		var fault = bench.blocked(m)
		if k==bench.focus or fault:
			var r = Rect2(p-Vector2.ONE*pitch*.493,Vector2.ONE*pitch*.986)
			box(r,Color("275f5b") if not fault else Color("6c3831"),SUN if k==bench.focus else RUBY,7,2)
		var connected = m.get("connected",[])
		for d in bench.cw.ports(t):
			var unit = VEC[d]
			var linked = d in connected
			var q = p+unit*pitch*(.51 if linked else .44)
			var rod = GOLD if linked else Color("829788")
			if motion and linked: rod = LIGHT
			line(p,q,INK,pitch*.177)
			line(p,q,rod,pitch*.11)
			if linked: continue
			line(q-unit.orthogonal()*pitch*.09,q+unit.orthogonal()*pitch*.09,INK,pitch*.075)
			line(q-unit.orthogonal()*pitch*.078,q+unit.orthogonal()*pitch*.078,SUN,pitch*.037)
	for k in visible_cells:
		var t = table[k]
		var m = report.get(k,{})
		var p = center(bench.xy(k))
		var angle = bench.angles.get(k,0.)
		disc(p+Vector2.DOWN*pitch*.067,pitch*.365,Color("081f2877"))
		engraving(t.id,p,pitch,angle,int(t.dir),m.get("open",true) if t.id=="sensor" else t.get("engaged",true),int(t.get("pins",85)))
		if bench.blocked(m):
			disc(p+Vector2(.33,-.33)*pitch,9.,RUBY)
			text_at(Rect2(p+Vector2(.33,-.33)*pitch-Vector2(9,10),Vector2(18,20)),"!",16,IVORY)
		elif t.id=="spring" or m.get("progress",0.)>0.:
			var progress = m.get("charge",0.) if t.id=="spring" else m.progress
			draw_arc(p,pitch*.437,-PI/2.,-PI/2.+TAU*progress,22,LIGHT,2.5,true)
		if t.id in ["drum","speed","brake","reverse","traction"] or t.id in bench.cw.DRIVE or bench.cw.PARTS[t.id].group==3:
			arrow(p+VEC[int(t.dir)]*pitch*.4,VEC[int(t.dir)],INK,pitch*.22)
			arrow(p+VEC[int(t.dir)]*pitch*.4,VEC[int(t.dir)],IVORY,pitch*.15)
		if k==bench.focus:
			for i in 4: spark(p+Vector2.from_angle(i*PI*.5+PI*.25)*pitch*.63,5.,IVORY)
		if t.id=="drum" and m.has("step"):
			for i in 8:
				disc(p+Vector2((i-3.5)*.096,.403)*pitch,pitch*(.048 if i==m.step else .028),SUN if i==m.step else INK)
	_preview()

func _plan():
	# A ghost of the actual playable design, never a free-running machine.
	var r = Rect2(origin,Vector2(w,h)*pitch)
	var title = Rect2(r.get_center().x-122,r.position.y+7,244,33)
	box(title,INK,Color("4a7c70"),16,1)
	text_at(title,"桥叔的手稿   /   %s"%bench.DEMOS[bench.demo],17,SUN)
	var cells = bench.cw.demo(bench.demo)
	var bounds = bench.bounds(cells)
	var step = minf((r.size.x-40)/bounds.size.x,(r.size.y-110)/bounds.size.y)
	step = minf(100.,step)
	var start = r.get_center()-Vector2(bounds.size-Vector2i.ONE)*step*.5-Vector2(bounds.position)*step
	for k in cells:
		var piece = cells[k]
		var p = start + Vector2(bench.xy(k))*step
		for d in bench.cw.ports(piece):
			line(p,p+VEC[d]*step*.505,INK,step*.19)
			line(p,p+VEC[d]*step*.505,GOLD,step*.115)
	for k in cells:
		var piece = cells[k]
		var p = start + Vector2(bench.xy(k))*step
		engraving(piece.id,p,step,0.,int(piece.dir),piece.get("engaged",true),int(piece.get("pins",85)))
	text_at(Rect2(r.position.x,r.end.y-41,r.size.x,31),"草图预览   ·   试装后开始传动",17,FAINT)

func _outline(at: Vector2i, col: Color):
	if not Rect2i(0,0,w,h).has_point(at): return
	box(Rect2(center(at)-Vector2.ONE*pitch*.485,Vector2.ONE*pitch*.97),Color(col,.23),col,6,2)

func _preview():
	var xy:Vector2i = bench.cursor
	if xy==OUT: return
	var tool = bench.tool
	if bench.drag_id or tool=="put":
		var id = bench.drag_id if bench.drag_id else bench.brush
		if not bench.c.cells.has(bench.key(xy)):
			engraving(id,center(xy),pitch*.84,0.,bench.facing)
		_direction(xy)
		_outline(xy,LIGHT)
	elif tool=="line" and bench.anchor!=OUT:
		var a:Vector2i = bench.anchor
		for x in range(mini(a.x,xy.x),maxi(a.x,xy.x)+1): _outline(Vector2i(x,a.y),SUN)
		for y in range(mini(a.y,xy.y),maxi(a.y,xy.y)+1): _outline(Vector2i(xy.x,y),SUN)
		line(center(a),center(Vector2i(xy.x,a.y)),SUN,pitch*.094)
		line(center(xy),center(Vector2i(xy.x,a.y)),SUN,pitch*.094)
	elif tool=="copy" and bench.anchor!=OUT:
		var a:Vector2i = bench.anchor
		var start = center(a.min(xy))-Vector2.ONE*pitch*.5
		var end = center(a.max(xy))+Vector2.ONE*pitch*.5
		box(Rect2(start,end-start),Color(LIGHT,.13),LIGHT,6,2)
	elif tool=="paste":
		var cells = bench.transformed()
		var ok = bench.can_paste(xy)
		for k in cells:
			var at = xy+bench.xy(k)
			_outline(at,LIGHT if ok else RUBY)
			if ok:
				var t = cells[k]
				engraving(t.id,center(at),pitch*.86,0.,int(t.dir),t.get("engaged",true),int(t.get("pins",85)))
	else: _outline(xy,RUBY if tool=="erase" else LIGHT)

func _direction(at:Vector2i):
	var dir = VEC[bench.facing]
	arrow(center(at)+dir*pitch*.4,dir,IVORY,pitch*.18)
