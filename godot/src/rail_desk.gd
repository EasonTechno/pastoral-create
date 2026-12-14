extends RefCounted
const Tram = preload("res://src/tram.gd")
var map

func reset():
	map=null

func _send(a,rev,op,id=""):
	a.do("tram",[op,id,0,0,int(rev)])

func _replace(a,rev,op):
	var run=_send.bind(a,rev,op)
	if Tram.state(a.farm.s).route:
		a.ask("重新铺设会收起当前线路。保留车厢和作业记录，继续吗？",run)
	else:run.call()

func _look(a):
	var d=Tram.state(a.farm.s)
	if d.route and a.farm.s.planet==0:
		var pos=Tram.cell(d.route[int(d.index)])
		a.survey_to(pos.x,pos.y)

func render(a,_page,body):
	var u=a.ui
	var d=Tram.state(a.farm.s)
	var top=u.h(body)
	u.label(top,"沿田埂铺轨",22,"215454")
	u.label(top,"点起点，再点沿途折角。先横后竖，抵达尽头自动折返。",17,"815739")
	u.space(top)
	u.btn(top,"机械工坊",a.open.bind("bench"),"gear","green",148,48)
	var row=u.h(body,14)
	map=Chart.new()
	map.a=a
	map.rev=int(d.rev)
	map.custom_minimum_size=Vector2(616,406)
	row.add_child(map)
	var side=u.fill(u.v(row,8))
	var head=u.h(side)
	u.fill(u.btn(head,"麦田示例",_replace.bind(a,d.rev,"demo"),"wheat","gold",0,46))
	u.btn(head,"退一节",_send.bind(a,d.rev,"back"),"","cream",86,46)
	u.btn(head,"清空",_replace.bind(a,d.rev,"erase"),"","red",70,46)
	var jobs=u.grid(side,2)
	var icons={"reap":"wheat","seed":"seed","water":"can","music":"clock"}
	for id in Tram.JOBS:
		var i=d.jobs.find(id)
		var name_=(str(i+1)+" · " if i>=0 else "")+Tram.JOBS[id]
		u.fill(u.btn(jobs,name_,_send.bind(a,d.rev,"job",id),icons[id],"green" if i>=0 else "plain",0,49))
	map.summary=u.label(side,"",17,"235653",true)
	map.summary.custom_minimum_size.y=58
	u.label(side,"工坊内把水轮的出轴接上牵引轮。车厢按编号在经过的格子作业，播种器用当前普通种子，割台留根。",17,"714534",true)
	var bottom=u.h(side)
	u.fill(u.btn(bottom,"驻车" if d.on else "发车",_send.bind(a,d.rev,"toggle"),"","cream" if d.on else "green",0,48))
	u.fill(u.btn(bottom,"看列车",_look.bind(a),"map","green",0,48)).disabled=d.route.size()<2 or a.farm.s.planet!=0

class Chart extends Control:
	var a
	var rev
	var summary
	var elapsed=1.
	const TILE=26
	const MARGIN=Vector2(9,8)
	func _ready():
		mouse_default_cursor_shape=Control.CURSOR_CROSS
		mouse_filter=Control.MOUSE_FILTER_STOP
	func _gui_input(event):
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			var p=Vector2i(((event.position-MARGIN)/TILE).floor())+Tram.ORIGIN
			accept_event()
			if Rect2i(Tram.ORIGIN,Tram.SIZE).has_point(p):
				a.do.call_deferred("tram",["add","",p.x,p.y,rev])
	func _process(dt):
		elapsed+=dt
		if elapsed<.12:return
		elapsed=0.
		var s=a.farm.s
		var d=Tram.state(s)
		var rpm=Tram.speed(s)
		var message="铺两格以上的轨道" if d.route.size()<2 else ("已驻车" if not d.on else ("牵引轮未转动" if rpm==0 else "%+.2f 转 / 分"%rpm))
		if s.planet!=0:message="请返回星穗谷"
		summary.text="%s   ·   %d / 96 节\n完成 %d 趟往返   ·   作业 %d 次"%[message,d.route.size(),d.laps,d.worked]
		queue_redraw()
	func point(k):
		return MARGIN+(Vector2(Tram.cell(k)-Tram.ORIGIN)+Vector2.ONE*.5)*TILE
	func _draw():
		var s=a.farm.s
		var d=Tram.state(s)
		draw_rect(Rect2(Vector2.ZERO,size),Color("13343b"))
		if s.planet!=0:return
		for y in Tram.SIZE.y:
			for x in Tram.SIZE.x:
				var loc=Vector2i(x,y)+Tram.ORIGIN
				var k=Tram.key(loc)
				var p=point(k)
				var plot=s.plots.get(k,{})
				var ink="36635c" if (x+y)%2 else "315b57"
				if plot:ink="905b3f" if plot.wet<=0 else "573e35"
				elif Tram.W.path(s,loc.x,loc.y):ink="898566"
				draw_rect(Rect2(p-Vector2.ONE*12,Vector2.ONE*24),Color(ink))
				if plot and plot.id:
					draw_circle(p,9 if plot.growth>=1. else 6,Color("fbbc44" if plot.growth>=1 else "98c458"))
					draw_line(p+Vector2(-1,4),p+Vector2(2,-5),Color("fff5bc"),2)
				elif Tram.W.feature(s,loc.x,loc.y) in Tram.W.TREES:
					draw_circle(p,10,Color("19464b"))
					draw_circle(p+Vector2(-2,-2),7,Color("57876a"))
				elif s.machines.has(k):draw_rect(Rect2(p-Vector2.ONE*8,Vector2.ONE*16),Color("5d9b9b"))
		if not d.route:return
		var path=PackedVector2Array()
		for k in d.route:path.append(point(k))
		if path.size()>1:
			draw_polyline(path,Color("322328"),11,true)
			draw_polyline(path,Color("ffdc87"),6,true)
			draw_polyline(path,Color("844127"),2,true)
		for p in [path[0],path[-1]]:
			draw_circle(p,9,Color("1b353c"))
			draw_circle(p,6,Color("fff0b4"))
		var car=path[int(d.index)]
		if path.size()>1:car=car.lerp(path[Tram.next(d)],d.phase/150.)
		draw_circle(car,12,Color("241e24"))
		draw_circle(car,10,Color("ee5442"))
		draw_circle(car,5,Color("fff2bb"))
