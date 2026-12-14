extends RefCounted
## The chart is generated from the departure date and trip number. Only
## decisions are saved; replay reconstructs position, hull, cargo and weather.
## No guest-supplied price, yield or damage is accepted by the host.
const REV_MOD = 1100001
const MAXIMUM = 9007199254740991
const OCEANS = ["翡翠湾","流樱海","赤帆群礁","极光环流"]
const SEASONS = ["春","夏","秋","冬"]
const FLAGS = ["leaf","sun","pumpkin","crystal"]
const ZONES = ["fish","heart","sand","crystal"]
const COLORS = [
	["195575","227f97","48bdb5","88e4c0","65ad60","c0e179"],
	["514877","805a89","dc8796","ffcfac","ca6590","ffaaba"],
	["733d53","93514b","df9060","ffc773","a75a44","edaa57"],
	["252c62","42488d","498cbd","8ae5df","70aaca","c6f4ff"]
]
const RELICS = [
	["风芽海螺","鲸歌铜铃","满月罗盘","雪灯船锚"],
	["樱色扇骨","莲纹银镜","落霞诗卷","霜花玉笛"],
	["绿洲古印","太阳石板","金砂漏斗","凝露琥珀"],
	["晨星棱镜","白夜之冠","长空织锦","极光星盘"]
]
# Island, cargo, quantity, activity, field note. Each port also has a
# provision, repair or mixed service. Service displaces that island's cargo.
const PORTS = [
	["飞鱼滩","fish",2,"撒下拖网","银鳞鱼跳过船头，把海面拍得像一片碎银。"],
	["老橡木港","plank",6,"打捞浮木","涨潮后，船匠会从漂木里挑出最好的龙骨。"],
	["泡泡礁","seed_berry",5,"采集潮种","一种能在海面漂上整年的星莓，终于靠岸了。"],
	["风车沙洲","flour",2,"交换面粉","海风带着刚磨好的麦香，连鸥鸟也来排队。"],
	["青铜岬","copper",2,"采集赤铜","退潮露出来的铜脉，恰似一张天然的海图。"],
	["牧云岛","wool",2,"梳理羊毛","羊群在岩壁间走出一条高过云层的小路。"],
	["小满渔火","trout",2,"跟船夜钓","每盏渔灯下面，都藏着一条背上带星的鱼。"],
	["花窗台","glass",4,"吹制花窗","这里的工匠把晚霞吹成了薄薄的玻璃。"],
	["紫葡萄园","seed_grape",7,"留取葡籽","葡萄藤沿着废弃的船索，一路爬到了桅顶。"],
	["春酿埠","juice",2,"灌装果汁","岛民把最后一场花雨封进了果汁瓶。"],
	["绵帆小岛","cotton",3,"采收棉花","棉田贴着海岸展开，远看像白帆迎风。"],
	["铁樱湾","iron",3,"锻造船钉","花瓣落在烧红的铁上，留下一枚重瓣印。"],
	["落日水道","koi",1,"围网寻鲤","金色的尾鳍在浅滩绕行，带来远方的消息。"],
	["沙钟塔","gear",2,"校准沙钟","沙漏每翻转一次，石塔就会向太阳转过一格。"],
	["赤晶崖","crystal",1,"勘探晶洞","岩层里的星光随潮汐忽明忽暗。"],
	["蜜瓜绿洲","melon",3,"收割蜜瓜","瓜藤盘在古井边，藤条下的沙子始终清凉。"],
	["铸浪台","plate",2,"轧制钢板","海浪推动巨锤，黄昏时分正好敲完一千下。"],
	["灯笼巷","brick",6,"开窑取砖","窑火与巷口的红灯笼一同亮起，照亮沙路。"],
	["长昼浮冰","crystal",2,"分离星晶","冻结的星尘里，藏着一道从未落下的日光。"],
	["天线列岛","chip",1,"修复电路","废旧的天线收到来自另一个春天的问候。"],
	["月泉雪谷","koi",2,"追逐银尾","月光照进温泉，水汽中能看见鱼群游过。"],
	["浮空果圃","rare_grape",2,"精选冰葡萄","甜味在长夜里凝结，第一束光来时刚好成熟。"],
	["北星船厂","plate",3,"拆解旧帆","这里的帆船能在冰上航行，换季时装上轮子。"],
	["夜光环礁","gear",3,"装配机芯","每一枚齿轮转动时，都映出一圈淡蓝色波纹。"]
]
const PACKS = [
	["轻装",8,{"bread":1}],
	["田园",10,{"wheat":4,"berry":1}],
	["远洋",13,{"stew":1,"juice":1}]
]
const PARTS = ["hull","hold","sail","crane"]
const PART_NAMES = ["橡木船壳","储粮舱","三角帆","装货吊臂"]
const PART_ICONS = ["plank","bread","cotton","gear"]
const PART_TEXT = ["每级增加 2 点耐久","每级增加 2 份补给","每级免除一次转线的额外补给","每级让一次装货多得一件"]
const PART_COSTS = [
	[{"plank":4},{"iron":4,"plank":6},{"plate":6,"gear":2}],
	[{"wood":6},{"plank":5,"brick":4},{"plate":4,"glass":5}],
	[{"cotton":2},{"wool":3,"cotton":4},{"gear":3,"cotton":8}],
	[{"copper":3},{"iron":4,"gear":2},{"chip":2,"plate":4}]
]
const FEES = [12,35,68,125]
const INK = "203c44"
const SEA = "175a60"
const SAND = "ffdf9e"
const VERDANT = "22674b"
const WARNING = "ac412b"
const DUSK = "78533c"

var _tab := 0
var _sea := 0
var _pack := 0
var _lane := 0
var _collection := 0
var _island := 0
var _seen_revision := -1

func reset():
	_tab=0
	_sea=0
	_pack=0
	_lane=0
	_collection=0
	_island=0
	_seen_revision=-1

static func _state(s: Dictionary) -> Dictionary:
	return s.get("voyage",{"rev":0,"runs":0,"sea":[0,0,0,0],"seen":0,"relics":0,
		"ship":[0,0,0,0],"medals":0,"log":{},"trip":{}})

static func _integer(n,low:=0,high:=MAXIMUM) -> bool:
	return (n is int or n is float) and is_finite(n) and n>=low and n<=high and int(n)==n

static func _has(bits, id: int) -> bool:
	return (int(bits)&(1<<id))!=0

static func _count(bits, total: int, start:=0) -> int:
	var amount:=0
	for i in range(start,start+total):
		amount+=int(_has(bits,i))
	return amount

static func _cycle(v) -> int:
	return int(v.sea.min())

static func _season(day: int) -> int:
	return ((day-1)/7)%4

static func _unlocked(v,p: int) -> bool:
	return p==0 or v.sea[p-1]>0

# Integer mixing is deterministic on CPU, across platforms and after JSON.
static func _mix(key: int, n: int) -> int:
	var k: int=(key*48271 + n*6700417 + 1000033)&0x7fffffff
	k=((k^(k>>15))*74498917)&0x7fffffff
	return (k^(k>>16))&0x7fffffff

static func _key(v) -> int:
	return _mix(int(v.trip.day)%2122121 + int(v.trip.zone)*624, int(v.runs)%2024317)

static func _islands(seed_num: int) -> Array:
	# First six stops are a permutation, so every species of island is
	# accessible on the very first chart. No repeated pair on the last leg.
	var bag:=[0,1,2,3,4,5]
	for i in range(5,0,-1):
		var j:=_mix(seed_num,i)%(i+1)
		var temp=bag[i]
		bag[i]=bag[j]
		bag[j]=temp
	var first:=(_mix(seed_num,17)%2)*2
	bag.append(bag[first+_mix(seed_num,18)%2])
	bag.append(bag[2-first+_mix(seed_num,19)%2])
	return bag

static func _fresh(v) -> Dictionary:
	var food:int=PACKS[int(v.trip.pack)][1]+int(v.ship[1])*2
	var hull:=5+int(v.ship[0])*2
	return {"step":0,"lane":-1,"hull":hull,"max_hull":hull,"food":food,"max_food":food,
		"turns":0,"loads":0,"port":-1,"goods":{},"trace":[],"wreck":false,"sites":0}

# Weather is readable before committing to a leg. Reefing trades provisions
# for a guaranteed two points less hull damage. The final strait has one lane.
static func _quote(v, r: Dictionary, lane: int, reef: bool) -> Dictionary:
	var route:=_key(v)
	var step:=int(r.step)
	var zone:=int(v.trip.zone)
	var number:=step*2+lane
	var crossing:bool=step>0 and step<4 and r.lane!=lane
	var turning:bool=crossing and int(r.turns)>=int(v.ship[2])
	var supply:=1+(_mix(route,23+number)%2)+int(turning)+int(reef)
	var rising:=mini(3,_cycle(v))
	var wind:=_mix(route,52+number)%(3+zone)
	# A protected passage is guaranteed in every early pair.
	if lane==_mix(route,80+step)%2 and step<4:
		wind=mini(wind,zone/2+1)
	if step==4:wind=1+zone
	if _mix(route,42+number)%5<rising:wind+=1
	var port:int=-1 if step==4 else zone*6+_islands(route)[number]
	return {"lane":lane,"cross":crossing,"turn":turning,"wind":wind,"food":supply,
		"hit":maxi(0,wind-(2 if reef else 0)),"port":port}

static func _service(port: int) -> Array:
	return [[4,0],[0,4],[2,2]][port%3]

static func _move(v,r: Dictionary,action: int) -> bool:
	if r.port!=-1 or r.wreck or r.step>=5 or (r.step==4 and action>1):
		return false
	var quote:=_quote(v,r,action/2,action%2==1)
	if r.food<quote.food:return false
	r.food-=quote.food
	r.hull=maxi(0,r.hull-quote.hit)
	r.turns+=int(quote.cross)
	r.step+=1
	r.lane=quote.lane
	r.trace.append(int(quote.lane))
	r.port=quote.port
	r.wreck=r.hull==0
	if not r.wreck and r.port>=0:
		r.sites|=1<<int(r.port)
	return true

static func _land(v,r: Dictionary,option: int) -> bool:
	if r.port<0 or r.wreck or option>1:return false
	if option==0:
		var island: Array=PORTS[r.port]
		var amount:=int(island[2])+int(int(r.loads)<int(v.ship[3]))
		r.goods[island[1]]=int(r.goods.get(island[1],0))+amount
		r.loads+=1
	else:
		var service:=_service(r.port)
		r.food=mini(r.max_food,r.food+service[0])
		r.hull=mini(r.max_hull,r.hull+service[1])
	r.port=-1
	return true

static func _replay(v) -> Dictionary:
	var trip=v.trip
	var r:=_fresh(v)
	for i in trip.path.size():
		var action=trip.path[i]
		if not _integer(action,0,3):return {}
		var ok:=_move(v,r,int(action)) if i%2==0 else _land(v,r,int(action))
		if not ok or r.wreck:return {}
	return r

static func valid(s: Dictionary) -> bool:
	if not s.has("voyage"):return true
	var v=s.voyage
	if not v is Dictionary or v.size()!=9 or not _integer(s.get("day"),1):return false
	if not _integer(v.get("rev")) or not _integer(v.get("runs")) or v.rev<v.runs:return false
	if not _integer(v.get("medals")) or not _integer(v.get("seen"),0,16777215) or not _integer(v.get("relics"),0,65535):return false
	if not v.get("sea") is Array or v.sea.size()!=4 or not v.get("ship") is Array or v.ship.size()!=4:return false
	if not v.get("trip") is Dictionary or not v.get("log") is Dictionary:return false
	var completed:=0
	var paid:=0
	for i in 4:
		if not _integer(v.sea[i],0,int(v.runs)) or not _integer(v.ship[i],0,3):return false
		if v.sea[i]>0 and not _unlocked(v,i):return false
		if _count(v.relics,4,i*4)>int(v.sea[i]):return false
		if v.sea[i]>0 and (not _count(v.relics,4,i*4) or _count(v.seen,6,i*6)<3):return false
		if not _unlocked(v,i) and _count(v.seen,6,i*6):return false
		completed+=int(v.sea[i])
		paid+=[0,1,4,10][int(v.ship[i])]
	if completed+int(not v.trip.is_empty())>int(v.runs):return false
	if v.medals+paid!=int(v.sea[0])+2*int(v.sea[1])+3*int(v.sea[2])+4*int(v.sea[3])+_count(v.relics,16):
		return false
	if v.log:
		var log=v.log
		if log.size()!=5 or not _integer(log.get("zone"),0,3) or not _integer(log.get("day"),1,int(s.day)):return false
		if not _integer(log.get("outcome"),0,2) or not _integer(log.get("coins"),0,5000) or not log.get("goods") is Dictionary or log.goods.size()>4:return false
		for item in log.goods:
			if not item is String or not _integer(log.goods[item],1,24):return false
			var recognized:=false
			for i in range(int(log.zone)*6,int(log.zone)*6+6):
				if PORTS[i][1]==item:recognized=true
			if not recognized:return false
	if v.trip:
		var t=v.trip
		if t.size()!=4 or not _integer(t.get("zone"),0,3) or not _unlocked(v,int(t.zone)):return false
		if not _integer(t.get("day"),1,int(s.day)) or not _integer(t.get("pack"),0,2):return false
		if not t.get("path") is Array or t.path.size()>8:return false
		var r:=_replay(v)
		if not r or int(r.sites)&int(v.seen)!=int(r.sites):return false
	return true

static func _missing(farm,cost: Dictionary) -> String:
	for id in cost:
		var need:=int(cost[id])-int(farm.s.inv.get(id,0))
		if need>0:return "还缺%s ×%d"%[farm.items[id].name,need]
	return ""

static func _pay(farm,cost: Dictionary):
	for id in cost:farm._gain(id,-int(cost[id]))

static func _finish(farm,v,r: Dictionary,outcome: int) -> String:
	var s=farm.s
	var zone:=int(v.trip.zone)
	var season:=_season(int(v.trip.day))
	var relic:=zone*4+season
	var coins:=0
	var message:=""
	var goods:={}
	# Wrecks retain one third of each stack; early returns retain half
	# rounded up. A safe finish brings home the full hold and medals.
	for id in r.goods:
		var n:=int(r.goods[id])
		var qty:=n if outcome==2 else ((n+1)/2 if outcome==1 else n/3)
		if qty>0:
			goods[id]=qty
			farm._gain(id,qty)
	if outcome==2:
		var cycle:=_cycle(v)
		var first:=not _has(v.relics,relic)
		var awards:=1+zone+int(first)
		v.relics=int(v.relics)|(1<<relic)
		v.sea[zone]=int(v.sea[zone])+1
		v.medals+=awards
		coins=50+40*zone+mini(cycle,3)*15+(60 if first else 0)
		if _cycle(v)>cycle:
			coins+=150
			farm._gain("crystal",2)
		if first and _count(v.relics,16)==16:
			coins+=880
			farm._gain("chip",4)
		s.money+=coins
		message=("%s  ·  "%RELICS[zone][season] if first else "满载返航  ·  ")+"勋章 +%d  星币 +%d"%[awards,coins]
		farm.stat("voyage",1,12+zone*4)
	elif outcome==1:
		message="提前返港，保留一半货物（向上取整）"
	else:
		message="遇险获救，保留三分之一货物（向下取整）"
	v.log={"zone":zone,"day":int(v.trip.day),"coins":coins,"outcome":outcome,"goods":goods}
	v.trip={}
	return message

func execute(farm,args: Array) -> String:
	var s=farm.s
	if args.size()!=4 or not args[0] is String or not args[1] is String or not _integer(args[2],0,11) or not _integer(args[3],0,REV_MOD-1):
		return "航运指令有误"
	if not valid(s):return "航海日志损坏"
	var v:=_state(s)
	if int(v.rev)%REV_MOD!=args[3]:return "航程已变化，请查看最新海图"
	var command: String=args[0]
	var tag: String=args[1]
	var index:=int(args[2])
	var answer:=""
	if command=="launch":
		if v.trip or tag!=str(int(s.day)):return "码头班次已经变化"
		var zone:=index/3
		var pack:=index%3
		if not _unlocked(v,zone):return "先抵达前一片海域的遗迹"
		if s.money<FEES[zone]:return "星币不足，先到集市卖些货物吧"
		var shortage:=_missing(farm,PACKS[pack][2])
		if shortage:return shortage
		_pay(farm,PACKS[pack][2])
		s.money-=FEES[zone]
		v.runs+=1
		v.trip={"zone":zone,"pack":pack,"day":int(s.day),"path":[]}
		answer="扬帆出港！抵达第五站就能带回全部货物"
	elif command=="refit":
		var part:=PARTS.find(tag)
		if v.trip or part<0 or index!=v.ship[part] or index>=3:return "请返港后查看船坞"
		var medals: int=[1,3,6][index]
		if v.medals<medals:return "还缺 %d 枚勋章，完成航线可以获得"%(medals-v.medals)
		var shortage:=_missing(farm,PART_COSTS[part][index])
		if shortage:return shortage
		_pay(farm,PART_COSTS[part][index])
		v.medals-=medals
		v.ship[part]=index+1
		answer="%s已升至 %d 级"%[PART_NAMES[part],index+1]
	else:
		if not v.trip or tag!=str(int(v.runs)):return "找不到这趟航程"
		var r:=_replay(v)
		match command:
			"back":
				if index!=0:return "航运指令有误"
				answer=_finish(farm,v,r,1)
			"sail":
				if index>3 or not _move(v,r,index):return "补给不足或航线已改变"
				v.trip.path.append(index)
				if r.wreck:answer=_finish(farm,v,r,0)
				elif r.step==5:answer=_finish(farm,v,r,2)
				else:
					var first:=not _has(v.seen,r.port)
					v.seen=int(v.seen)|int(r.sites)
					answer=("首次发现  ·  " if first else "靠岸  ·  ")+PORTS[r.port][0]
					if first and _count(v.seen,6,int(v.trip.zone)*6)==6:
						farm._gain("crystal",2)
						answer="海域图鉴集齐  ·  星晶 +2"
						if _count(v.seen,24)==24:
							farm._gain("chip",4)
							answer="海岛志全收录  ·  星晶 +2  芯片 +4"
			"land":
				if not _land(v,r,index):return "这座岛的物资已经取走"
				v.trip.path.append(index)
				answer="货物已装船，返港时收入背包" if not index else "已使用岛上设施"
			_:return "未知的航运指令"
	v.rev+=1
	s.voyage=v
	return answer

# Draw the chart as layered cut paper. Restrict redraws to the open panel,
# independent of the game's frame rate. Geometry is in fixed chart units.
class Tide extends Control:
	var age:=0.
	var phase:=0.
	func _process(dt):
		age+=dt
		if age-phase>.05 and is_visible_in_tree():
			phase=age
			queue_redraw()

func _line(c,a:Vector2,b:Vector2,tint:Color,width:=2.):
	c.draw_line(a,b,tint,width,true)

func _dot(c,p:Vector2,r:float,color:Color):
	c.draw_circle(p,r,color,true,-1,true)

func _shape(c,data:Array,tint:Color):
	var pts:=PackedVector2Array()
	for i in range(0,data.size(),2):
		pts.append(Vector2(data[i],data[i+1]))
	c.draw_colored_polygon(pts,tint)

func _ocean(c,colors:Array):
	var at:float=Time.get_ticks_msec()*.001 if c.is_processing() else 2.
	var d=c.size
	for i in 18:
		var tone:=Color(colors[0]).lerp(Color(colors[1]),float(i)/17.)
		c.draw_rect(Rect2(0,d.y*i/18.,d.x,d.y/18.+1.),tone)
	for i in 54:
		var a:=fposmod((i*73.)+sin(at*.7+i)*5.,d.x)
		var y:=fposmod((i*111.)+sin(at+i*2.)*2.,d.y)
		_line(c,Vector2(a,y),Vector2(a+6+i%9,y),Color("d9fcff48"),1.7)
		if not i%3:_line(c,Vector2(a-3,y+4),Vector2(a+3,y+4),Color("fff8c96a"),1.)
	for i in 4:
		var origin:=Vector2(fposmod(i*117.+8.*at,d.x),25.+(i%2)*9.+sin(at+i)*3.)
		for d1 in [-1.,1.]:
			_line(c,origin,origin+Vector2(5.*d1,-3.-sin(3*at+i)*1.5),Color("fff6d1dc"),1.9)
	return at

func _spark(c,p:Vector2,r:float,color:Color):
	_shape(c,[p.x-r,p.y,p.x-r*.24,p.y-r*.25,p.x,p.y-r*1.33,p.x+r*.24,p.y-r*.25,p.x+r,p.y,p.x+r*.24,p.y+r*.25,p.x,p.y+r*1.3,p.x-r*.24,p.y+r*.25],color)

func _boat(c,center:Vector2,scale:float,at:float,ship:Array):
	var ink:=Color("182f42")
	var hull:=Color(["b55639","ad6a35","248479","293f7b"][int(ship[0])])
	var flag:=Color(["e85e48","47c7ae","e99732","cd7add"][int(ship[2])])
	c.draw_set_transform(center+Vector2(0,sin(at*2.1)*1.55),sin(at*1.7)*.05,Vector2.ONE*scale)
	for j in 3:
		var length:=11.+fmod(at*19.+j*8.,14.)
		_line(c,Vector2(-length-11,12+j*3),Vector2(-length+3.,12+j*3),Color("c4ffff95"),1.5)
	_line(c,Vector2(-2,-30),Vector2(-2,9),ink,3.)
	_shape(c,[-3,-31,14,-27,-3,-23],ink)
	_shape(c,[-2,-30,10,-27,-2,-25],flag)
	_shape(c,[-3,-24,-22,4,-3,4],ink)
	_shape(c,[-5,-19,-19,2,-5,2],Color("ffd778"))
	_shape(c,[0,-24,15,-11,19,2,0,3],ink)
	_shape(c,[1,-20,13,-10,16,0,1,1],Color("fff9d5"))
	_shape(c,[1,-19,5,-10,7,1,1,1],flag)
	if ship[2]>=2:_spark(c,Vector2(10,-5),2.4,flag)
	if ship[3]>0:
		_line(c,Vector2(-19,6),Vector2(-26,-6),ink,2.)
		_line(c,Vector2(-26,-6),Vector2(-26,3),Color("ffe9a2"),1.)
		_dot(c,Vector2(-26,3),1.+.35*ship[3],flag)
	_shape(c,[-26,4,9,4,26,1,18,15,-15,15],ink)
	_shape(c,[-22,6,9,6,22,4,16,13,-14,13],hull)
	_shape(c,[-22,6,10,6,22,4,20,7,-19,9],Color("ffcd69"))
	for j in range(1+int(ship[1])):
		_dot(c,Vector2(-11+j*7,11),1.35,Color("fff7b1"))
	_line(c,Vector2(-20,15),Vector2(23,15),Color("aef0e4"),1.6)
	c.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)

func _islet(c,p:Vector2,scale:float,theme:Array,kind:int,t:float,lit:=false):
	c.draw_set_transform(p,0.,Vector2.ONE*scale)
	var ink:=Color("18364c")
	var tone:=Color(theme[4])
	var crown:=Color(theme[5])
	var rock:=Color("b17757")
	_shape(c,[-27,2,-15,-6,13,-7,26,1,16,13,-9,17,-24,11],Color("122f4a86"))
	_shape(c,[-26,2,-13,-5,14,-6,26,3,17,11,-9,14,-22,10],Color(theme[3]))
	_shape(c,[-23,1,-15,-7,13,-7,23,2,14,9,-9,11,-20,7],rock)
	_shape(c,[-23,0,-15,-9,10,-8,23,0,14,6,-9,8,-22,5],Color("ffdb93"))
	_shape(c,[-21,0,-11,-12,7,-12,19,-2,11,3,-9,5],tone)
	_shape(c,[-16,0,-12,-10,5,-10,15,-2,9,1,-10,2],crown)
	if kind<0:
		# Ruined arch with a floating seasonal light.
		for side in [-1,1]:
			var x=side*10.
			c.draw_rect(Rect2(x-3.5,-23,7,23),ink)
			c.draw_rect(Rect2(x-2.2,-22,4,21),Color("ffd67d"))
			_shape(c,[x-6,-20,x-4,-26,x+6,-24,x+5,-20],Color("fff1bc"))
		_shape(c,[-14,-24,0,-32,14,-24,12,-21,-12,-21],Color("ffe99f"))
		_spark(c,Vector2(0,-12+sin(t)*2),6.,Color("fff8bd"))
	elif kind==3:
		# Animated windmill.
		_shape(c,[-9,3,-4,-22,3,-22,9,3],ink)
		_shape(c,[-7,2,-3,-20,2,-20,7,2],Color("fff2c9"))
		_shape(c,[-6,-19,0,-26,6,-19],Color("e56944"))
		c.draw_rect(Rect2(-2,-4,4,6),rock)
		for j in 4:
			var arm:=Vector2.RIGHT.rotated(t*.7+j*PI/2)
			var hub:=Vector2(0,-15)
			_line(c,hub,hub+arm*16.,ink,2.)
			_line(c,hub+arm*7.,hub+arm*16.,Color("ffda80"),3.4)
		_dot(c,Vector2(0,-15),2.5,rock)
	elif kind==4:
		# Striped lighthouse and a moving pool of light.
		_shape(c,[-9,3,-5,-24,5,-24,9,3],ink)
		_shape(c,[-7,2,-4,-20,4,-20,7,2],Color("ffedd5"))
		_shape(c,[-6,-5,-5,-11,5,-11,6,-5],Color("d94839"))
		c.draw_rect(Rect2(-8,-23,16,4),ink)
		_shape(c,[-9,-25,0,-33,9,-25],Color("e96743"))
		_dot(c,Vector2(0,-24),4.,Color("ffd873"))
		var glow:=sin(t*1.7)*21.
		if absf(glow)>.25:_shape(c,[0,-24,glow,-28,glow,-17],Color("fff2aa85"))
		_dot(c,Vector2(0,-24),2.5,Color("ffffe8"))
	elif kind==5:
		# Terraced grove.
		for j in 3:
			var x:=float(10*(j-1))
			var y:=-7. if j==1 else 0.
			_line(c,Vector2(x,1),Vector2(x,y-10),rock,2.6)
			_shape(c,[x-9,y-4,x,y-24,x+9,y-4],ink)
			_shape(c,[x-8,y-5,x,y-21,x+7,y-5],tone)
			_shape(c,[x-8,y-5,x,y-21,x,y-8],crown)
	elif kind==0:
		for i in 2:
			var x:float=-11+i*17
			var h:float=14+(i+kind)%3*3.
			_line(c,Vector2(x,1),Vector2(x+4,-h),Color("74472f"),2.5)
			for j in 3:
				var k:=x+(j-1)*5.
				_dot(c,Vector2(k,-h+abs(j-1)*3.),5.,tone)
				_dot(c,Vector2(k-1,-h-2+abs(j-1)*3.),4.,crown)
	elif kind==1:
		c.draw_rect(Rect2(-12,-12,22,13),Color("fff1be"))
		_shape(c,[-17,-10,-8,-21,6,-21,15,-10],ink)
		_shape(c,[-14,-12,-7,-20,5,-20,12,-12],Color("e67143"))
		c.draw_rect(Rect2(-6,-9,6,10),ink)
		c.draw_rect(Rect2(4,-7,4,4),Color("ffad4e"))
		c.draw_rect(Rect2(1,-26,3,6),Color("ac6b5c"))
		for i in 2:_dot(c,Vector2(3+i*3+sin(t+i)*1.5,-28-i*4),2+i*.4,Color("fff8e5bb"))
	else:
		for side in [1,-1]:
			var h:float=22.+side*6.
			_shape(c,[0,1,side*6,-h,side*14,-h*.6,side*13,0],ink)
			_shape(c,[0,0,side*6,-h+3,side*8,-h*.5,side*6,0],Color("ebfffb"))
			_shape(c,[side*6,0,side*8,-h*.5,side*13,-h*.6,side*12,0],Color(theme[2]))
	if lit:_spark(c,Vector2(16,-22+sin(t*2.)*2.),3.8,Color("ffeb93"))
	c.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)

func _node(col: int,lane: int,seed_num: int) -> Vector2:
	if col==0:return Vector2(39,132)
	if col==5:return Vector2(424,132)
	var wave:=int(_mix(seed_num,161+col*3+lane)%24)-12
	return Vector2(34+78*col,70+lane*123+wave)

func _route(c,info:Dictionary):
	var v=info.v
	var r=info.r
	var zone:=int(v.trip.zone)
	var palette:Array=COLORS[zone]
	var t:float=_ocean(c,palette)
	var key:=_key(v)
	var islands:=_islands(key)
	# Pale navigation ticks, a compass and guide lines fade behind the route.
	for i in 23:
		_line(c,Vector2(9+20*i,5),Vector2(9+20*i,10+4*int(i%5==0)),Color("d3f6ff4f"),1.)
	for col in range(1,6):
		for lane in (1 if col==5 else 2):
			for source in (1 if col==1 else 2):
				var start:=_node(col-1,source,key)
				var end:=_node(col,lane,key)
				var current:bool=col==r.step+1 and (r.lane==source or r.step==0) and r.port<0
				var done:bool=col<=r.step and r.trace[col-1]==lane and (col==1 or r.trace[col-2]==source)
				if done:
					_line(c,start,end,Color("163044a5"),7.)
					_line(c,start,end,Color("ffde84"),3.7)
				elif current:
					var selected:bool=lane==info.lane or col==5
					for n in 8:
						var a:=fmod((n+t*1.9)/8.,1.)
						_dot(c,start.lerp(end,a),2.7 if selected else 1.9,Color("fff4ae" if selected else "c1eee8"))
				else:
					_line(c,start,end,Color("c2f2f136"),1.3)
	for i in 10:
		var col:=0 if not i else 5 if i==9 else 1+(i-1)/2
		var lane:=0 if col in [0,5] else (i-1)%2
		var p:=_node(col,lane,key)
		var current:bool=r.step+1==col and r.port<0
		var here:bool=r.step==col and (col==0 or lane==r.lane)
		var active:bool=current and (lane==info.lane or col==5)
		var kind:int=-1 if col==5 else 1 if col==0 else islands[i-1]
		if here or current:
			_dot(c,p,30.,Color("102e4e8f"))
			c.draw_arc(p,31.5+sin(t*3.)*1.3,0.,TAU,32,Color("ffda72" if here or active else "9aeee7"),3. if active else 1.6,true)
		_islet(c,p,1.02 if col<5 else 1.09,palette,kind,t,current or col==5)
		if col not in [0,5]:
			var title:String=PORTS[zone*6+kind][0]
			var area:=Rect2(p+Vector2(-38,20),Vector2(76,23))
			if active or here:
				c.draw_style_box(info.ui.frame("ffda72","4d403b",8,1,0,1),area)
			c.draw_string(info.ui.FONT,p+Vector2(-38,37),title,HORIZONTAL_ALIGNMENT_CENTER,76,15,Color(INK if here or active else "fff4d7"))
	var origin:=_node(0,0,key)
	var vessel:=_node(r.step,r.lane,key) if r.step else origin
	if info.anim and c.is_processing() and r.step>0 and c.age<.44:
		var from:=_node(r.step-1,r.trace[r.step-2] if r.step>1 else 0,key)
		vessel=from.lerp(vessel,smoothstep(0.,.44,c.age))
	_boat(c,vessel+Vector2(-21,1),.59,t,v.ship)
	if r.step==0:_spark(c,Vector2(38,84),5.,Color("fff2bf"))
	_spark(c,Vector2(418,81+sin(t*1.4)*3.),5.8,Color("fff4b9"))
	c.draw_string(info.ui.FONT,Vector2(389,169),"遗迹",HORIZONTAL_ALIGNMENT_CENTER,70,16,Color("fff0cb"))

func _postcard(c,info):
	var colors:Array=COLORS[info.zone]
	var t:float=_ocean(c,colors)
	var mid:Vector2=c.size*.5
	c.draw_rect(Rect2(0,0,c.size.x,mid.y+10),Color(colors[2]))
	_dot(c,mid+Vector2(92,-40),32,Color("fff6c7"))
	for i in 5:
		var x:=fposmod(13.*t+127.*i,c.size.x+126)-63
		var y:=14.+(i*67)%54
		for j in 3:
			_dot(c,Vector2(x+j*14,y+abs(j-1)*3),11.*(1.3 if j==1 else 1.),Color("fff9ecb8"))
	for i in 15:
		var x:float=c.size.x*i/14.
		var y:=mid.y-26.*sin(i*.64+.4)*sin(i*.64+.4)
		_shape(c,[x-39,mid.y+11,x,y-7,x+47,mid.y+11],Color(colors[1]))
	if info.kind==-2:
		_boat(c,mid+Vector2(0,25),2.83,t,info.ship)
	else:
		_islet(c,mid+Vector2(-17,33),3.32,colors,info.kind,t,true)
		_boat(c,mid+Vector2(98,58),.98,t,info.ship)

func _canvas(parent,width: int,height: int,callback: Callable,info: Dictionary):
	var c=Tide.new()
	c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	c.clip_contents=true
	c.custom_minimum_size=Vector2(width,height)
	c.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	c.draw.connect(callback.bind(c,info))
	parent.add_child(c)
	if info.ui.reduced:c.set_process(false)
	return c

func _pick(a,field:String,index:int):
	match field:
		"tab":_tab=index
		"lane":_lane=index
		"zone":_sea=index
		"pack":_pack=index
		"catalog":
			_collection=index
			_island=0
		"island":_island=index
	a.refresh(false)

func _act(a,args:Array):
	a.do("voyage",args)

func _button(a,v,command:String,index:int,tag:="") -> Callable:
	return _act.bind(a,[command,tag if tag else str(int(v.runs)),index,int(v.rev)%REV_MOD])

func _confirm(a,message:String,callback:Callable):
	a.ask(message,callback)

func _goods(farm,goods:Dictionary) -> String:
	var parts:=[]
	for item in goods:
		parts.append("%s ×%d"%[farm.items[item].name,goods[item]])
	return "   ".join(parts)

func _sheet(ui,parent):
	return ui.v(ui.fill(ui.panel(parent,ui.frame("fff2ce","c99760",14,2,2,14))),8)

func _pad(ui,parent,zone):
	return ui.v(ui.panel(parent,ui.frame(COLORS[zone][0],"163041",13,3,2,10)),7)

func _tag(ui,parent,text,size:=18,color:=INK):
	var l=ui.label(parent,text,size,color,true)
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return l

func _meter(ui,row,name_:String,value:int,cap:int,col:String):
	var box=ui.fill(ui.v(row,2))
	var r=ui.h(box,4)
	ui.label(r,name_,17,"fff1cc")
	ui.space(r)
	ui.label(r,"%d / %d"%[value,cap],17,col)
	var bar=ProgressBar.new()
	bar.max_value=cap
	bar.value=value
	bar.show_percentage=false
	bar.custom_minimum_size.y=9
	bar.add_theme_stylebox_override("background",ui.frame("142d40","183046",6,0,0,0))
	bar.add_theme_stylebox_override("fill",ui.frame(col,col,6,0,0,0))
	box.add_child(bar)

func _tabs(a,body,v):
	var tabs=a.ui.h(body,7)
	var names:=["远航海图","船坞改装","海岛志  %d/24"%_count(v.seen,24),"航海日志"]
	for i in names.size():
		a.ui.fill(a.ui.btn(tabs,names[i],_pick.bind(a,"tab",i),["map","hammer","book","clock"][i],"green" if _tab==i else "cream",0,53))

func _panel(a,row,v,r,in_port:bool,animate:bool):
	var ui=a.ui
	var zone:=int(v.trip.zone)
	var pad=_pad(ui,row,zone)
	var heading=ui.h(pad,6)
	ui.sprite(heading,ZONES[zone],32)
	ui.label(heading,OCEANS[zone],21,"fff2c7")
	ui.label(heading,SEASONS[_season(v.trip.day)]+"季",17,"bdebd6")
	ui.space(heading)
	ui.label(heading,"航线预览" if in_port else "第 %d 航  ·  %d / 5 站"%[v.runs,r.step],17,SAND)
	var c=_canvas(pad,464,260,_route,{"ui":ui,"v":v,"r":r,"lane":_lane,"anim":animate})
	if not in_port and r.port<0 and r.step<4:
		for j in 2:
			var b=ui.btn(c,"",_pick.bind(a,"lane",j),"","cream",72,76)
			b.position=_node(r.step+1,j,_key(v))-Vector2(36,34)
			for state in ["normal","pressed","hover","focus"]:
				b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var bars=ui.h(pad,12)
	_meter(ui,bars,"补给",r.food,r.max_food,"ffd670")
	_meter(ui,bars,"耐久",r.hull,r.max_hull,"8fedcd" if r.hull>2 else "ff9e79")
	var foot=ui.h(pad,5)
	if in_port:
		ui.sprite(foot,"trophy",27)
		ui.label(foot,"第 %d 轮   ·   勋章 %d"%[_cycle(v)+1,v.medals],18,SAND)
		ui.space(foot)
		ui.label(foot,"发现  %d / 6 岛"%_count(v.seen,6,zone*6),17,"cdebdc")
	else:
		var amount:=0
		for n in r.goods.values():amount+=int(n)
		ui.sprite(foot,"chest",29)
		ui.fill(ui.btn(foot,"货舱 %d 件"%amount,_pick.bind(a,"tab",3),"","sky",0,47))
		ui.btn(foot,"提前返港",_confirm.bind(a,"现在返港只能保留一半货物，无法得到遗迹和勋章。确认返港？",_button(a,v,"back",0)),"home","cream",160,47)

func _lobby(a,col,v):
	var ui=a.ui
	var f=a.farm
	var title=ui.h(col,5)
	ui.label(title,"选择海域",22,INK)
	ui.space(title)
	ui.label(title,"首次通航开放下一海域",17,DUSK)
	for k in 2:
		var row=ui.h(col,7)
		for i in range(2*k,2*k+2):
			var selected:=i==_sea
			var b=ui.fill(ui.btn(row,OCEANS[i],_pick.bind(a,"zone",i),ZONES[i],"sky" if selected else "cream",0,50))
			b.disabled=not _unlocked(v,i)
	var stamp:int=_sea*4+f.season()
	var note="已收藏" if _has(v.relics,stamp) else "待收集"
	_tag(ui,col,"本季遗迹   ·   %s   %s"%[RELICS[_sea][stamp%4],note],18,SEA)
	var choices=ui.h(col,6)
	for i in 3:
		ui.fill(ui.btn(choices,PACKS[i][0]+" "+str(PACKS[i][1]+int(v.ship[1])*2),_pick.bind(a,"pack",i),"","green" if _pack==i else "plain",0,51))
	var cost:Dictionary=PACKS[_pack][2]
	var issue:=_missing(f,cost)
	if f.s.money<FEES[_sea]:issue="星币不足"
	_tag(ui,col,"补给  ·  "+_goods(f,cost),18,INK)
	_tag(ui,col,"每次出航都有新海图。沿途停靠四座岛，第五站带回遗迹。关页后可继续航行。",17,DUSK)
	var b=ui.btn(col,issue if issue else "扬帆出航    −%d 星币"%FEES[_sea],_button(a,v,"launch",_sea*3+_pack,str(int(f.s.day))),"coin","gold",0,57)
	b.disabled=not issue.is_empty()

func _landfall(a,col,v,r):
	var ui=a.ui
	var port:Array=PORTS[r.port]
	var heading=ui.h(col,7)
	ui.sprite(heading,port[1],41)
	ui.label(heading,port[0],24,INK)
	ui.space(heading)
	ui.label(heading,"已入岛志",17,VERDANT)
	_tag(ui,col,port[4],19,DUSK)
	var pad=ui.v(ui.panel(col,ui.frame("fbe3a1","d8ad69",10,2,0,11)),4)
	var count:=int(port[2])+int(int(r.loads)<int(v.ship[3]))
	_tag(ui,pad,"装船    %s ×%d"%[a.farm.items[port[1]].name,count],19,INK)
	ui.btn(pad,port[3],_button(a,v,"land",0),port[1],"gold",0,54)
	var resources:=_service(r.port)
	var food:=mini(int(resources[0]),int(r.max_food-r.food))
	var hull:=mini(int(resources[1]),int(r.max_hull-r.hull))
	var repair=ui.v(ui.panel(col,ui.frame("deefce","8db08b",10,2,0,11)),4)
	_tag(ui,repair,"靠港    补给 +%d    耐久 +%d"%[food,hull],19,INK)
	var button=ui.btn(repair,"靠港休整" if food+hull else "状态已满",_button(a,v,"land",1),"home","green",0,54)
	button.disabled=food+hull==0
	_tag(ui,col,"每次靠岸只能选一项，货物在返港时入库。",17,DUSK)

func _crossing(a,col,v,r):
	var ui=a.ui
	var last:bool=r.step==4
	var n:=0 if last else _lane
	var options=ui.h(col,6)
	for i in (1 if last else 2):
		var route:=_quote(v,r,i,false)
		var text:String="终点  ·  "+RELICS[int(v.trip.zone)][_season(v.trip.day)] if last else ("北  " if i==0 else "南  ")+PORTS[route.port][0]
		ui.fill(ui.btn(options,text,_pick.bind(a,"lane",i),"","sky" if n==i else "cream",0,52))
	var forecast:=_quote(v,r,n,false)
	var notes=ui.v(ui.panel(col,ui.frame("e0edd5","9cb685",12,2,0,11)),4)
	var line=ui.h(notes,7)
	ui.sprite(line,"cloud" if forecast.wind>1 else "sun",31)
	ui.label(line,"风浪 %d 级"%forecast.wind,19,INK)
	ui.space(line)
	var crossing="直航"
	if forecast.cross:crossing="换线多耗 1 补给" if forecast.turn else "风帆抵消换线"
	ui.label(line,crossing,17,SEA)
	if last:
		_tag(ui,notes,"抵达即返航，货物全额入库。",18,VERDANT)
	else:
		var island:Array=PORTS[forecast.port]
		var reward:=int(island[2])+int(int(r.loads)<int(v.ship[3]))
		var rest:=_service(forecast.port)
		var help:String="补给 +%d"%rest[0] if not rest[1] else "耐久 +%d"%rest[1] if not rest[0] else "补给与耐久 +2"
		_tag(ui,notes,"可选   %s ×%d   或   %s"%[a.farm.items[island[1]].name,reward,help],17,INK)
	var viable:=false
	for style in 2:
		var q:=_quote(v,r,n,style==1)
		var fatal:bool=q.hit>=r.hull
		var low:bool=q.food>r.food
		viable=viable or (not low and not fatal)
		var row=ui.h(ui.panel(col,ui.frame("fff9de","d3ae76",12,2,0,9)),5)
		var cost=ui.fill(ui.v(row,3))
		ui.label(cost,"补给 −%d    耐久 −%d"%[q.food,q.hit],18,WARNING if low or fatal else INK)
		ui.label(cost,"补给不足" if low else "耐久耗尽，必定遇险" if fatal else "多用 1 份补给抵挡风浪" if style else "按常速航行",16,DUSK)
		var go:=_button(a,v,"sail",n*2+style)
		if fatal:go=_confirm.bind(a,"耐久将耗尽，仅能救回三分之一货物。仍要出发吗？",go)
		var b=ui.btn(row,"扬帆" if not style else "收帆",go,"","red" if fatal else "green" if style else "gold",118,56)
		b.disabled=low
	var hint:="点海图中的岛屿也可换线。" if not last else "靠岸前保留至少 1 点耐久。"
	if not viable:
		hint="这条航线无法安全抵达，试试换线或提前返港。" if not last else "无法安全穿过最后一道海峡，建议提前返港。"
	_tag(ui,col,hint,17,DUSK if viable else WARNING)

func _route_tab(a,body,v,animate:bool):
	var idle:bool=not v.trip
	var row=a.ui.h(body,10)
	var preview=v
	if idle:
		preview=v.duplicate(true)
		preview.runs+=1
		preview.trip={"day":int(a.farm.s.day),"zone":_sea,"pack":_pack,"path":[]}
	var r:=_replay(preview)
	_panel(a,row,preview,r,idle,animate and r.port>=0)
	var col=_sheet(a.ui,row)
	if idle:_lobby(a,col,v)
	elif r.port>=0:_landfall(a,col,v,r)
	else:_crossing(a,col,v,r)

func _shipyard(a,body,v):
	var ui=a.ui
	var row=ui.h(body,10)
	var left=_pad(ui,row,0)
	var title=ui.h(left,7)
	ui.label(title,"海燕号",23,SAND)
	ui.space(title)
	ui.sprite(title,"trophy",31)
	ui.label(title,"勋章 %d"%v.medals,19,"fff7d7")
	_canvas(left,323,206,_postcard,{"ui":ui,"zone":0,"kind":-2,"ship":v.ship})
	for i in 4:
		var stat=ui.h(left,4)
		ui.label(stat,PART_NAMES[i],17,"fff4dc")
		ui.space(stat)
		for n in 3:
			var tick=ui.panel(stat,ui.frame("ffcf64" if n<int(v.ship[i]) else "347088","103445",6,1,0,1))
			tick.custom_minimum_size=Vector2(45,13)
			tick.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	var column=ui.fill(ui.v(row,7))
	for i in 4:
		var level:=int(v.ship[i])
		var panel=ui.h(ui.panel(column,ui.frame("fff2ce","c99760",11,2,2,10)),8)
		var col=ui.fill(ui.v(panel,3))
		var bar=ui.h(col,6)
		ui.sprite(bar,PART_ICONS[i],27)
		ui.label(bar,PART_NAMES[i],20,INK)
		ui.label(bar,"Lv.%d"%level,17,VERDANT)
		_tag(ui,col,PART_TEXT[i],17,DUSK)
		if level==3:
			ui.label(panel,"改装完成",20,VERDANT)
		else:
			var materials:Dictionary=PART_COSTS[i][level]
			var medals:int=[1,3,6][level]
			var blocked:bool=not _missing(a.farm,materials).is_empty() or v.medals<medals or v.trip.size()>0
			_tag(ui,col,_goods(a.farm,materials),16,WARNING if _missing(a.farm,materials) else VERDANT)
			var b=ui.btn(panel,"先返港" if v.trip else "改装  %d 勋章"%medals,_button(a,v,"refit",level,PARTS[i]),"","green",144,59)
			b.disabled=blocked

func _catalog(a,body,v):
	var ui=a.ui
	var selector=ui.h(body,7)
	for i in 4:
		ui.fill(ui.btn(selector,OCEANS[i],_pick.bind(a,"catalog",i),ZONES[i],"sky" if i==_collection else "cream",0,51))
	var row=ui.h(body,10)
	var left=_pad(ui,row,_collection)
	var id:=_collection*6+_island
	var seen:=_has(v.seen,id)
	var title=ui.h(left)
	ui.label(title,PORTS[id][0] if seen else "未登岛",22,SAND)
	ui.space(title)
	ui.label(title,"记录  %02d / 24"%(id+1),17,"ffedc6")
	_canvas(left,333,164,_postcard,{"ui":ui,"zone":_collection,"kind":_island if seen else -1,"ship":v.ship})
	_tag(ui,left,PORTS[id][4] if seen else "在远航海图上选中这座岛屿，安全靠岸即可收录岛志。",18,"fff2d2")
	if seen:
		var reward=ui.h(left,6)
		ui.sprite(reward,PORTS[id][1],29)
		ui.label(reward,a.farm.items[PORTS[id][1]].name,19,SAND)
	var col=_sheet(ui,row)
	_tag(ui,col,"沿途岛屿    %d / 6     ·    集齐本海域得 2 颗星晶"%_count(v.seen,6,_collection*6),18,INK)
	for x in 3:
		var line=ui.h(col,6)
		for k in range(x*2,x*2+2):
			var index:=_collection*6+k
			var b=ui.fill(ui.btn(line,PORTS[index][0],_pick.bind(a,"island",k),"check" if _has(v.seen,index) else "", "green" if k==_island else "cream",0,48))
			b.add_theme_font_size_override("font_size",18)
	_tag(ui,col,"四季遗迹   ·   以出港时的季节为准",18,SEA)
	for x in 2:
		var entries=ui.h(col,5)
		for j in range(x*2,x*2+2):
			var collected:=_has(v.relics,_collection*4+j)
			var badge=ui.fill(ui.panel(entries,ui.frame("ffe0a0" if collected else "f3e6c6","c7a975",10,2,0,7)))
			var line=ui.h(badge,5)
			ui.sprite(line,FLAGS[j],24)
			ui.label(line,SEASONS[j]+"  "+RELICS[_collection][j],16,VERDANT if collected else DUSK)
			if collected:ui.sprite(line,"check",18)
	_tag(ui,col,"收录全部 24 座岛，额外获得 4 枚芯片。",17,DUSK)

func _ledger(a,body,v):
	var ui=a.ui
	var page=ui.v(body,7)
	var head=ui.h(ui.panel(page,ui.frame("20575b","152f3d",11,2,1,12)))
	ui.sprite(head,"trophy",35)
	ui.label(head,"第 %d 轮远航"%(_cycle(v)+1),22,SAND)
	ui.space(head)
	ui.label(head,"遗迹  %d / 16   ·   勋章  %d   ·   已起航  %d 次"%[_count(v.relics,16),v.medals,v.runs],18,"fff6d5")
	var count=ui.h(page,6)
	for p in 4:
		var status=ui.h(ui.fill(ui.panel(count,ui.frame("dce9c1" if v.sea[p]>_cycle(v) else "fff2ce","c79e65",10,2,1,8))),5)
		ui.sprite(status,ZONES[p],28)
		ui.label(status,"%s  %d 次"%[OCEANS[p],v.sea[p]],17,INK)
	var card=ui.card(page)
	if v.trip:
		var r:=_replay(v)
		_tag(ui,card,"本航次货舱    ·    "+(_goods(a.farm,r.goods) if r.goods else "还没有装货"),19,INK)
	if v.log:
		var report=v.log
		_tag(ui,card,"上次%s   ·   %s   ·   星币 +%d"%[["遇险","提前返港","通航"][int(report.outcome)],OCEANS[int(report.zone)],report.coins],19,SEA)
		_tag(ui,card,"入库   "+(_goods(a.farm,report.goods) if report.goods else "无货物"),17,DUSK)
	else:
		_tag(ui,card,"航程会随农庄保存。联机时，全队共同经营一艘船。",18,SEA)
	var rules=ui.card(page)
	for tip in [
		"每站可选北线或南线，换线额外消耗 1 份补给。收帆多用 1 份补给，最多减免 2 点伤害。",
		"提前返港保留一半货物并向上取整。耐久归零只保留三分之一，向下取整。",
		"通航送 1 至 4 枚勋章，发现新遗迹额外送 1 枚。收齐 16 件遗迹再得 880 星币和 4 枚芯片。",
		"四片海域各通航一次进入新一轮，每轮奖励 150 星币和 2 颗星晶。前三轮风浪与奖金递增。"
	]:
		_tag(ui,rules,tip,17,INK)
	ui.btn(page,"返回海图",_pick.bind(a,"tab",0),"map","green",0,50)

func render(a,_page,body):
	var v:=_state(a.farm.s)
	var animate:=_seen_revision>=0 and _seen_revision!=int(v.rev)
	if _seen_revision<0 or animate:
		if v.trip:
			_sea=int(v.trip.zone)
		elif v.log:
			_sea=int(v.log.zone)
		else:_sea=0
		_collection=_sea
		_lane=0
	_seen_revision=int(v.rev)
	_tabs(a,body,v)
	match _tab:
		0:_route_tab(a,body,v,animate)
		1:_shipyard(a,body,v)
		2:_catalog(a,body,v)
		3:_ledger(a,body,v)
