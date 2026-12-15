extends RefCounted
## An invention is exhibited by passing observable tests on the live assembly.
## Same adjudicator for the player, guests, saves and the gallery display.
const CW=preload("res://src/clockwork.gd")
const BADGES=[
 ["初麦","让一台磨粉机磨出面粉","flour"],
 ["赤铜","仅用一只水轮驱动冲床，成功冲制齿轮","gear"],
 ["对转","让两台作业机同时以相反方向转动","reverse"],
 ["以一当四","使一台报时铜铃达到每分钟 120 转","bell"],
 ["风停之后","在所有动力源停下时，让发条带动一台作业机","spring"],
 ["暮色面包房","同一张图上磨出面粉、烤出面包、敲响铜铃","bread"],
 ["复调","三个不同高度的铜铃各响过一次，装有三种不同的铜钉节拍","drum"],
 ["收获号","田间轨道完成一次往返，累计作业 6 次","traction"],
 ["四季齿轮","同时驱动喷灌车、收割车和播种车","sower"],
 ["机巧匠人","以不超过 12 个零件完成烘焙、磨粉与锻齿","press"]
]
var text=""

var section=0
var preview={}
var road=0

func reset():
	text=""

	section=0
	preview={}
	road=0

static func awards(f):
	var c=f.clockwork.state(f.s)
	var meters=f.clockwork.report(f.s)
	var run={}
	var counts={}
	var pins={}
	var rows={}
	var together={}
	var motors=[]
	var active=0
	var bell=0.
	var signs=0
	var tools=0
	for k in c.cells:
		var t=c.cells[k]
		var m=meters.get(k,{})
		var rpm=float(m.get("rpm",0))
		if t.id in CW.DRIVE:
			motors.append(t.id)
			if rpm:active+=1
		if t.id=="drum" and rpm:pins[int(t.pins)]=true
		if rpm and t.id in CW.TORQUE:
			run[t.id]=true
			tools+=1
			signs|=1 if rpm>0 else 2
			if t.id=="bell":bell=maxf(bell,absf(rpm))
		if t.cycles:
			counts[t.id]=true
			if t.id=="bell":rows[k.get_slice(",",1)]=true
			together[CW.PRODUCT.get(t.id,t.id)]=true
	var rail=f.tram.state(f.s)
	return [counts.has("mill"),motors==["water"] and run.has("press") and counts.has("press"),
		signs==3,bell>=120.,tools>0 and active==0 and c.running, together.has_all(["bread","flour","bell"]),
		rows.size()>=3 and pins.size()>=3,rail.laps>=1 and rail.worked>=6,run.has_all(["pump","sower","reaper"]),
		counts.has_all(["mill","oven","press"]) and c.cells.size()<=12]

static func claim(f,i):
	if i<0 or i>=BADGES.size():return "没有这项展评"
	var key="invention_%d"%i
	if f.s.stats.has(key):return "这枚奖章已收入展柜"
	if not awards(f)[i]:return "还未达到这枚奖章的要求"
	if f.s.money>9007199254740800:return "星币已满"
	f.s.stats[key]=1
	f.s.money+=125
	return "获得「%s」奖章，奖金 125 星币"%BADGES[i][0]

func _go(a,n):
	section=n
	a.refresh(false)

func _mission(a,n):
	road=n
	a.refresh(false)

func _copy(a,code):
	if code.is_empty():return
	DisplayServer.clipboard_set(code)
	a.toast("已复制装配图。发给朋友，在「发明图鉴」里导入")

func _read(a,code):
	text=code.strip_edges().left(400)
	preview=CW.decode(text)
	if not preview:
		a.refresh()
		a.toast("图纸校验失败，请复制完整的 PC5 代码")
		return
	a.refresh()

func _store(a,idx):
	if not preview or CW.encode(preview)!=text.strip_edges():
		a.toast("图纸已改动，请重新校验")
		return
	var cw=a.farm.clockwork.state(a.farm.s)
	var fn=a.do.bind("clock",["import",text,0,0,idx,int(cw.rev)])
	if not cw.books[idx].is_empty():
		a.ask("将覆盖第 %d 个图纸槽。当前工坊不变，继续吗？"%(idx+1),fn)
	else:fn.call()

func render(a,_page,body):
	var u=a.ui
	var top=u.h(body,8)
	for i in 3:u.fill(u.btn(top,["图纸交换","发明展评","自动化试车"][i],_go.bind(a,i),["book","trophy","gear"][i],"green" if section==i else "plain",0,49))
	u.space(top)
	u.btn(top,"田间轨道",a.open.bind("rail"),"iron","cream",148,49)
	u.btn(top,"返回工坊",a.open.bind("bench"),"gear","gold",158,49)
	if section==2:
		preload("res://src/automata.gd").panel(a,body,road,_mission)
		return
	if section==1:
		var results=awards(a.farm)
		var grid=u.grid(body,2)
		for i in BADGES.size():
			var b=BADGES[i]
			var taken=a.farm.s.stats.has("invention_%d"%i)
			var p=u.fill(u.v(grid))
			var card=u.card(p)
			var r=u.h(card)
			u.sprite(r,"trophy" if taken else "gear",28)
			u.label(r,"%02d   %s"%[i+1,b[0]],20,"1a5248")
			u.space(r)
			var btn=u.btn(r,"已入柜" if taken else ("领 125 星币" if results[i] else "待验证"),a.do.bind("exhibit",[i]),"","gold" if results[i] else "plain",126,44)
			btn.disabled=taken or not results[i]
			u.label(card,b[1],17,"744736",true)
		return
	var c=a.farm.clockwork.state(a.farm.s)
	var code=CW.encode(c.cells)
	var band=u.panel(body,u.frame("163d41","bc8745",14,2,3,16))
	var row=u.h(band,18)
	var mini_chart=Blueprint.new()
	mini_chart.plan=preview if preview else c.cells
	mini_chart.custom_minimum_size=Vector2(312,208)
	row.add_child(mini_chart)
	var right=u.fill(u.v(row,8))
	var caption=u.label(right,("待入册  ·  " if preview else "工坊现图  ·  ")+str(mini_chart.plan.size())+" 件零件",22,"ffe099")
	u.label(right,"只分享结构、朝向、离合状态和滚筒节拍。存货、发条中的能量和生产记录留在原农庄。",17,"f8e8c4",true)
	var actions=u.h(right,8)
	u.fill(u.btn(actions,"复制工坊现图",_copy.bind(a,code),"book","gold",0,46)).disabled=code.is_empty()
	u.fill(u.btn(actions,"打开工坊",a.open.bind("bench"),"gear","green",0,46))
	var slots=u.h(right) if preview else null
	if preview:
		for i in 3:
			u.fill(u.btn(slots,"存入图纸 %d"%(i+1),_store.bind(a,i),"","cream",0,46)).disabled=a.guest and not a.net.is_owner
	else:
		var ids=u.h(right)
		for i in 3:
			u.fill(u.btn(ids,"复制图纸 %d"%(i+1),_copy.bind(a,CW.encode(c.books[i])),"","cream",0,44)).disabled=c.books[i].is_empty()
	var panel=u.card(body)
	var bar=u.h(panel)
	u.label(bar,"导入图纸",20,"215353")
	u.label(bar,"由房主导入，进工坊点「图纸」装配。" if a.guest and not a.net.is_owner else "保存后进工坊，点「图纸」装配。",17,"754726")
	u.space(bar)
	var input=u.field(panel,"粘贴 PC5- 开头的完整代码",text)
	input.max_length=400
	input.text_changed.connect(func(t):
		text=t
		if preview and t.strip_edges()!=CW.encode(preview):
			preview={}
			mini_chart.plan=c.cells
			mini_chart.queue_redraw()
			caption.text="工坊现图  ·  "+str(c.cells.size())+" 件零件"
			slots.hide()
	)
	u.btn(bar,"粘贴并校验",func():_read(a,DisplayServer.clipboard_get()),"","green",136,46)
	u.btn(bar,"校验",func():_read(a,input.text),"","plain",88,46)

class Blueprint extends Control:
	var plan={}
	func _draw():
		draw_rect(Rect2(Vector2.ZERO,size),Color("102e37"))
		for i in 12:
			for j in 8:
				var p=Vector2(i*26+13,j*26+13)
				draw_circle(p,1.4,Color("5c8a87"))
				var t=plan.get("%d,%d"%[i,j])
				if not t:continue
				for d in CW.ports(t):draw_line(p,p+Vector2(CW.DIR[d])*13,Color("e4c481"),4)
				var col=Color(["80d4cd","ecc575","f69052","fff0c1"][CW.PARTS[t.id].group])
				draw_circle(p,9,col)
				draw_circle(p,5,Color("1d484b"))
				draw_line(p,p+Vector2(CW.DIR[int(t.dir)])*5,col,2)
