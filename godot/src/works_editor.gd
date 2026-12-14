extends "res://src/bench_ink.gd"
## An in-world surveying lens, not a second farm. All brushes commit
## complete strokes against the revision seen on pointer-down.
const W=preload("res://src/works_core.gd")
const G=preload("res://src/world.gd")
const Fit=preload("res://src/screen_fit.gd")
const OFF=Vector2i(1100001,1100001)
const GROUP=["动力","变速","物流","加工","机架"]
const DOCK=["查看","转向","拆下","框选","收起"]
const ACTIONS=["inspect","turn","erase","copy","clear"]
const GUIDE=[
	["在山谷里造机器","挑选左边的零件，或在「全册」翻阅专机与工艺，再点地面安装。直轴、机架和输送带都能拖动连铺。点已有部件可看转速、移动、改参数。","所有机械架在地表上，农田和旧设备仍可使用。避开大树和房屋。查看时拖动平移，滚轮或双指缩放。","先试「图纸」里的巡田风车。把收割头转过麦田，看看背包中的小麦。离开这里，机械仍在本星运转。"],
	["一根轴，两种方向","铜色接头要面对面。点「接头」可逐个关闭四面接口，隔开不同转速的轴系。青色的线代表正在运转。","相邻齿轮啮合反转，大齿带小齿加倍转速。转速高会多耗动力。过载时多装风帆，或给重型支路装减速箱。","红框表示故障，点一下查看原因。两路动力转速不同会卡住。联轴器可从机械工坊的牵引轮取得动力。"],
	["把收成送进产线","进料斗按设置从背包取料。加工机只吃从邻格送来的原料。箭头指向出货处，收件箱把货物送回背包。","分流器交替直行和右转，筛选器让指定货物直行。可向地面设备送货，提货臂从身后货仓或旧设备拉货。","感应箱按库存、时段或附近农田控制传动。滚筒每圈推进一拍，在有钉的位置接通。试试让装配台按需启停。"],
	["拼一副能动的机架","先装转台或滑台，再从侧面拖出机架。相邻的工具头会组成一整块，一起旋转或往复。每组只接一台马达，最长伸出 24 格。","收割头、喷头、播种头在经过的田格工作。装货钩拿走货仓成品，卸货钩把它们投到沿途加工机。暂停时会显示装配原位。","换成履带车，就能自己开。选中底盘点驾驶，用方向键或十字键开过田野，耗尽燃料后自动从背包取煤。"],
	["保存自己的设计","底栏「框选」从一个角拖到对角，可跨星球复用设计。收藏时不复制燃料、货物和进度。收起选区会把余料归还背包。","图纸还可调用机械工坊的三个收藏槽。工坊的农机在这里是机架工具，需另接转台。加工机需要本地物流，感应条件请重新检查。","点「下一处」跳转到别处的动力源。每星球最多 1536 件，单张图纸 256 件。换星球时，原星球的机器保留进度并休眠。"]
]
var app
var art
var scene
var f
var view=[]
var cells={}
var meters={}
var run=true
var revision=-1
var planet=-1
var dock=Rect2()
var palette=Rect2()
var card=Rect2()
var field=Rect2()
var hits={}
var group=0
var chapter=5
var exhibit="solar"
var trail=[]
var batches=1
var manifest_lines=false
var use_stock=true
var shelf=0
var cargo=[]
var tool="inspect"
var brush=""
var facing=0
var mirror=0
var chosen="0"
var cursor=OFF
var start=OFF
var focus=""
var pilot=""
var page=""
var lesson=0
var choice=""
var opt=0
var threshold=1
var page_num=0
var pressure={}
var token=""
var old_point=Vector2.ZERO
var dragging=false
var pinch=false
var seen_rev=0
var pending=[]
var jumping=0
var elapsed=0.
var cooldown=0.
var pending_drive=[]
var _viewed=false
var _cool=0.
var _first=true
var _grid_cache={}
var _frame_period=.05
var _icon_time=0.

func mount(a,layer):
	app=a
	f=app.farm
	art=layer
	scene=a.world
	view=[scene.survey,scene.survey_yaw,scene.survey_pitch,scene.survey_size,scene.survey_center]
	scene.survey=true
	scene.survey_yaw=0.
	scene.survey_pitch=1.27
	scene.survey_size=11.7
	var here=scene.survey_center if view[0] else Vector2(f.s.player.x,f.s.player.z)
	scene.survey_center=here
	planet=int(f.s.planet)
	_read()
	if not cells and planet==0 and here.length()<10.:scene.survey_center=Vector2(-3.,.25)
	elif cells:
		var near=INF
		var nearest=Vector2.ZERO
		for k in cells:
			var candidate=Vector2(W.pos(k))
			if candidate.distance_to(here)<near:
				near=candidate.distance_to(here)
				nearest=candidate
		if near>5.:scene.survey_center=nearest
	_first=cells.is_empty()
	app.modal.add_child(self)
	Fit.place(self,app.safe_area,Vector2(1032,666))
	resized.connect(_layout)
	_layout()
	scene.apply_detail()
	scene.fit_survey()
	_viewed=true

func _exit_tree():
	if not _viewed or not is_instance_valid(scene) or not scene.is_inside_tree():return
	if app.playing and int(f.s.planet)==planet:
		scene.survey=view[0]
		scene.survey_yaw=view[1]
		scene.survey_pitch=view[2]
		scene.survey_size=view[3]
		scene.survey_center=view[4]
		scene.apply_detail()
		scene.camera_move()
		if scene.survey:scene.fit_survey()

func _layout():
	var edge=clampf(size.x*.207,214,270)
	card=Rect2(size.x-edge-14,77,edge+5,size.y-154)
	palette=Rect2(9,77,edge,size.y-154)
	dock=Rect2(9,size.y-70,size.x-18,61)
	field=Rect2(palette.end.x,75,card.position.x-palette.end.x,size.y-150)
	_cancel()

func _read():
	var m=W.land(f.s)
	cells=m.cells
	run=m.run
	meters=W.report(f)
	revision=int(W.state(f.s).rev)
	if focus and not cells.has(focus):focus=""
	if pending_drive and (pending_drive[1]!=revision or cooldown<=0.):
		var q=pending_drive[0]
		if cells.has(q) and cells[q].id=="rover" and pilot:
			pilot=q
			focus=q
			scene.pan_to(Vector2(W.pos(q)))
		pending_drive=[]
	if pilot and (not cells.has(pilot) or cells[pilot].id!="rover"):
		pilot=""
	if page in ["config","coupling"] and not focus:page=""
	if cells:_first=false
	_grid_cache.clear()

func _process(dt):
	if app.page!="works":return
	if f.s.planet!=planet:
		app.close()
		return
	cooldown-=dt
	elapsed+=dt
	_cool-=dt
	if _cool<=0. or revision!=W.state(f.s).rev:
		_read()
		_cool=.2
	if pilot and cooldown<=0. and not page and not pending_drive:
		for i in 4:
			if app.down([KEY_D,KEY_S,KEY_A,KEY_W][i]) or app.down([KEY_RIGHT,KEY_DOWN,KEY_LEFT,KEY_UP][i]) or (pressure and token=="drive"+str(i)):
				_drive(i)
				break
	if not pilot and not pressure and not page:
		var delta=Vector2(app.down(KEY_D)-app.down(KEY_A),app.down(KEY_S)-app.down(KEY_W))
		if delta:scene.pan_to(scene.survey_center+delta.limit_length()*dt*scene.survey_size*.62)
	if elapsed<_frame_period:return
	if not app.settings.reduced:_icon_time+=elapsed
	elapsed=0.
	queue_redraw()

func _cancel():
	pressure.clear()
	start=OFF
	cursor=OFF
	dragging=false
	pinch=false
	token=""

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:_cancel()

func _cmd(op,id="",p=Vector2i.ZERO,n=0,m=0,rev=-1):
	app.do("works",[op,id,p.x,p.y,n,m,planet,seen_rev if rev<0 else rev])
	app.audio.sound("remove" if op in ["erase","clear"] else "build" if op in ["put","line","stamp"] else "click")
	_read()
	queue_redraw()

func _select(next="inspect",id=""):
	tool=next
	brush=id
	focus=""
	pilot=""
	cursor=OFF
	page=""
	_first=false

func _inspect(k):
	_select()
	if not cells.has(k):return
	focus=k
	for i in W.GROUPS.size():
		if cells[k].id in W.GROUPS[i]:group=i

func back_step():
	_cancel()
	if page in ["manifest","commission"]:page="atlas"
	elif page:page=""
	elif pilot:pilot=""
	elif focus or tool!="inspect":_select()
	else:return false
	return true

func _viewport(p:Vector2)->Vector2:
	return get_global_transform_with_canvas()*p

func _local(p:Vector2)->Vector2:
	return get_global_transform_with_canvas().affine_inverse()*p

func _center(p:Vector2i,h=.0):
	var k=W.key(p)
	if not _grid_cache.has(k):
		var y=G.height(f.s,p.x,p.y)
		_grid_cache[k]=y
	return _local(scene.camera.unproject_position(Vector3(p.x,_grid_cache[k]+h,p.y)))

func _step():
	return get_viewport_rect().size.y/scene.survey_size/scale.y

func _point(p):
	if not field.has_point(p):return OFF
	var target=scene.pick(_viewport(p))
	var q=Vector2i(target.x,target.z) if target else OFF
	# Tall rotors and raised chutes extend beyond their ground footprint.
	if tool in ["inspect","turn","erase"] and not pilot:
		var dist=_step()*.43
		for k in art.visible_parts:
			var v=art.visible_parts[k]
			var mid=_local(scene.camera.unproject_position(v.node.position+Vector3.UP*.55))
			var next=p.distance_to(mid)
			if next<dist:
				q=W.pos(k)
				dist=next
	return q

func _zoom(at,prev,factor):
	var middle=get_viewport_rect().get_center()
	var q=scene.survey_center+scene.screen_delta(_viewport(prev)-middle)
	scene.survey_size=scene.survey_zoom(scene.survey_size*factor)
	scene.pan_to(q-scene.screen_delta(_viewport(at)-middle))

func _hit(p):
	for id in hits:
		if hits[id].has_point(p):return id
	return "field" if field.has_point(p) and not page else ""

func _input(e):
	if not is_instance_valid(app) or app.page!="works" or app.confirm.get_child_count():return
	if app.coach.guards(e): return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.pressed or e.echo:return
		var code=e.physical_keycode if e.physical_keycode else e.keycode
		seen_rev=revision
		if code==KEY_ESCAPE:
			if not back_step():app.close()
		elif not page:
			match code:
				KEY_R:_action("spin" if pilot else "rotate")
				KEY_SPACE:_action("play")
				KEY_DELETE,KEY_BACKSPACE:_action("remove" if focus else "erase")
				KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:_action("group"+str(code-KEY_1))
				KEY_MINUS:_action("out")
				KEY_EQUAL,KEY_PLUS:_action("in")
				KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_W,KEY_A,KEY_S,KEY_D:
					if pilot and cooldown<=0.:_drive([KEY_RIGHT,KEY_DOWN,KEY_LEFT,KEY_UP,KEY_D,KEY_S,KEY_A,KEY_W].find(code)%4)
		return
	if not (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):return
	get_viewport().set_input_as_handled()
	if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:return
	var p=_local(e.position)
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:_touch(-1,p,e.pressed)
		elif e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:back_step()
		elif e.pressed and field.has_point(p) and not page:
			_zoom(p,p,.85 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./.85)
	elif e is InputEventScreenTouch:
		if e.canceled:_cancel()
		else:_touch(e.index,p,e.pressed)
	else:_motion(e.index if e is InputEventScreenDrag else -1,p)
	queue_redraw()

func _motion(i,p):
	if not pressure.has(i):
		if i==-1 and not pressure:cursor=_point(p) if not page else OFF
		return
	var prev=pressure[i]
	pressure[i]=p
	if pinch:
		if pressure.size()==2 and not page:
			var other=pressure.values()[1 if pressure.keys()[0]==i else 0]
			_zoom((p+other)*.5,(prev+other)*.5,maxf(20.,prev.distance_to(other))/maxf(20.,p.distance_to(other)))
		return
	if p.distance_to(old_point)>8.:dragging=true
	if token.begins_with("drive") and not _hit(p).begins_with("drive"):token=""
	if dragging and token=="field" and tool=="inspect":
		scene.pan_to(scene.survey_center-scene.screen_delta(_viewport(p)-_viewport(prev)))
		cursor=OFF
	elif token.begins_with("part:") or token=="field":cursor=_point(p)

func _touch(i,p,down):
	if down:
		pressure[i]=p
		if pressure.size()>1:
			pinch=true
			start=OFF
			cursor=OFF
			token=""
			return
		_read()
		seen_rev=revision
		token=_hit(p)
		old_point=p
		if token=="field":
			start=_point(p)
			cursor=start
		elif token.begins_with("drive"):_drive(int(token.right(1)))
		return
	if not pressure.has(i):return
	pressure.erase(i)
	if pinch:
		if not pressure:_cancel()
		return
	var id=_hit(p)
	if id=="field":
		var pt=_point(p)
		if pt!=OFF and token.begins_with("part:"):
			_select("put",token.get_slice(":",1))
			_cmd("put",brush,pt,facing)
		elif pt!=OFF and token=="field" and start!=OFF:_commit(pt)
	elif token and id==token and not id.begins_with("drive"):_action(id)
	_cancel()

func _commit(pt):
	var k=W.key(pt)
	match tool:
		"inspect":
			if not dragging and not pilot:_inspect(k)
		"turn","erase":
			if cells.has(k):_cmd(tool,"",pt)
		"put":
			if brush in ["shaft","belt","arm"] and pt!=start:_cmd("line",brush,start,pt.x,pt.y)
			elif cells.has(k):_inspect(k)
			else:_cmd("put",brush,pt,facing)
		"stamp":
			var previous=revision
			_cmd("stamp",chosen,pt,facing,mirror)
			if revision!=previous:
				_select()
				if chosen=="6":_inspect(k)
		"move":
			if focus:
				var previous=revision
				_cmd("move","",W.pos(focus),pt.x,pt.y)
				if revision!=previous:_inspect(k)
		"copy","clear":
			pending=[tool,start,pt,seen_rev]
			if tool=="clear" or W.state(f.s).plan:page="confirm"
			else:_apply_area()

func _apply_area():
	_cmd(pending[0],"",pending[1],pending[2].x,pending[2].y,pending[3])
	_select()
	if pending[0]=="copy" and W.state(f.s).plan:
		chosen="plan"
		facing=0
		mirror=0
		page="plans"

func _drive(d,spin=0):
	if not pilot or pending_drive:return
	var p=W.pos(pilot)
	cooldown=.245
	var was=revision
	_cmd("drive","",p,d,spin,revision)
	if revision!=was:
		if not spin:p+=W.D[d]
		pilot=W.key(p)
		focus=pilot
		scene.pan_to(Vector2(p))
	elif app.guest and not spin:
		pending_drive=[W.key(p+W.D[d]),was]
		cooldown=.65

func _next_place():
	var keys=[]
	for k in cells:
		if cells[k].id in ["wind","steam","water","traction"] or cells[k].id in W.HUBS or cells[k].id in W.Atlas.SOURCES:keys.append(k)
	if not keys:keys=cells.keys()
	if not keys:return
	keys.sort()
	var k=keys[jumping%keys.size()]
	jumping+=1
	_inspect(k)
	var p=W.pos(k)
	scene.pan_to(Vector2(p)-Vector2.DOWN*G.height(f.s,p.x,p.y)/tan(scene.survey_pitch))

func _action(id):
	if id.begins_with("chapter:"):
		chapter=int(id.get_slice(":",1))
		exhibit=W.GROUPS[chapter][0]
		trail.clear()
	elif id.begins_with("study:"):
		exhibit=id.get_slice(":",1)
		trail.clear()
	elif id.begins_with("runs:"):
		batches=clampi(batches+int(id.get_slice(":",1)),1,120)
		page_num=0
	elif id.begins_with("source:"):
		page="atlas"
		trail.append(exhibit)
		exhibit=W.PRODUCTS[id.get_slice(":",1)].machine
		chapter=W.CHAPTER[exhibit]
	elif id.begins_with("shelf:"):
		shelf=int(id.get_slice(":",1))
		_load_cargo()
	elif id.begins_with("sell:"):
		var item=W.JOBS[exhibit][0]
		var n=int(id.get_slice(":",1))
		if f.s.inv.get(item,0)>=n:app.do("trade",[item,n,0])
	elif id.begins_with("group"):
		_select()
		group=int(id.right(1))
	elif id.begins_with("part:"):_select("put",id.get_slice(":",1))
	elif id.begins_with("plan:"):
		chosen=id.get_slice(":",1)
		facing=0
		mirror=0
	elif id.begins_with("item:"):choice=id.get_slice(":",1)
	elif id.begins_with("opt:"):
		var inverse=focus and cells[focus].id=="sensor" and opt>=W.SENSE.size()
		opt=int(id.get_slice(":",1))+(W.SENSE.size() if inverse else 0)
	elif id.begins_with("pin:"):opt^=1<<int(id.right(1))
	elif id.begins_with("mask:"):opt^=1<<int(id.right(1))
	elif id.begins_with("qty:"):threshold=clampi(threshold+int(id.get_slice(":",1)),1,120)
	elif id in ACTIONS:_select(id)
	else:
		match id:
			"atlas":
				if group>=5:chapter=group
				if focus and cells[focus].id in W.CHAPTER:
					exhibit=cells[focus].id
					chapter=W.CHAPTER[exhibit]
				elif brush in W.CHAPTER:exhibit=brush
				elif exhibit not in W.GROUPS[chapter]:exhibit=W.GROUPS[chapter][0]
				trail.clear()
				page="atlas"
			"return":
				exhibit=trail.pop_back()
				chapter=W.CHAPTER[exhibit]
			"equip":
				group=chapter
				_select("put",exhibit)
			"commission":
				page="commission"
				pending=[revision]
			"launch":
				_cmd("commission","made_airship",Vector2i.ZERO,0,0,pending[0])
				page="atlas"
			"manifest":
				batches=1
				page="manifest"
				manifest_lines=false
				use_stock=true
				page_num=0
			"materials","steps":
				manifest_lines=id=="steps"
				page_num=0
			"stock":
				use_stock=not use_stock
				page_num=0
			"atlas_back":page="atlas"
			"assemble","batch":
				group=chapter
				chosen=exhibit+("@"+str(batches) if id=="batch" else "")
				facing=0
				mirror=0
				_select("stamp")
			"close":app.close()
			"back":page=""
			"help":page="help"
			"play":_cmd("play")
			"plans":page="plans"
			"ok":_apply_area()
			"preview":
				if _first and not page:
					chosen="0"
					facing=0
					mirror=0
				_select("stamp")
				if cursor==OFF:cursor=Vector2i(scene.survey_center.round())
			"mirror":mirror=1-mirror
			"rotate":
				if focus and not page:_cmd("turn","",W.pos(focus))
				else:facing=(facing+1)&3
			"remove","toggle","take","refill":
				if focus:_cmd("erase" if id=="remove" else id,"",W.pos(focus))
			"move":tool="move"
			"next":_next_place()
			"pilot":
				pilot=focus
				scene.pan_to(Vector2(W.pos(focus)))
			"park":
				pilot=""
				pending_drive.clear()
			"spin":_drive(0,1)
			"coupling":
				page="coupling"
				opt=int(cells[focus].get("mask",15))
				pending=[revision]
			"polarity":opt=(opt+W.SENSE.size())%(2*W.SENSE.size())
			"commit_ports":
				_cmd("ports","",W.pos(focus),opt,0,pending[0])
				page=""
			"set":
				page="config"
				var t=cells[focus]
				opt=int(t.opt)
				choice=t.item
				threshold=int(t.level)
				page_num=0
				shelf=0
				if t.id in W.CHOICE or t.id in W.CROP:_load_cargo()
				pending=[revision]
			"apply":
				_cmd("set",choice,W.pos(focus),opt,threshold,pending[0])
				page=""
			"in","out":_zoom(field.get_center(),field.get_center(),.84 if id=="in" else 1./.84)
			"home":scene.pan_to(Vector2(f.s.player.x,f.s.player.z))
			"prev","forward":
				var dir=1 if id=="forward" else -1
				if page=="help":lesson=posmod(lesson+dir,GUIDE.size())
				elif page=="manifest":
					var bill=W.manifest(f,W.JOBS[exhibit][0],batches,use_stock)
					var total=bill.lines.size() if manifest_lines else bill.cost.size()
					page_num=posmod(page_num+dir,maxi(1,ceili(total/7.)))
				else:page_num=posmod(page_num+dir,maxi(1,ceili(cargo.size()/20.)))
	queue_redraw()


const RED=Color("c94a36")
const MINT=Color("3cb799")
const ETCH=Color("977552")
const TAB=Color("103239f7")
const HINT=["轻点查看零件，拖动画面，双指缩放","点零件，顺时针转过 90°","拆下一件并取回库存","从一角拖到对角，收藏整片机械","拖动框选，确认后拆除并取回库存"]

func _button(id,label,r,tone=TILE,px=18,enabled=true):
	if enabled:hits[id]=r
	var active=enabled and token==id
	var edge=SUN if tone==GOLD else BRONZE if tone==PAPER else JADE if tone==SEA else Color("42747a")
	var ink=BROWN if tone in [GOLD,PAPER] else IVORY
	if tone==RED:edge=Color("fc9970")
	if active:tone=tone.lightened(.19)
	if not enabled:
		tone=Color("506054")
		ink=Color("a6b4a8")
	box(r, tone, edge,8,2 if active or tone==GOLD else 1)
	if label:text_at(r.grow(-4),label,px,ink)

func _words(r,message,px=17,color=BROWN):
	var text=""
	var y=r.position.y
	for c in message:
		if FACE.get_string_size(text+c,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>r.size.x or c=="\n":
			text_at(Rect2(r.position.x,y,r.size.x,px+6),text,px,color,HORIZONTAL_ALIGNMENT_LEFT)
			y+=px+7
			text=""
		if c!="\n":text+=c
	text_at(Rect2(r.position.x,y,r.size.x,px+6),text,px,color,HORIZONTAL_ALIGNMENT_LEFT)

func _rule(x,y,w):
	line(Vector2(x,y),Vector2(x+w,y),Color("b78b55"),1.2)
	spark(Vector2(x+w*.5,y),6,BRONZE)

func _draw():
	if not app or not scene or not scene.is_inside_tree():return
	hits.clear()
	_landscape()
	_header()
	_parts()
	_inspector()
	_dock()
	if page:
		hits.clear()
		_dialog()

func _diamond(p:Vector2,s:float,c:Color,edge:Color):
	var y=s*sin(scene.survey_pitch)
	var r=Rect2(p.x-s*.5,p.y-y*.5,s,y)
	draw_rect(r,c)
	draw_rect(r,edge,false,1.5,true)

func _landscape():
	var step=_step()
	var anchor=Vector2i(scene.survey_center.round())
	var active=brush
	if dragging and token.begins_with("part:"):active=token.get_slice(":",1)
	var grid=tool!="inspect" or active!=""
	if grid:
		var col=Color("ffedb872")
		var y=step*sin(scene.survey_pitch)
		var origin=_center(anchor)
		var l=ceili(field.size.x/step*.5)+1
		var rows=ceili(field.size.y/y*.5)+1
		for i in range(-l,l+1):
			var x=origin.x+(i+.5)*step
			if x>field.position.x and x<field.end.x:line(Vector2(x,field.position.y),Vector2(x,field.end.y),col,1.)
		for i in range(-rows,rows+1):
			var z=origin.y+(i+.5)*y
			if z>field.position.y and z<field.end.y:line(Vector2(field.position.x,z),Vector2(field.end.x,z),col,1.)
	for k in art.visible_parts:
		if not meters.has(k) or not cells.has(k):continue
		var a=meters[k]
		var t=cells[k]
		var v=art.visible_parts[k]
		var p=_local(scene.camera.unproject_position(v.node.position+Vector3.UP*.49))
		var show=field.grow(step*.6).has_point(p)
		var q=_center(a.p,.18)
		if a.hub and (grid or not run):
			_diamond(q,step*.73,Color("223c425a"),SUN)
			_glyph(t.id,q,step*.54,0.,int(t.d))
		if not show:continue
		var good=a.rpm!=0 or t.id=="rover"
		var ink=LIGHT if good else SUN
		var issue=a.issue not in ["","已断开","空转","暂停","等待条件","全部断开"]
		if issue:ink=Color("ff795a")
		if not pilot:
			for d in a.sides:
				var neighbor=W.key(a.p+W.D[d])
				if d>1 or not meters.has(neighbor) or ((d+2)&3) not in meters[neighbor].sides:continue
				var b=art.visible_parts.get(neighbor)
				if not b:continue
				var next=_local(scene.camera.unproject_position(b.node.position+Vector3.UP*.49))
				var mid=(p+next)*.5
				var u=(next-p)*.21
				line(mid-u,mid+u,INK,5.)
				line(mid-u,mid+u,ink,2.4)
		if k==focus or issue:
			_diamond(p,step*.88,Color("11303423"),SUN if k==focus else ink)
		if t.id in W.JOBS and a.rpm and t.bag:
			var work_center=p-Vector2(0,step*.37)
			var ratio=float(t.progress)/W.period(t)
			var work_len=step*.54
			line(work_center-Vector2(work_len*.5,0),work_center+Vector2(work_len*.5,0),INK,5.)
			if ratio>.01:line(work_center-Vector2(work_len*.5,0),work_center+Vector2(work_len*(ratio-.5),0),LIGHT,2.5)
		if t.id=="arm" and t.opt and step>24:
			disc(p+Vector2(0,-step*.22),9.,INK)
			text_at(Rect2(p+Vector2(-8,-step*.22-9),Vector2(16,18)),str(int(t.opt)),12,SUN)
		if t.id in W.JOBS or t.id in W.CONVEYORS or t.id in W.HUBS or t.id in ["feed","lift","drill"]:
			var d=int(t.d)
			if t.id in ["belt","runner"] and a.rpm<0:d=(d+2)%4
			var exits=[d] if t.id!="crosswise" else []
			if t.id in W.BRANCH or t.id in W.Atlas.SORTERS:
				var branch=W.side_exit(t)
				exits.append(branch)
				if t.id in ["fanout","crosswise"]:exits.append((branch+2)&3)
			for side in exits:
				var tail=p+VEC[side]*step*.32
				disc(tail,step*.119,INK)
				arrow(tail,VEC[side],SUN if side==d else LIGHT,step*.121)
			if k==focus and t.id in ["bridge","chute"]:
				var end=p+VEC[d]*step*Vector2(1.,sin(scene.survey_pitch))*(2 if t.id=="bridge" else 3)
				draw_dashed_line(p,end,SUN,2.5,6.)
				ring(end,step*.23,SUN,2.)
		if t.out:
			var badge=p+Vector2(-.29,-.27)*step
			disc(badge,10.,INK)
			text_at(Rect2(badge.x-9,badge.y-10,18,20),str(W.qty(t.out)),13,SUN)
		if k==focus and (t.id in W.STROKE or t.id=="bearing"):
			var base=_center(a.p,.62)
			for u in a.body.get("units",[]):
				if cells[u].id=="arm":continue
				var rel=Vector2(W.pos(u)-a.p)
				var joints=a.body.paths.get(u,[])
				if t.id=="bearing" and not joints:
					draw_set_transform_matrix(Transform2D(Vector2.RIGHT,Vector2.DOWN*sin(scene.survey_pitch),base))
					ring(Vector2.ZERO,rel.length()*step,Color("fde594a0"),1.4)
					draw_set_transform(Vector2.ZERO)
				elif t.id in W.Atlas.TRAVEL or joints:
					var path=PackedVector2Array()
					for n in 49:
						var loc=W.body_point(Vector2.ZERO,rel,t,n/48.,joints)
						path.append(base+loc*Vector2(1.,sin(scene.survey_pitch))*step)
					draw_polyline(path,Color("ffedb88f"),1.5,true)
				else:
					var first=base+rel*Vector2(1.,sin(scene.survey_pitch))*step
					var last=first+VEC[int(t.d)]*step*float(t.opt)*Vector2(1.,sin(scene.survey_pitch))
					draw_dashed_line(first,last,SUN,2.,7.)
	if cursor==OFF or page:return
	var plan={}
	if dragging and token.begins_with("part:"):plan[W.key(cursor)]=W.spec(active,facing)
	elif tool=="stamp":plan=W.stamp(f.s,chosen,cursor,facing,mirror)
	elif tool in ["copy","clear"] and start!=OFF:
		var a=_center(start,.35)
		var b=_center(cursor,.35)
		var r=Rect2(a,b-a).abs().grow(step*.47)
		draw_rect(r,Color("b049324a") if tool=="clear" else Color("64eebe40"))
		draw_rect(r,SUN,false,3.)
		return
	elif tool=="put":
		if active in ["shaft","belt","arm"] and start!=OFF and start!=cursor:plan=W.line_plan(active,start,cursor,cells)
		else:plan[W.key(cursor)]=W.spec(active,facing)
	elif tool=="move" and focus:plan[W.key(cursor)]=cells[focus]
	if plan:
		for k in plan:
			var pt=W.pos(k)
			var ok=W.can_place(f.s,cells,k)
			var p=_center(pt,.25)
			_diamond(p,step*.94,Color("104945c9") if ok else Color("a72d20c2"),LIGHT if ok else Color("fc7853"))
			_glyph(plan[k].id,p,step*.68,0.,int(plan[k].d))
			arrow(p+VEC[int(plan[k].d)]*step*.36,VEC[int(plan[k].d)],SUN,step*.12)
	elif not dragging:_diamond(_center(cursor,.22),step*.96,Color("ffe19041"),IVORY)

func _header():
	box(Rect2(9,9,size.x-18,60),TAB,ETCH,12,2)
	gear(Vector2(44,39),22.,12,_icon_time*.36)
	text_at(Rect2(73,10,130,57),"大地机械",26,IVORY)
	var end=size.x-17
	var total=0
	var bad=0
	for a in meters.values():
		if a.rpm!=0:total+=1
		elif a.issue not in ["已断开","等待条件","暂停","空转","全部断开",""]:bad+=1
	var mid=Rect2(207,12,end-678,53)
	var status="%s    %d 件    %d 运转"%[f.regions[int(f.s.planet)],cells.size(),total]
	if bad:status+="    %d 待检"%bad
	text_at(mid,status,18,LIGHT if not bad else SUN)
	_button("next","下一处",Rect2(end-457,16,103,46),TILE,18,not cells.is_empty())
	_button("help","手册",Rect2(end-347,16,78,46))
	_button("plans","图纸",Rect2(end-262,16,78,46),GOLD)
	_button("play","Ⅱ  暂停" if run else "▷  启动",Rect2(end-177,16,110,46),SEA if run else GOLD)
	_button("close","×",Rect2(end-59,16,52,46),RED,29)

func _parts():
	box(palette,TAB,ETCH,12,2)
	var inner=palette.grow(-10)
	var w=inner.size.x
	var x=inner.position.x
	var y=inner.position.y
	var section=(w-12.)/3.
	for i in 6:
		var r=Rect2(x+(i%3)*(section+6),y+floori(i/3.)*53,section,47)
		if i<5:_button("group"+str(i),GROUP[i],r,GOLD if i==group else TILE,18)
		else:_button("atlas","全册",r,GOLD if group>=5 else SEA)
	var palette_ids=W.GROUPS[group]
	var rows=3 if palette_ids.size()>8 else 4
	var cols=3 if rows==3 else 2
	var h=(inner.size.y-116)/rows
	w=(w+6.)/cols
	for i in palette_ids.size():
		var id=palette_ids[i]
		var r=Rect2(x+i%cols*w,y+111+floori(float(i)/cols)*h,w-6,h-6)
		var highlight=brush==id
		_button("part:"+id,"",r,GOLD if highlight else TILE)
		if id in W.CHAPTER:
			var stripe=Color(W.Atlas.TINT[W.CHAPTER[id]-5])
			line(r.position+Vector2(11.,3.),r.position+Vector2(r.size.x-11.,3.),SUN if highlight else stripe,2.)
		var center=r.get_center()-Vector2(0,12)
		_glyph(id,center,minf(minf(r.size.x-6,r.size.y-28),77.),_icon_time*.72 if highlight else 0.,facing if highlight else 0)
		text_at(Rect2(r.position.x+2,r.end.y-30,r.size.x-4,28),W.PART[id][0],17,BROWN if highlight else PAPER)

func _dock():
	box(dock,TAB,ETCH,12,2)
	var x=dock.position.x+8
	var y=dock.position.y+7
	var w=clampf(size.x*.082,77.,119.)
	for i in ACTIONS.size():
		_button(ACTIONS[i],DOCK[i],Rect2(x,y,w,47),GOLD if tool==ACTIONS[i] else TILE)
		x+=w+7
	var end=dock.end.x-9
	var coords=cursor if cursor!=OFF else Vector2i(scene.survey_center.round())
	var hint="拖动平移  ·  双指缩放"
	if tool in ACTIONS:hint=HINT[ACTIONS.find(tool)]
	elif tool=="stamp":hint="点选位置放下整张图纸"
	elif tool=="put":hint="点地面安装  ·  R 转向"
	elif tool=="move":hint="点空地安放零件"
	if pilot:hint="方向键驾驶  ·  R 转弯"
	text_at(Rect2(x+5,y,end-219-x,24),hint,16,IVORY)
	text_at(Rect2(x+5,y+23,end-219-x,24),"X  %d      Z  %d"%[coords.x,coords.y],15,FAINT)
	_button("out","－",Rect2(end-206,y,53,47),TILE,23)
	_button("home","回原处",Rect2(end-146,y,86,47))
	_button("in","＋",Rect2(end-53,y,53,47),TILE,23)

func _inspector():
	box(card,PAPER,BRONZE,13,3)
	box(card.grow(-6),Color.TRANSPARENT,Color("c58e50"),8,1)
	for a in [-1,1]:
		for b in [-1,1]:nail(card.get_center()+Vector2(a,b)*(card.size*.5-Vector2(10,10)),4.)
	var r=card.grow(-17)
	var x=r.position.x
	var y=r.position.y
	var w=r.size.x
	var bottom=r.end.y
	if focus and cells.has(focus) and tool!="move":
		_device(r,cells[focus],meters[focus])
		return
	if tool=="put":
		var part=W.PART[brush]
		text_at(Rect2(x,y,w,41),part[0],26,BROWN)
		_rule(x,y+48,w)
		var p=Vector2(x+w*.5,y+122)
		disc(p,56,NIGHT)
		ring(p,55,BRONZE,3.)
		for d in W.ports({"id":brush,"d":facing}):line(p+VEC[d]*34,p+VEC[d]*62,GOLD,8.)
		_glyph(brush,p,86.,_icon_time,facing)
		_words(Rect2(x,y+193,w,111),part[3],18)
		if part[2]>0:text_at(Rect2(x,bottom-166,w,40),"额定负载   %d W"%part[2],18,SEA)
		_button("rotate","朝向   "+DIR[facing]+"    旋转",Rect2(x,bottom-108,w,49),SEA)
		_button("inspect","完成放置",Rect2(x,bottom-52,w,49),PAPER)
	elif tool=="stamp":
		text_at(Rect2(x,y,w,41),_title(chosen),22,BROWN)
		_rule(x,y+48,w)
		var plan=W.stamp(f.s,chosen,Vector2i.ZERO,facing,mirror)
		_mini(Rect2(x,y+65,w,143),plan)
		var tip="点地面铺设。红格有障碍，请避开树木、房屋和其他机械。"
		if chosen.begins_with("forge_"):
			var runs=W.line_order(chosen).runs
			tip="从背包取料 %d 批，取满后料斗停机。成品自动送回。" % runs if runs else "落地即连续从背包取料，成品自动送回。停用料斗可停止进料。"
		_words(Rect2(x,y+224,w,105),tip,17)
		_button("rotate","旋转",Rect2(x,bottom-108,w*.48,49),SEA)
		_button("mirror","镜像",Rect2(x+w*.52,bottom-108,w*.48,49),GOLD if mirror else PAPER)
		_button("inspect","取消铺设",Rect2(x,bottom-52,w,49),PAPER)
	elif _first:
		text_at(Rect2(x,y,w,41),"第一台机器",23,BROWN)
		_rule(x,y+46,w)
		_mini(Rect2(x,y+59,w,127),W.stamp(f.s,"0",Vector2i.ZERO,0,0))
		text_at(Rect2(x,y+193,w,31),"巡田风车",21,SEA)
		_words(Rect2(x,y+231,w,100),"在左侧麦田安放转台，风帆会带着机架旋转。收割头扫过麦穗，收成回到背包。",17)
		_button("preview","试装巡田风车",Rect2(x,bottom-111,w,49),SEA)
		_button("plans","更多图纸",Rect2(x,bottom-55,w,49),PAPER)
	else:
		var idx=ACTIONS.find(tool)
		var title="移位" if idx<0 else DOCK[idx]
		text_at(Rect2(x,y,w,41),"现场  /  "+title,22,BROWN)
		_rule(x,y+46,w)
		var mid=Vector2(x+w*.5,y+118)
		gear(mid+Vector2(-19,8),41.,20,_icon_time*.34,GOLD,SEA)
		gear(mid+Vector2(30,-23),22.,10,-_icon_time*.68,JADE,NIGHT)
		var text="点一块空地移动这件零件。库存和进度随设备一起移动。" if idx<0 else [
			"轻点零件查看传动、仓内货物和故障。想让机械动起来，先选左边的机架，再拼一副工具头。",
			"轻点零件，旋转接头或出货方向。动力轴的箭头和输送带的箭头可以不同。",
			"轻点零件拆下。原料与成品归还背包，余燃、储能和加工进度会清空。",
			"从一个角拖到对角，框选要收藏的部分。图纸可旋转、镜像，也可带去其他星球。",
			"从一个角拖到对角，批量收起机械。原料与成品归还背包，储能与进度会清空。"
		][idx]
		_words(Rect2(x,y+187,w,140),text,17)
		_rule(x,bottom-140,w)
		text_at(Rect2(x,bottom-133,w,33),"加工批次    %d"%int(f.s.stats.get("works_produce",0)),18,BROWN)
		text_at(Rect2(x,bottom-101,w,33),"运输件次    %d"%int(f.s.stats.get("works_move",0)),18,SEA)
		_button("plans" if tool=="inspect" else "inspect","铺一份图纸" if tool=="inspect" else "完成",Rect2(x,bottom-52,w,49),SEA)

func _inventory(stock):
	var list=[]
	for item in stock:
		if list.size()>=2:
			list.append("…")
			break
		list.append(f.items[item].name+" ×"+str(int(stock[item])))
	return "  ".join(list)

func _device(r,t,a):
	var x=r.position.x
	var y=r.position.y
	var w=r.size.x
	var z=r.end.y
	var part=W.PART[t.id]
	text_at(Rect2(x,y,w,33),part[0]+"   "+DIR[int(t.d)],23,BROWN)
	_rule(x,y+39,w)
	var p=Vector2(x+33,y+85)
	disc(p,32,NIGHT)
	_glyph(t.id,p,53,_icon_time if a.rpm else 0.,int(t.d),t.on,int(t.opt))
	var status=a.issue if a.issue else "运转中"
	if t.id in W.JOBS and not a.issue:
		var job=W.recipe(f,t.item)
		if f.s.tech<job.tech:status="科技不足"
		elif W.qty(t.out)>=24:status="成品已满"
		else:
			for item in job.cost:
				if t.bag.get(item,0)<job.cost[item]:
					status="缺"+f.items[item].name
					break
	if t.id=="rover" and not a.issue:status="驾驶中" if pilot else "待命"
	if t.id=="feed" and not a.issue:
		if t.opt and t.count>=t.opt:status="已取足" if not t.out else "末件出料"
		elif not f.s.inv.get(t.item,0):status="背包缺货"
	if t.id=="bin" and W.qty(t.out)>=120:status="仓库已满"
	text_at(Rect2(x+69,y+53,w-69,30),status,19,RED if a.issue else SEA)
	var speed="%s 转/分"%str(snappedf(a.rpm,.01))
	if t.id=="rover":speed="余燃 %d 格"%int(t.stock)
	text_at(Rect2(x+69,y+84,w-69,32),speed,17,BROWN)
	if pilot:
		text_at(Rect2(x,y+123,w,35),"车厢    "+(_inventory(t.out) if t.out else "空"),17,BROWN)
		var width=minf((w-10)/3.,56.)
		var center=x+w*.5
		var top=y+163
		for d in 4:
			var loc=Vector2(center,top+88)+VEC[d]*61
			_button("drive"+str(d),DIR[d],Rect2(loc.x-width*.5,loc.y-27,width,54),SEA,26)
		_button("spin","转",Rect2(center-width*.5,top+61,width,54),GOLD,21)
		text_at(Rect2(x,z-114,w,39),"背包煤炭   %d"%int(f.s.inv.get("coal",0)),17,BROWN)
		_button("take","收货",Rect2(x,z-54,w*.48,50),SEA)
		_button("park","停车",Rect2(x+w*.52,z-54,w*.48,50),TILE)
		return
	var watts="负载  %d / %d W"%[a.load,a.power]
	if t.id=="rover":watts="背包煤炭    %d"%int(f.s.inv.get("coal",0))
	if t.id not in W.LINK and t.id not in W.TOOLS and t.id!="rover":
		_button("coupling","接头",Rect2(x,y+112,66,41),GOLD,16)
		text_at(Rect2(x+69,y+119,w-69,33),"%d / %d W"%[a.load,a.power],16,BROWN)
	else:text_at(Rect2(x,y+122,w,30),watts,17,BROWN)
	box(Rect2(x,y+156,w,7),Color("c39866"),BRONZE,3,1)
	if a.load>0:box(Rect2(x,y+156,w*minf(1.,a.load/maxf(a.power,1.)),7),RED if a.load>a.power else SEA,Color.TRANSPARENT,3,0)
	var details=[]
	var option=""
	if t.id in W.JOBS:
		var job=W.recipe(f,t.item)
		details.append(_inventory(job.cost)+" → "+f.items[t.item].name+" ×"+str(int(job.count)))
		details.append("原料   "+(_inventory(t.bag) if t.bag else "等待来料"))
		if W.JOBS[t.id].size()>1:option="换配方"
	elif t.id in W.CHOICE or t.id in W.CROP:
		option="选物品"
		details.append("指定   "+f.items[t.item].name)
		if t.id=="feed" and t.opt:details.append("限量取料   %d / %d"%[t.count,t.opt])
		elif t.id in W.Atlas.LOGIC:details.append("库存阈值   %d 件"%int(t.level))
		else:details.append("背包   %d"%int(f.s.inv.get(("seed_" if t.id in W.CROP and t.id!="picker" else "")+t.item,0)))
	elif t.id in W.Atlas.LOGIC or t.id in W.ADJUST:
		option="设阈值"
		details.append("阈值    %d"%int(t.level))
		details.append(part[3])
	elif t.id in W.Atlas.CAMS:
		var cam=W.Atlas.CAMS[t.id]
		details.append("第 %d 拍   /   %d 拍"%( [int(t.step)+1,cam[2]] ))
		details.append("出轴已接通" if t.step<cam[1] else "出轴已断开")
	elif t.id=="arm":
		option="调关节"
		details.append("关节   "+W.JOINTS[int(t.opt)])
		details.append("串联最多 6 个活动关节")
		details.append("活动支路不可闭环")
	elif t.id=="clutch":
		option="改频道"
		details.append("联控频道    %d"%(int(t.level)-1))
		details.append("手稿   relay %d 1"%(int(t.level)-1))
	elif t.id=="sensor":
		option="设条件"
		details.append(("取反    " if t.opt>=W.SENSE.size() else "条件    ")+W.SENSE[int(t.opt)%W.SENSE.size()])
		if int(t.opt)%W.SENSE.size() in [4,5,6,7,8]:details.append("阈值    %d 件"%int(t.level))
	elif t.id=="drum":
		option="调节拍"
		var beats=""
		for i in 8:beats+=("●" if (int(t.opt)&(1<<i)) else "○")
		details.append(beats)
		details.append("第 %d 拍"%(int(t.step)+1))
	elif t.id=="bell":
		option="改音高"
		details.append("音高   "+W.MUSIC[int(t.opt)])
	elif t.id in W.HUBS:
		if t.id in W.STROKE:option="设行程"
		if t.id=="rover":option="驾驶"
		details.append("联动零件   %d 件"%a.body.units.size())
		if t.id in W.STROKE:details.append("行程   %d 格"%int(t.opt))
	elif t.id=="spring":details.append("储能   %d%%"%roundi(t.stock/54.))
	elif t.id=="steam" or t.id in W.Atlas.FUEL:details.append("余燃   %d 秒"%ceili(t.stock*.2))
	if t.out:details.append("出料   "+_inventory(t.out))
	if not details:
		_words(Rect2(x,y+178,w,103),part[3],16)
	else:
		for i in details.size():text_at(Rect2(x,y+175+i*28,w,28),details[i],17,SEA if not i else BROWN)
		text_at(Rect2(x,y+261,w,29),"累计    %d"%int(t.count),16,QUIET)
	var btn=(w-6)*.5
	if option:_button("pilot" if t.id=="rover" else "set",option,Rect2(x,z-163,btn,49),GOLD)
	elif t.id in W.CHAPTER:_button("atlas","查图册",Rect2(x,z-163,btn,49),PAPER)
	else:_button("help","手册",Rect2(x,z-163,btn,49),PAPER)
	if t.id=="feed" and t.opt and t.count>=t.opt and not t.out:
		_button("refill","再取一轮",Rect2(x+btn+6,z-163,btn,49),SEA,17)
	else:_button("take","收货",Rect2(x+btn+6,z-163,btn,49),SEA,18,not t.out.is_empty() or not t.bag.is_empty())
	_button("toggle","停用" if t.on else "启用",Rect2(x,z-108,btn,49),TILE if t.on else GOLD)
	_button("move","移位",Rect2(x+btn+6,z-108,btn,49),PAPER)
	_button("rotate","转向",Rect2(x,z-53,btn,49),SEA)
	_button("remove","拆下",Rect2(x+btn+6,z-53,btn,49),RED)


func _title(id):
	if id.begins_with("forge_"):return W.PART[W.line_order(id).machine][0]+"产线"
	if id=="plan":return "我的图纸"
	if id.begins_with("b"):return "工坊 "+str(int(id.right(1))+1)
	return W.NAMES[int(id)]

func _mini(r,plan):
	box(r,NIGHT,BRONZE,9,2)
	if not plan:
		text_at(r,"还没有收藏",19,FAINT)
		return
	var extent=Rect2i(W.pos(plan.keys()[0]),Vector2i.ONE)
	for k in plan:extent=extent.merge(Rect2i(W.pos(k),Vector2i.ONE))
	var unit=minf(58.,minf((r.size.x-14)/extent.size.x,(r.size.y-12)/extent.size.y))
	var top=r.get_center()-Vector2(extent.size-Vector2i.ONE)*unit*.5
	for k in plan:
		var t=plan[k]
		var p=top+Vector2(W.pos(k)-extent.position)*unit
		if unit<14.:disc(p,unit*.36,LIGHT if t.id in W.TOOLS else GOLD)
		else:
			for d in W.ports(t):line(p,p+VEC[d]*unit*.5,BRONZE,maxf(2.,unit*.14))
			_glyph(t.id,p,unit*.84,0.,int(t.d))

func _dialog():
	draw_rect(Rect2(Vector2(-2,-2),size+Vector2(4,4)),Color("041820b6"))
	if page=="atlas":
		_atlas()
		return
	if page in ["manifest","commission"]:
		_manifest()
		return
	var dim=Vector2(852,556) if page!="confirm" else Vector2(556,229)
	var r=Rect2(((size-dim)*.5).floor(),dim)
	box(r,PAPER,BRONZE,15,3)
	box(r.grow(-8),Color.TRANSPARENT,Color("b4824a"),9,1)
	var inside=r.grow(-25)
	var x=inside.position.x
	var y=inside.position.y
	var w=inside.size.x
	var bottom=inside.end.y
	if page=="confirm":
		var copy=pending[0]=="copy"
		text_at(Rect2(x,y,w,46),"覆盖收藏的图纸？" if copy else "收起选区中的机械？",24,BROWN)
		text_at(Rect2(x,y+54,w,41),"库存与进度留在原处。" if copy else "余料回到背包，储能和进度会清空。",18,QUIET)
		_button("back","取消",Rect2(x,bottom-53,w*.47,50),PAPER)
		_button("ok","确定",Rect2(x+w*.53,bottom-53,w*.47,50),RED)
		return
	_button("back","×",Rect2(x+w-54,y,54,47),RED,25)
	_rule(x,y+61,w)
	if page=="plans":
		text_at(Rect2(x,y,w-62,48),"设计图纸    /    "+_title(chosen),25,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		var names=["0","1","2","3","4","5","6","plan","b0","b1","b2"]
		for i in names.size():
			var id=names[i]
			var old=id.begins_with("b")
			var a=Rect2(x+i%2*154,y+83+floori(i*.5)*61,146,52)
			if old:a=Rect2(x+(i-8)*103,y+364,94,50)
			_button("plan:"+id,_title(id),a,GOLD if chosen==id else PAPER if old else SEA,18)
		text_at(Rect2(x,y+332,302,27),"机械工坊收藏槽",18,QUIET)
		_button("copy","框选收藏",Rect2(x,bottom-53,302,50),SEA,18,not cells.is_empty())
		var plan=W.stamp(f.s,chosen,Vector2i.ZERO,facing,mirror)
		var info="工坊布局会转换为地面零件。农机需要机架，原料需要输送带，感应条件请重新检查。"
		if chosen.begins_with("forge_"):
			var runs=W.line_order(chosen).runs
			info="料斗会按 %d 批的份额取料，成品自动送回背包。"%runs if runs else "自动从背包取料并将成品送回。接通即运行，停用料斗可停止进料。"
		elif chosen=="plan":info="框选你自己的设计，可跨星球复用。只复制布局和参数，不会复制货物。"
		elif not chosen.begins_with("b"):info=W.NOTES[int(chosen)]
		_mini(Rect2(x+326,y+82,w-326,226),plan)
		_words(Rect2(x+328,y+329,w-331,103),info,19)
		_button("rotate","旋转  %d°"%(facing*90),Rect2(x+326,bottom-53,121,50),PAPER)
		_button("mirror","镜像",Rect2(x+456,bottom-53,104,50),GOLD if mirror else PAPER)
		_button("preview","安放图纸  ·  %d 件"%plan.size(),Rect2(x+569,bottom-53,w-569,50),SEA,18,not plan.is_empty())
	elif page=="help":
		text_at(Rect2(x,y,w-61,45),"手册    /    "+GUIDE[lesson][0],25,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		var icons=[["wind","shaft","reaper"],["junction","large","traction"],["sower","sensor","drum"],["traction","pump","reaper"],["press","bell","small"]]
		for i in 3:
			var a=Rect2(x,y+85+i*113,79,79)
			box(a,NIGHT,BRONZE,9)
			engraving(icons[lesson][i],a.get_center(),68.,_icon_time)
			_words(Rect2(x+99,a.position.y+3,w-101,98),GUIDE[lesson][i+1],19)
		_pager(inside,lesson,GUIDE.size())
	elif page=="coupling" and focus and cells.has(focus):
		var t=cells[focus]
		text_at(Rect2(x,y,w-72,46),W.PART[t.id][0]+"    /    传动接头",25,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
		_words(Rect2(x,y+76,w,65),"点选需要连通的方向。关闭接头会隔断相邻轴系的传动，货物仍可通过。旋转零件时接头也会一起旋转。",18)
		var middle=Vector2(x+w*.5,y+279)
		for side in 4:
			var d=(int(t.d)+side)&3
			var on=(opt&(1<<side))!=0
			var spot=middle+VEC[d]*(190 if d%2==0 else 114)
			line(middle,spot,GOLD if on else QUIET,9. if on else 3.)
			_button("mask:"+str(side),DIR[d]+("  接通" if on else "  断开"),Rect2(spot.x-71,spot.y-26,142,53),SEA if on else PAPER,19)
		disc(middle,63,NIGHT)
		_glyph(t.id,middle,102.,0.,int(t.d))
		_button("commit_ports","应用接头设置",Rect2(x+w-215,bottom-53,215,51),SEA)
	elif page=="config" and focus and cells.has(focus):
		_config(inside,cells[focus])

func _pager(r,i,n):
	_button("prev","上一页",Rect2(r.position.x,r.end.y-53,136,51),PAPER)
	_button("forward","下一页",Rect2(r.position.x+242,r.end.y-53,136,51),PAPER)
	text_at(Rect2(r.position.x+139,r.end.y-53,101,51),"%d  /  %d"%[i+1,n],18,BROWN)

func _config(r,t):
	var x=r.position.x
	var y=r.position.y
	var w=r.size.x
	var bottom=r.end.y
	var id=t.id
	text_at(Rect2(x,y,w-68,46),W.PART[id][0]+"    /    工作设置",25,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	if id in W.CHOICE:
		var tabs=["全部","作物","精品","工艺","背包"]
		for i in tabs.size():
			_button("shelf:"+str(i),tabs[i],Rect2(x+i*162,y+76,152,47),SEA if shelf==i else PAPER)
	elif id=="arm":
		_words(Rect2(x,y+76,w,66),"活动关节只带动远离动力台的一侧。每个分支可串联 6 个关节，避免跨关节闭环。履带车使用刚性连接。",18)
	elif id in W.CROP:
		text_at(Rect2(x,y+76,w,50),"选择作物   ·   数字为背包中的"+("作物数量" if id=="picker" else "普通种子数量"),18,BROWN)
	else:_words(Rect2(x,y+76,w,66),W.PART[id][3],18)
	var options=[]
	var labels=[]
	var cols=4
	if id in W.CHOICE or id in W.CROP or id in W.JOBS:
		if id in W.JOBS:options=W.JOBS[id]
		else:
			options=cargo.slice(page_num*20,mini(cargo.size(),(page_num+1)*20))
			_pager(r,page_num,maxi(1,ceili(cargo.size()/20.)))
		if not options:text_at(Rect2(x,y+196,w,49),"背包里还没有可选的货物",20,QUIET)
		cols=5 if options.size()>4 else maxi(1,options.size())
		var width=(w+8.)/cols
		for i in options.size():
			var item=options[i]
			var count=int(f.s.inv.get(("seed_" if id in W.CROP and id!="picker" else "")+item,0))
			_button("item:"+item,f.items[item].name+"  "+str(count),Rect2(x+i%cols*width,y+133+floori(float(i)/cols)*56,width-8,49),SEA if item==choice else PAPER)
		if id in W.Atlas.LOGIC:_threshold_bar(Rect2(x,y+368,w,52),"库存阈值")
		if id in W.JOBS:
			var job=W.recipe(f,choice)
			text_at(Rect2(x,y+244,w,47),_inventory(job.cost)+"   →   "+f.items[choice].name+" ×"+str(int(job.count)),21,BROWN)
			text_at(Rect2(x,y+312,w,47),"更换配方会把当前库存放回背包",18,QUIET)
		text_at(Rect2(x+383,bottom-53,192,51),"已选   "+f.items[choice].name,18,SEA)
	elif id in W.Atlas.LOGIC or id in W.ADJUST:
		var label="每批件数" if id=="quota" else "单价阈值" if id=="value" else "库存阈值"
		_threshold_bar(Rect2(x,y+214,w,61),label)
		text_at(Rect2(x,y+308,w,43),"可调范围    1 — 120",19,QUIET)
	elif id=="clutch":
		text_at(Rect2(x,y+154,w,54),"联控频道    %d"%(threshold-1),26,BROWN)
		var steps=[-10,-1,1,10]
		for i in 4:_button("qty:"+str(steps[i]),"%+d"%steps[i],Rect2(x+99+i*154,y+234,141,55),SEA,20)
		text_at(Rect2(x,y+326,w,44),"接通   relay %d 1        断开   relay %d 0"%[threshold-1,threshold-1],20,SEA)
		text_at(Rect2(x,y+374,w,42),"可选 0 到 119 号频道。指令只作用于当前星球。",18,QUIET)
	elif id=="drum":
		for i in 8:
			var open=(opt&(1<<i))!=0
			_button("pin:"+str(i),"%d   %s"%[i+1,"响" if open else "休"],Rect2(x+i%4*202,y+177+floori(i*.25)*82,194,69),SEA if open else PAPER,21)
		text_at(Rect2(x,y+342,w,52),"每圈走一拍   ·   反转时倒序播放",19,QUIET)
	else:
		if id=="arm":labels=W.JOINTS
		elif id=="sensor":labels=W.SENSE
		elif id=="bell":labels=W.MUSIC
		else:
			for i in 16:labels.append("%d 格"%(i+1))
		for i in labels.size():
			var value=i+1 if id in W.STROKE else i
			var current=opt%W.SENSE.size() if id=="sensor" else opt
			_button("opt:"+str(value),labels[i],Rect2(x+i%4*202,y+143+floori(i*.25)*64,194,55),SEA if value==current else PAPER,19)
		if id=="arm":
			text_at(Rect2(x,y+312,w,42),"转台一周或滑轨一次往返为一个周期。伸缩沿关节箭头进行。",18,SEA)
		if id=="sensor":
			_button("polarity","✓  取反" if opt>=W.SENSE.size() else "满足条件时接通",Rect2(x,bottom-53,206,51),GOLD if opt>=W.SENSE.size() else TILE,18)
		if id=="sensor" and opt%W.SENSE.size() in [4,5,6,7,8]:
			var steps=[-10,-1,1,10]
			text_at(Rect2(x,y+348,236,54),"触发阈值   %d 件"%threshold,20,BROWN)
			for i in 4:_button("qty:"+str(steps[i]),"%+d"%steps[i],Rect2(x+246+i*112,y+348,101,54),PAPER,19)
	_button("apply","应用设置",Rect2(x+w-215,bottom-53,215,51),SEA,20)

func _threshold_bar(r,label):
	var steps=[-10,-1,1,10]
	text_at(Rect2(r.position.x,r.position.y,230,r.size.y),"%s    %d"%[label,threshold],21,BROWN)
	for i in 4:
		_button("qty:"+str(steps[i]),"%+d"%steps[i],Rect2(r.position.x+244+i*141,r.position.y,132,r.size.y),SEA,20)

func _load_cargo():
	page_num=0
	cargo=[]
	if cells[focus].id in W.CROP:
		cargo=W.SEEDS
		return
	for id in W.CARGO:
		if shelf==1 and not f.crops.has(id):continue
		if shelf==2 and not id.begins_with("rare_"):continue
		if shelf==3 and id not in W.PRODUCTS:continue
		if shelf==4 and not f.s.inv.get(id,0):continue
		cargo.append(id)

func _glyph(id,p,diameter,angle,dir=0,active=true,pins=85):
	var motif=W.PART[id][1]
	if id not in W.CHAPTER or diameter<26.:
		engraving(motif,p,diameter,angle,dir,active,pins)
		return
	var tint=Color(W.Atlas.TINT[W.CHAPTER[id]-5])
	var scale_=diameter/80.
	if id in W.Atlas.TEETH:
		gear(p,diameter*.46,W.TEETH[id],angle,tint)
		return
	if id in W.Atlas.TRAVEL:
		var route=PackedVector2Array()
		var hub=W.spec(id,dir,"",1)
		var bounds=Rect2()
		for i in 49:
			var pt=W.body_point(Vector2.ZERO,Vector2(-.3,-.35),hub,i/48.)
			bounds=bounds.expand(pt)
			route.append(pt)
		var zoom=diameter*.78/maxf(bounds.size.x,bounds.size.y)
		for i in route.size():route[i]=p+(route[i]-bounds.get_center())*zoom
		draw_polyline(route,INK,6.*scale_,true)
		draw_polyline(route,SUN,3.*scale_,true)
		gear(route[posmod(int(angle*9.),48)],diameter*.16,8,angle,tint)
		return
	if id in W.Atlas.CAMS:
		var cam=W.Atlas.CAMS[id]
		for i in cam[2]:
			var start=angle+i*TAU/cam[2]
			draw_arc(p,diameter*.37,start+.055,start+TAU/cam[2]-.055,22,SUN if i<cam[1] else BRONZE,diameter*.144,true)
		gear(p,diameter*.255,10,-angle,tint)
		return
	if id in W.Atlas.TIMERS:
		var times=[6,10,14,18,0,12,1,0]
		var start=times[W.GROUPS[9].find(id)]*TAU/24.-PI*.5
		disc(p,diameter*.435,PAPER)
		ring(p,diameter*.44,BRONZE,diameter*.059)
		draw_arc(p,diameter*.329,start,start+TAU*(.25 if id in ["vigil","early"] else .5 if id in ["odd","even","cycle"] else 1./6.),24,tint,diameter*.14,true)
		line(p,p+Vector2.from_angle(angle)*diameter*.306,INK,3.*scale_)
		line(p,p+Vector2.from_angle(start)*diameter*.22,RED,4.*scale_)
		nail(p,4.*scale_)
		return
	if id in ["forge_airship","forge_boat","forge_globe","forge_hamper","forge_show","forge_chime","forge_horse","forge_siren","forge_tapestry","forge_scope","forge_beacon"]:
		draw_set_transform(p,0.,Vector2.ONE*scale_)
		_collector(id,angle,tint)
		draw_set_transform(Vector2.ZERO)
		return
	if id.begins_with("forge_"):
		var product=W.PRODUCTS[W.JOBS[id][0]]
		draw_set_transform(p,0.,Vector2.ONE*scale_)
		box(Rect2(-32,-21,64,49),tint.darkened(.3),INK,6)
		box(Rect2(-28,-25,56,30),tint,BRONZE,4,1)
		for side in [-1,1]:
			_blade(Vector2(27*side,-18),Vector2(27*side,27),5.,GOLD)
			nail(Vector2(27*side,-19),2.8)
		box(Rect2(-36,23,72,9),BRONZE,INK,2)
		line(Vector2(-33,25),Vector2(33,25),SUN,2.)
		for i in product.turns:
			var pip=Vector2((i-(product.turns-1)*.5)*6.,18)
			disc(pip,2.,IVORY)
		draw_set_transform(Vector2.ZERO)
		engraving(motif,p-Vector2(0,diameter*.113),diameter*.674,angle,dir,active,pins)
		if product.tech:spark(p+Vector2(29,-24)*scale_,(4.+product.tech)*scale_,SUN)
		return
	engraving(motif,p,diameter*.87,angle,dir,active,pins)
	var code=""
	if id in W.Atlas.RATIOS:code=str(snappedf(W.Atlas.RATIOS[id],.01))
	elif id in W.Atlas.LOGIC:code=["≥","<","▲","▼","&","|","≠","="][W.GROUPS[10].find(id)]
	elif id in W.Atlas.ROUTERS:code=["×2","→","+2","+3","3","→","↔","N"][W.GROUPS[11].find(id)]
	else:code=W.PART[id][0].left(1)
	if code and diameter>=44.:
		var badge=p+Vector2(26,20)*scale_
		disc(badge,13.*scale_,INK)
		disc(badge,11.5*scale_,tint)
		text_at(Rect2(badge-Vector2(10,11)*scale_,Vector2(20,22)*scale_),code,maxi(11,roundi(14.*scale_)),INK)

func _atlas():
	var dim=Vector2(1000,630)
	var r=Rect2(((size-dim)*.5).floor(),dim)
	box(r,PAPER,BRONZE,14,3)
	box(r.grow(-8),Color.TRANSPARENT,Color("bd8546"),9,1)
	var x=r.position.x+24
	var y=r.position.y+23
	var production=chapter>=15
	gear(Vector2(x+24,y+24),23.,14,_icon_time*.34,BRONZE)
	text_at(Rect2(x+60,y,183,48),"发明家图册",26,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	_button("chapter:5","机械零件",Rect2(x+243,y,150,50),SEA if production else GOLD,20)
	_button("chapter:15","工业专机",Rect2(x+402,y,150,50),GOLD if production else SEA,20)
	if production:_button("manifest","备料单",Rect2(x+563,y,111,50),TILE)
	if trail:_button("return","回到 "+W.PART[trail.back()][0],Rect2(x+685,y,197,50),SEA)
	else:text_at(Rect2(x+685,y,197,50),"星币   %d"%int(f.s.money),19,QUIET)
	_button("back","×",Rect2(x+896,y,55,50),RED,26)
	_rule(x,y+64,952)
	for i in 10:
		var n=i+(15 if production else 5)
		var cell=Rect2(x+i%5*116,y+81+floori(i/5.)*58,109,51)
		_button("chapter:"+str(n)+(":tab" if i==0 else ""),W.LABELS[n],cell,GOLD if n==chapter else PAPER,17)
	var ink=Color(W.Atlas.TINT[chapter-5])
	var left=Rect2(x,y+208,573,375)
	box(left,NIGHT,BRONZE,10,2)
	for i in 8:
		var id=W.GROUPS[chapter][i]
		var cell=Rect2(x+11+i%4*139.5,y+220+floori(i/4.)*179,132,171)
		var hot=id==exhibit
		_button("study:"+id,"",cell,SEA if hot else TILE)
		if hot:box(cell,Color.TRANSPARENT,SUN,8,3)
		var p=cell.get_center()+Vector2(0,-27)
		disc(p,48,NIGHT)
		ring(p,47,ink if hot else Color("467379"),1.6)
		for j in 4:
			var axis=Vector2.from_angle(j*PI*.5)
			line(p+axis*44,p+axis*49,SUN if hot else FAINT,1.8)
		_glyph(id,p,83.,_icon_time if hot else 0.)
		text_at(Rect2(cell.position.x+5,cell.position.y+110,122,29),W.PART[id][0],19,IVORY)
		var caption=W.PRODUCTS[W.JOBS[id][0]].name if production else "%d W"%W.PART[id][2] if W.PART[id][2] else "动力源"
		if id in W.Atlas.TEETH:caption="%d 齿"%W.TEETH[id]
		if id in W.Atlas.CAMS:caption="%d / %d 拍"%[W.Atlas.CAMS[id][1],W.Atlas.CAMS[id][2]]
		if id in W.Atlas.RATIOS:caption="%d 转/分"%roundi(30.*W.Atlas.RATIOS[id])
		text_at(Rect2(cell.position.x+4,cell.position.y+138,124,25),caption,16,SUN if hot else FAINT)
	var col=x+593
	var width=358
	var part=W.PART[exhibit]
	var top=y+81
	box(Rect2(col,top,width,502),Color("f1d49b"),Color("b27b47"),9,1)
	col+=13
	width-=26
	text_at(Rect2(col,top+10,width-81,40),part[0],25,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	text_at(Rect2(col+width-78,top+11,78,39),"%d W"%part[2] if part[2] else "动力源",19,SEA)
	if not production:
		var p=Vector2(col+width*.5,top+163)
		disc(p,99,NIGHT)
		ring(p,98,BRONZE,4.)
		for i in 36:
			var axis=Vector2.from_angle(TAU*i/36.)
			line(p+axis*87,p+axis*(95 if i%3==0 else 91),SUN if i%3==0 else ink,2.)
		_glyph(exhibit,p,146.,_icon_time)
		_rule(col,top+281,width)
		_words(Rect2(col+5,top+301,width-10,129),part[3],20,BROWN)
		_button("equip","选用"+part[0],Rect2(col,top+431,width,56),SEA,21)
		return
	var item=W.JOBS[exhibit][0]
	var job=W.PRODUCTS[item]
	var open=f.s.tech>=job.tech
	var available=int(f.s.inv.get(item,0))
	var unit=f.price(item)
	text_at(Rect2(col,top+53,width,31),"每 %d 圈  ·  %s ×%d  ·  科技 %d"%[job.turns,job.name,job.count,job.tech],18,SEA if open else RED)
	_rule(col,top+97,width)
	text_at(Rect2(col,top+100,width,33),"点青色条目追溯上游工艺",16,QUIET)
	var i=0
	for mat in job.cost:
		var have=int(f.s.inv.get(mat,0))
		var need=job.cost[mat]
		var slot=Rect2(col,top+137+i*51,width,45)
		var label="%s ×%d"%[f.items[mat].name,need]
		if mat in W.PRODUCTS:
			_button("source:"+mat,label+"     ·     持有 %d   ‹"%have,slot,SEA,17)
		else:
			box(slot,PAPER,Color("c69256"),7,1)
			text_at(slot,label+"     ·     持有 %d"%have,17,BROWN if have>=need else RED)
		i+=1
	_rule(col,top+299,width)
	text_at(Rect2(col,top+303,width,35),"背包  %d 件     ·     单价  %d 星币"%[available,unit],18,BROWN)
	_button("sell:1","售 1 件",Rect2(col,top+343,160,47),PAPER,18,available>=1)
	if item=="made_airship":_button("commission","星艇入港",Rect2(col+171,top+343,161,47),SEA,18,available>=1 and open)
	else:_button("sell:10","售 10 件",Rect2(col+171,top+343,161,47),PAPER,18,available>=10)
	text_at(Rect2(col,top+393,width,34),"整线自动取料，成品送回背包" if open else "研究科技 %d 级后可生产"%job.tech,16,QUIET if open else RED)
	_button("equip","单台放置",Rect2(col,top+431,160,56),GOLD,19)
	_button("assemble","整线铺设",Rect2(col+171,top+431,161,56),SEA,19,open)

func _manifest():
	var small=page=="commission"
	var dim=Vector2(600,277) if small else Vector2(974,616)
	var r=Rect2(((size-dim)*.5).floor(),dim)
	box(r,PAPER,BRONZE,14,3)
	box(r.grow(-8),Color.TRANSPARENT,Color("bd8546"),9,1)
	var inner=r.grow(-24)
	var x=inner.position.x
	var y=inner.position.y
	var width=inner.size.x
	var bottom=inner.end.y
	var item=W.JOBS[exhibit][0]
	var job=W.PRODUCTS[item]
	if small:
		text_at(Rect2(x,y,width,45),"让月桂号入港？",24,BROWN)
		_rule(x,y+57,width)
		_words(Rect2(x+16,y+78,width-32,91),"消耗一艘月桂号星艇，获得一艘星际飞船。现在可从星图往返各星球，已入港的星艇无法取回出售。",19)
		_button("atlas_back","保留星艇",Rect2(x,bottom-52,263,52),PAPER)
		_button("launch","确认入港",Rect2(x+278,bottom-52,274,52),SEA)
		return
	var bill=W.manifest(f,item,batches,use_stock)
	var lines=bill.lines
	var inputs=bill.cost.keys()
	var total=lines.size() if manifest_lines else inputs.size()
	var pages=maxi(1,ceili(total/7.))
	page_num=mini(page_num,pages-1)
	text_at(Rect2(x,y,317,46),"备料单  /  "+job.name,25,BROWN,HORIZONTAL_ALIGNMENT_LEFT)
	_button("materials","原料合计",Rect2(x+331,y,129,48),SEA if manifest_lines else GOLD)
	_button("steps","加工顺序",Rect2(x+468,y,129,48),GOLD if manifest_lines else SEA)
	_button("stock","✓  扣除中间品" if use_stock else "从零计算",Rect2(x+606,y,168,48),SEA if use_stock else PAPER)
	_button("atlas_back","回图册",Rect2(x+786,y,140,48),TILE)
	_rule(x,y+62,width)
	var body=Rect2(x,y+79,588,414)
	box(body,NIGHT,BRONZE,9)
	var header=["工艺路线","成品","批数","余量"] if manifest_lines else ["原料","需要","背包","尚缺"]
	var widths=[210,139,108,105]
	var left=x+12
	for i in 4:
		text_at(Rect2(left,y+82,widths[i],36),header[i],17,SUN)
		left+=widths[i]
	for row in 7:
		var index=page_num*7+row
		if index>=total:break
		var slot=Rect2(x+10,y+122+row*52,568,46)
		var data=[]
		if manifest_lines:
			var line_item=lines[index][0]
			var output=W.PRODUCTS[line_item]
			data=[W.PART[output.machine][0],output.name,str(lines[index][1]),str(lines[index][2])]
			if item!=line_item:_button("source:"+line_item,"",slot,SEA)
			else:box(slot,TILE,JADE,7,1)
		else:
			var raw=inputs[index]
			var have=int(f.s.inv.get(raw,0))
			var need=bill.cost[raw]
			var missing=maxi(0,need-have)
			data=[f.items[raw].name,str(need),str(have),str(missing) if missing else "齐备"]
			box(slot,TILE if row%2==0 else Color("193e47"),Color("42747a"),7,1)
		left=x+12
		for i in 4:
			var color=LIGHT if i==3 and data[i]=="齐备" else SUN if i==3 else IVORY
			text_at(Rect2(left,slot.position.y,widths[i],46),data[i],18,color)
			left+=widths[i]
	if not total:text_at(body,"中间品齐备，可以开始最后一道工序。",18,LIGHT)
	_pager(inner,page_num,pages)
	var col=x+606
	box(Rect2(col,y+79,320,414),Color("f1d49b"),Color("b27b47"),9,1)
	_glyph(exhibit,Vector2(col+160,y+155),116.,_icon_time)
	text_at(Rect2(col+5,y+225,310,34),"目标  %d 批    ·    %s ×%d"%[batches,job.name,batches*job.count],19,BROWN)
	for i in 4:
		var step=[-10,-1,1,10][i]
		_button("runs:"+str(step),"%+d"%step,Rect2(col+10+i*76,y+271,70,47),PAPER,19)
	_rule(col+15,y+333,290)
	text_at(Rect2(col+5,y+346,310,34),"共 %d 道工艺  ·  约 %d 秒"%[lines.size(),bill.seconds],18,SEA)
	_words(Rect2(col+16,y+388,288,91),"按 30 转/分串行估算，未计运输。青色行可查上游专机。限量图纸仅铺设最后一道工序。",16,QUIET)
	_button("batch","限量图纸   ·   %d 批"%batches,Rect2(col,bottom-53,320,51),SEA,19,f.s.tech>=job.tech)

# Illustrated end products, drawn locally in an 80-unit dial.
func _collector(id,angle,tint):
	var bob=sin(angle*2.)*1.85
	var ink=INK
	var brass=GOLD
	var shade=Color("783f34")
	var blue=Color("62c8ca")
	var red=Color("cf563f")
	match id:
		"forge_airship":
			for i in [-1,1]:
				line(Vector2(10*i,5+bob),Vector2(8*i,19+bob),brass,2.)
			box(Rect2(-11,15+bob,23,10),shade,ink,4)
			line(Vector2(-10,15+bob),Vector2(12,15+bob),brass,3.)
			for j in 3:disc(Vector2(-6+j*6,20+bob),1.55,blue)
			for side in [-1,1]:
				draw_colored_polygon(PackedVector2Array([Vector2(-23,bob-6),Vector2(-35,bob-6+16*side),Vector2(-20,bob-6+11*side)]),red)
			box(Rect2(-28,-23+bob,61,33),brass,ink,16)
			box(Rect2(-25,-20+bob,54,23),IVORY,brass,11,1)
			for dx in [-15,1,17]:
				draw_arc(Vector2(dx+28,bob-6),32,PI-.48,PI+.48,16,shade,3.,true)
				draw_arc(Vector2(dx+27,bob-6),32,PI-.48,PI+.48,16,SUN,1.5,true)
			line(Vector2(-26,1+bob),Vector2(29,1+bob),shade,2.)
			spark(Vector2(5,-9+bob),7.,red)
			gear(Vector2(-27,16+bob),8.,8,angle,brass)
		"forge_boat":
			_blade(Vector2(0,-30),Vector2(0,18),4.,brass)
			draw_colored_polygon(PackedVector2Array([Vector2(3,-25),Vector2(26,8),Vector2(3,8)]),PAPER)
			draw_colored_polygon(PackedVector2Array([Vector2(-4,-19),Vector2(-26,8),Vector2(-4,8)]),red)
			_blade(Vector2(-23,15),Vector2(25,15),5.,brass)
			box(Rect2(-21,15,43,10),shade,ink,4)
			for i in 3:disc(Vector2(-11+i*11,19),2.,IVORY)
			for i in 4:draw_arc(Vector2((i-1.5)*15,24+bob),8,.27,PI-.27,9,blue,2.5,true)
		"forge_globe":
			var origin=Vector2(0,-4)
			_blade(Vector2(-12,29),Vector2(12,29),5.,brass)
			disc(origin,23,blue)
			ring(origin,23,brass,3.)
			for i in 3:
				var loop=PackedVector2Array()
				for j in 25:
					var a=j*TAU/24.
					loop.append(origin+Vector2(21*cos(a)*sin(i*PI/3.+angle),21*sin(a)))
				draw_polyline(loop,SEA,1.8,true)
			draw_arc(origin,30,-1.15,2.15,31,SUN,3.7,true)
			_blade(Vector2(-23,5),Vector2(23,-13),2.5,SUN)
			spark(Vector2(-12,-14),6.,IVORY)
		"forge_hamper":
			box(Rect2(-23,-7,46,36),tint,ink,6)
			box(Rect2(-27,-13,54,13),red,ink,5)
			box(Rect2(-4,-13,8,42),SUN,shade,2,1)
			for i in [-1,1]:
				ring(Vector2(i*9,-20+bob),8.,brass,4.)
				line(Vector2(i*5,-13),Vector2(i*18,-6),SUN,3.)
			nail(Vector2(0,-13),5.)
		"forge_siren":
			for i in 5:
				var h=19+7*(4-i)
				box(Rect2(i*11-27,19-h,10,h),brass,shade,3,1)
				line(Vector2(i*11-24,21-h),Vector2(i*11-24,14),IVORY,2.)
				disc(Vector2(i*11-22,19-h),5,INK)
				ring(Vector2(i*11-22,19-h),5,SUN,1.5)
			box(Rect2(-31,12,62,13),shade,ink,4)
			gear(Vector2(1,16),13,10,angle,brass)
		"forge_scope":
			_blade(Vector2(-14,27),Vector2(0,2),4.,brass)
			_blade(Vector2(14,27),Vector2(0,2),4.,brass)
			_blade(Vector2(-24,12),Vector2(12,-10),10.,brass)
			_blade(Vector2(-7,2),Vector2(21,-15),17.,JADE)
			disc(Vector2(21,-15),13,ink)
			disc(Vector2(21,-15),10,blue)
			ring(Vector2(21,-15),11,SUN,2.)
			spark(Vector2(18,-18+bob),6,IVORY)
			nail(Vector2.ZERO,5.)
		"forge_chime":
			box(Rect2(-23,-13,46,43),shade,ink,5)
			_blade(Vector2(-28,-11),Vector2(0,-31),5.,brass)
			_blade(Vector2(28,-11),Vector2(0,-31),5.,brass)
			disc(Vector2(0,5),16,PAPER)
			ring(Vector2(0,5),16,brass,2.)
			line(Vector2(0,5),Vector2(0,5)+Vector2.from_angle(angle)*13,ink,3.)
			line(Vector2(0,5),Vector2(-6,11),red,3.)
			nail(Vector2(0,5),3.)
		"forge_tapestry":
			box(Rect2(-20,-20,40,48),JADE,brass,3)
			_blade(Vector2(-27,-24),Vector2(27,-24),5.,brass)
			for i in 7:line(Vector2(-18+i*6,27),Vector2(-18+i*6+bob,32),PAPER,2.)
			for i in 3:
				var p=Vector2.ZERO+Vector2(0,i*10-8)
				line(p+Vector2(-15,3),p+Vector2(-4,-3),IVORY,2.)
				line(p+Vector2(-4,-3),p+Vector2(15,3),SUN,2.)
		"forge_beacon":
			box(Rect2(-14,-12,28,41),IVORY,ink,5)
			for i in 2:line(Vector2(-12,i*18+6),Vector2(12,i*18-3),red,7.)
			box(Rect2(-18,-24,36,17),brass,ink,5)
			spark(Vector2(0,-16),9.+bob,IVORY)
			for side in [-1,1]:line(Vector2(side*21,-16),Vector2(side*33,-16+bob),SUN,3.)
			_blade(Vector2(-21,28),Vector2(21,28),4.,brass)
		_:
			box(Rect2(-25,-20,50,46),shade,ink,6)
			box(Rect2(-21,-17,42,34),tint,brass,4,1)
			for i in [-1,1]:_blade(Vector2(i*24,-23),Vector2(i*24,25),4.,brass)
			gear(Vector2(2,bob),15,12,angle,brass)
			_blade(Vector2(-30,27),Vector2(30,27),5.,SUN)
			spark(Vector2(1,-25),8.,IVORY)
