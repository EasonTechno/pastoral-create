extends RefCounted
## 云梭船坞. Only the host commits a refit or flies a leg. Save the inputs
## and the route log, never the current power or the manifest being earned.
const Illustration = preload("res://src/airship_ink.gd")
const REV := 1100001
const LIMIT := 9007199254740991
const ORIGINAL := ".l.g..esh."
const SPARES := {"e":1,"s":1,"h":1,"g":1,"l":1,"d":1,"p":0,"b":0}
const PART := {
	"e":["蒸汽机",3,{"gear":2,"copper":2},"推力 +8。每邻接一组发条再加 3。","gear"],
	"s":["卷簧舱",2,{"gear":1,"wood":4},"航力 +3。上下左右均可联动蒸汽机。","clock"],
	"l":["日光帆",1,{"cotton":2,"plank":2},"升力 +4。装在上层还能借光充能。","sun"],
	"h":["货栈",2,{"plank":4,"iron":1},"货位 +4。相邻钻机每次多得一份矿。","chest"],
	"g":["暖房",2,{"glass":3,"plank":2},"逐光时采种。装在上层可多得一粒。","leaf"],
	"d":["钻机",3,{"iron":3,"gear":1},"可采深层矿。邻接卷簧舱可减耗。","pick"],
	"p":["星镜",2,{"glass":4,"crystal":1},"可追星，远航需装在上层。","crystal"],
	"b":["浮石",1,{"crystal":2,"copper":2},"升力 +8，允许重心再偏 2 刻度。","stone"],
	".":["卸下",0,{},"收回仓库，换装已有舱室不消耗材料。","hand"],
}
# port, thrust, course length, victuals, common ore, seed, stellar treasure, note
const PORT := [
	["风筝浅滩",6,3,{"wheat":3},"copper","seed_berry","gear","麦芒掠过云底，桥叔放飞的纸鸢一直跟到了这里。"],
	["绯樱卫星",10,4,{"bread":1},"ore","seed_grape","glass","浮岛的春风藏在玻璃瓶里，落地时吹开一树绯樱。"],
	["琥珀矿环",12,4,{"bread":1,"coal":2},"iron","seed_cotton","plate","矿环每转一圈，船底便落下一层浅金色的霜。"],
	["鲸背行星",15,5,{"juice":1,"bread":1},"coal","seed_melon","crystal","云鲸翻身，海潮在星星之间推开一扇窗。"],
	["白昼花冠",18,5,{"stew":1,"gear":1},"glass","seed_pumpkin","chip","一千朵玻璃花同时转向太阳，照亮失落的邮路。"],
	["星穗摇篮",21,6,{"juice":2,"gear":2},"crystal","seed_berry","chip","那粒离开谷地的小麦，在另一片天空长成了金色的海。"],
]
const ACTION := ["平飞","逐光","采矿","追星"]
const SKY := ["顺风","日照","矿尘","星雨"]
const INK := "193c43"
const RED := "a83c29"
const SEA := "116452"
var _tab := 0
var _zone := 0
var _slot := 0
var _module := "d"
var _seen := -1

func reset():
	_tab=0
	_zone=0
	_slot=0
	_module="d"
	_seen=-1

static func state(s:Dictionary) -> Dictionary:
	return s.get("airship",{"rev":0,"deck":ORIGINAL,"stock":SPARES.duplicate(),"wins":[0,0,0,0,0,0],
		"wound":0,"trip":{},"last":{}})

static func _whole(n, cap:=LIMIT) -> bool:
	return (n is int or n is float) and is_finite(n) and n>=0 and n<=cap and n==int(n)

static func _near(deck:String,i:int,id:String) -> int:
	var other:=5+i if i<5 else i-5
	var count:=int(deck[other]==id)
	if i%5!=0 and deck[i-1]==id:count+=1
	if i%5!=4 and deck[i+1]==id:count+=1
	return count

static func profile(deck:String) -> Dictionary:
	var m:={"weight":8,"lift":22,"moment":0,"limit":6,"thrust":0,"power":6,"hold":2,
		"light":0,"seeds":0,"drill":0,"rig":0,"lens":0,"scope":0}
	for i in 10:
		var id:=deck[i]
		var mass:int=PART[id][1]
		m.weight+=mass
		m.moment+=mass*(i%5-2)
		match id:
			"e":m.thrust+=8+3*_near(deck,i,"s")
			"s":m.power+=3
			"l":
				m.lift+=4
				m.light+=int(i<5)
			"h":m.hold+=4
			"g":m.seeds+=1+int(i<5)
			"d":
				m.drill+=1+int(_near(deck,i,"h")>0)
				m.rig+=int(_near(deck,i,"s")>0)
			"p":
				m.lens+=1
				m.scope+=int(i<5)
			"b":
				m.lift+=8
				m.limit+=2
	return m

static func _gate(d,m,z:int) -> String:
	if z and not d.wins[z-1]:return "先完成"+PORT[z-1][0]+"航线"
	if m.weight>m.lift:return "超重 %d，装日光帆或浮石"%(m.weight-m.lift)
	if absi(m.moment)>m.limit:return "重心偏%s，把重舱移向另一侧"%("右" if m.moment>0 else "左")
	if m.thrust<PORT[z][1]:return "还差 %d 推力，蒸汽机靠近卷簧可增压"%(PORT[z][1]-m.thrust)
	if z>=3 and not m.scope:return "远航需要在上层装星镜"
	return ""

static func _boost(s,d) -> int:
	return clampi((int(s.stats.get("clock_work",0))-int(d.wound))/4,0,3)

static func _forecast(t:Dictionary,leg:int) -> int:
	return (int(t.day)%4+int(t.zone)*3+leg*3+int(t.run)%4)%4

static func _fresh(m,t) -> Dictionary:
	return {"power":int(m.power)+int(t.boost)+2*int(t.sky),"leg":0,"load":0,"goods":{},"fare":24+int(t.zone)*14}

static func _offer(t,m,r,idx:int) -> Dictionary:
	var port:Array=PORT[int(t.zone)]
	var weather:=_forecast(t,r.leg)
	var q:={"cost":1,"goods":{},"load":0,"fare":0,"lock":""}
	match idx:
		0:
			q.fare=9 if weather==0 else 3
		1:
			q.cost=2-mini(1,m.light)-int(weather==1)
			q.load=1
			if m.seeds:q.goods[port[5]]=int(m.seeds)+int(weather==1)
			else:q.lock="需暖房"
		2:
			q.cost=3-mini(1,m.rig)
			q.load=2
			if m.drill:q.goods[port[4]]=int(m.drill)+int(weather==2)
			else:q.lock="需钻机"
		3:
			q.cost=3
			q.load=2
			if m.lens:q.goods[port[6]]=mini(2,m.lens)+int(weather==3)
			else:q.lock="需星镜"
	if not q.lock and int(r.load)+q.load>m.hold:q.lock="货栈已满"
	# Keep enough reserve to glide to the last mooring. No softlocks.
	if not q.lock and int(r.power)-q.cost<port[2]-int(r.leg)-1:q.lock="预留返航动力"
	return q

static func _fly(t,m,r,idx:int) -> bool:
	var q:=_offer(t,m,r,idx)
	if q.lock:return false
	r.power-=q.cost
	r.load+=q.load
	r.fare+=q.fare
	for k in q.goods:r.goods[k]=int(r.goods.get(k,0))+q.goods[k]
	r.leg+=1
	return true

static func _replay(t:Dictionary,m:Dictionary) -> Dictionary:
	var r:=_fresh(m,t)
	for action in t.path:
		if not _fly(t,m,r,int(action)):return {}
	return r

static func _deck_ok(deck,stock:Dictionary) -> bool:
	if not deck is String or deck.length()!=10:return false
	for ch in deck:
		if not PART.has(ch) or (ch!="." and deck.count(ch)>stock[ch]):return false
	return true

func validate(s:Dictionary) -> bool:
	if not s.has("airship"):return true
	var d=s.airship
	if not d is Dictionary or d.size()!=7 or not _whole(d.get("rev"),REV-1):return false
	if not s.get("stats") is Dictionary or not _whole(s.get("day")) or not s.day:return false
	if not _whole(s.stats.get("clock_work",0)):return false
	if not _whole(d.get("wound")) or int(d.wound)%4 or d.wound>s.stats.get("clock_work",0):return false
	if not d.get("stock") is Dictionary or d.stock.size()!=SPARES.size():return false
	for id in SPARES:
		if not _whole(d.stock.get(id),10) or d.stock[id]<SPARES[id]:return false
	if not _deck_ok(d.get("deck"),d.stock):return false
	if not d.get("wins") is Array or d.wins.size()!=PORT.size():return false
	for i in PORT.size():
		if not _whole(d.wins[i],1000000) or (i>0 and d.wins[i] and not d.wins[i-1]):return false
	for field in ["trip","last"]:
		var t=d.get(field)
		if not t is Dictionary:return false
		if not t:
			if field=="last" and d.wins[0]:return false
			continue
		if t.size()!=7 or not _whole(t.get("day"),int(s.day)) or not t.day:return false
		if not _whole(t.get("zone"),PORT.size()-1) or not _whole(t.get("run"),999999):return false
		var z:=int(t.zone)
		var active:bool=field=="trip"
		if t.run!=int(d.wins[z])-int(not active):return false
		if not _whole(t.get("boost"),3) or t.boost*4>d.wound or not t.get("sky") is bool:return false
		if t.sky:
			if not s.get("district") is Dictionary:return false
			var works=s.district.get("works")
			if not works is Dictionary or not _whole(works.get("sky"),int(t.day)) or not works.sky:return false
		if not _deck_ok(t.get("deck"),d.stock) or (active and t.deck!=d.deck):return false
		var m:=profile(t.deck)
		if _gate(d,m,z):return false
		if not t.get("path") is String or t.path.length()>PORT[z][2]:return false
		if not active and t.path.length()!=PORT[z][2]:return false
		for ch in t.path:
			if ch not in "0123":return false
		if _replay(t,m).is_empty():return false
	return true

static func _missing(f,cost:Dictionary) -> String:
	for id in cost:
		var n:int=cost[id]-int(f.s.inv.get(id,0))
		if n>0:return "缺%s ×%d"%[f.items[id].name,n]
	return ""

static func _take(f,cost:Dictionary):
	for id in cost:f.s.inv[id]=int(f.s.inv[id])-cost[id]

static func _goods(f,goods:Dictionary) -> String:
	var result:=[]
	for id in goods:result.append("%s×%d"%[f.items[id].name,goods[id]])
	return "  ".join(result)

static func _fitted(deck:String,slot:int,id:String) -> String:
	return deck.left(slot)+id+deck.substr(slot+1)

static func _price(d,slot:int,id:String) -> Dictionary:
	if d.deck[slot]==id or id=="." or d.deck.count(id)<d.stock[id]:return {}
	return PART[id][2]

static func _sky(s) -> bool:
	return s.get("district",{}).get("works",{}).has("sky")

func perform(a,args:Array) -> String:
	var f=a.farm
	var s=f.s
	var invalid:="航行指令无效"
	if args.size()!=4 or not args[0] is String or not args[1] is String:return invalid
	if not _whole(args[2],REV-1) or not _whole(args[3],REV-1) or not validate(s):return invalid
	var d:=state(s)
	if d.rev!=args[2] or int(s.day)%REV!=args[3]:return "航图已更新，请再试一次"
	var id:String=args[1]
	var msg:=""
	match args[0]:
		"fit":
			if d.trip or id.length()!=2 or id[0] not in "0123456789" or not PART.has(id[1]):return invalid
			var index:=int(id[0])
			var piece:=id[1]
			if d.deck[index]==piece:return "这格已经装好"
			var cost:=_price(d,index,piece)
			var need:=_missing(f,cost)
			if need:return need
			_take(f,cost)
			if cost:d.stock[piece]=int(d.stock[piece])+1
			d.deck=_fitted(d.deck,index,piece)
			msg="已装上"+PART[piece][0] if piece!="." else "舱室已收回仓库"
		"reset":
			if d.trip or id or d.deck==ORIGINAL:return invalid
			d.deck=ORIGINAL
			msg="恢复初始装配，多余舱室已收回"
		"launch":
			if d.trip or id.length()!=1 or id not in "012345":return invalid
			var z:=int(id)
			if d.wins[z]>=1000000:return invalid
			var gate:=_gate(d,profile(d.deck),z)
			if gate:return gate
			var cost:Dictionary=PORT[z][3]
			var shortage:=_missing(f,cost)
			if shortage:return shortage
			_take(f,cost)
			var extra:=_boost(s,d)
			d.wound=int(d.wound)+extra*4
			d.trip={"zone":z,"run":int(d.wins[z]),"day":int(s.day),"deck":d.deck,"path":"","boost":extra,"sky":_sky(s)}
			msg="解开缆绳，下一站 "+PORT[z][0]
		"fly":
			if not d.trip or id.length()!=1 or id not in "0123":return invalid
			var t=d.trip
			if t.path.length()>=PORT[int(t.zone)][2]:return "已抵达，签收货物吧"
			var m:=profile(t.deck)
			var r:=_replay(t,m)
			var q:=_offer(t,m,r,int(id))
			if q.lock:return q.lock
			t.path+=id
			msg=ACTION[int(id)]+" · "+(_goods(f,q.goods) if q.goods else "邮资 +%d"%q.fare)
		"dock":
			if not d.trip or id:return invalid
			var t=d.trip
			var z:=int(t.zone)
			if t.path.length()!=PORT[z][2]:return "尚未抵达"
			var r:=_replay(t,profile(t.deck))
			var maiden:bool=d.wins[z]==0
			var bonus:int=60*(z+1) if maiden else 0
			if s.money>LIMIT-r.fare-bonus-40:return invalid
			if maiden:
				var reward:="rocket" if z==5 else "gear"
				r.goods[reward]=int(r.goods.get(reward,0))+1
			for k in r.goods:
				if int(s.inv.get(k,0))>LIMIT-r.goods[k]:return "背包已满"
			for k in r.goods:f._gain(k,r.goods[k])
			s.money=int(s.money)+r.fare+bonus
			f.stat("airship",1,14+z*2)
			d.wins[z]=int(d.wins[z])+1
			d.last=t
			d.trip={}
			msg="回港 · +%d 星币  "%[r.fare+bonus]+_goods(f,r.goods)
		_:return invalid
	d.rev=(int(d.rev)+1)%REV
	s.airship=d
	return msg

func _choose(a,field,value):
	match field:
		"slot":_slot=value
		"part":_module=value
		"tab":_tab=value
		"port":
			_zone=posmod(value,PORT.size())
			_tab=1
	a.refresh(false)

func _command(a,d,op:String,id:="") -> Callable:
	return a.do.bind("airship",[op,id,int(d.rev),int(a.farm.s.day)%REV])

func _tag(ui,parent,text:String,sz:=18,col:=INK):
	return ui.label(parent,text,sz,col,true)

func _sheet(ui,side):
	return ui.v(ui.fill(ui.panel(side,ui.frame("fff0c9","be854b",12,2,2,12))),8)

func _ship(a,row,d,m,r):
	var ui=a.ui
	var col=ui.v(ui.panel(row,ui.frame("183744","122833",13,3,2,9)),6)
	var heading=ui.h(col,6)
	ui.label(heading,"云梭号",21,"ffdda1")
	ui.space(heading)
	var message:String="点舱格改装 · 上下左右联动" if _tab==0 else PORT[_zone][0]
	if d.trip:
		message+="  ·  %d / %d 航段"%[r.leg,PORT[_zone][2]]
	ui.label(heading,message,17,"b7e8d2")
	var canvas=Illustration.new()
	var weather:=_forecast(d.trip,r.leg) if d.trip else -1
	canvas.setup(d.deck,_zone,_slot if _tab==0 and not d.trip else -1,not d.trip.is_empty(),int(r.get("leg",0)),weather,ui.reduced,_choose.bind(a,"slot"))
	col.add_child(canvas)
	var bottom=ui.h(col,7)
	if d.trip:
		ui.label(bottom,"航力  %d"%r.power,18,"ffdf83")
		ui.space(bottom)
		ui.label(bottom,"载货  %d / %d"%[r.load,m.hold],18,"b8f1df")
		ui.space(bottom)
		ui.label(bottom,"邮资  %d 星币"%r.fare,18,"ffdf83")
	else:
		ui.label(bottom,"载重 %d / %d"%[m.weight,m.lift],17,"8ef3c0" if m.weight<=m.lift else "ff9672")
		ui.space(bottom)
		ui.label(bottom,"偏载 %+d / ±%d"%[m.moment,m.limit],17,"8ef3c0" if absi(m.moment)<=m.limit else "ff9672")
		ui.space(bottom)
		ui.label(bottom,"推力 %d"%m.thrust,17,"ffdf83")
		ui.space(bottom)
		ui.label(bottom,"航力 %d"%m.power,17,"ffdf83")

func _builder(a,col,d):
	var ui=a.ui
	var f=a.farm
	var head=ui.h(col,5)
	var old:String=d.deck[_slot]
	var where:="上层" if _slot<5 else "下层"
	ui.label(head,"%s %d  ·  %s"%[where,_slot%5+1,"空位" if old=="." else PART[old][0]],20,SEA)
	ui.space(head)
	ui.btn(head,"复原",_command(a,d,"reset"),"","cream",83,44).disabled=d.deck==ORIGINAL
	var grid=ui.grid(col,3)
	for id in PART:
		var count:int=int(d.stock.get(id,0))-d.deck.count(id)
		var label:String=PART[id][0]+("·%d"%count if count>0 else "")
		var b=ui.fill(ui.btn(grid,label,_choose.bind(a,"part",id),"","green" if _module==id else "plain",99,46))
		b.add_theme_font_size_override("font_size",17)
	var piece:Array=PART[_module]
	_tag(ui,col,"%s    重 %d  ·  %s"%[piece[0],piece[1],piece[3]],17)
	var draft:=profile(_fitted(d.deck,_slot,_module))
	var cost:=_price(d,_slot,_module)
	var lack:=_missing(f,cost)
	var blocked:=_module==old
	var label:="已装配" if blocked else "卸下舱室" if _module=="." else "制造并装上" if cost else "装上库存舱室"
	var price:=_goods(f,cost) if cost else "无需材料"
	_tag(ui,col,"预览  载重 %d/%d   偏载 %+d   推力 %d"%[draft.weight,draft.lift,draft.moment,draft.thrust],17,
		RED if draft.weight>draft.lift or absi(draft.moment)>draft.limit else SEA)
	_tag(ui,col,price+("   ·   "+lack if lack else ""),17,RED if lack else INK)
	ui.btn(col,label,_command(a,d,"fit",str(_slot)+_module),piece[4],"green",0,51).disabled=blocked or not lack.is_empty()

func _route(a,col,d,m):
	var ui=a.ui
	var f=a.farm
	var port:Array=PORT[_zone]
	var row=ui.h(col,6)
	ui.btn(row,"←",_choose.bind(a,"port",_zone-1),"","plain",52,48)
	ui.space(row)
	ui.label(row,"%02d  %s"%[_zone+1,port[0]],21,INK)
	ui.space(row)
	ui.btn(row,"→",_choose.bind(a,"port",_zone+1),"","plain",52,48)
	var need:=_gate(d,m,_zone)
	if not need:need=_missing(f,port[3])
	_tag(ui,col,"%d 航段   ·   推力 %d / %d   ·   通航 %d 次"%[port[2],m.thrust,port[1],d.wins[_zone]],18,SEA)
	_tag(ui,col,port[7] if d.wins[_zone] else "首航赠 %d 星币和%s。沿途选择航法，回港后收取货物。"%[60*(_zone+1),"星际飞船" if _zone==5 else "齿轮"],17)
	var notes=ui.v(ui.panel(col,ui.frame("f1d8a7","daab70",8,1,1,10)),4)
	for i in 3:
		var id:String=port[4+i]
		var note=ui.h(notes,8)
		ui.sprite(note,id,23)
		ui.label(note,["采矿","逐光","追星"][i]+"  ·  "+f.items[id].name,17,INK)
		ui.space(note)
		var fitted:bool=[m.drill,m.seeds,m.lens][i]>0
		ui.label(note,"可采集" if fitted else ["需钻机","需暖房","需星镜"][i],16,SEA if fitted else RED)
	var extra:=_boost(f.s,d)
	var tower:=2*int(_sky(f.s))
	_tag(ui,col,"航力 %d   工坊 +%d   天文台 +%d   货位 %d"%[m.power,extra,tower,m.hold],16,SEA)
	_tag(ui,col,need if need else "补给  "+_goods(f,port[3]),17,RED if need else INK)
	ui.btn(col,"解缆出航",_command(a,d,"launch",str(_zone)),"rocket","green",0,51).disabled=not need.is_empty()

func _flight(a,col,d,m,r):
	var ui=a.ui
	var f=a.farm
	var t=d.trip
	var port:Array=PORT[_zone]
	if r.leg>=port[2]:
		ui.label(col,"抵达  ·  "+port[0],22,SEA)
		_tag(ui,col,port[7],18)
		_tag(ui,col,"带回  "+(_goods(f,r.goods) if r.goods else "一封星空邮简"),18,INK)
		_tag(ui,col,"星邮酬金  +%d 星币"%r.fare,19,SEA)
		if not d.wins[_zone]:
			_tag(ui,col,"首航  +%d 星币和%s"%[60*(_zone+1),"星际飞船" if _zone==5 else "一枚齿轮"],18,RED)
		ui.btn(col,"回港并签收",_command(a,d,"dock"),"chest","green")
		return
	var weather:=_forecast(t,r.leg)
	var heading=ui.h(col)
	ui.label(heading,"第 %d 段  ·  "%[r.leg+1]+SKY[weather],21,SEA)
	ui.space(heading)
	ui.label(heading,"利于"+ACTION[weather],17,RED)
	var forecast:=[]
	for i in range(int(r.leg)+1,port[2]):forecast.append(SKY[_forecast(t,i)])
	_tag(ui,col,"后续天气  "+" → ".join(forecast) if forecast else "最后一段，抵达后即可回港签收。",17)
	_tag(ui,col,"平飞不占货位，逐光占 1 格，采矿和追星占 2 格。",16)
	for i in 4:
		var q:=_offer(t,m,r,i)
		var text:String=q.lock if q.lock else _goods(f,q.goods) if q.goods else "邮资 +%d"%q.fare
		var fuel:="免耗" if not q.cost else "-%d 航力"%q.cost
		var b=ui.btn(col,"%s   %s    %s"%[ACTION[i],fuel,text],_command(a,d,"fly",str(i)),["cloud","leaf","pick","crystal"][i],"green" if i==weather else "plain",0,52)
		b.add_theme_font_size_override("font_size",17)
		b.disabled=not q.lock.is_empty()
	_tag(ui,col,"已装船  "+(_goods(f,r.goods) if r.goods else "空舱"),17,SEA)

func _journal(a,body,d):
	var ui=a.ui
	var row=ui.h(body,11)
	var left=_sheet(ui,row)
	var right=_sheet(ui,row)
	ui.label(left,"航线印章",21,SEA)
	var grid=ui.grid(left,2)
	for z in PORT.size():
		var locked:bool=z>0 and not d.wins[z-1]
		var text:String=PORT[z][0]+("  ×%d"%d.wins[z] if d.wins[z] else "  未通")
		ui.fill(ui.btn(grid,text,_choose.bind(a,"port",z),PORT[z][4],"green" if d.wins[z] else "cream",180,52)).disabled=locked or not d.trip.is_empty()
	if d.last:
		var t=d.last
		var r:=_replay(t,profile(t.deck))
		var steps:=[]
		for piece in t.path:steps.append(ACTION[int(piece)])
		_tag(ui,left,"第 %d 日  ·  %s  ·  邮资 %d"%[t.day,PORT[int(t.zone)][0],r.fare],18,SEA)
		_tag(ui,left," → ".join(steps),16)
		_tag(ui,left,"货单  "+(_goods(a.farm,r.goods) if r.goods else "无货物"),17)
	else:
		_tag(ui,left,"初始装配就能抵达风筝浅滩。船坞为你备了一台钻机，试着装在货栈旁。",18)
	ui.label(right,"造船师的便笺",21,SEA)
	for line in [
		"点图上的格子，再选舱室。带数字的是库存，用完后消耗农场材料制造。换下的舱室可反复用。",
		"载重不能超过升力。两侧重舱拉偏重心，越靠近船头或船尾，影响越大。把它们移向中间或对称布置。",
		"让卷簧舱夹在两台蒸汽机中间，能同时为它们增压。上层星镜负责远航定位。",
		"发条工坊每完成 4 次作业可为船多上一格发条，每航次最多 3 格。小镇建起天文台后固定多 2 格。",
		"航行可中途离开，回来继续。首次抵达星穗摇篮赠送星际飞船，可前往地图中的其他星球。"
	]:_tag(ui,right,line,17)

func render(a,_id,body):
	var d:=state(a.farm.s)
	var m:=profile(d.deck)
	var r:={}
	if d.trip:
		_zone=int(d.trip.zone)
		r=_replay(d.trip,m)
		if _tab!=2:_tab=1
	elif _seen<0:
		for z in range(1,PORT.size()):
			if not d.wins[z-1]:break
			_zone=z
	_seen=int(d.rev)
	var tabs=a.ui.h(body,8)
	var names:=["装配甲板","飞行航图" if d.trip else "选择航线","航行手册"]
	for i in names.size():
		a.ui.fill(a.ui.btn(tabs,names[i],_choose.bind(a,"tab",i),["hammer","map","book"][i],"green" if _tab==i else "cream",0,51)).disabled=i==0 and not d.trip.is_empty()
	if _tab==2:
		_journal(a,body,d)
		return
	var row=a.ui.h(body,10)
	_ship(a,row,d,m,r)
	var col=_sheet(a.ui,row)
	if d.trip:_flight(a,col,d,m,r)
	elif _tab==0:_builder(a,col,d)
	else:_route(a,col,d,m)
