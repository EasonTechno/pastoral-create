extends "res://src/bench_ink.gd"
## Clockwork editor. Only the view, pointer capture and pending preview are
## local. A single command commits every stroke against the observed revision.
const Fit = preload("res://src/screen_fit.gd")
const Canvas = preload("res://src/bench_canvas.gd")
const OUT = Vector2i(-1,-1)
const DEMOS = ["河岸面包房","巡田机群","发条八音盒"]
const LESSONS = [
	"收一些小麦，看看水轮如何同时驱动磨粉机和烤炉。点离合器，让烤炉单独停下来。",
	"两台水轮合力巡田。串入反向箱让收割车掉头，播种车会使用种子袋里选中的品种。",
	"试着在滚筒上插拔铜钉。每转一圈走一拍，不同高度的铃铛奏出不同的音。"
]
const GROUPS = ["动力","传动","控制","作业"]
const TOOLS = ["inspect","line","turn","erase"]
const NAMES = ["查看","铺轴","转向","拆除"]
const HELP = [
	["从一颗齿轮开始","点左侧零件，再点格子装一个。也可直接拖到格子。听见咔哒声了吗？点击已装的零件，就能调参和读转速。","试试从左到右装上水轮、大齿轮、小齿轮、磨粉机。收获小麦后，每圈会把两份小麦磨成一袋面粉。","原料与成品都在随身背包。安装免费，机器会一直运转。想保留粮食，记得暂停。"],
	["把力送到对的地方","铜色短轴就是接头，要与邻格互相接上。作业机从箭尾接收动力。选「转向」再点零件，每次转过九十度。","选「铺轴」，从起点拖到终点。轴会先横后竖，自动经过拐角。要向外分路，先放一个分动箱。","在查看模式拖动画板，双指或滚轮缩放。两指平移可在放置时保留工具。键盘 R 转向，空格启停，Ctrl+Z 撤销。"],
	["让机器高效运转","大齿带小齿，反向加速一倍。小齿带大齿，反向减速一半。普通传动轴不改变转速。负号代表反转。","负载超过可用功率会停机。可接入同速动力源、添加发条，或在吃力的支路放减速箱。","回路两侧转速或方向不合就会卡齿。拆开回路，检查齿轮数量和变速比例。转速上限为 120 转/分。"],
	["写下八拍乐谱","选择滚筒，在一到八拍上插拔铜钉。滚筒每转一圈走一拍，有钉才带动后面的机器，倒转时拍序也相反。","给每个铜铃单独接一只滚筒。上排音高，下排音低，按行排列就能写下和弦。","铃声在工坊内播放。点「图纸」试装八音盒，或把你喜欢的声部框选收藏，再贴到另一行。"],
	["给机器装上眼睛","点感应箱，再点「设定条件」。例如设为小麦达到 6 份再开磨。选「取反」就会在不足 6 份时接合。","串联实现「与」。在水轮与磨粉机之间串上白昼和小麦两个感应箱，只有白天且粮食够多，磨粉机才转。","并联实现「或」。用两只分动箱分出再合回两条等速支路，每路各装一个感应箱。任意一个接合就能带动设备。"]
]
var app
var cw
var c: Dictionary = {}
var report: Dictionary = {}
var angles: Dictionary = {}
var _counts: Dictionary = {}
var _sample: Dictionary = {}
var _time := 0.
var _frame := 0.
var _reduced := false
var board = Canvas.new()
var hits := {}
var tool := "inspect"
var brush := ""
var group := 0
var facing := 0
var focus := ""
var popup := ""
var demo := 0
var lesson := 0
var slot := 0
var mirror := false
var turns := 0
var cursor := OUT
var anchor := OUT
var drag_id := ""
var _fingers := {}
var _press := ""
var _over := ""
var _begin := Vector2.ZERO
var _dragging := false
var _pinch := false
var _rev := 0
var _confirm_rev := -1
var _sensor := 0
var _was_disabled := false
var _lines := {}
var _copy_end := OUT
var _copy_start := OUT
var _hello := true
var _right := Rect2()
var _left := Rect2()

func mount(a):
	app = a
	cw = a.farm.clockwork
	_reduced = a.settings.reduced
	var bg = preload("res://src/binding.gd").new()
	bg.color = INK
	bg.configure(a.safe_area,true)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	a.modal.add_child(bg)
	Fit.cover(bg)
	a.modal.add_child(self)
	Fit.place(self,a.safe_area,Vector2(1032,666))
	# An opaque drafting table hides the valley. Keep simulation and peer
	# updates live without rasterizing the terrain underneath every frame.
	_was_disabled = get_viewport().disable_3d
	get_viewport().disable_3d = true
	board.setup(self)
	resized.connect(_layout)
	_layout()
	_read()
	_hello = c.cells.is_empty()

func _exit_tree():
	get_viewport().disable_3d = _was_disabled

func _layout():
	_lines.clear()
	_cancel()
	var l = clampf(size.x*.173,188.,230.)
	var r = clampf(size.x*.23,253.,324.)
	_left = Rect2(10,80,l,size.y-158)
	_right = Rect2(size.x-r-10,80,r,size.y-158)
	board.layout(Rect2(_left.end.x+8,80,_right.position.x-_left.end.x-16,_left.size.y))

func welcome():
	return _hello and c.cells.is_empty() and tool=="inspect" and not drag_id

func _read():
	c = cw.state(app.farm.s)
	report = cw.report(app.farm.s)
	if not c.cells.has(focus): focus = ""
	if popup=="sensor" and (not focus or c.cells[focus].id!="sensor"):
		popup = ""
	if not c.cells.is_empty(): _hello = false
	if tool=="paste" and c.books[slot].is_empty(): _select("inspect")

func _process(delta):
	_time += delta
	_frame += delta
	if _frame < 1./40.: return
	var dt = _frame
	_frame = 0.
	_read()
	for k in report:
		if not c.cells.has(k): continue
		var m = report[k]
		var phase = float(m.phase)*TAU
		var speed = float(m.rpm)*TAU/60. if c.running and not _reduced else 0.
		if speed==0. or not angles.has(k):
			angles[k] = phase
		else:
			var old = angles[k]
			if phase!=_sample.get(k):
				old = lerp_angle(old,phase,.56)
			angles[k] = wrapf(old+speed*dt,0.,TAU)
		_sample[k] = phase
		if c.cells[k].id=="bell":
			if m.count>_counts.get(k,m.count) and app.settings.volume>0. and not app.audio._buses.is_empty():
				app.audio._note("bell",[88,86,83,81,78,76,74,71][xy(k).y],.16,0)
			_counts[k] = m.count
	board.queue_redraw()
	queue_redraw()

static func xy(k):
	return Vector2i(int(k.get_slice(",",0)),int(k.get_slice(",",1)))

static func key(point):
	return "%d,%d"%[point.x,point.y]

static func bounds(cells):
	var r = Rect2i()
	for k in cells:
		var tile = Rect2i(xy(k),Vector2i.ONE)
		r = tile if not r.has_area() else r.merge(tile)
	return r

static func blocked(m):
	return m.get("status","") in ["超载","转速冲突","方向冲突","卡齿","超速","过载","减速过度"]

func transformed():
	return cw.layout(c.books[slot],turns,mirror)

func can_paste(pt):
	for k in transformed():
		var to = xy(k)+pt
		if not Rect2i(0,0,cw.W,cw.H).has_point(to) or c.cells.has(key(to)): return false
	return true

func _cmd(op: String, n:=0, pt:=Vector2i.ZERO, id:=""):
	app.do("clock",[op,id,pt.x,pt.y,n,_rev])
	_read()
	app.audio.sound("remove" if op=="erase" else ("build" if op in ["line","put","paste","demo"] else "click"))

func _select(mode:String, id:=""):
	tool = mode
	brush = id
	focus = ""
	cursor = OUT
	_hello = false
	turns = 0
	mirror = false
	popup = ""

func back_step():
	_cancel()
	if popup:
		popup = ""
	elif tool!="inspect" or focus:
		_select("inspect")
	else: return false
	queue_redraw()
	return true

func _cancel():
	_fingers.clear()
	_pinch = false
	_dragging = false
	_press = ""
	drag_id = ""
	anchor = OUT
	cursor = OUT

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT: _cancel()

func _input(e):
	if app.page!="bench" or app.confirm.get_child_count(): return
	if app.coach.guards(e): return
	if e is InputEventKey:
		if e.pressed and not e.echo:
			_rev = int(c.rev)
			var code = e.physical_keycode if e.physical_keycode else e.keycode
			if code==KEY_ESCAPE:
				if not back_step(): app.close()
			elif not popup:
				match code:
					KEY_SPACE: _act("play")
					KEY_DELETE, KEY_BACKSPACE: _act("remove" if focus else "erase")
					KEY_R: _act("rotate")
					KEY_0: board.reset_view()
					KEY_Z: if e.ctrl_pressed or e.meta_pressed: _act("redo" if e.shift_pressed else "undo")
					KEY_Y: if e.ctrl_pressed or e.meta_pressed: _act("redo")
					KEY_1,KEY_2,KEY_3,KEY_4: _act("group:%d"%(code-KEY_1))
					KEY_MINUS: _act("out")
					KEY_EQUAL,KEY_PLUS: _act("in")
		get_viewport().set_input_as_handled()
		return
	if not (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag): return
	get_viewport().set_input_as_handled()
	if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION: return
	var p = get_global_transform_with_canvas().affine_inverse()*e.position
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if e.pressed and board.get_rect().has_point(p) and not popup and not welcome():
				board.navigate(p,p,1.22 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.22)
		elif e.button_index==MOUSE_BUTTON_LEFT: _touch(-1,p,e.pressed)
		elif e.button_index==MOUSE_BUTTON_RIGHT and e.pressed: back_step()
	elif e is InputEventScreenTouch:
		if e.canceled: _cancel()
		else: _touch(e.index,p,e.pressed)
	else:
		_motion(e.index if e is InputEventScreenDrag else -1,p)
	redraw()

func redraw():
	board.queue_redraw()
	queue_redraw()

func _hit(p):
	for id in hits:
		if hits[id].has_point(p): return id
	return "grid" if not popup and board.get_rect().has_point(p) else ""

func _motion(i,p):
	if not _fingers.has(i):
		if i==-1 and _fingers.is_empty():
			_over = _hit(p)
			cursor = board.cell(p) if _over=="grid" else OUT
		return
	var prev = _fingers[i]
	_fingers[i] = p
	if _pinch:
		if _fingers.size()==2 and not popup and not welcome():
			var other = _fingers.values()[1 if _fingers.keys()[0]==i else 0]
			board.navigate((prev+other)*.5,(p+other)*.5,maxf(20.,p.distance_to(other))/maxf(20.,prev.distance_to(other)))
		return
	if p.distance_to(_begin)>8.: _dragging = true
	if _dragging and _press.begins_with("part:"): drag_id = _press.get_slice(":",1)
	if _dragging and _press=="grid" and tool=="inspect" and not welcome():
		board.navigate(prev,p,1.)
		cursor = OUT
	elif drag_id or _press=="grid": cursor = board.cell(p)

func _touch(i,p,down):
	if down:
		_fingers[i] = p
		if _fingers.size()>1:
			_pinch = true
			anchor = OUT
			cursor = OUT
			drag_id = ""
			_press = ""
			return
		_read()
		_rev = int(c.rev)
		_begin = p
		_press = _hit(p)
		_over = ""
		if _press=="grid":
			anchor = board.cell(p)
			cursor = anchor
		return
	if not _fingers.has(i): return
	_fingers.erase(i)
	if _pinch:
		if _fingers.is_empty(): _cancel()
		return
	var hit = _hit(p)
	var tile = board.cell(p)
	if drag_id and tile!=OUT:
		_select("put",drag_id)
		if c.cells.has(key(tile)): app.toast("格子已占用，请先拆除")
		else: _cmd("put",facing,tile,brush)
	elif hit=="grid" and _press=="grid" and tile!=OUT and anchor!=OUT:
		_commit(tile)
	elif hit and hit==_press and hit!="grid": _act(hit)
	_cancel()

func _commit(pt:Vector2i):
	if welcome(): return
	var k = key(pt)
	match tool:
		"line":
			if anchor==pt:
				if c.cells.has(k): _inspect(k)
				else: _cmd("put",facing,pt,"shaft")
			else: _cmd("line",pt.y*cw.W+pt.x,anchor)
		"copy":
			_copy_start = anchor
			_copy_end = pt
			_store(true)
		"paste":
			if can_paste(pt): _cmd("paste",slot+turns*3+int(mirror)*12,pt)
			else: app.toast("请留出足够的空格，图纸从左上角贴入")
		"inspect":
			if not _dragging: _inspect(k)
		"turn","erase":
			if c.cells.has(k): _cmd(tool,0,pt)
		"put":
			if c.cells.has(k): _inspect(k)
			else: _cmd("put",facing,pt,brush)

func _inspect(k):
	_select("inspect")
	if c.cells.has(k):
		focus = k
		group = cw.PARTS[c.cells[k].id].group
		app.audio.sound("click")

func _store(region):
	if not c.books[slot].is_empty():
		_confirm_rev = _rev
		popup = "copy_ok" if region else "save_ok"
	else: _store_now(region)

func _store_now(region):
	if region: _cmd("copy",_copy_end.y*cw.W+_copy_end.x,_copy_start,str(slot))
	else: _cmd("save",slot)
	_select("inspect")
	popup = "books"

func _act(id: String):
	if id.ends_with("_ok") and popup==id and _confirm_rev!=_rev:
		popup = ""
		app.toast("工坊图纸已有变化，请检查后再试")
		return
	app.audio.sound("click")
	if id in TOOLS:
		_select(id)
		return
	var n = int(id.get_slice(":",1))
	match id.get_slice(":",0):
		"play","undo","redo": _cmd(id)
		"close": app.close()
		"share": app.open("inventions")
		"back": back_step()
		"empty": _select("inspect")
		"help": popup = "help"
		"next": lesson = (lesson+1)%HELP.size()
		"prev": lesson = posmod(lesson-1,HELP.size())
		"group": group = n
		"part":
			_select("put",id.get_slice(":",1))
			facing = 0
		"rotate":
			if focus: _cmd("turn",0,xy(focus))
			elif tool=="paste": turns = (turns+1)%4
			elif tool in ["put","line"]: facing = (facing+1)%4
			else: _select("turn")
		"sensor":
			if not focus or c.cells[focus].id!="sensor": return
			_sensor = int(c.cells[focus].pins)
			_confirm_rev = _rev
			popup = "sensor"
		"when": _sensor = (_sensor&248)|n
		"threshold": _sensor = (_sensor&15)|(n<<4)
		"polarity": _sensor = (_sensor&247)|(n<<3)
		"apply_sensor":
			if _confirm_rev!=_rev or not focus:
				app.toast("工坊图纸已有变化，请重新选择感应箱")
			else: _cmd("sense",_sensor,xy(focus))
			popup = ""
		"remove":
			if focus: _cmd("erase",0,xy(focus))
		"flip": mirror = not mirror
		"toggle","pin":
			if focus: _cmd(id.get_slice(":",0),n,xy(focus))
		"in","out":
			if not welcome():
				var mid = board.get_rect().get_center()
				board.navigate(mid,mid,1.34 if id=="in" else 1./1.34)
		"fit": board.reset_view()
		"demo": demo = n
		"books":
			popup = "books"
			mirror = false
			turns = 0
		"slot":
			slot = n
			mirror = false
			turns = 0
		"paste":
			tool = "paste"
			focus = ""
			brush = ""
			popup = ""
		"copy": _select("copy")
		"save": _store(false)
		"copy_ok","save_ok": _store_now(id=="copy_ok")
		"load","try","clear":
			if not c.cells.is_empty():
				_confirm_rev = _rev
				popup = id+"_ok"
			else: _act(id+"_ok")
		"clear_ok","try_ok","load_ok":
			if id=="load_ok": _cmd("load",slot,Vector2i(turns,int(mirror)))
			elif id=="try_ok": _cmd("demo",demo)
			else: _cmd("clear")
			_select("inspect")
			board.reset_view()
		"book_turn": turns = (turns+1)%4

# All button hit regions are derived from the same safe-area coordinates as
# their faces. No transparent controls intercept the line/pinch gestures.
func _button(id:String,label:String,r:Rect2,kind:="teal",on:=true,px:=19):
	var colors = {
		"teal":[TILE,FAINT,IVORY],"gold":[SUN,BRONZE,BROWN],"jade":[SEA,JADE,IVORY],
		"brick":[Color("b64530"),BRONZE,IVORY],"paper":[IVORY,Color("bb8351"),BROWN],
		"active":[LIGHT,SEA,INK],"faint":[NIGHT,TILE,FAINT]
	}[kind]
	var bg = colors[0]
	var edge = colors[1]
	var label_color = colors[2]
	if on:
		hits[id] = r
		if _press==id:
			r = r.grow(-1)
			bg = bg.darkened(.12)
		elif _over==id: bg = bg.lightened(.13)
	else:
		bg = bg.lerp(NIGHT,.42)
		edge = bg
		label_color = Color("afb8aa")
	box(Rect2(r.position+Vector2.DOWN*2,r.size),Color("0b1f2744"),Color.TRANSPARENT,9,0)
	box(r,bg,edge,9,1 if kind!="gold" else 2)
	if label:
		text_at(r.grow(-5),label,px,label_color)

func _wrap(r: Rect2, message: String, px := 18, ink := BROWN):
	var ck = [message,px,r.size.x]
	if not _lines.has(ck):
		var rows = []
		var current = ""
		for token in message:
			var full = FACE.get_string_size(current+token,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>r.size.x
			if token=="\n" or (full and token not in "。，、！？：；）」"):
				if current.right(1) in ["「","（"]:
					rows.append(current.left(-1))
					current = current.right(1)
				else:
					rows.append(current)
					current = ""
			if token!="\n": current += token
		rows.append(current)
		_lines[ck] = rows
	var rows = _lines[ck]
	if rows.size()*(px+7)>r.size.y and px>14:
		_wrap(r,message,px-1,ink)
		return
	for i in rows.size():
		text_at(Rect2(r.position.x,r.position.y+i*(px+7),r.size.x,px+7),rows[i],px,ink,HORIZONTAL_ALIGNMENT_LEFT)

func _draw():
	if not c: return
	hits.clear()
	_header()
	_drawer()
	_card()
	_toolbar()
	if popup:
		hits.clear()
		_dialog()

func _header():
	var width = size.x
	box(Rect2(10,8,width-20,63),NIGHT,Color("96734b"),13,2)
	gear(Vector2(48,39),24.,14,0. if _reduced else _time*.31)
	spark(Vector2(69,21),7.,SUN)
	text_at(Rect2(84,7,121,62),"机械工坊",27,IVORY)
	var end = width-15.
	_button("close","×",Rect2(end-56,15,50,48),"brick",true,29)
	_button("help","手册",Rect2(end-151,15,86,48))
	_button("books","图纸",Rect2(end-246,15,86,48))
	_button("play","Ⅱ   暂停" if c.running else "▷   启动",Rect2(end-379,15,120,48),"gold" if not c.running else "jade")
	var status = "停机调试" if not c.running else "已启动"
	var tint = LIGHT if c.running else GOLD
	var n = 0
	var fault = ""
	for k in report:
		var m = report[k]
		if m.rpm!=0: n+=1
		if blocked(m): fault = m.status
	if fault:
		status = fault+"  ·  检查红框"
		tint = Color("ff9c78")
	elif c.running and n==0: status = "等待传动"
	var r = Rect2(221,12,end-620,55)
	var label = "%s    /    %d 台工作中    共 %d 件"%[status,n,c.cells.size()]
	if c.cells.is_empty(): label = "选择手稿试装，或拖入第一件零件" if welcome() else "请选择左侧零件开始搭建"
	spark(r.get_center()-Vector2(minf(175.,r.size.x*.48),0),7.,tint)
	text_at(Rect2(r.position.x+18,r.position.y,r.size.x-36,55),label,18,tint)

func _toolbar():
	var y = size.y-67
	var gap = 8.
	var zoom_w = 224.
	var action_w = clampf((size.x-zoom_w-100.)/6.,86.,118.)
	var x = 12.
	for i in TOOLS.size():
		var r = Rect2(x,y,action_w,54)
		_button(TOOLS[i],NAMES[i],r,"gold" if tool==TOOLS[i] else "teal",true,20)
		x += action_w+gap
	x += 8
	for op in ["undo","redo"]:
		_button(op,"撤销" if op=="undo" else "重做",Rect2(x,y,action_w,54),"teal",not c[op].is_empty())
		x += action_w+gap
	var x2 = size.x-zoom_w
	if x2-x>150.:
		var label = "双指或滚轮缩放"
		if cursor!=OUT: label = "%s%02d  ·  %s"%[String.chr(65+cursor.y),cursor.x+1,("待安装" if not c.cells.has(key(cursor)) else cw.PARTS[c.cells[key(cursor)].id].name)]
		text_at(Rect2(x,y,x2-x,54),label,17,FAINT)
	_button("out","－",Rect2(x2,y,55,54),"teal",board.zoom>1.,23)
	_button("fit","%d%%"%roundi(board.zoom*100.),Rect2(x2+61,y,91,54),"faint",true,17)
	_button("in","＋",Rect2(x2+158,y,55,54),"teal",board.zoom<3.4 and not welcome(),23)

func _drawer():
	var r = _left
	box(r,NIGHT,Color("8f7554"),11)
	var w = (r.size.x-26)*.5
	for i in GROUPS.size():
		var xy0 = r.position+Vector2(10+(i%2)*(w+6),11+floori(i*.5)*54)
		_button("group:%d"%i,GROUPS[i],Rect2(xy0,Vector2(w,47)),"gold" if i==group else "teal")
	var ids = []
	for id in cw.PARTS:
		if cw.PARTS[id].group==group: ids.append(id)
	var rows = ceili(ids.size()*.5)
	var h = minf(123.,(r.size.y-127)/rows-6)
	for i in ids.size():
		var id = ids[i]
		var xy0 = r.position+Vector2(10+(i%2)*(w+6),121+floori(i*.5)*(h+6))
		var active = brush==id or drag_id==id
		var slot_r = Rect2(xy0,Vector2(w,h))
		_button("part:"+id,"",slot_r,"active" if active else "faint")
		var d = minf(w-6,h-26)
		var pos = xy0+Vector2(w*.5,(h-24)*.5)
		engraving(id,pos,d,0.,facing if active else 0)
		text_at(Rect2(xy0.x+4,xy0.y+h-29,w-8,25),cw.PARTS[id].name,17,INK if active else PAPER)
	var tail = r.position.y+121+rows*(h+6)
	if r.end.y-tail>74:
		var cy = (r.end.y+tail)*.5
		var mid = r.get_center().x
		line(Vector2(mid-59,cy-16),Vector2(mid+59,cy-16),Color("8f7554"),1.)
		spark(Vector2(mid,cy-16),8.,GOLD)
		text_at(Rect2(r.position.x,cy-8,r.size.x,31),"点选或拖入图板",16,FAINT)

func _card():
	var r = _right
	box(r,PAPER,BRONZE,12,3)
	box(r.grow(-7),Color.TRANSPARENT,Color("bd8753"),7,1)
	for x in [r.position.x+10,r.end.x-10]:
		for y in [r.position.y+10,r.end.y-10]: nail(Vector2(x,y),4.5)
	var rect = r.grow(-19)
	if focus and c.cells.has(focus) and report.has(focus): _inspector(rect,c.cells[focus],report.get(focus,{}))
	elif tool=="put": _placement(rect)
	elif tool in ["copy","paste"]: _stamp(rect)
	else: _intro(rect)

func _divider(r,y):
	line(Vector2(r.position.x,y),Vector2(r.end.x,y),Color("b98650"),1.2)
	spark(Vector2(r.get_center().x,y),6.,BRONZE)

func _intro(r: Rect2):
	var x = r.position.x
	var y = r.position.y
	var w = r.size.x
	if welcome():
		text_at(Rect2(x,y,w,39),"第一张图纸",24,BROWN)
		_divider(r,y+48)
		for i in 3:
			_button("demo:%d"%i,"0%d    %s"%[i+1,DEMOS[i]],Rect2(x,y+62+i*55,w,48),"jade" if i==demo else "paper")
		_wrap(Rect2(x,y+236,w,r.size.y-357),LESSONS[demo],18)
		_button("try","试装这份图纸",Rect2(x,r.end.y-109,w,50),"jade")
		_button("empty","从空白开始",Rect2(x,r.end.y-51,w,49),"paper")
		return
	var mode = TOOLS.find(tool)
	var tips = [
		"点一件零件查看实时转速与负载。拖动平移，双指缩放。",
		"从起点拖到终点，先横后竖自动铺设直轴和弯头。首尾可接已有零件。轻点空格放一根直轴。",
		"点任意零件顺时针旋转 90°。作业机从箭尾接收动力，反转传动轴请用反向箱。",
		"点需要收起的零件。拆除会清空本件燃料、储能和工作进度。"
	]
	text_at(Rect2(x,y,w,38),"图板   /   "+NAMES[mode],22,BROWN)
	_divider(r,y+46)
	var center = Vector2(r.get_center().x,y+110)
	var anim = 0. if _reduced else _time*.45
	gear(center+Vector2(-25,9),43.,24,anim,GOLD,SEA)
	gear(center+Vector2(30,-20),24.,12,-anim*2.,JADE,NIGHT)
	spark(center+Vector2(52,19),8.,BRONZE)
	spark(center-Vector2(62,33),5.,BRONZE)
	_wrap(Rect2(x,y+176,w,117),tips[mode])
	if tool=="line":
		_button("rotate","直轴朝向   "+DIR[facing],Rect2(x,r.end.y-155,w,48),"jade")
	else:
		_divider(r,r.end.y-141)
		text_at(Rect2(x,r.end.y-131,w,30),"原料取自随身背包",17,QUIET)
		text_at(Rect2(x,r.end.y-101,w,30),"小麦 %d   面粉 %d   面包 %d"%[stock("wheat"),stock("flour"),stock("bread")],17,SEA)
	_button("clear","收起全部",Rect2(x,r.end.y-54,w,52),"paper",not c.cells.is_empty())

func stock(id):
	return int(app.farm.s.inv.get(id,0))

func _placement(r:Rect2):
	var spec = cw.PARTS[brush]
	var x = r.position.x
	var y = r.position.y
	var w = r.size.x
	text_at(Rect2(x,y,w,39),spec.name,24,BROWN)
	_divider(r,y+46)
	var center = Vector2(r.get_center().x,y+116)
	disc(center,55,NIGHT)
	ring(center,55,BRONZE,4.)
	ring(center,49,GOLD,1.4)
	for d in cw.ports({"id":brush,"dir":facing}):
		line(center+VEC[d]*32,center+VEC[d]*62,BRONZE,10.)
		line(center+VEC[d]*32,center+VEC[d]*61,SUN,5.)
	engraving(brush,center,87,0.,facing)
	_wrap(Rect2(x,y+187,w,r.size.y-358),spec.desc,18)
	text_at(Rect2(x,r.end.y-161,w,37),"点空位安装  ·  点零件查看",16,QUIET)
	_button("rotate","旋转朝向   "+DIR[facing],Rect2(x,r.end.y-114,w,53),"jade")
	_button("inspect","完成放置",Rect2(x,r.end.y-54,w,52),"paper")

func _dial(p, rpm):
	disc(p,47,BROWN)
	disc(p,44,GOLD)
	disc(p,40,NIGHT)
	for i in 17:
		var d = Vector2.from_angle(PI*(.76+i*.0925))
		line(p+d*(27. if i%4==0 else 31.),p+d*36,IVORY if i<14 else RUBY,2.25)
	line(p,p+Vector2.from_angle(PI*(.76+1.48*absf(rpm)/120.))*30,RUBY,3.2)
	nail(p,5.)
	text_at(Rect2(p.x-32,p.y+7,64,24),"RPM",13,FAINT)

func _inspector(r:Rect2,t:Dictionary,m:Dictionary):
	var spec = cw.PARTS[t.id]
	var x = r.position.x
	var y = r.position.y
	var w = r.size.x
	var addr = xy(focus)
	text_at(Rect2(x,y,w,35),"%s%02d    %s"%[String.chr(65+addr.y),addr.x+1,spec.name],22,BROWN)
	_divider(r,y+42)
	_dial(Vector2(x+48,y+104),m.rpm)
	text_at(Rect2(x+104,y+64,w-104,40),"%s 转/分"%str(snappedf(m.rpm,.01)),20,BROWN)
	text_at(Rect2(x+104,y+105,w-104,33),m.status,20,RUBY if blocked(m) else SEA)
	text_at(Rect2(x,y+159,w,26),"负载  %d / %d W"%[m.load,m.power],17,BROWN)
	box(Rect2(x,y+191,w,9),QUIET,BROWN,4,1)
	if m.load>0:
		box(Rect2(x,y+191,w*minf(1.,m.load/maxf(1.,m.power)),9),RUBY if m.power<m.load else JADE,Color.TRANSPARENT,4,0)
	var bottom = r.end.y-57
	var extra = 121 if t.id in ["drum","sensor"] else 65
	if t.id=="sensor":
		var mode = int(t.pins)&7
		var now = int(m.get("reading",0))
		var display = str(now)+["",""," 格"," 格"," 袋"," 份","","%"][mode]
		if mode in [0,1,6]: display = "是" if now else "否"
		text_at(Rect2(x,y+209,w,33),"当前"+cw.SENSE_NAMES[mode]+"   "+display,19,BROWN)
		text_at(Rect2(x,y+245,w,34),"串联须全部接合，并联可择一",16,QUIET)
	else: _wrap(Rect2(x,y+211,w,bottom-y-211-extra),spec.desc,17)
	if t.id=="drum":
		for i in 8:
			var cell_w = (w-15.)*.25
			var pos = Vector2(x+(cell_w+5)*(i%4),bottom-111+floori(i*.25)*53)
			var pin = int(t.pins)&(1<<i)
			_button("pin:%d"%i,"%d   %s"%[i+1,"■" if pin else "○"],Rect2(pos,Vector2(cell_w,47)),"jade" if pin else "paper",true,17)
			if i==m.step: box(Rect2(pos,Vector2(cell_w,47)).grow(-3),Color.TRANSPARENT,GOLD,7,3)
	elif t.id=="sensor":
		var color = SEA if m.open else RUBY
		disc(Vector2(x+10,bottom-97),7.,color)
		disc(Vector2(x+8,bottom-99),2.,IVORY)
		var brief = ("接合" if m.open else "断开")+"   /   "+cw.condition(int(t.pins))
		text_at(Rect2(x+24,bottom-116,w-24,38),brief,17,color)
		_button("sensor","设定条件",Rect2(x,bottom-63,w,52),"jade")
	elif t.id=="clutch":
		_button("toggle","脱开离合" if t.engaged else "接合离合",Rect2(x,bottom-57,w,48),"jade")
	else:
		var note = "接头   "+"  ".join(cw.ports(t).map(func(i):return DIR[i]))
		if t.id=="spring": note = "发条储能   %d%%"%roundi(m.charge*100.)
		elif t.id=="steam": note = "余燃 %d 秒  ·  背包 %d 煤"%[ceili(t.fuel*.2),stock("coal")]
		elif t.id=="bell": note = "敲响 %d 次   ·   %s"%[m.count,["高音 E","高音 D","B","A","升 F","E","D","低音 B"][addr.y]]
		elif spec.group==3: note = "完成 %d 次   ·   进度 %d%%"%[m.count,roundi(m.progress*100.)]
		text_at(Rect2(x,bottom-52,w,42),note,17,SEA)
	_button("rotate","旋转 "+DIR[int(t.dir)],Rect2(x,bottom,w*.56,54),"jade")
	_button("remove","拆除",Rect2(x+w*.56+7,bottom,w*.44-7,54),"brick")

func _stamp(r:Rect2):
	var x = r.position.x
	var y = r.position.y
	var w = r.size.x
	text_at(Rect2(x,y,w,37),"图纸  0%d   /   %s"%[slot+1,"框选" if tool=="copy" else "盖印"],21,BROWN)
	_divider(r,y+45)
	_wrap(Rect2(x,y+62,w,95),"从一个角拖到对角，松手收藏这个区域。" if tool=="copy" else "点选左上角贴入图纸。避开已有零件，允许多次盖印。")
	if tool=="paste":
		var stamp = transformed()
		_mini(Rect2(x,y+156,w,r.size.y-305),stamp)
		_button("rotate","旋转",Rect2(x,r.end.y-117,w*.49,49),"jade")
		_button("flip","镜像",Rect2(x+w*.51,r.end.y-117,w*.49,49),"gold" if mirror else "paper")
	_button("inspect","完成",Rect2(x,r.end.y-56,w,54),"paper")

func _mini(r:Rect2,plan:Dictionary):
	box(r,NIGHT,TILE,8)
	if plan.is_empty():
		text_at(r,"尚未收藏",18,FAINT)
		return
	var extent = bounds(plan)
	var step = minf((r.size.x-20)/extent.size.x,(r.size.y-20)/extent.size.y)
	step = minf(step,55.)
	var start = r.get_center()-Vector2(extent.size-Vector2i.ONE)*step*.5-Vector2(extent.position)*step
	for k in plan:
		var t = plan[k]
		var p = start+Vector2(xy(k))*step
		if step<23.:
			var tone = [LIGHT,GOLD,Color("ff9166"),PAPER][cw.PARTS[t.id].group]
			disc(p,step*.41,tone)
		else: engraving(t.id,p,step,0.,int(t.dir),t.get("engaged",true),int(t.get("pins",85)))

func _dialog():
	draw_rect(Rect2(Vector2.ZERO,size).grow(2),Color("02121bc7"))
	var dim = {"books":Vector2(950,544),"help":Vector2(728,486),"sensor":Vector2(776,552)}.get(popup,Vector2(600,228))
	var top = ((size-dim)*.5).floor()
	box(Rect2(top,dim),PAPER,BRONZE,17,4)
	box(Rect2(top,dim).grow(-9),Color.TRANSPARENT,Color("bf8546"),10,1)
	var x = top.x+26
	var y = top.y+22
	var w = dim.x-52
	if popup=="books":
		_button("back","×",Rect2(x+w-56,y,56,49),"brick",true,26)
		_button("share","分享与导入",Rect2(x+w-221,y,153,49),"jade")
		text_at(Rect2(x,y,221,49),"收藏图纸",25,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		_divider(Rect2(x,y,w,1),y+63)
		for i in 3:
			var sx = x+i*151
			_button("slot:%d"%i,"图纸  0%d"%[i+1],Rect2(sx,y+78,142,49),"jade" if slot==i else "paper")
		var cells = transformed()
		_mini(Rect2(x,y+141,444,177),cells)
		var ok = not cells.is_empty()
		var extent = bounds(cells).size
		var fits = ok and extent.x<=cw.W and extent.y<=cw.H
		text_at(Rect2(x,y+323,444,33),"图纸尺寸   %d × %d    /    %d 件"%[extent.x,extent.y,cells.size()] if ok else "收藏布局，不保存燃料或库存",18,SEA if fits else QUIET)
		_button("save","收藏全图",Rect2(x,y+376,139,51),"jade",not c.cells.is_empty())
		_button("copy","框选收藏",Rect2(x+149,y+376,139,51),"paper",not c.cells.is_empty())
		_button("load","替换图板",Rect2(x+298,y+376,146,51),"paper",fits)
		_button("book_turn","旋转 %d°"%(turns*90),Rect2(x,y+441,139,51),"paper",ok)
		_button("flip","水平镜像",Rect2(x+149,y+441,139,51),"gold" if mirror else "paper",ok)
		_button("paste","局部盖印",Rect2(x+298,y+441,146,51),"jade",fits)
		line(Vector2(x+465,y+85),Vector2(x+465,y+492),Color("bf8546"),1.5)
		x += 486
		for i in 3:
			_button("demo:%d"%i,DEMOS[i],Rect2(x+140*i,y+78,132,49),"jade" if demo==i else "paper")
		_mini(Rect2(x,y+141,412,177),cw.demo(demo))
		_wrap(Rect2(x,y+333,412,100),LESSONS[demo])
		_button("try","试装  ·  "+DEMOS[demo],Rect2(x,y+441,412,51),"jade")
	elif popup=="sensor": _sense_panel(x,y,w)
	elif popup=="help":
		text_at(Rect2(x,y,w-70,45),"工匠手册    /    "+HELP[lesson][0],25,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		_button("back","×",Rect2(x+w-54,y,54,45),"brick",true,25)
		_divider(Rect2(x,y,w,1),y+61)
		var id = [["water","large","mill"],["shaft","elbow","junction"],["small","spring","brake"],["drum","bell","clutch"],["sensor","sensor","junction"]][lesson]
		for i in 3:
			var r = Rect2(x,y+83+i*99,70,70)
			box(r,NIGHT,GOLD,12)
			engraving(id[i],r.get_center(),62)
			_wrap(Rect2(x+86,r.position.y,w-91,89),HELP[lesson][i+1],19)
		_button("prev","上一页",Rect2(x,y+385,145,51),"paper")
		text_at(Rect2(x+155,y+385,w-310,51),"%d   /   %d"%[lesson+1,HELP.size()],20,BROWN)
		_button("next","下一页",Rect2(x+w-145,y+385,145,51),"jade")
	else:
		var writing = popup in ["save_ok","copy_ok"]
		text_at(Rect2(x,y,w,48),"覆盖图纸  0%d ？"%(slot+1) if writing else ("收起全部零件？" if popup=="clear_ok" else "替换当前图板？"),24,BROWN)
		text_at(Rect2(x,y+52,w,50),"原有收藏将被覆盖，此操作无法撤销。" if writing else "可撤销布局变化，已拆除的零件不会返还储能和进度。",18,QUIET)
		_button("back","取消",Rect2(x,y+121,w*.48,54),"paper")
		_button(popup,"确认",Rect2(x+w*.52,y+121,w*.48,54),"brick")

func _sense_panel(x:float,y:float,w:float):
	var mode = _sensor&7
	var level = _sensor>>4
	var inverse = (_sensor&8)!=0
	var descriptions = [
		"每日 06:00 至 18:00 之间触发。取反可在夜间接通机械。",
		"下雨时触发。取反可在没有下雨的日子接通机械。",
		"成熟的作物达到多少格时触发？",
		"未成熟作物所在的干地达到多少格时触发？",
		"随身背包里的面粉达到多少袋时触发？",
		"随身背包里的小麦达到多少份时触发？",
		"星穗谷的轨道车位于起点时触发，需至少两格轨道。",
		"全部已安装发条的平均蓄能达到多少时触发？"
	]
	engraving("sensor",Vector2(x+24,y+25),52)
	text_at(Rect2(x+66,y,w-130,49),"感应箱   /   触发条件",24,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	_button("back","×",Rect2(x+w-56,y,56,49),"brick",true,26)
	_divider(Rect2(x,y,w,1),y+63)
	var width = (w-30.)*.25
	for i in 8:
		var r = Rect2(x+(width+10)*(i%4),y+81+floori(i*.25)*62,width,54)
		_button("when:%d"%i,cw.SENSE_NAMES[i],r,"jade" if mode==i else "paper")
	if mode in [2,3,4,5,7]:
		text_at(Rect2(x,y+206,w,42),descriptions[mode],19,BROWN)
		var step = (w-56.)*.125
		for i in 16:
			var r = Rect2(x+(step+8)*(i%8),y+261+floori(i*.125)*58,step,50)
			var label = "%d%%"%((i+1)*5) if mode==7 else str(i+1)
			_button("threshold:%d"%i,label,r,"jade" if level==i else "paper",true,18)
	else:
		box(Rect2(x,y+215,w,149),NIGHT,TILE,9)
		engraving("sensor",Vector2(x+w*.5,y+260),76)
		text_at(Rect2(x+15,y+302,w-30,45),descriptions[mode],20,IVORY)
	_divider(Rect2(x,y,w,1),y+384)
	text_at(Rect2(x,y+393,w,43),"接合条件   ·   "+cw.condition(_sensor),21,SEA)
	_button("polarity:0","满足时接合",Rect2(x,y+450,193,54),"gold" if not inverse else "paper")
	_button("polarity:1","取反",Rect2(x+203,y+450,131,54),"gold" if inverse else "paper")
	_button("apply_sensor","应用条件",Rect2(x+w-228,y+450,228,54),"jade")
