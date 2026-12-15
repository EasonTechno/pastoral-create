extends "res://src/bench_ink.gd"
## Split catalogue and working garden. Every action addresses the planet,
## day and revision seen on pointer-down, including held touch gestures.
const D=preload("res://src/decor_core.gd")
const G=preload("res://src/world.gd")
const Fit=preload("res://src/screen_fit.gd")
const Notes=preload("res://src/decor_notes.gd")
const Atlas=preload("res://src/decor_atlas.gd")
const TYPES=["楼阁","冠饰","花木"]
const RIGS=["花街风物","水岸工艺","山居匠器","天庭星象"]
const COUNTS=[8,7,10]
const GROUPS=[5,4,16]
const SEASON=["春","夏","秋","冬"]
const ROSE=Color("fc9c84")
const COPPER=Color("be6437")
const VOID=Vector2i(1100001,1100001)
var app
var f
var art
var scene
var planet
var view=[]
var entered=false
var id=0
var form=0
var rig=0
var plant=0
var mode=0
var turn=0
var site=Vector2i.ZERO
var existing=false
var cell={}
var record
var ids=[]
var rows=Atlas.new()
var plate=Atlas.new()
var panel=""
var card=Rect2()
var palette=Rect2()
var field=Rect2()
var footer=Rect2()
var pressure={}
var dragging=false
var pinch=false
var token=""
var start=Vector2.ZERO
var hits={}
var seen=-1
var seen_day=0
var revision=-1
var album=[0,0]

var clock=0.
var redraw_period=0.
var elapsed=0.
var ghost_pos=[]
var message=""

func mount(a,layer):
	app=a
	f=a.farm
	art=layer
	scene=a.world
	planet=int(f.s.planet)
	view=[scene.survey,scene.survey_yaw,scene.survey_pitch,scene.survey_size,scene.survey_center]
	scene.survey=true
	scene.survey_yaw=.39
	scene.survey_pitch=.913
	scene.survey_size=7.6
	var here=scene.survey_center if view[0] else Vector2(f.s.player.x,f.s.player.z)
	site=Vector2i(here.round())
	if not D.cells(f.s).is_empty():
		site=_nearest(here)
	elif planet==0 and here.length()<10.:site=Vector2i(-1,2)
	else:site=_free(site)
	app.modal.add_child(self)
	Fit.place(self,app.safe_area,Vector2(1032,666))
	resized.connect(_layout)
	add_child(rows)
	add_child(plate)
	rows.setup(88)
	plate.setup(368)
	_layout()
	scene.survey_center=Vector2(site)-Vector2(.21,.48)
	scene.apply_detail()
	scene.fit_survey()
	entered=true
	_read()

func _exit_tree():
	if is_instance_valid(art):art.clear_preview()
	if not entered or not is_instance_valid(scene) or not scene.is_inside_tree():return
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
	var edge=clampf(size.x*.217,230,283)
	palette=Rect2(10,77,edge,size.y-156)
	card=Rect2(size.x-edge-32,77,edge+22,size.y-156)
	footer=Rect2(10,size.y-70,size.x-20,61)
	field=Rect2(palette.end.x+3,74,card.position.x-palette.end.x-6,size.y-150)
	_cancel()
	queue_redraw()

func _nearest(center):
	var p=Vector2i(center.round())
	var distance=INF
	for key in D.cells(f.s):
		var q=D.point(key)
		if Vector2(q).distance_squared_to(center)<distance:
			p=q
			distance=Vector2(q).distance_squared_to(center)
	return p

func _free(center):
	for r in range(0,7):
		for delta in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]:
			for offset in range(0,2*r+1):
				var tangent=Vector2i(delta.y,-delta.x)
				var q=center+delta*r+tangent*((offset+1)/2)*(1 if offset%2 else -1)
				if D.site(f.s,q)=="":return q
	return center

func _category():
	match mode:
		0:return form/8
		1:return rig/7
	return plant/10

func _section(group):
	return [D.BLOCKS,RIGS,D.BOTANY][mode][group]

func _chosen(slot):
	match mode:
		0:return slot*D.CROWNS+rig
		1:return form*D.CROWNS+slot
	return D.BUILDINGS+slot

func _select(which):
	id=which
	if D.flower(id):
		plant=id-D.BUILDINGS
		mode=2
	else:
		form=D.form(id)
		rig=D.crown(id)
		if mode==2:mode=0

func _read():
	var s=f.s
	var d=D.state(s)
	cell=D.cells(s).get(G.key(site.x,site.y),{})
	existing=not cell.is_empty()
	if existing:
		_select(int(cell.id))
		turn=int(cell.dir)
	if revision!=d.rev:
		revision=int(d.rev)
		album=D.album(s)
	record=d
	message="" if existing else D.site(s,site)
	if not existing and not message and not D.flower(id) and site==Vector2i(roundi(s.player.x),roundi(s.player.z)):
		message="请避开农庄主"
	var aim=[site,id,turn]
	if existing or message:
		if ghost_pos:art.clear_preview()
		ghost_pos=[]
	elif ghost_pos!=aim:
		art.ghost(site,id,turn)
		ghost_pos=aim
	var page_ids=[]
	for j in COUNTS[mode]:page_ids.append(_chosen(_category()*COUNTS[mode]+j))
	ids=page_ids
	rows.arrange(art.kiln,ids)
	plate.arrange(art.kiln,[id],turn)
	queue_redraw()

func _pick(which):
	if existing:
		site=_free(site)
		turn=0
	_select(which)
	_read()
	if not field.grow(-48).has_point(_center(site,.48)):_locate()

func _locate():
	scene.pan_to(Vector2(site)-Vector2(.195,.46).rotated(.39-scene.survey_yaw))

func _next():
	var map=D.cells(f.s)
	if map.is_empty():
		site=_free(Vector2i(scene.survey_center.round()))
	else:
		var keys=map.keys()
		site=D.point(keys[(keys.find(G.key(site.x,site.y))+1)%keys.size()])
	_locate()
	_read()

func _process(dt):
	if app.page!="decor":return
	if planet!=f.s.planet:
		app.close()
		return
	if not app.settings.reduced:clock+=dt
	redraw_period+=dt
	if not panel and pressure.is_empty():
		var v=Vector2(app.down(KEY_D)-app.down(KEY_A),app.down(KEY_S)-app.down(KEY_W))
		if v:scene.pan_to(scene.survey_center+v.rotated(-scene.survey_yaw).limit_length()*dt*scene.survey_size*.629)
	elapsed+=dt
	if revision!=D.state(f.s).rev or elapsed>=.168:
		elapsed=0.
		_read()
	elif (not app.settings.reduced and redraw_period>=.04) or not pressure.is_empty():
		redraw_period=0.
		queue_redraw()

func _cmd(op):
	app.do("decor",[op,id,site.x,site.y,turn,planet,seen,seen_day])
	app.audio.sound("remove" if op=="erase" else "build" if op=="put" else "click")

func _primary():
	if not existing:return "put"
	if D.flower(id) and not D.mature(f.s,cell):return "water"
	return "pick"

func _action(action):
	var j=int(action.get_slice(":",1)) if ":" in action else 0
	var count=COUNTS[mode]
	match action.get_slice(":",0):
		"exit":app.close();return
		"back":panel=""
		"mail","guide","groups","erase","notes":panel=action
		"claim":_cmd("mail");panel=""
		"find":
			var location=D.requested_site(f.s,false)
			panel=""
			if location:
				site=D.point(location)
				_locate()
			else:_pick(D.commission(f.s))
		"confirm":_cmd("erase");panel=""
		"build":_cmd(_primary())
		"partner":
			var target=D.BUILDINGS+D.partner(id)*10
			_pick(target)
		"copy":
			site=_free(site)
			_locate()
		"type":
			if mode!=j:
				mode=j
				if j==2:_pick(D.BUILDINGS+plant)
				elif D.flower(id):_pick(form*D.CROWNS+rig)
		"pick":_pick(ids[j])
		"shift","group":
			var g=j if action.begins_with("group") else posmod(_category()+j,GROUPS[mode])
			panel=""
			var slot=[form,rig,plant][mode]%count
			_pick(_chosen(g*count+slot))
		"rotate":
			if existing:_cmd("rotate")
			else:turn=(turn+1)%4
		"view":
			scene.survey_yaw=wrapf(scene.survey_yaw+j*PI*.5,-PI,PI)
			scene.camera_move()
		"zoom":
			scene.survey_size=scene.survey_zoom(scene.survey_size*(.8 if j==1 else 1.25))
			scene.camera_move()
		"locate":_locate()
		"next":_next()
	_read()

func _cancel():
	pressure.clear()
	dragging=false
	pinch=false
	token=""

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:_cancel()

func back_step():
	_cancel()
	if not panel:return false
	panel=""
	queue_redraw()
	return true

func _viewport(p:Vector2):return get_global_transform_with_canvas()*p
func _local(p:Vector2):return get_global_transform_with_canvas().affine_inverse()*p

func _center(p:Vector2i,h=.0):
	var y=G.height(f.s,p.x,p.y)
	return _local(scene.camera.unproject_position(Vector3(p.x,y+h,p.y)))

func _point(p):
	var target=scene.pick(_viewport(p))
	var q=Vector2i(target.x,target.z) if target else VOID
	if D.busy(f.s,q.x,q.y):return q
	var reach=get_viewport_rect().size.y/scene.survey_size/scale.y*.278
	for k in art.placed:
		var mesh=art.placed[k].node
		var mid=mesh.position+Vector3.UP*float(art.placed[k].height)*.54
		var d=p.distance_to(_local(scene.camera.unproject_position(mid)))
		if d<reach:
			q=D.point(k)
			reach=d
	return q

func _zoom(at,prev,factor):
	var middle=get_viewport_rect().get_center()
	var q=scene.survey_center+scene.screen_delta(_viewport(prev)-middle)
	scene.survey_size=scene.survey_zoom(scene.survey_size*factor)
	scene.pan_to(q-scene.screen_delta(_viewport(at)-middle))

func _hit(p):
	for key in hits:
		if hits[key].has_point(p):return key
	return "field" if field.has_point(p) and not panel else ""

func _input(e):
	if not entered or not is_instance_valid(app) or app.page!="decor" or app.confirm.get_child_count():return
	if app.coach.guards(e): return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.pressed or e.echo:return
		var code=e.physical_keycode if e.physical_keycode else e.keycode
		seen=revision
		seen_day=int(f.s.day)%1000000
		if code==KEY_ESCAPE:
			if not back_step():app.close()
		elif not panel:
			match code:
				KEY_R:_action("rotate")
				KEY_ENTER,KEY_SPACE:_action("build")
				KEY_DELETE,KEY_BACKSPACE:
					if existing:_action("erase")
				KEY_1,KEY_2,KEY_3:_action("type:"+str(code-KEY_1))
				KEY_LEFT:_action("shift:-1")
				KEY_RIGHT:_action("shift:1")
				KEY_MINUS:_action("zoom:-1")
				KEY_EQUAL,KEY_PLUS:_action("zoom:1")
		return
	if not (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):return
	get_viewport().set_input_as_handled()
	if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:return
	var p=_local(e.position)
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:_touch(-1,p,e.pressed)
		elif e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:back_step()
		elif e.pressed and field.has_point(p) and not panel:
			_zoom(p,p,.85 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./.85)
	elif e is InputEventScreenTouch:
		if e.canceled:_cancel()
		else:_touch(e.index,p,e.pressed)
	else:_motion(e.index if e is InputEventScreenDrag else -1,p)
	if is_inside_tree():queue_redraw()

func _motion(i,p):
	if not pressure.has(i):return
	var prev=pressure[i]
	pressure[i]=p
	if pinch:
		if pressure.size()==2 and not panel:
			var other=pressure.values()[1 if pressure.keys()[0]==i else 0]
			_zoom((p+other)*.5,(prev+other)*.5,maxf(20.,prev.distance_to(other))/maxf(20.,p.distance_to(other)))
		return
	if p.distance_to(start)>8.:dragging=true
	if dragging and token=="field":
		scene.pan_to(scene.survey_center-scene.screen_delta(_viewport(p)-_viewport(prev)))

func _touch(i,p,down):
	if down:
		pressure[i]=p
		if pressure.size()>1:
			pinch=true
			token=""
			return
		seen=revision
		seen_day=int(f.s.day)%1000000
		token=_hit(p)
		start=p
		return
	if not pressure.has(i):return
	pressure.erase(i)
	if not pinch and not dragging and token and token==_hit(p):
		if token=="field":
			var target=_point(p)
			if target!=VOID:
				site=target
				_read()
		else:_action(token)
	if pressure.is_empty():_cancel()

# A hinged dark-teal catalogue with brass stops and a warm specimen card.
func _button(key,r,caption,style=0,font=19):
	if key:hits[key]=r
	var tint=[TILE,SEA,SUN,PAPER,RUBY,INK][style]
	var edge=[SEA,JADE,GOLD,GOLD,ROSE,TILE][style]
	var ink=[IVORY,IVORY,BROWN,BROWN,IVORY,FAINT][style]
	if token==key and key:
		tint=tint.lightened(.154)
		edge=IVORY
	box(r,tint,edge,9,2)
	text_at(r.grow(-5),caption,font,ink)

func _seal(p,r,tone,angle=0.):
	for i in 5:
		var q=p+Vector2.from_angle(TAU*i/5.+angle)*r*.56
		disc(q,r*.46,BROWN)
		disc(q,r*.389,tone)
		disc(q-Vector2.ONE*r*.071,r*.164,tone.lightened(.37))
	disc(p,r*.326,BRONZE)
	disc(p,r*.22,SUN)

func _top():
	box(Rect2(10,8,size.x-20,61),NIGHT,GOLD,14)
	var p=Vector2(45,38)
	gear(p,23.,11,-.075*clock,GOLD,SEA)
	_seal(p,14.,ROSE,.134*clock)
	text_at(Rect2(78,13,101,50),"花园营造",24,IVORY)
	line(Vector2(198,22),Vector2(198,54),SEA)
	var c=Vector2(227,38)
	disc(c,14,BRONZE)
	disc(c,11,SUN)
	spark(c,8,COPPER)
	text_at(Rect2(251,13,97,50),str(int(f.s.money)),21,SUN,HORIZONTAL_ALIGNMENT_LEFT)
	var w=size.x-818
	text_at(Rect2(352,13,w,50),"楼阁 %d / %d    花木 %d / %d"%[album[0],D.BUILDINGS,album[1],D.FLOWERS],18,LIGHT)
	var sent=record.sent==f.s.day
	var msg="今日已寄" if sent else "压花票 %d"%int(record.stamps)
	_button("mail",Rect2(size.x-449,16,206,45),"花船  ·  "+msg,2 if not sent and record.stamps>=5 else 1)
	_button("guide",Rect2(size.x-234,16,99,45),"手册",0)
	_button("exit",Rect2(size.x-126,16,106,45),"完成",3)

func _left():
	var x=palette.position.x
	var y=palette.position.y
	var w=palette.size.x
	box(palette,NIGHT,GOLD,14)
	var span=(w-20)/3
	for j in 3:_button("type:"+str(j),Rect2(x+10+j*span,y+10,span-2,45),TYPES[j],2 if j==mode else 0)
	var cat=_category()
	_button("shift:-1",Rect2(x+10,y+62,42,43),"",0)
	arrow(Vector2(x+32,y+83),Vector2.LEFT,SUN,12)
	_button("shift:1",Rect2(x+w-52,y+62,42,43),"",0)
	arrow(Vector2(x+w-32,y+83),Vector2.RIGHT,SUN,12)
	_button("groups",Rect2(x+57,y+62,w-114,43),_section(cat)+"  %d/%d"%[cat+1,GROUPS[mode]],1,18)
	var cols=2 if mode==2 else 1
	var rowh=(palette.size.y-120)/(ids.size()/cols)
	var roww=(w-16)/cols
	for j in ids.size():
		var item=ids[j]
		var pick="pick:"+str(j)
		var rect=Rect2(x+10+roww*(j%cols),y+111+rowh*(j/cols),roww-4,rowh-4)
		var selected=item==id
		var collected=record.book.has(str(item))
		var done=record.book.get(str(item),0)==1
		hits[pick]=rect
		box(rect,SUN if selected else (SEA if token==pick else TILE),GOLD if selected else INK,8,1)
		var ink=BROWN if selected else IVORY
		var title=D.title(item)
		if mode==0:title=D.FORM[D.form(item)]
		elif mode==1:title=D.TOPS[D.crown(item)][0]
		var thumb=rect.get_center()-Vector2(0,12) if cols==2 else Vector2(rect.position.x+33,rect.get_center().y)
		disc(thumb,mini(21.,rowh*.312),BRONZE if selected else NIGHT)
		disc(thumb,mini(19.,rowh*.285),IVORY if selected else Color("7acaba"))
		rows.stamp(self,thumb,mini(rowh-5,52 if cols==2 else 62),j)
		if cols==1:
			text_at(Rect2(rect.position.x+71,rect.position.y,rect.size.x-113,rect.size.y),title,21,ink,HORIZONTAL_ALIGNMENT_LEFT)
		else:
			text_at(Rect2(rect.position.x+3,rect.end.y-27,rect.size.x-6,25),title,16,ink)
		var q=rect.end-Vector2(17,rect.size.y*.5) if cols==1 else rect.position+Vector2(rect.size.x-13,13)
		if collected:
			disc(q,7,BROWN if selected else INK)
			if done:spark(q,6,SUN)
			else:ring(q,4,LIGHT,2.)
		elif selected:nail(q,5)

func _details():
	var s=f.s
	var lines=[]
	var flowers=D.flower(id)
	var season=SEASON[D.season_for(id)]
	var state=""
	var cost="%d 星币"%D.cost(id)
	var materials=D.requirement(id)
	for item in materials:cost+="  ·  %s ×%d"%[f.items[item].name,materials[item]]
	if flowers:
		if existing:
			if D.mature(s,cell):state="今日已压花" if cell.picked==s.day else "盛放中  ·  可以压花"
			else:state="还有 %d 分钟开花"%D.remaining(s,cell)
		lines.append(state if existing else cost)
		lines.append("花期  ·  "+season+"季每天 2 张，平时 1 张")
		var h=D.HEIGHT[D.family(id)][D.num(id)]
		lines.append("水园  ·  自动灌溉相邻田格" if D.family(id)==5 else "株高 %d cm  ·  初花 %d 分钟"%[h,D.period(s,id)])
		lines.append("压花后仍可招来匠人" if existing and D.mature(s,cell) else "浇水耗 1 体力，立即开花")
	else:
		if existing:
			var result=D.bouquet(s,site,cell)
			state="今天已收礼" if cell.picked==s.day else "已开花 %d 种  ·  %s"%[result[0],"可收礼" if result[0]>0 else "待花开"]
		lines.append(state if existing else cost)
		lines.append("%d 格内有花  ·  每日获%s"%[D.distance(id),f.items[D.produce(id)].name])
		lines.append("%s季 3 种花，回礼翻倍"%season)
		lines.append("再配%s  ·  加赠%s"%[D.BOTANY[D.partner(id)],f.items[D.BONUS[D.form(id)]].name])
	return lines

func _card():
	var x=card.position.x
	var y=card.position.y
	var bottom=card.end.y
	var w=card.size.x
	box(card,PAPER,BRONZE,14)
	box(card.grow(-4),PAPER,GOLD,11,1)
	var flowers=D.flower(id)
	var section=D.BOTANY[D.family(id)] if flowers else D.BLOCKS[D.form(id)/8]
	var n=id-D.BUILDINGS+1 if flowers else id+1
	text_at(Rect2(x+10,y+10,w-20,25),section+"   /   %04d"%n,16,QUIET)
	text_at(Rect2(x+11,y+35,w-22,34),D.title(id),24,BROWN)
	nail(Vector2(x+19,y+20))
	nail(Vector2(x+w-19,y+20))
	var h=card.size.y-316
	var well=Rect2(x+14,y+77,w-28,h)
	box(well,NIGHT,BRONZE,86,3)
	var p=well.get_center()
	var radius=minf(well.size.x*.467,h*.47)
	disc(p,radius,Color("173e44"))
	disc(p,radius*.83,TILE)
	ring(p,radius,SEA,2.5)
	ring(p,radius*.82,SEA,1.)
	for j in 36:
		var v=Vector2.from_angle(j*PI/18+clock*.034)
		line(p+v*radius*.916,p+v*radius*.981,SUN if j%3==0 else JADE,1.245)
	for j in 4:
		var a=j*PI*.5+.647
		var v=Vector2.from_angle(a)
		spark(p+v*radius*.844,4.758+1.772*sin(j+clock*1.297),SUN)
	plate.stamp(self,p,radius*2.06)
	hits.notes=well
	var tag=Rect2(well.end.x-59,well.end.y-29,59,29)
	box(tag,SUN,BRONZE,12,2)
	text_at(tag,"手记",16,BROWN)
	var info=_details()
	for j in info.size():
		var r=Rect2(x+11,bottom-233+27*j,w-22,27)
		var col=BROWN if j>0 else (SEA if existing or D.affordable(f.s,id) else RUBY)
		text_at(r,info[j],18 if j else 20,col)
	line(Vector2(x+20,bottom-122),Vector2(x+w-20,bottom-122),GOLD,1.)
	var actions=["rotate","copy","erase"] if existing else (["rotate"] if flowers else ["rotate","partner"])
	var labels=["转向","补种" if flowers else "复建","移除" if flowers else "拆除"] if existing else ["转向","配花"]
	var step=(w-20)/actions.size()
	for j in actions.size():
		_button(actions[j],Rect2(x+13+step*j,bottom-114,step-6,46),labels[j],4 if actions[j]=="erase" else 0,18)
	var action="种下花木" if flowers else "落成楼阁"
	var enabled=D.affordable(f.s,id) and not message
	if existing:
		action="压花" if flowers else "收下回礼"
		enabled=cell.picked!=f.s.day
		if flowers and not D.mature(f.s,cell):action="浇水催开  ·  1 体力"
		if not enabled:action="明日再来"
		elif not flowers and D.bouquet(f.s,site,cell)[0]==0:
			action="配花引来匠人"
			_button("partner",Rect2(x+13,bottom-61,w-26,49),action,1,21)
			return
	_button("build",Rect2(x+13,bottom-61,w-26,49),action,1 if enabled else 5,21)

func _dock():
	var x=footer.position.x
	var y=footer.position.y
	var w=footer.size.x
	box(footer,NIGHT,GOLD,14)
	for j in 4:
		var key=["view:-1","view:1","zoom:-1","zoom:1"][j]
		var label=["左转","右转","−","＋"][j]
		_button(key,Rect2(x+10+j*62,y+8,57,45),label,0,18 if j<2 else 26)
	var text="点空地预览  ·  拖动平移  ·  双指缩放"
	if existing:text="已选中  ·  "+D.title(id)+("   /   点空地补种" if D.flower(id) else "   /   点空地复建")
	elif message:text=message
	elif not D.affordable(f.s,id):text="还缺材料或星币，可在制作与集市补齐"
	text_at(Rect2(x+271,y+8,w-541,45),text,19,ROSE if message else PAPER)
	_button("locate",Rect2(x+w-244,y+8,99,45),"定位",0)
	_button("next",Rect2(x+w-137,y+8,127,45),"下一处",1)

func _outline():
	var p=_center(site,.034)
	if not field.grow(12).has_point(p):return
	var points=PackedVector2Array()
	var y=G.height(f.s,site.x,site.y)+.038
	for dp in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]:
		var q=Vector2(site)+dp*.499
		points.append(_local(scene.camera.unproject_position(Vector3(q.x,y,q.y))))
	var color=ROSE if message else LIGHT if existing else SUN
	# Draw only the near rim of a valid placement so it never strikes
	# through the miniature. Four corner screws still mark its bounds.
	for j in 4:
		if not message and (points[j].y+points[j+1].y)*.5<p.y:continue
		line(points[j],points[j+1],INK,5.)
		line(points[j],points[j+1],color,2.3)
	for j in 4:
		disc(points[j],5,INK)
		disc(points[j],3,color)
	var label="花园  ·  已建" if existing else ("不可放置" if message else "预览  ·  待放置")
	if existing and D.flower(id):label="花园  ·  已种"
	var rect=Rect2(p.x-77,maxf(points[2].y,points[3].y)+13,154,34)
	if field.encloses(rect):
		box(rect,NIGHT,color,15,2)
		text_at(rect,label,17,color)

func _popup():
	hits.clear()
	draw_rect(Rect2(Vector2.ZERO,size),Color(INK,.787))
	var w=697.
	var h=445. if panel in ["groups","guide","notes"] else (415. if panel=="mail" else 298.)
	var r=Rect2((size-Vector2(w,h))*.5,Vector2(w,h))
	var x=r.position.x
	var y=r.position.y
	box(r,NIGHT,GOLD,19,3)
	nail(Vector2(x+22,y+23))
	nail(Vector2(x+w-22,y+23))
	var heading={"notes":"园丁手记   /   "+D.title(id),"groups":TYPES[mode]+"  ·  全册","guide":"花园营造  ·  手册","mail":"花船邮局","erase":"移除这件作品？"}[panel]
	text_at(Rect2(x+45,y+19,w-90,40),heading,26,SUN)
	line(Vector2(x+26,y+67),Vector2(x+w-26,y+67),SEA)
	if panel=="notes":
		var p=Vector2(x+156,y+212)
		disc(p,118,SEA)
		ring(p,122,GOLD,2.)
		ring(p,111,JADE,2.)
		plate.stamp(self,p,227)
		var a=Rect2(x+307,y+91,356,35)
		var b=Rect2(x+307,y+131,356,61)
		var first=""
		var second=""
		var one=""
		var two=""
		if D.flower(id):
			first=D.BOTANY[D.family(id)]+"  ·  "+SEASON[D.season_for(id)]+"季盛放"
			one=Notes.FLOWER[D.family(id)][D.num(id)]
			second="压花簿"
			two="花开后每日可压花一次，盛花季可得两张压花票。花船每天征集一种花。"
		else:
			first=D.FORM[D.form(id)]
			one=Notes.PLACE[D.form(id)]
			second=D.TOPS[D.crown(id)][0]
			two=Notes.SIGN[D.crown(id)]
		for pair in [[first,one],[second,two]]:
			text_at(a,pair[0],21,SUN,HORIZONTAL_ALIGNMENT_LEFT)
			draw_multiline_string(FACE,b.position+Vector2(0,19),pair[1],HORIZONTAL_ALIGNMENT_LEFT,b.size.x,19,3,IVORY)
			a.position.y+=124
			b.position.y+=124
	elif panel=="groups":
		for j in GROUPS[mode]:
			var a=Rect2(x+25+j%4*163,y+88+j/4*66,158,59)
			_button("group:"+str(j),a,_section(j),2 if j==_category() else 0,20)
	elif panel=="guide":
		var notes=[
			["造楼","选楼阁本体和冠饰，点空地预览，确认材料后落成。"],
			["配花","花开后附近楼阁就有回礼。点楼阁的配花键挑选合适花木。"],
			["压花","花木每天可采，逢盛花季多得一票。五张压花票可寄花船。"],
			["集册","绿圈代表已建，金星代表收过礼物或压花。拆除后记录仍在。"],
			["巡视","拖动平移，双指或滚轮缩放。下一处可依次查看各件作品。"],
			["快捷","方向键左右翻页，数字键切换分类，R 转向，空格确认。"]
		]
		for j in notes.size():
			var q=Vector2(x+29,y+79+j*48)
			box(Rect2(q,Vector2(76,39)),SEA,JADE,8,1)
			text_at(Rect2(q,Vector2(76,39)),notes[j][0],19,IVORY)
			text_at(Rect2(q+Vector2(91,0),Vector2(w-149,39)),notes[j][1],19,PAPER,HORIZONTAL_ALIGNMENT_LEFT)
	else:
		var prize=f.items[D.produce((int(f.s.day)+6)%D.CROWNS)].name
		var info=["寄出 5 张压花票，换回 40 星币与%s ×2"%prize,"持有 %d 张  ·  每日一封，次日换礼"%int(record.stamps)]
		if panel=="erase":info=[D.title(id),"返还材料及 %d 星币。图册收藏将保留。"%(D.cost(id)/2)]
		else:
			var sent=record.sent==f.s.day
			if sent:info[1]="今日已寄出，明早再来"
			var note=Rect2(x+32,y+198,w-64,114)
			box(note,TILE,SEA,12,2)
			var special=D.commission(f.s)
			var bonus=f.items[D.workshop(f.s)].name
			var matched=D.requested_site(f.s,true)!=""
			_seal(note.position+Vector2(54,57),33,D.tint(special),clock*.17)
			var row=Rect2(x+130,y+214,w-307,41)
			text_at(row,"今日征集  ·  "+D.title(special),23,SUN,HORIZONTAL_ALIGNMENT_LEFT)
			row.position.y+=42
			var description=("今日已压花，加赠" if matched else "在本星压花，加赠")+bonus+" ×1"
			if sent:description="下一份花笺在明日送达"
			text_at(row,description,19,IVORY,HORIZONTAL_ALIGNMENT_LEFT)
			var find_label="查看" if sent else ("已备妥" if matched else "去配花")
			_button("find",Rect2(x+w-174,y+226,124,56),find_label,2 if not matched else 1,20)
		for j in 2:text_at(Rect2(x+26,y+89+j*51,w-52,43),info[j],23-j*3,IVORY if j==0 else LIGHT)
		_button("confirm" if panel=="erase" else "claim",Rect2(x+364,r.end.y-76,222,52),"确认移除" if panel=="erase" else "寄往花船",4 if panel=="erase" else 1,21)
	var center=x+w*.5 if panel in ["guide","groups","notes"] else x+224
	_button("back",Rect2(center-111,r.end.y-76,222,52),"返回花园",0,20)

func _draw():
	if not entered or not record:return
	hits.clear()
	_outline()
	_top()
	_left()
	_card()
	_dock()
	if panel:_popup()
