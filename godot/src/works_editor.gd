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
	["在山谷里造机器","挑选左边的零件，再点地面安装。直轴、机架和输送带都能拖动连铺。点已有部件可看转速、移动、改参数。","所有机械架在地表上，农田和旧设备仍可使用。避开大树和房屋。查看时拖动平移，滚轮或双指缩放。","先试「图纸」里的巡田风车。把收割头转过麦田，看看背包中的小麦。离开这里，机械仍在本星运转。"],
	["一根轴，两种方向","铜色接头要面对面。点「接头」可逐个关闭四面接口，隔开不同转速的轴系。青色的线代表正在运转。","相邻齿轮啮合反转，大齿带小齿加倍转速。转速高会多耗动力。过载时多装风帆，或给重型支路装减速箱。","红框表示故障，点一下查看原因。两路动力转速不同会卡住。联轴器可从机械工坊的牵引轮取得动力。"],
	["把收成送进产线","进料斗按设置从背包取料。加工机只吃从邻格送来的原料。箭头指向出货处，收件箱把货物送回背包。","分流器交替直行和右转，筛选器让指定货物直行。可向地面设备送货，提货臂从身后货仓或旧设备拉货。","感应箱按库存、时段或附近农田控制传动。滚筒每圈推进一拍，在有钉的位置接通。试试让装配台按需启停。"],
	["拼一副能动的机架","先装转台或滑台，再从侧面拖出机架。相邻的工具头会组成一整块，一起旋转或往复。每组只接一台马达，最长伸出 16 格。","收割头、喷头、播种头在经过的田格工作。装货钩拿走货仓成品，卸货钩把它们投到沿途加工机。暂停时会显示装配原位。","换成履带车，就能自己开。选中底盘点驾驶，用方向键或十字键开过田野，耗尽燃料后自动从背包取煤。"],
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
	if page:page=""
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
		if cells[k].id in ["wind","steam","water","traction","rover","bearing","slide"]:keys.append(k)
	if not keys:keys=cells.keys()
	if not keys:return
	keys.sort()
	var k=keys[jumping%keys.size()]
	jumping+=1
	_inspect(k)
	var p=W.pos(k)
	scene.pan_to(Vector2(p)-Vector2.DOWN*G.height(f.s,p.x,p.y)/tan(scene.survey_pitch))

func _action(id):
	if id.begins_with("group"):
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
			"remove","toggle","take":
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
				pending=[revision]
			"apply":
				_cmd("set",choice,W.pos(focus),opt,threshold,pending[0])
				page=""
			"in","out":_zoom(field.get_center(),field.get_center(),.84 if id=="in" else 1./.84)
			"home":scene.pan_to(Vector2(f.s.player.x,f.s.player.z))
			"prev","forward":
				var dir=1 if id=="forward" else -1
				if page=="help":lesson=posmod(lesson+dir,GUIDE.size())
				else:page_num=posmod(page_num+dir,ceili(W.Factory.ITEMS.size()/20.))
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
			engraving(W.PART[t.id][1],q,step*.54,0.,int(t.d))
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
		if t.id in W.JOBS or t.id in ["feed","belt","split","sort","lift","drill","bearing","slide"]:
			var d=int(t.d)
			if t.id=="belt" and a.rpm<0:d=(d+2)%4
			var tail=p+VEC[d]*step*.32
			disc(tail,step*.119,INK)
			arrow(tail,VEC[d],SUN,step*.121)
			if t.id in ["split","sort"]:
				var branch=(d+(-1 if t.level==1 else 1))&3
				tail=p+VEC[branch]*step*.32
				disc(tail,step*.116,INK)
				arrow(tail,VEC[branch],LIGHT,step*.116)
		if t.out:
			var badge=p+Vector2(-.29,-.27)*step
			disc(badge,10.,INK)
			text_at(Rect2(badge.x-9,badge.y-10,18,20),str(W.qty(t.out)),13,SUN)
		if k==focus and t.id in ["slide","bearing"]:
			var base=_center(a.p,.62)
			for u in a.body.get("units",[]):
				if cells[u].id=="arm":continue
				var rel=Vector2(W.pos(u)-a.p)
				if t.id=="bearing":
					draw_set_transform_matrix(Transform2D(Vector2.RIGHT,Vector2.DOWN*sin(scene.survey_pitch),base))
					ring(Vector2.ZERO,rel.length()*step,Color("fde594a0"),1.4)
					draw_set_transform(Vector2.ZERO)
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
			engraving(W.PART[plan[k].id][1],p,step*.68,0.,int(plan[k].d))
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
		else:_button("inspect","查看",r,SEA if tool=="inspect" else TILE)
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
		var center=r.get_center()-Vector2(0,12)
		engraving(W.PART[id][1],center,minf(minf(r.size.x-6,r.size.y-28),77.),_icon_time*.72 if highlight else 0.,facing if highlight else 0)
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
		engraving(part[1],p,86.,_icon_time,facing)
		_words(Rect2(x,y+193,w,111),part[3],18)
		if part[2]>0:text_at(Rect2(x,bottom-166,w,40),"额定负载   %d W"%part[2],18,SEA)
		_button("rotate","朝向   "+DIR[facing]+"    旋转",Rect2(x,bottom-108,w,49),SEA)
		_button("inspect","完成放置",Rect2(x,bottom-52,w,49),PAPER)
	elif tool=="stamp":
		text_at(Rect2(x,y,w,41),_title(chosen),22,BROWN)
		_rule(x,y+48,w)
		var plan=W.stamp(f.s,chosen,Vector2i.ZERO,facing,mirror)
		_mini(Rect2(x,y+65,w,143),plan)
		_words(Rect2(x,y+224,w,105),"点地面铺设。红格有障碍，请避开树木、房屋和其他机械。",17)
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
	engraving(part[1],p,53,_icon_time if a.rpm else 0.,int(t.d),t.on,int(t.opt))
	var status=a.issue if a.issue else "运转中"
	if t.id in W.JOBS and not a.issue:
		var job=f.crafts[t.item]
		if f.s.tech<job.tech:status="科技不足"
		elif W.qty(t.out)>=24:status="成品已满"
		else:
			for item in job.cost:
				if t.bag.get(item,0)<job.cost[item]:
					status="缺"+f.items[item].name
					break
	if t.id=="rover" and not a.issue:status="驾驶中" if pilot else "待命"
	if t.id=="feed" and not a.issue and not f.s.inv.get(t.item,0):status="背包缺货"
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
		var job=f.crafts[t.item]
		details.append(_inventory(job.cost)+" → "+f.items[t.item].name+" ×"+str(int(job.count)))
		details.append("原料   "+(_inventory(t.bag) if t.bag else "等待来料"))
		if W.JOBS[t.id].size()>1:option="换配方"
	elif t.id in ["feed","sort","sower"]:
		option="选物品"
		details.append("指定   "+f.items[t.item].name)
		if t.id!="sort":details.append("背包   %d"%int(f.s.inv.get(("seed_" if t.id=="sower" else "")+t.item,0)))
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
		if t.id=="slide":option="设行程"
		if t.id=="rover":option="驾驶"
		details.append("联动零件   %d 件"%a.body.units.size())
		if t.id=="slide":details.append("行程   %d 格"%int(t.opt))
	elif t.id=="spring":details.append("储能   %d%%"%roundi(t.stock/54.))
	elif t.id=="steam":details.append("余燃   %d 秒"%ceili(t.stock*.2))
	if t.out:details.append("出料   "+_inventory(t.out))
	if not details:
		_words(Rect2(x,y+178,w,103),part[3],16)
	else:
		for i in details.size():text_at(Rect2(x,y+175+i*28,w,28),details[i],17,SEA if not i else BROWN)
		text_at(Rect2(x,y+261,w,29),"累计    %d"%int(t.count),16,QUIET)
	var btn=(w-6)*.5
	if option:_button("pilot" if t.id=="rover" else "set",option,Rect2(x,z-163,btn,49),GOLD)
	else:_button("help","手册",Rect2(x,z-163,btn,49),PAPER)
	_button("take","收货",Rect2(x+btn+6,z-163,btn,49),SEA,18,not t.out.is_empty() or not t.bag.is_empty())
	_button("toggle","停用" if t.on else "启用",Rect2(x,z-108,btn,49),TILE if t.on else GOLD)
	_button("move","移位",Rect2(x+btn+6,z-108,btn,49),PAPER)
	_button("rotate","转向",Rect2(x,z-53,btn,49),SEA)
	_button("remove","拆下",Rect2(x+btn+6,z-53,btn,49),RED)


func _title(id):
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
			engraving(W.PART[t.id][1],p,unit*.84,0.,int(t.d))

func _dialog():
	draw_rect(Rect2(Vector2(-2,-2),size+Vector2(4,4)),Color("041820b6"))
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
		if chosen=="plan":info="框选你自己的设计，可跨星球复用。只复制布局和参数，不会复制货物。"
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
		engraving(W.PART[t.id][1],middle,102.,0.,int(t.d))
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
	_words(Rect2(x,y+76,w,66),W.PART[id][3],18)
	var options=[]
	var labels=[]
	var cols=4
	if id in ["feed","sort","sower"] or id in W.JOBS:
		if id in ["feed","sort"]:
			var items=W.Factory.ITEMS
			options=items.slice(page_num*20,mini(items.size(),(page_num+1)*20))
			_pager(r,page_num,ceili(items.size()/20.))
		elif id=="sower":options=W.SEEDS
		else:options=W.JOBS[id]
		cols=5 if options.size()>4 else options.size()
		var width=(w+8.)/cols
		for i in options.size():
			var item=options[i]
			var count=int(f.s.inv.get(("seed_" if id=="sower" else "")+item,0))
			_button("item:"+item,f.items[item].name+"  "+str(count),Rect2(x+i%cols*width,y+145+floori(float(i)/cols)*64,width-8,55),SEA if item==choice else PAPER)
		if id in W.JOBS:
			var job=f.crafts[choice]
			text_at(Rect2(x,y+244,w,47),_inventory(job.cost)+"   →   "+f.items[choice].name+" ×"+str(int(job.count)),21,BROWN)
			text_at(Rect2(x,y+312,w,47),"更换配方会把当前库存放回背包",18,QUIET)
		text_at(Rect2(x+383,bottom-53,192,51),"已选   "+f.items[choice].name,18,SEA)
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
		if id=="sensor":labels=W.SENSE
		elif id=="bell":labels=W.MUSIC
		else:
			for i in 16:labels.append("%d 格"%(i+1))
		for i in labels.size():
			var value=i+1 if id=="slide" else i
			var current=opt%W.SENSE.size() if id=="sensor" else opt
			_button("opt:"+str(value),labels[i],Rect2(x+i%4*202,y+143+floori(i*.25)*64,194,55),SEA if value==current else PAPER,19)
		if id=="sensor":
			_button("polarity","✓  取反" if opt>=W.SENSE.size() else "满足条件时接通",Rect2(x,bottom-53,206,51),GOLD if opt>=W.SENSE.size() else TILE,18)
		if id=="sensor" and opt%W.SENSE.size() in [4,5,6,7,8]:
			var steps=[-10,-1,1,10]
			text_at(Rect2(x,y+348,236,54),"触发阈值   %d 件"%threshold,20,BROWN)
			for i in 4:_button("qty:"+str(steps[i]),"%+d"%steps[i],Rect2(x+246+i*112,y+348,101,54),PAPER,19)
	_button("apply","应用设置",Rect2(x+w-215,bottom-53,215,51),SEA,20)
