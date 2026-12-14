extends Control
## Enamel badges for the four neighbours and cutaway wood engravings for
## the mine. No independent input targets: taps belong to the enclosing button.
const INK := Color("362b31")
const PARCHMENT := Color("fff1c8")
const BRASS := Color("f2b34f")
const CLOTH := {"qiao":Color("b24a33"),"su":Color("2a8069"),"lu":Color("d46549"),"yu":Color("386f8a")}
const HAIR := {"qiao":Color("dad1ad"),"su":Color("6e4539"),"lu":Color("7f422b"),"yu":Color("373447")}
var id := ""
var slot := 0

func mount(ui,parent,key:String,c:int=0):
	id = key
	slot = c
	parent.add_child(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if CLOTH.has(id): ui.anchor(self,0,.5,0,.5,8,-34,74,32)
	else: ui.anchor(self,0,0,1,1,5,5,-5,-7)

func _circle(x,y,r,fill,outline:float=1.65):
	draw_circle(Vector2(x,y),r,fill,true,-1,true)
	if outline: draw_circle(Vector2(x,y),r,INK,false,outline,true)

func _stroke(p,q,col,w=1.7):
	draw_line(Vector2(p[0],p[1]),Vector2(q[0],q[1]),col,w,true)

func _shape(points,val,line:float=1.6):
	var p = PackedVector2Array()
	for a in points: p.append(Vector2(a[0],a[1]))
	draw_colored_polygon(p,val)
	p.append(p[0])
	if line: draw_polyline(p,INK,line,true)

func _oval(x,y,r,col,span,w):
	draw_arc(Vector2(x,y),r,span[0]*PI,span[1]*PI,24,col,w,true)

func _draw():
	if id=="rock" or id=="tunnel":
		_vein()
		return
	var hair = HAIR[id]
	var cloth = CLOTH[id]
	_circle(33,33,31,Color("e7bd77"))
	_circle(33,33,28,Color("ffe4ac"),1.)
	_shape([[14,54],[18,46],[30,42],[41,43],[49,46],[53,54],[41,61],[27,61]],cloth)
	_shape([[23,46],[33,52],[44,45],[42,52],[33,57],[26,53]],PARCHMENT)
	_circle(33,55,3.5,BRASS)
	_circle(33,31,21,hair)
	if id=="su":
		for x in [13,53]:
			for i in 3: _circle(x+2*i%3,38+i*5,5-i*.5,hair)
			_circle(x,50,3,cloth)
	for x in [15,51]: _circle(x,35,4,Color("e89771"))
	_circle(33,33,18,Color("ffc18f"))
	for x in [21,45]: _circle(x,39,3,Color("f38764"),0)
	for x in [25,41]:
		_circle(x,34,2.8,INK,0)
		_circle(x-.65,33,1,PARCHMENT,0)
	_oval(33,39,3,INK,[.2,.85],1.55)
	_shape([[14,34],[14,19],[28,11],[43,14],[52,22],[51,34],[46,29],[43,24],[40,29],[33,23],[30,27],[26,24],[22,29],[18,28]],hair)
	match id:
		"qiao":
			for x in [25,41]:
				_circle(x,34,6.5,Color("edffe635"),1.6)
				_stroke([x-4,32],[x-2,30],PARCHMENT,1.3)
			_stroke([31,34],[35,34],INK)
			_shape([[20,45],[25,40],[33,39],[40,40],[47,45],[39,46],[33,44],[26,46]],hair,1.35)
			_shape([[10,23],[17,11],[35,6],[49,12],[54,20],[35,17],[20,21]],cloth)
			_circle(43,16,7,BRASS)
			_circle(43,16,4,Color("72b1ad"),1)
			_stroke([40,15],[42,13],PARCHMENT,1.5)
		"su":
			_shape([[15,18],[21,8],[36,5],[47,10],[52,19]],BRASS)
			_shape([[5,20],[26,13],[49,13],[61,19],[46,22],[17,24]],Color("e0a743"))
			_stroke([17,16],[47,13],cloth,2.7)
			for i in 6:
				var p = Vector2(47,15)+Vector2.from_angle(i*TAU/6.)*4
				_circle(p.x,p.y,3,PARCHMENT,.9)
			_circle(47,15,3,BRASS,1)
		"lu":
			_circle(17,27,5,hair)
			_circle(49,24,5,hair)
			for v in [[21,15,9],[33,11,10],[45,15,9]]: _circle(v[0],v[1],v[2],PARCHMENT)
			_shape([[16,19],[22,15],[33,15],[47,15],[50,22],[31,20],[16,23]],PARCHMENT,0)
			_shape([[15,21],[25,18],[38,18],[51,21],[49,26],[35,23],[22,24],[17,26]],cloth)
			_circle(40,22,2.7,BRASS,1.2)
		"yu":
			_shape([[11,20],[18,9],[37,5],[49,9],[55,15],[53,22],[35,18],[19,22]],cloth)
			_shape([[12,18],[33,15],[49,18],[47,22],[31,20],[13,22]],BRASS)
			_shape([[10,23],[26,19],[49,21],[36,25],[18,26]],Color("394058"))
			_shape([[43,16],[49,3],[57,4],[54,12],[48,16]],PARCHMENT)
			_stroke([44,15],[54,6],INK,1.1)
			_circle(43,16,4,BRASS,1.2)

func _vein():
	draw_set_transform(Vector2.ZERO,0,size/Vector2(92,46))
	if id=="rock":
		for i in 4:
			var y = (slot*9+11*i)%45
			var x = (slot*33+i*i*5)%35
			_stroke([x,y],[x+14,y-4],Color("eac77138"),1.6)
			_stroke([x+14,y-4],[x+49,y-3],Color("eac7712e"),1.2)
		return
	_stroke([12,43],[17,4],Color("805039"),6)
	_stroke([77,43],[75,4],Color("805039"),6)
	_stroke([6,5],[85,5],Color("b87943"),7)
	_stroke([7,2],[85,2],Color("efb668"),2)
	for x in [17,75]: _circle(x,5,2.2,BRASS,.8)
	for i in 4: _stroke([18+i*17,35],[15+i*17,44],Color("98603c"),4)
	for y in [35,42]: _stroke([0,y],[92,y],Color("818582"),1.5)
	if slot%3==1:
		_stroke([47,5],[47,15],Color("976539"),1.9)
		_circle(47,21,14,Color("eda04a35"),0)
		_circle(47,21,9,Color("eda04a72"),0)
		_circle(47,21,5,BRASS,1.2)
		_circle(47,21,2,PARCHMENT,0)
