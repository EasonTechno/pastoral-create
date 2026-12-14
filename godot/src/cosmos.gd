extends RefCounted
## 星穗议会。班次走农庄的固定时钟，所有货物都只存放在一个港口。
## 飞船在目的地交割才扣货，改线或断线不需要补发，也不会吞掉货物。
const REV := 1100001
const MAXIMUM := 9007199254740991
const PERIOD := 60 # 12 seconds, including while viewing the atlas
const CAP := 120
const HOME := 6
const GOODS := ["粮食","矿砂","机芯","星镜"]
const PRICES := [1,2,4,9]
const ICON := ["wheat","ore","gear","crystal"]
const PLANET := [
	["麦灯星","一入夜，穗尖的小灯就沿着田埂，一盏一盏亮到天边。",0,{"bread":1,"wood":4,"copper":2},"seed_wheat"],
	["铜潮星","退潮的沙滩像一块旧唱片。用铜针贴着潮线，能听到昨天的雨。",1,{"wheat":4,"plank":5,"gear":1},"copper"],
	["风琴星","石笋里全是孔。每年开春，山谷便吹出同一首圆舞曲。",2,{"potato":3,"glass":2,"iron":2},"iron"],
	["琉璃湾","海底的星光慢了半拍。先看见船影，隔一会儿才听见汽笛。",3,{"juice":2,"glass":4,"gear":3},"glass"],
	["云鲸星","云鲸每隔七天换一次背上的花园。这里的孩子从小就会认路。",0,{"cotton":4,"bread":2,"plate":2},"wool"],
	["霜环星","这里的雪花有十二个角，落在怀表上，秒针就会跟着走。",3,{"stew":2,"chip":2,"crystal":3},"crystal"]]
# Every settlement gets an original hearing with a persistent, local outcome.
const LETTER := [
	["第一盏灯","守夜的阿穗把仅剩的灯油推到桌心。田里有一畦麦子怕霜，港外还有一艘迷路的货船。今晚，灯挂在哪儿？","守住麦田","照亮航道","孩子们捧着灯绕田走了一夜。第二年，麦芒也学会了发光。","船长认出了灯光，教大家把船底的空隙改成了抽屉。"],
	["会唱歌的岸","铜针录下了海潮的低音。采砂工说这是矿脉的方向，造镜师却想把声音封进一面镜子。","勘探潮沟","磨一面潮镜","每逢低音响起，沙滩就露出一线赤铜。","离家的水手把镜子贴到耳边，终于睡了个安稳觉。"],
	["山谷首演","风琴师舒禾的第一首曲子只有四小节。工场要它给活塞打拍子，轮机手想让它陪船出海。","为工场伴奏","为船员送行","机芯的滴答声有了轻重，随着工人一起歇气。","乐曲传到货舱最深处，提醒大家还有两格空位。"],
	["半拍之约","湾里的钟总比家乡慢半拍。学徒想造一座能同时看见两地的钟，渔人想把慢下来的半拍留给海藻。","借光校时","留给藻田","新钟有两根秒针，正好隔着一颗心跳。","藻田多长了一圈，岛上第一次有了绿色的面包。"],
	["背上的花园","云鲸要远游了。它抖落一枚种子和一片鳞，等园丁挑一样带回家。","带走种子","用鳞做簧片","一场雨后，温室里全是轻得会飞的瓜。","簧片能记住风向。工匠把它装进每一只机芯里。"],
	["雪的第十二角","邮差在雪里找到一枚缺角的怀表。补上它，镜匠就能预报第一场雪。也可以让它停在大家抵达的那一刻。","补齐表盘","建抵达纪念台","每场雪来临前，星镜里都会先开出小小的冰花。","新来的货船都在纪念台前并排停泊，互相帮忙卸货。"]]
const GIFTS := [[0,4],[1,3],[2,4],[3,0],[0,2],[3,4]]
const BENEFIT := ["每班粮食 +2","每班矿砂 +2","装配上限 +1","磨镜上限 +1","每船载量 +2"]
const BUILD := [
	["玻璃暖棚","每班增产 2 粮食","leaf",{"plank":3,"glass":1}],
	["潮汐矿井","每班增产 2 矿砂","pick",{"wood":3,"iron":1}],
	["发条工场","2 矿砂 → 1 机芯","gear",{"gear":1,"copper":2}],
	["天文镜坊","2 机芯 → 1 星镜","crystal",{"glass":3,"copper":1}],
	["回廊民居","人口上限增加 4 人","home",{"plank":5,"stone":3}]]
const LAWS := ["拓荒","轮班","通商"]
const MOD := [
	["黄铜双擒纵机","每级缩短一班航程。","clock",[{"gear":2,"copper":1},{"gear":4,"copper":2,"plate":2}]],
	["胡桃木龙骨","每级多装两件货。","plank",[{"plank":6,"copper":2},{"plank":10,"plate":2}]],
	["玻璃育种舱","每级每班各港多产一份粮食。","leaf",[{"glass":4,"wheat":6},{"glass":6,"chip":1}]]]
# name, story, effect, ports, population, deliveries, local stores, farm imports
const ERAS := [
	["黄铜经纬仪","三座港口同时敲钟。铜环上的针尖划开夜幕，露出两条从没画在地图上的航线。","开放琉璃湾和云鲸星，航程缩短一班。",3,15,3,[12,10,4,0],{"gear":3,"glass":3}],
	["万花轨道镜","五封信映进同一块玻璃。农人看见远方的雪，镜匠终于知道一朵花原来的颜色。","开放霜环星，各港每班多采 2 矿砂。",5,36,12,[24,20,10,6],{"plate":3,"chip":2,"juice":2}],
	["恒星穗轮","霜环的雪落到麦灯的田里。齿轮合拢时，六颗星球的孩子一起数到十二。那天，星穗谷有了第二个春天。","每座港口的飞船多装 3 件，自动贸易收益翻倍。农庄作物生长速度提高 25%。",6,66,30,[48,36,25,16],{"rocket":1,"stew":3,"bread":5}]]
const SUPPLY := [[{"wheat":4},0,16],[{"bread":1},0,24],[{"ore":2},1,10],[{"gear":1},2,5],[{"chip":1},3,4],[{"flax":2},2,4],[{"sunflower":2},0,20]]
# A six-stop exchange. The recipient advances one port every eight shifts,
# so all six offers are present somewhere in a fully settled system.
const SPAN := 8
const ORDERS := [
	["守灯人的晚饭","「孩子们轮到第一次值夜。请把胡萝卜切成星星，面包我来烤热。」",{"bread":1,"carrot":2},0,8,"glass",3,64],
	["给一架风琴换气","「我们从潮沟捞出一架破风琴。只差两片铜簧，和一炉够热的火。」",{"coal":2,"copper":2},1,10,"gear",2,60],
	["过冬的种薯","「把最小的那颗土豆裹进棉絮。箱底装上发条，一路都能翻身晒太阳。」",{"cotton":2,"potato":1},2,6,"chip",1,46],
	["回声望筒","「磨镜要用整整一夜。天亮时我想举杯，向镜子里的家乡问好。」",{"glass":2,"juice":1},3,3,"crystal",2,96],
	["云鲸换季","「云鲸的花园起风了。能送些羊毛和麦子来吗？我们要织一道挡风篱。」",{"wool":2,"wheat":4},1,8,"plate",2,88],
	["给秒针放假","「钟楼每年停半小时。趁这个空当，换两根铁轴，吃一碗炖菜。」",{"stew":1,"iron":2},2,5,"seed_melon",4,120]]
const BARTER := [[0,18,"bread"],[1,20,"gear"],[2,12,"plate"],[3,10,"chip"]]
const INK := "263947"
const MUTED := "735543"
const SEA := "106457"
const PAPER := "fff1c5"
const BRASS := "ffd477"
const WARN := "a13c29"

static func state(s:Dictionary)->Dictionary:
	return s.get("cosmos",{"rev":0,"cycle":0,"phase":0,"era":0,"towns":[{},{},{},{},{},{}],"mods":[0,0,0],"freight":0})

static func _count(d)->int:
	var total:=0
	for t in d.towns:
		if t:total+=1
	return total

static func _whole(n,cap:=MAXIMUM)->bool:
	return (n is int or n is float) and is_finite(n) and n>=0 and n<=cap and n==int(n)

static func _array(v,count:int,cap:int)->bool:
	if not v is Array or v.size()!=count:return false
	for n in v:
		if not _whole(n,cap):return false
	return true

static func _cap(t)->int:return 5+4*int(t.build[4])

static func _unlocked(d,z:int)->bool:
	if not z:return true
	return d.towns[0] and (z<3 or d.era>=(2 if z==5 else 1))

static func _totals(d)->Dictionary:
	var out:={"pop":0,"letters":0,"stock":[0,0,0,0]}
	for t in d.towns:
		if t:
			out.pop+=int(t.pop)
			if t.charter:out.letters+=1
			for i in 4:out.stock[i]+=int(t.stock[i])
	return out

static func valid(s:Dictionary)->bool:
	if not s.has("cosmos"):return true
	var d=s.cosmos
	if not d is Dictionary or d.size()!=7:return false
	if not _whole(d.get("rev"),REV-1) or not _whole(d.get("cycle")) or not _whole(d.get("phase"),PERIOD-1):return false
	if not _whole(d.get("era"),3) or not _whole(d.get("freight")) or not _array(d.get("mods"),3,2):return false
	if not d.get("towns") is Array or d.towns.size()!=6 or not d.towns[0]:return false
	var sent:=0
	for z in 6:
		var t=d.towns[z]
		if not t is Dictionary:return false
		if not t:continue
		if t.size()!=11 or not _whole(t.get("halt"),3) or not _unlocked(d,z):return false
		if not _array(t.get("build"),5,3) or not _whole(t.get("pop"),_cap(t)) or t.pop<3:return false
		if (int(t.halt)&1 and not t.build[2]) or (int(t.halt)&2 and not t.build[3]):return false
		if not _whole(t.get("law"),2) or not _whole(t.get("charter"),2) or (t.charter and t.pop<5):return false
		if not _whole(t.get("growth"),1) or not _array(t.get("stock"),4,CAP):return false
		if not _whole(t.get("stamp"),1+int(d.cycle)/SPAN):return false
		if not _whole(t.get("sent"),int(d.cycle)) or t.sent>d.freight:return false
		var last=t.get("last")
		if not last is Array or bool(last.size())!=bool(t.sent):return false
		if last:
			if last.size()!=5 or not _whole(last[0],int(d.cycle)) or last[0]<t.sent:return false
			if not _whole(last[1],HOME) or last[1]==z or not _whole(last[2],3):return false
			if not _whole(last[3],16) or not last[3] or not _whole(last[4],432):return false
			if last[1]==HOME:
				var fee:=int(last[3])*int(PRICES[int(last[2])])
				if int(last[4]) not in [fee,fee+fee/2,fee*2,(fee+fee/2)*2]:return false
			elif last[4]!=0 or not d.towns[int(last[1])]:return false
		sent=mini(MAXIMUM,sent+int(t.sent))
		var r=t.get("route")
		if not r is Array:return false
		if r:
			if r.size()!=3 or not _whole(r[0],HOME) or not _whole(r[1],3) or not _whole(r[2],6) or not r[2]:return false
			if z==r[0] or (r[0]!=HOME and not d.towns[int(r[0])]):return false
	if sent!=d.freight:return false
	if d.era:
		var e=ERAS[int(d.era)-1]
		var totals:=_totals(d)
		if totals.letters<e[3] or totals.pop<e[4] or d.freight<e[5] or (d.era==3 and 0 in d.mods):return false
	return true

static func _bonus(t,z:int)->int:
	return GIFTS[z][int(t.charter)-1] if t.charter else -1

static func _ship(s,d)->Array:
	# Shipwrights at the home dock license their ten-cell plans to the fleet.
	var deck:String=s.get("airship",{}).get("deck",".l.g..esh.")
	return [int(d.mods[0])+int("e" in deck and "s" in deck)+int(d.era>=1),
		2+int(d.mods[1])*2+mini(3,deck.count("h"))+3*int(d.era==3),int(d.mods[2])+int(deck.left(5).contains("g"))]

static func _travel(profile:Array,z:int,to:int)->int:
	return maxi(1,3+(z+1 if to==HOME else absi(z-to))/2-int(profile[0]))

static func _hold(profile:Array,t,z:int)->int:
	return int(profile[1])+2*int(t.law==2)+2*int(_bonus(t,z)==4)

static func _rates(s,d,t,z:int,profile:Array)->Array:
	var native:int=PLANET[z][2]
	var gift:=_bonus(t,z)
	return [
		1+2*int(t.build[0])+2*int(native==0)+int(t.law==0)+2*int(gift==0)+int(profile[2])+int(s.stats.get("neighbor_cosmos",0)>0),
		1+2*int(t.build[1])+2*int(native==1)+2*int(gift==1)+2*int(d.era>=2),
		int(t.build[2])+int(t.build[2]>0)*(int(native==2)+int(t.law==1)+int(gift==2)+int(t.pop>=9)),
		int(t.build[3])+int(t.build[3]>0)*(int(native==3)+int(t.law==1)+int(gift==3)+int(t.pop>=13)),
		(int(t.pop)+3)/4+int(t.law==1)]

static func _work(t,rates:Array):
	var stock=t.stock
	stock[0]=mini(CAP,int(stock[0])+int(rates[0]))
	if stock[0]<rates[4]:return
	stock[0]-=rates[4]
	stock[1]=mini(CAP,int(stock[1])+int(rates[1]))
	if t.pop<_cap(t) and stock[0]>=6:
		t.growth=1-int(t.growth)
		if not t.growth:
			stock[0]-=4
			t.pop+=1
	for i in [2,3]:
		if int(t.halt)&(1<<(i-2)):continue
		var n:=mini(mini(int(rates[i]),CAP-int(stock[i])),int(stock[i-1])/2)
		stock[i-1]-=n*2
		stock[i]+=n

static func _price(t,d,id:int,n:int)->int:
	var value:int=PRICES[id]*n
	if t.law==2:value+=value/2
	return value*2 if d.era==3 else value

static func _dispatch(f,d,t,z:int,profile:Array):
	var r=t.route
	if not r:return
	var to:=int(r[0])
	var id:=int(r[1])
	if r[2]>1:
		r[2]-=1
		return
	var reserve:int=[8,4,2,0][id]
	var n:=mini(_hold(profile,t,z),int(t.stock[id])-reserve)
	if n<=0:return
	var fee:=0
	if to==HOME:
		fee=_price(t,d,id,n)
		if f.s.money>MAXIMUM-fee:return
		f.s.money+=fee
	else:
		var dest=d.towns[to].stock
		n=mini(n,CAP-int(dest[id]))
		if n<=0:return
		dest[id]+=n
	t.last=[int(d.cycle),to,id,n,fee]
	t.stock[id]-=n
	r[2]=_travel(profile,z,to)
	d.freight=mini(MAXIMUM,int(d.freight)+1)
	t.sent=mini(MAXIMUM,int(t.sent)+1)
	if f.s.stats.get("star_trade",0)<MAXIMUM:f.stat("star_trade",1,0)

static func tick(f):
	if not f.s.has("cosmos"):return
	var d=f.s.cosmos
	d.phase=(int(d.phase)+1)%PERIOD
	if d.phase:return
	d.cycle=mini(MAXIMUM,int(d.cycle)+1)
	var profile:=_ship(f.s,d)
	for z in 6:
		var t=d.towns[z]
		if t:_work(t,_rates(f.s,d,t,z,profile))
	# Rotate dispatch priority to keep a common receiving port fair.
	for i in 6:
		var z:=(int(d.cycle)+i)%6
		if d.towns[z]:_dispatch(f,d,d.towns[z],z,profile)

static func _cost(t,i:int)->Dictionary:
	var cost:Dictionary=BUILD[i][3].duplicate()
	var level:=int(t.build[i])
	for k in cost:cost[k]*=level+1
	if level>0:cost["plate"]=level
	return cost

static func _refit(s,d,i:int)->Dictionary:
	var cost:Dictionary=MOD[i][3][int(d.mods[i])].duplicate()
	if s.stats.get("works_produce",0)>0:cost[["gear","plank","glass"][i]]-=1
	return cost

static func _missing(f,cost:Dictionary)->String:
	for id in cost:
		if not f.items.has(id):return "庄园没有这种货物"
		var n:=int(cost[id])-int(f.s.inv.get(id,0))
		if n>0:return "还缺%s ×%d"%[f.items[id].name,n]
	return ""

static func _pay(f,cost:Dictionary):
	for id in cost:f._gain(id,-int(cost[id]))

static func _era_need(f,d)->String:
	if d.era>=3:return "穗轮已经点亮"
	var totals:=_totals(d)
	var e=ERAS[int(d.era)]
	if totals.letters<e[3]:return "先议决 %d 座港口的来信"%e[3]
	if d.era==2 and 0 in d.mods:return "三种飞船部件各升到 1 级"
	if totals.pop<e[4]:return "还需 %d 位居民"%(e[4]-totals.pop)
	if d.freight<e[5]:return "运输还差 %d 船"%(e[5]-d.freight)
	for i in 4:
		if totals.stock[i]<e[6][i]:return "全境还缺 %d %s"%[e[6][i]-totals.stock[i],GOODS[i]]
	return _missing(f,e[7])

static func _contribute(d,need:Array):
	# Take each component from the fullest store first.
	for i in 4:
		for n in int(need[i]):
			var best=d.towns[0]
			for t in d.towns:
				if t and t.stock[i]>best.stock[i]:best=t
			best.stock[i]-=1

static func _permit(d,z:int)->String:
	if not _unlocked(d,z):
		if not d.towns[0]:return "先在麦灯星建港"
		return "先建成"+ERAS[1 if z==5 else 0][0]
	return ""

static func _order_id(d,z:int)->int:
	return (int(d.cycle)/SPAN+z)%ORDERS.size()

static func _order_need(f,d,t,z:int,i:int)->String:
	if _order_id(d,z)!=i:return "邮约已轮换"
	if t.stamp==1+int(d.cycle)/SPAN:return "本港本轮已交付"
	var q=ORDERS[i]
	if t.stock[q[3]]<q[4]:return "港仓还缺 %d %s"%[q[4]-t.stock[q[3]],GOODS[q[3]]]
	if f.s.money>MAXIMUM-q[7]-40 or f.s.inv.get(q[5],0)>MAXIMUM-q[6] or f.s.stats.get("star_order",0)>=MAXIMUM:return "背包或账簿已满"
	return _missing(f,q[2])

static func execute(f,args:Array)->String:
	var invalid:="星港指令无效"
	if args.size()!=4 or not args[0] is String or not _whole(args[1],5) or not _whole(args[2],27) or not _whole(args[3],REV-1):return invalid
	if not valid(f.s):return invalid
	var d:=state(f.s)
	if d.rev!=args[3]:return "星港已更新，请重新选择"
	var z:=int(args[1])
	var i:=int(args[2])
	var t=d.towns[z]
	if not t and args[0]!="found":return "请先在这颗星球建港"
	var msg:=""
	var stat:=""
	var cost:={}
	match args[0]:
		"found":
			if t or i:return invalid
			var gate:=_permit(d,z)
			if gate:return gate
			cost=PLANET[z][3]
			stat="colony"
		"build":
			if i>=5 or t.build[i]>=3:return invalid
			cost=_cost(t,i)
		"supply":
			if i>=SUPPLY.size():return invalid
			var offer=SUPPLY[i]
			if t.stock[offer[1]]+offer[2]>CAP:return "港仓空间不足"
			cost=offer[0]
		"order":
			var issue:=_order_need(f,d,t,z,i)
			if issue:return issue
			cost=ORDERS[i][2]
			stat="star_order"
		"mod":
			if i>=3 or d.mods[i]>=2:return invalid
			cost=_refit(f.s,d,i)
		"era":
			if i!=d.era or i>=3:return invalid
			var gate:=_era_need(f,d)
			if gate:return gate
			cost=ERAS[i][7]
			stat="star_age"
		"law","charter","route","stop","barter","pause":pass
		_:return invalid
	if cost:
		var need:=_missing(f,cost)
		if need:return need
	if stat and (f.s.stats.get(stat,0)>=MAXIMUM or f.s.money>MAXIMUM-40):return invalid
	match args[0]:
		"found":
			d.towns[z]={"pop":3,"growth":0,"stock":[8,4,0,0],"law":0,"build":[0,0,0,0,0],"route":[],"halt":0,"charter":0,"sent":0,"stamp":0,"last":[]}
			msg=PLANET[z][0]+" · 三位居民点亮了港灯"
		"build":
			t.build[i]+=1
			msg="%s升到 %d 级"%[BUILD[i][0],t.build[i]]
		"supply":
			var offer=SUPPLY[i]
			t.stock[offer[1]]+=offer[2]
			msg="已交付 %s ×%d"%[GOODS[offer[1]],offer[2]]
		"order":
			var q=ORDERS[i]
			t.stock[q[3]]-=q[4]
			t.stamp=1+int(d.cycle)/SPAN
			f._gain(q[5],q[6])
			f.s.money+=q[7]
			msg="邮约完成 · %s ×%d，星币 +%d"%[f.items[q[5]].name,q[6],q[7]]
		"mod":
			d.mods[i]+=1
			msg=MOD[i][0]+" · 全舰队换装"
		"era":
			_contribute(d,ERAS[i][6])
			d.era+=1
			msg=ERAS[i][0]+"建成"
		"pause":
			if i not in [2,3] or not t.build[i]:return invalid
			t.halt=int(t.halt)^(1<<(i-2))
			msg=BUILD[i][0]+("已停产" if int(t.halt)&(1<<(i-2)) else "已复产")
		"law":
			if i>=3 or t.law==i:return invalid
			t.law=i
			msg="港口实行"+LAWS[i]+"制"
		"charter":
			if i>=2 or t.charter or t.pop<5:return invalid
			t.charter=i+1
			msg=LETTER[z][2+i]+" · "+BENEFIT[GIFTS[z][i]]
		"route":
			var to:=i/4
			if to==z or (to!=HOME and not d.towns[to]):return invalid
			if t.route and t.route[0]==to and t.route[1]==i%4:return invalid
			t.route=[to,i%4,_travel(_ship(f.s,d),z,to)]
			msg="%s航线已起航"%GOODS[i%4]
		"stop":
			if i or not t.route:return invalid
			t.route=[]
			msg="返港待命，未交割的货物保留在原港"
		"barter":
			if i>=4:return invalid
			var b=BARTER[i]
			if t.stock[b[0]]<b[1]:return "港仓货物不足"
			var gift:String=PLANET[z][4]
			if f.s.inv.get(b[2],0)>=MAXIMUM or f.s.inv.get(gift,0)>=MAXIMUM:return "背包已满"
			t.stock[b[0]]-=b[1]
			f._gain(b[2],1)
			f._gain(gift,1)
			msg="带回%s和%s"%[f.items[b[2]].name,f.items[gift].name]
	_pay(f,cost)
	d.rev=(int(d.rev)+1)%REV
	f.s.cosmos=d
	if stat:f.stat(stat,1,18)
	return msg

# The navigation and draft manifest remain local. Peers share confirmed
# changes only, and every button captures the displayed revision.
const ATLAS=preload("res://src/cosmos_ink.gd")
var _tab:=0
var _zone:=0
var _lot:=0
var _module:=0
var _sub:=0
var _good:=0
var _target:=HOME
var _chapter:=-1
var _restored:=false

func reset():
	_tab=0
	_zone=0
	_lot=0
	_module=0
	_sub=0
	_good=0
	_target=HOME
	_chapter=-1
	_restored=false

class Pulse extends ProgressBar:
	var game
	var seen:=-1
	var revision:=-1
	var cooling:=0.
	func _process(dt):
		cooling-=dt
		if cooling>0 or not game or not is_inside_tree():return
		cooling=.16
		var d=game.farm.s.get("cosmos",{})
		if not d:return
		value=d.phase
		if seen==d.cycle and revision==d.rev:return
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or (game.has_method("has_prompt") and game.has_prompt()):return
		if game.page=="cosmos":
			set_process(false)
			game.refresh.call_deferred()

func _nav(a,key:String,n:int):
	if a.page!="cosmos":return
	match key:
		"tab":
			_tab=n
			_chapter=-1
		"zone":
			_zone=n
			_target=HOME
			_good=0
			var t=state(a.farm.s).towns[_zone]
			if t and t.route:
				_target=int(t.route[0])
				_good=int(t.route[1])
		"lot":_lot=n
		"mod":_module=n
		"sub":_sub=n
		"cargo":_good=n
		"target":_target=n
		"chapter":_chapter=n
	a.refresh(false)

func _pick_ink(index:int,a,key:String):
	_nav(a,key,index)

func _confirm(a,message:String,command:Callable):
	a.ask(message,command)

func _op(a,d,key:String,n:=0)->Callable:
	return a.do.bind("cosmos",[key,0 if key=="era" else _zone,n,int(d.rev)])

func _b(a,where,text,fn,style:="cream",icon:="",height:=48,lock:=false):
	var b=a.ui.fill(a.ui.btn(where,text,fn,icon,style,0,height))
	b.disabled=lock
	return b

func _select(a,where,key:String,n:int,current:int,text:String,icon:="",lock:=false):
	return _b(a,where,text,_nav.bind(a,key,n),"green" if n==current else "cream",icon,47,lock)

func _text(a,col,text:String,size:=18,hue:=INK):
	return a.ui.label(col,text,size,hue,true)

func _items(f,cost:Dictionary)->String:
	var words:=[]
	for id in cost:words.append("%s×%d"%[f.items[id].name,cost[id]])
	return "  ".join(words)

func _header(a,col,title:String,icon:String,side:=""):
	var ui=a.ui
	var line=ui.h(col,6)
	ui.sprite(line,icon,30)
	ui.label(line,title,22,INK)
	ui.space(line)
	if side:ui.label(line,side,17,SEA)

func _spend(a,d,col,title:String,cmd:String,n:int,cost:Dictionary,gate:="",confirm:=""):
	var issue:String=gate if gate else _missing(a.farm,cost)
	_text(a,col,"农庄供给    "+_items(a.farm,cost),17,MUTED)
	var action:=_op(a,d,cmd,n)
	if confirm:action=_confirm.bind(a,confirm,_start_project.bind(n,action))
	_b(a,col,issue if issue else title,action,"gold","" if issue else "hammer",51,not issue.is_empty())

func _start_project(n:int,action:Callable):
	_chapter=n
	action.call()

func _canvas(a,row,d,t):
	var ui=a.ui
	var housing=ui.panel(row,ui.frame("18384a","182432",13,3,2,9))
	housing.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	var left=ui.v(housing,7)
	var head=ui.h(left,8)
	var prev=ui.btn(head,"‹",_nav.bind(a,"zone",(_zone+5)%6),"","sky",48,44)
	prev.add_theme_font_size_override("font_size",25)
	ui.label(head,PLANET[_zone][0],22,BRASS)
	ui.space(head)
	var status:String="宜产"+GOODS[PLANET[_zone][2]]
	if t:status="%d / %d 人   ·   %s制"%[t.pop,_cap(t),LAWS[int(t.law)]]
	ui.label(head,status,17,PAPER)
	var next=ui.btn(head,"›",_nav.bind(a,"zone",(_zone+1)%6),"","sky",48,44)
	next.add_theme_font_size_override("font_size",25)
	var sky=ATLAS.new()
	left.add_child(sky)
	var view:=0
	if _tab==1 and t:view=1
	if _tab==3:view=2
	if _tab==5:view=3
	var profile:=_ship(a.farm.s,d)
	var steps:=[]
	for z in 6:
		var town=d.towns[z]
		steps.append(_travel(profile,z,int(town.route[0])) if town and town.route else 1)
	sky.mount(ui,a.farm.s,d,_zone,view,_lot if view==1 else _module,PLANET,steps,_pick_ink.bind(a,["zone","lot","mod","zone"][view]))
	var stock=ui.h(left,5)
	if t:
		for i in 4:
			var cell=ui.fill(ui.h(stock,5))
			ui.sprite(cell,ICON[i],24)
			ui.label(cell,GOODS[i]+" "+str(int(t.stock[i])),17,BRASS if i==PLANET[_zone][2] else PAPER)
	else:
		ui.label(stock,"轻触星球查看港址" if view==0 else "切换星球查看其他港址",17,PAPER)
		ui.space(stock)
		ui.label(stock,"已建港  %d / 6"%_count(d),17,BRASS)
	var pulse=Pulse.new()
	pulse.game=a
	pulse.seen=d.cycle
	pulse.revision=d.rev
	pulse.max_value=PERIOD
	pulse.value=d.phase
	pulse.show_percentage=false
	pulse.custom_minimum_size.y=6
	pulse.add_theme_stylebox_override("background",ui.frame("0d2538","0d2538",3,0,0,0))
	pulse.add_theme_stylebox_override("fill",ui.frame("61cab3","61cab3",3,0,0,0))
	left.add_child(pulse)
	if t and _tab==2 and _sub==0:
		var record:="上次交割   ·   尚无运输记录"
		if t.last:
			var q=t.last
			var payout:="    +%d 星币"%q[4] if q[4] else ""
			record="上次交割   ·   第 %d 班     %s ×%d → %s%s"%[q[0],GOODS[int(q[2])],q[3],_port(int(q[1])),payout]
		ui.label(left,record,16,BRASS)

func _intro(a,col,d,t):
	var ui=a.ui
	var z:=_zone
	var names:=["丰收平原","富矿海岸","装配高地","镜光群岛","空中果园","冰环镜湖"]
	_header(a,col,names[z],ICON[PLANET[z][2]],["初航","联港","星网","星际文明"][int(d.era)])
	_text(a,col,PLANET[z][1],19)
	if not t:
		var gate:=_permit(d,z)
		_text(a,col,"这里适合生产"+GOODS[PLANET[z][2]]+"。建港时有三位居民、八份粮食和四份矿砂。",17,SEA)
		var n=ui.v(ui.panel(col,ui.frame("efdeb1","d4ae70",9,1,0,9)),3)
		_text(a,n,"建港后，每 12 秒换一班。先盖暖棚供粮，再建工场和矿井。五人时开议会，向星穗谷发船能赚星币。",17,MUTED)
		_spend(a,d,col,"在"+PLANET[z][0]+"建港","found",0,PLANET[z][3],gate)
		if gate:
			if not d.towns[0]:_b(a,col,"前往麦灯星",_nav.bind(a,"zone",0),"green","map")
			else:_b(a,col,"查看工程",_nav.bind(a,"tab",5),"green","hammer")
		return
	var rates:=_rates(a.farm.s,d,t,z,_ship(a.farm.s,d))
	var forecast=t.duplicate(true)
	_work(forecast,rates)
	var ledger=ui.v(ui.panel(col,ui.frame("e1ebcb","a8b27f",9,1,0,10)),5)
	_text(a,ledger,"每班 12 秒   ·   产粮 %d    口粮 %d    矿砂 %d"%[rates[0],rates[4],rates[1]],17,SEA)
	var parts:=[]
	for j in 4:parts.append("%s %+d"%[GOODS[j],int(forecast.stock[j]-t.stock[j])])
	_text(a,ledger,"下班预计（发船前）",16,MUTED)
	_text(a,ledger,"   ".join(parts),17,INK)
	var hint:="粮食结余至少 6 份时，每两班用 4 粮食迎接一位新居民。"
	if t.stock[0]+rates[0]<rates[4]:hint="口粮不足，采矿与加工暂停。可从商路补给，或升级暖棚。"
	elif t.pop>=5 and not t.charter:hint="一封居民来信正等着你的答复。去议会决定本港的特长。"
	elif t.pop>=_cap(t):hint="民居已住满。升级回廊民居可让更多人搬来。"
	_text(a,col,hint,17,MUTED)
	var buttons=ui.h(col,7)
	_b(a,buttons,"营建港区",_nav.bind(a,"tab",1),"green","hammer")
	_b(a,buttons,"居民议会" if not t.charter else "调度航线",_nav.bind(a,"tab",4 if not t.charter else 2),"gold","book")
	_text(a,col,"全境   %d 人   ·   %d / 6 港   ·   已交割 %d 船"%[_totals(d).pop,_count(d),d.freight],17,SEA)

func _construction(a,col,d,t):
	var ui=a.ui
	var i:=_lot
	var level:=int(t.build[i])
	var rates:=_rates(a.farm.s,d,t,_zone,_ship(a.farm.s,d))
	_header(a,col,BUILD[i][0],BUILD[i][2],"等级 %d / 3"%level)
	var pick=ui.h(col,5)
	for j in 5:
		var b=_select(a,pick,"lot",j,i,["暖棚","矿井","工场","镜坊","民居"][j])
		b.add_theme_font_size_override("font_size",16)
	_text(a,col,BUILD[i][1]+"。"+["产粮能防止工厂停摆。","矿砂供给发条工场。","满 9 人再加 1 产能。","满 13 人再加 1 产能。","有余粮时居民会迁入。"][i],18)
	if i<4:
		var paused:bool=i>=2 and (int(t.halt)&(1<<(i-2)))!=0
		var bonus:="  ·  特产加成" if i==PLANET[_zone][2] else ""
		_text(a,col,"本港每班产能   %s ×%d%s"%[GOODS[i],rates[i],bonus],18,SEA)
		if i>=2 and level:_b(a,col,"恢复生产" if paused else "暂停生产，保留原料",_op(a,d,"pause",i),"sky","clock")
	else:
		_text(a,col,"居住 %d 人    ·    上限 %d 人"%[t.pop,_cap(t)],18,SEA)
	if level<3:_spend(a,d,col,"升级" if level else "开工","build",i,_cost(t,i))
	else:_text(a,col,"这座建筑已升到最高级。",18,SEA)
	_text(a,col,"每种货物最多储存 120 件。工场和镜坊每级增加 1 份产能，缺料或满仓时保留原料。",16,MUTED)

func _port(z:int)->String:return "星穗谷" if z==HOME else PLANET[z][0]

func _routing(a,col,d,t):
	var ui=a.ui
	var profile:=_ship(a.farm.s,d)
	var r=t.route
	var title:="船队待命"
	if r:title="%s → %s   ·   %s"%[_port(_zone),_port(int(r[0])),GOODS[int(r[1])]]
	var summary=ui.h(col,5)
	ui.sprite(summary,"rocket",29)
	if r:
		ui.label(summary,title+"  ·  %d 班后"%r[2],17,INK)
		ui.space(summary)
		ui.btn(summary,"停航",_op(a,d,"stop"),"","red",74,43)
	else:
		ui.label(summary,title+"    ·    先选目的地，再选货物",18,SEA)
	var ports=ui.h(col,5)
	for z in 7:
		if z==_zone or (z!=HOME and not d.towns[z]):continue
		if ports.get_child_count()>=3:ports=ui.h(col,5)
		_select(a,ports,"target",z,_target,_port(z))
	var manifest=ui.h(col,4)
	for i in 4:_select(a,manifest,"cargo",i,_good,GOODS[i])
	var hold:=_hold(profile,t,_zone)
	var delay:=_travel(profile,_zone,_target)
	var price:=_price(t,d,_good,hold)
	var income:="满载 %d 星币"%price if _target==HOME else "送入"+_port(_target)+"港仓"
	_text(a,col,"每 %d 班运 %d 件   ·   %s"%[delay,hold,income],17,SEA)
	var same:bool=not r.is_empty() and r[0]==_target and r[1]==_good
	_b(a,col,"航线运作中" if same else ("改线并重新计时" if r else "开通自动航线"),_op(a,d,"route",_target*4+_good),"green","rocket",48,same)
	_text(a,col,"到站才扣货。预留 8 粮食、4 矿砂、2 机芯。余货不够满载也能发船，缺货或满仓就等下一班。",16,MUTED)

func _trade(a,col,d,t):
	var ui=a.ui
	var tabs=ui.h(col,5)
	for i in 4:_select(a,tabs,"sub",i,_sub,["航线","补给","易货","邮约"][i])
	if _sub==0:
		_routing(a,col,d,t)
		return
	if _sub==1:
		_text(a,col,"从背包直送星港。每类港仓限 120 件。",17,MUTED)
		var grid=ui.grid(col,2)
		for i in SUPPLY.size():
			var q=SUPPLY[i]
			if not a.farm.items.has(q[0].keys()[0]):continue
			var label:="%s → %s×%d"%[_items(a.farm,q[0]),GOODS[q[1]],q[2]]
			var b=_b(a,grid,label,_op(a,d,"supply",i),"green","",54,t.stock[q[1]]+q[2]>CAP or not _missing(a.farm,q[0]).is_empty())
			b.add_theme_font_size_override("font_size",16)
		_text(a,col,"灰色表示背包货物不足或对应港仓空间不足。",16,MUTED)
	elif _sub==3:
		var i:=_order_id(d,_zone)
		var q=ORDERS[i]
		var issue:=_order_need(a.farm,d,t,_zone,i)
		_header(a,col,q[0],"book","%d 班后换约"%(SPAN-int(d.cycle)%SPAN))
		_text(a,col,q[1],17,MUTED)
		_text(a,col,"港仓    %s ×%d     ·     农庄    %s"%[GOODS[q[3]],q[4],_items(a.farm,q[2])],17,INK)
		_text(a,col,"报酬    %s ×%d    另付 %d 星币"%[a.farm.items[q[5]].name,q[6],q[7]],18,SEA)
		_b(a,col,issue if issue else "寄出包裹",_op(a,d,"order",i),"gold","cart",50,not issue.is_empty())
		_text(a,col,"每港每轮可交付一次。每 8 班换约，去其他港口还能看到不同的订单。",16,MUTED)
	else:
		var id:String=PLANET[_zone][4]
		_header(a,col,"港口交易所","cart")
		_text(a,col,"用港仓货物换取农庄物资，每笔另送本地特产"+a.farm.items[id].name+"一份。",18,MUTED)
		for i in 4:
			var q=BARTER[i]
			var label:="%s ×%d  →  %s ×1"%[GOODS[q[0]],q[1],a.farm.items[q[2]].name]
			_b(a,col,label,_op(a,d,"barter",i),"green",q[2],49,t.stock[q[0]]<q[1])

func _shipyard(a,col,d):
	var ui=a.ui
	var i:=_module
	var profile:=_ship(a.farm.s,d)
	var level:=int(d.mods[i])
	_header(a,col,"游丝号","rocket","舰队共用图纸")
	var choices=ui.h(col,6)
	for j in 3:_select(a,choices,"mod",j,i,["擒纵机","龙骨","育种舱"][j])
	_text(a,col,MOD[i][0]+"   "+str(level)+" / 2",20,SEA)
	_text(a,col,MOD[i][1]+"新航程使用最新航速。",17,INK)
	if level<2:_spend(a,d,col,"全舰队改装","mod",i,_refit(a.farm.s,d,i))
	else:_text(a,col,"这项改装已经完成。",18,SEA)
	_text(a,col,"航程 −%d 班   ·   基础载量 %d   ·   产粮 +%d"%profile,17,SEA)
	_text(a,col,"沿用云梭船坞的舱位。蒸汽机配卷簧可省一班，货栈增加载量（最多 3 件），上层暖房多产 1 粮。",16,MUTED)
	var perk:="已享工坊折扣" if a.farm.s.stats.get("works_produce",0)>0 else "大地机械投产后，每次改装省一件材料"
	_text(a,col,perk,16,SEA)

func _council(a,col,d,t):
	var ui=a.ui
	var z:=_zone
	var story=LETTER[z]
	_header(a,col,story[0],"book","已议决 %d / 6"%_totals(d).letters)
	_text(a,col,story[1],17,INK)
	if t.charter:
		var n:=int(t.charter)-1
		_text(a,col,story[n+4],17,MUTED)
		_text(a,col,story[n+2]+"   ·   "+BENEFIT[GIFTS[z][n]],17,SEA)
	elif t.pop<5:_text(a,col,"到 5 人时，居民将投票选择本港的永久特长。",17,MUTED)
	else:
		for i in 2:
			var gift:String=BENEFIT[GIFTS[z][i]]
			var yes:=_confirm.bind(a,"这封信只能答复一次。选择「%s」后，%s永久获得%s。"%[story[i+2],_port(z),gift],_op(a,d,"charter",i))
			_b(a,col,story[i+2]+"  ·  "+gift,yes,"gold","",46)
	_text(a,col,"港口制度   ·   可随时更改",17,SEA)
	var laws=ui.h(col,5)
	for i in 3:_b(a,laws,LAWS[i],Callable() if t.law==i else _op(a,d,"law",i),"green" if t.law==i else "cream","",47)
	_text(a,col,"拓荒增产 1 粮。轮班多用 1 粮，工场、镜坊各加 1 产能。通商多装 2 件，自动贸易多收一半星币。",16,MUTED)

func _works(a,col,d):
	var ui=a.ui
	var stage:=int(d.era)
	var i:=mini(stage,2) if _chapter<0 else _chapter
	var e=ERAS[i]
	var totals:=_totals(d)
	_header(a,col,e[0],"sun","完成 %d / 3"%stage)
	var steps=ui.h(col,6)
	for j in 3:_select(a,steps,"chapter",j,i,["经纬仪","轨道镜","恒星穗轮"][j])
	if i<stage:
		_text(a,col,e[1],20)
		_text(a,col,e[2],18,SEA)
		_text(a,col,"星穗谷的来信   ·   第 %d 章"%(i+1),17,MUTED)
		if stage<3:_b(a,col,"前往下一项工程",_nav.bind(a,"chapter",stage),"green","hammer")
		else:
			_text(a,col,"六座港口已加入星穗议会。居民和航线照常运作，随时可以返乡。",17,MUTED)
			_b(a,col,"返回星图",_nav.bind(a,"tab",0),"green","map")
		return
	_text(a,col,e[2],17,SEA)
	_text(a,col,"议决 %d/%d 港   ·   居民 %d/%d   ·   交割 %d/%d 船"%[totals.letters,e[3],totals.pop,e[4],d.freight,e[5]],17,INK)
	if i==2:_text(a,col,"飞船三种部件均需达到 1 级。",16,MUTED)
	for j in 2:
		var row=ui.h(col,5)
		for k in range(j*2,j*2+2):
			var cell=ui.fill(ui.h(row,5))
			ui.sprite(cell,ICON[k],25)
			ui.label(cell,"%s  %d / %d"%[GOODS[k],totals.stock[k],e[6][k]],17,SEA if totals.stock[k]>=e[6][k] else WARN)
	if i>stage:_text(a,col,"先完成上一项工程。",18,MUTED)
	else:_spend(a,d,col,"集资建造","era",i,e[7],_era_need(a.farm,d),"工程将消耗上列港仓与农庄物资，优先从存量最多的港口取货。现在建造"+e[0]+"吗？")
	_text(a,col,"居民满 5 人后去议会回信。交割次数包括港际运输与返乡贸易。",16,MUTED)

func render(a,_page,body):
	var d:=state(a.farm.s)
	var t=d.towns[_zone]
	if not _restored:
		_restored=true
		if t and t.route:
			_target=int(t.route[0])
			_good=int(t.route[1])
	var ui=a.ui
	var tabs=ui.h(body,6)
	for i in 6:
		var text:String=["星图","营建","商路","船坞","议会","工程"][i]
		var icon:String=["map","hammer","cart","rocket","book","sun"][i]
		_select(a,tabs,"tab",i,_tab,text,icon)
	var row=ui.h(body,10)
	_canvas(a,row,d,t)
	var col=ui.v(ui.fill(ui.panel(row,ui.frame("fff1cb","b17d48",12,2,2,13))),8)
	if (not t and _tab not in [5,3]) or not d.towns[0]:
		_intro(a,col,d,t)
	elif _tab==3 and not t:
		_text(a,col,"改装在已建成的港口进行。",17,MUTED)
		_b(a,col,"去麦灯星船坞",_nav.bind(a,"zone",0),"green","rocket")
	else:
		match _tab:
			0:_intro(a,col,d,t)
			1:_construction(a,col,d,t)
			2:_trade(a,col,d,t)
			3:_shipyard(a,col,d)
			4:_council(a,col,d,t)
			5:_works(a,col,d)
