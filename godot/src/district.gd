extends RefCounted
## 河畔小镇. Only perform() writes to the shared farm. The ticket, trial seed,
## vein and relationship memories live in saves, the route draft stays local.
const Story = preload("res://src/story.gd")
const LIMIT := 9007199254740991
const REV_MOD := 1100001
const PLACES := {
	"home":"自家门口", "mill":"风车下", "market":"集市", "tower":"钟楼",
	"cottage":"农舍", "bridge":"木桥", "dock":"河埠", "station":"红铜车站", "garden":"花圃",
}
const SHIFT := [6, 10, 14, 17, 21]
const ROSTER := {
	"qiao":[["mill","给水轮校时"],["home","修一只镂花表"],["tower","誊抄旧图纸"],["bridge","听桥墩里的水声"]],
	"su":[["garden","替麦苗量身高"],["market","交换新种"],["bridge","给蜻蜓画像"],["garden","记下第一颗露珠"]],
	"lu":[["market","挑选时蔬"],["cottage","试一锅浓汤"],["mill","扛一袋面粉"],["market","把汤分给晚归的人"]],
	"yu":[["dock","等早班船"],["bridge","给渔夫读信"],["tower","整理星图"],["dock","把信捎上末班船"]],
}
const STORM := {
	"qiao":[["home","在檐下给怀表上油"],["mill","替风帆收紧绳结"],["cottage","和苏芽修水壶"],["home","给报时鸟缝雨衣"]],
	"su":[["cottage","把种子铺在窗前"],["home","补记昨日的花期"],["cottage","和桥叔修水壶"],["home","给明春的种子写信"]],
	"lu":[["market","支起热汤篷"],["cottage","在灶边烤干手套"],["tower","给邮差送汤"],["market","等最后一位客人"]],
	"yu":[["tower","烘干淋湿的邮袋"],["market","替小摊撑伞"],["tower","和莉露一起喝汤"],["cottage","给晚班旅客读报"]],
}
const NIGHT := ["home","留一盏夜灯"]
const FEST := ["market","摆好节庆的长桌"]
const BAKING := ["market","赶上最后一炉面包"]
const RAIL := ["station","给邮车挂上风铃"]
const BEDS := ["garden","检查你托付的种子"]
const SCOPE := ["tower","和阿屿轮流看星星"]

static func schedule(s:Dictionary, id:String, weather:String="sun") -> Array:
	# The 3D scene and the timetable share exactly the same clock and stops.
	var h = float(s.hour)
	if h < 6 or h >= 21 or not ROSTER.has(id): return NIGHT
	var d = s.get("district",{})
	var built = d.get("works",{})
	if h >= 17 and (int(s.day)-1)%7 == 4: return FEST
	if id == "qiao" and h >= 17 and built.has("bakery"): return BAKING
	if id == "yu" and h < 10 and built.has("station"): return RAIL
	var shift = int(h>=10)+int(h>=14)+int(h>=17)
	if weather == "rain" or weather == "snow": return STORM[id][shift]
	if id == "su" and h >= 14 and h < 17 and not d.get("seed",{}).is_empty(): return BEDS
	if id in ["su","yu"] and h >= 17 and built.has("sky"): return SCOPE if id=="su" else ["tower","和苏芽轮流看星星"]
	return ROSTER[id][shift]

# Every stop is both a landmark and a recipe. Downstream workshops consume
# what's already on the train before drawing from the player's inventory.
const STOPS := {
	"station":{"title":"红铜车站", "prev":[], "fee":48, "cost":{"wood":5,"stone":3},
		"text":"在桥头铺第一段枕木，开通支线。阿屿的早班邮袋从这里出发。"},
	"garden":{"title":"玻璃苗圃", "prev":["station"], "fee":70, "cost":{"wood":4,"glass":2},
		"text":"苏芽在这里替你选育下一代种子，来年可领专属留种。", "take":{"carrot":2}, "give":{"wheat":6}},
	"mill":{"title":"河岸磨坊", "prev":["station"], "fee":75, "cost":{"plank":5,"gear":1},
		"text":"车轮一过，皮带就把麦袋提上二楼。接上面包坊，沿途烤成面包。", "take":{"wheat":6},"give":{"flour":4}},
	"bakery":{"title":"面包坊", "prev":["mill"], "fee":130, "cost":{"brick":3,"flour":2},
		"text":"炉门上挂着一枚铜铃。桥叔听到铃声，会特意绕到傍晚的集市。", "take":{"flour":4},"give":{"bread":3}},
	"shaft":{"title":"铜谷矿井", "prev":["mill"], "fee":140, "cost":{"stone":6,"plank":5,"coal":2},
		"text":"井下开出第一条支巷。亲自下井找矿脉，也能送热面包来换矿石。", "take":{"bread":2},"give":{"ore":6,"copper":3}},
	"foundry":{"title":"炉心铸坊", "prev":["shaft"], "fee":260, "cost":{"brick":6,"gear":3,"iron":4},
		"text":"把井底的赤铜和铁矿熔在一起，铸成一套能驱动望远镜的齿轮。", "take":{"ore":6,"copper":3},"give":{"gear":3,"iron":1}},
	"sky":{"title":"星穗天文台", "prev":["foundry","bakery","garden"], "fee":550, "cost":{"glass":8,"plate":4,"crystal":2},
		"text":"齿轮驱动木穹顶，天窗一寸寸打开。苏芽和阿屿从此常来这里看星星。", "take":{"gear":2,"bread":1},"give":{"chip":1,"crystal":2}},
}
const LINES := ["sg","sm","gm","gb","mb","ma","ba","bf","af","ay","fy"]
const KEY := {"s":"station","g":"garden","m":"mill","b":"bakery","a":"shaft","f":"foundry","y":"sky"}
const EXPRESS := ["客货混编","双层货运","发条快车"]
const FOCUS := ["丰产","早熟","耐旱"]
const BONDS := {
	"qiao":[
		["station",{"copper":1},"给站台的长椅装一只报时鸟","车还没来，木鸟就先咳了一声。桥叔笑着给它的嗓子上了一滴油。"],
		["mill",{"gear":1},"听水车快了哪一拍","他把两枚齿轮垫在耳后。河岸安静下来，我们都听见了水声里的第三拍。"],
		["bakery",{"bread":1},"留住最后一炉的热气","桥叔把面包掰成两半，一半放在木鸟脚边。「师父，这回赶上啦。」"],
	],
	"su":[
		["station",{"wheat":2},"收集散落在枕木间的麦粒","有粒麦子随车跑了很远。苏芽给它补了一张小小的回程票。"],
		["garden",{"carrot":2},"在玻璃上画一场小雨","她用指尖画出一朵云。雾珠从云脚滑落，正好浇在刚冒头的叶子上。"],
		["garden",{"cotton":2},"给留种匣缝一床小被子","每只小枕头都绣着你的田垄。等它们睡醒，就是另一个春天。"],
	],
	"lu":[
		["station",{"potato":2},"让第一班旅客尝到热汤","车跑得快，莉露就把土豆切小一点，好让每一勺都有一块。"],
		["shaft",{"bread":1},"把午饭送到井下","升降机带回一只空篮。篮底的煤灰里，画着四张大笑的脸。"],
		["bakery",{"stew":1},"在出炉铃下多摆一把椅子","莉露终于坐了下来。锅里的汤在小火上冒泡，刚好够我们聊一个傍晚。"],
	],
	"yu":[
		["station",{"wood":2},"在月台挂一只空信箱","「第一封信给谁？」他笑着把地址写成了「第一位打开信箱的人」。"],
		["mill",{"glass":2},"捡回风车卷走的明信片","风帆一转，村子里就下了一阵很轻的雪。明信片上全是远方的海。"],
		["foundry",{"gear":2},"给邮车装上星形邮戳","第一枚星星印歪了。阿屿看了很久，把它小心地藏进了帽檐。"],
	],
}
const PERKS := {"qiao":"发条快车每趟少用 2 次作业","su":"每次年度留种额外得到 3 粒","lu":"井下手镐每格节省 1 体力","yu":"每趟列车多收 28 星币邮资"}
const ROCK := {"coal":2, "ore":3, "copper":2, "stone":5, "crystal":1}
const COLS := 8
const ROWS := 4
const COUNT := COLS*ROWS

static func _record(s:Dictionary) -> Dictionary:
	return s.get("district",{"v":1,"rev":0,"works":{},"trips":0,"ticket":{},"wound":0,
		"depth":0,"cut":0,"friends":{},"seed":{},"varieties":{}})

static func _whole(n,lo:int=0,hi:int=LIMIT) -> bool:
	return (n is int or n is float) and is_finite(n) and n>=lo and n<=hi and int(n)==n

static func _bond(d:Dictionary,id:String) -> int:
	return int(d.friends.get(id,[0])[0])

static func _joined(one:String,two:String) -> bool:
	return one+two in LINES or two+one in LINES

static func _route_ok(d:Dictionary,path:String) -> bool:
	if path.length()<1 or path.length()>KEY.size()-1 or not d.works.has("station"): return false
	var visits = "s"
	for stop in path:
		if stop in visits or not KEY.has(stop) or not d.works.has(KEY[stop]) or not _joined(visits[-1],stop): return false
		visits += stop
	return true

static func _adjacent(c:int) -> Array:
	var adjacent = []
	if c>=COLS: adjacent.append(c-COLS)
	if c<COUNT-COLS: adjacent.append(c+COLS)
	if c%COLS != 0: adjacent.append(c-1)
	if c%COLS != COLS-1: adjacent.append(c+1)
	return adjacent

static func _front(bits:int,c:int) -> bool:
	if bits & (1<<c): return false
	if c<COLS: return true
	for n in _adjacent(c):
		if bits & (1<<n): return true
	return false

static func _reachable(bits:int) -> bool:
	# A save may contain several tunnels from different points at the surface.
	var todo = []
	for x in COLS:
		if bits & (1<<x):
			todo.append(x)
			bits ^= 1<<x
	while todo:
		for n in _adjacent(todo.pop_back()):
			if bits & (1<<n):
				bits ^= 1<<n
				todo.append(n)
	return bits==0

static func _genes(a) -> bool:
	return a is Array and a.size()==3 and _whole(a[0],0,2) and _whole(a[1],0,2) and _whole(a[2],0,2)

func validate(s:Dictionary) -> bool:
	if not s.has("district"): return true
	if not _whole(s.get("day"),1): return false
	var day = int(s.day)
	var d = s.district
	if not d is Dictionary or d.size()!=11 or not _whole(d.get("v"),1,1) or not _whole(d.get("rev"),0,REV_MOD-1): return false
	for k in ["works","friends","ticket","seed","varieties"]:
		if not d.get(k) is Dictionary: return false
	if not _whole(d.get("trips"),0,day-1) or not _whole(d.get("wound")): return false
	if not _whole(d.get("depth"),0,1000000) or not _whole(d.get("cut"),0,(1<<COUNT)-1): return false
	if (d.depth or d.cut) and not d.works.has("shaft"): return false
	if not _reachable(int(d.cut)): return false
	for id in d.works:
		if not STOPS.has(id) or not _whole(d.works[id],1,day): return false
		for prior in STOPS[id].prev:
			if not d.works.has(prior) or d.works[prior]>d.works[id]: return false
	if d.works.has("foundry") and d.depth<1: return false
	if d.works.has("sky") and d.trips<3: return false
	if d.trips and not d.works.has("station"): return false
	if not s.get("stats") is Dictionary or not _whole(s.stats.get("clock_work",0),int(d.wound)): return false
	var t = d.ticket
	if t:
		if t.size()!=5 or not t.get("path") is String or not _route_ok(d,t.path): return false
		if not _whole(t.get("day"),1,day) or not _whole(t.get("car"),0,2): return false
		if not t.get("mail") is bool or not t.get("guild") is bool: return false
		for stop in t.path:
			if t.day<d.works[KEY[stop]]: return false
	for id in d.friends:
		var v = d.friends[id]
		if not BONDS.has(id) or not v is Array or v.size()!=2: return false
		if not _whole(v[0],1,3) or not _whole(v[1],v[0],day): return false
		for i in int(v[0]):
			var place = BONDS[id][i][0]
			if not d.works.has(place) or d.works[place]>v[1]: return false
	var seed = d.seed
	if seed:
		if not d.works.has("garden") or seed.size()!=5 or not Story.CROPS.has(seed.get("crop")): return false
		if not _genes(seed.get("genes")) or not _whole(seed.get("focus"),0,2): return false
		if not _whole(seed.get("day"),d.works.garden,day) or not seed.get("sample") is bool: return false
		if seed.sample and day-seed.day<7: return false
	for crop in d.varieties:
		var v = d.varieties[crop]
		if not d.works.has("garden") or not Story.CROPS.has(crop) or not v is Array or v.size()!=2: return false
		if not _whole(v[0],int(d.works.garden)+28,day) or not _genes(v[1]): return false
	return true

static func _args(s:Dictionary,op:String,id:String) -> Array:
	return [op,id,int(_record(s).rev),int(s.day)%REV_MOD]

static func _short(f,cost:Dictionary) -> String:
	for id in cost:
		var need = cost[id]-int(f.s.inv.get(id,0))
		if need>0: return "还缺%s ×%d"%[f.items[id].name,need]
	return ""

static func _pay(f,cost:Dictionary) -> void:
	for id in cost: f.s.inv[id] = int(f.s.inv[id])-cost[id]

static func _give(f,goods:Dictionary) -> void:
	for id in goods: f._gain(id,goods[id])

static func _str(f,cost:Dictionary) -> String:
	var names = []
	for id in cost: names.append("%s×%d"%[f.items[id].name,cost[id]])
	return "  ".join(names)

static func _gate(d:Dictionary,id:String) -> String:
	for prior in STOPS[id].prev:
		if not d.works.has(prior): return "先建"+STOPS[prior].title
	if id=="foundry" and d.depth<1: return "先进入矿井第 2 层"
	if id=="sky" and d.trips<3: return "先完成 3 趟货运"
	return ""

static func _ticket(s:Dictionary,d:Dictionary,path:String,car:int) -> Dictionary:
	return {"path":path,"car":car,"day":int(s.day),"mail":_bond(d,"yu")==3,
		"guild":s.get("guild",{}).get("sites",{}).get("mill",0)>0}

static func _manifest(t:Dictionary) -> Dictionary:
	var take = {}
	var give = {}
	var n = t.path.length()
	var batch = 2 if t.car==1 else 1
	var days = ceili(n/2.0)+int(t.car==1)
	if t.car==2: days = 1
	var demand = KEY.keys()[1+(int(t.day)-1)%6]
	var fare = 6*n+28*int(t.mail)+12*int(t.guild)+24*int(demand in t.path)
	for key in t.path:
		var stop = STOPS[KEY[key]]
		for item in stop.take:
			var have = int(give.get(item,0))
			var need = batch*int(stop.take[item])
			if need>have: take[item] = int(take.get(item,0))+need-have
			if need>=have: give.erase(item)
			else: give[item] = have-need
		for item in stop.give:
			give[item] = int(give.get(item,0))+batch*stop.give[item]
	if t.car==1: take.coal = n
	return {"take":take,"give":give,"days":days,"fare":fare,"demand":demand}

static func _charge(d:Dictionary,path:String) -> int:
	return maxi(1,path.length()*2-2*int(_bond(d,"qiao")==3))

static func _reserve(s:Dictionary,d:Dictionary) -> int:
	return maxi(0,int(s.stats.get("clock_work",0))-int(d.wound))

static func _stone(s:Dictionary,depth:int,c:int) -> String:
	var k = int(preload("res://src/world.gd").rand_at(c,depth,int(s.story.seed))*100.0)
	var gem = 3+mini(8,depth*2)+3*int(c/COLS)
	if k<gem: return "crystal"
	if k<32: return "ore"
	if k<56: return "copper"
	if k<85: return "coal"
	return "stone"

static func _exit(s:Dictionary,d:Dictionary) -> int:
	return COUNT-COLS+absi(hash("%d/lift/%d"%[s.story.seed,d.depth]))%COLS

static func _dig_cost(d:Dictionary,c:int) -> int:
	return 4+int(c/COLS)+mini(int(d.depth),3)-int(_bond(d,"lu")==3)

static func _dig_loot(s:Dictionary,d:Dictionary,c:int,drill:bool) -> Dictionary:
	var ore = {}
	var list = [c]
	if drill and c+COLS<COUNT and not (int(d.cut)&(1<<(c+COLS))): list.append(c+COLS)
	for slot in list:
		var id = _stone(s,d.depth,slot)
		var extra = int(int(d.depth)%5==4 or (d.depth>=3 and id!="crystal"))
		ore[id] = ore.get(id,0)+ROCK[id]+extra
	return {"goods":ore, "tiles":list}

static func _cultivar(genes:Array,focus:int) -> Array:
	var improved = genes.duplicate()
	if focus==2: improved[2] = 0
	else: improved[focus] = mini(2,int(improved[focus])+1)
	return improved

static func _tag(id:String,genes:Array) -> String:
	return "%s.%d%d%d"%[id,genes[0],genes[1],genes[2]]

func perform(a,args:Array) -> String:
	var f = a.farm
	var s = f.s
	if args.size()!=4 or not args[0] is String or not args[1] is String or not _whole(args[2],0,REV_MOD-1) or not _whole(args[3],0,REV_MOD-1):
		return "小镇指令无效"
	if not validate(s): return "小镇的图册有误"
	var d = _record(s)
	if d.rev!=args[2] or int(s.day)%REV_MOD!=args[3]: return "图册已更新，请重新查看"
	var op = args[0]
	var id = args[1]
	var answer = ""
	match op:
		"build":
			if not STOPS.has(id) or d.works.has(id): return "请另选一个待建站点"
			var gate = _gate(d,id)
			if gate: return gate
			var stop = STOPS[id]
			if s.money<stop.fee: return "还缺 %d 星币"%(stop.fee-int(s.money))
			var shortage = _short(f,stop.cost)
			if shortage: return shortage
			_pay(f,stop.cost)
			s.money = int(s.money)-stop.fee
			d.works[id] = int(s.day)
			answer = stop.title+"落成 · "+stop.text
		"train","heavy","fast":
			if d.ticket: return "请先接回上一班列车"
			if not _route_ok(d,id): return "车站未建或轨道不相连"
			var t = _ticket(s,d,id,["train","heavy","fast"].find(op))
			var manifest = _manifest(t)
			var shortage = _short(f,manifest.take)
			if shortage: return shortage
			if op=="fast":
				var charge = _charge(d,id)
				if charge>_reserve(s,d): return "先让发条工坊完成更多作业"
				d.wound = int(d.wound)+charge
			_pay(f,manifest.take)
			d.ticket = t
			answer = "列车出发 · %d 天后可签收"%manifest.days
		"unload":
			if not d.ticket or id!=d.ticket.path: return "没有这班列车"
			var manifest = _manifest(d.ticket)
			if int(s.day)-int(d.ticket.day)<manifest.days: return "列车还在路上"
			_give(f,manifest.give)
			s.money = int(s.money)+manifest.fare
			d.ticket = {}
			d.trips = int(d.trips)+1
			answer = "进站 · +%d 星币 · %s"%[manifest.fare,_str(f,manifest.give)]
		"visit":
			if not BONDS.has(id): return "这位伙伴不住在这里"
			var stage = _bond(d,id)
			if stage>=3 or (stage and d.friends[id][1]==s.day): return "今天已赴约"
			var task = BONDS[id][stage]
			if not d.works.has(task[0]): return "先建"+STOPS[task[0]].title
			var shortage = _short(f,task[1])
			if shortage: return shortage
			_pay(f,task[1])
			d.friends[id] = [stage+1,int(s.day)]
			answer = Story.PEOPLE[id].name+" · "+a.story._improve(s,id,1)+" · "+task[3]
		"pick","drill":
			if not d.works.has("shaft") or not id.is_valid_int() or id.length()>2: return "还未开井"
			var c = int(id)
			if c<0 or c>=COUNT or not _front(int(d.cut),c): return "请从地表或巷道边缘开挖"
			var drill = op=="drill"
			var result = _dig_loot(s,d,c,drill)
			if drill:
				if s.inv.get("coal",0)<1 or s.inv.get("gear",0)<1: return "钻机需要随身携带齿轮，并消耗 1 份煤"
				_pay(f,{"coal":1})
			elif not f._spend(_dig_cost(d,c)): return "体力不够，吃些东西再来"
			for n in result.tiles: d.cut = int(d.cut)|(1<<n)
			_give(f,result.goods)
			answer = "井下采得 · "+_str(f,result.goods)
		"descend":
			if id!="" or not d.works.has("shaft") or not (int(d.cut)&(1<<_exit(s,d))): return "先打通升降井"
			if d.depth>=1000000: return "抵达矿井最深处"
			d.cut = 0
			d.depth = int(d.depth)+1
			var take = {"iron":2} if int(d.depth)%5 else {"crystal":3,"gear":2}
			_give(f,take)
			answer = "抵达第 %d 层 · %s"%[d.depth+1,_str(f,take)]
		"yield","early","dry":
			if not d.works.has("garden") or d.seed: return "需要一间空闲的玻璃苗圃"
			var crop = id.get_slice(".",0)
			if not Story.CROPS.has(crop): return "请选择本地作物"
			var focus = ["yield","early","dry"].find(op)
			var genes = []
			for set_ in s.bank[crop]:
				if id==_tag(crop,set_): genes = set_.duplicate()
			if not genes: return "这株亲本已更换，请重新选择"
			if s.inv.get(crop,0)<2: return "请带两份"+Story.CROPS[crop]
			_pay(f,{crop:2})
			d.seed = {"day":int(s.day),"crop":crop,"genes":genes,"focus":focus,"sample":false}
			answer = "苏芽收下了%s种子 · 7 天后可领试种"%Story.CROPS[crop]
		"reap":
			if not d.seed or d.seed.crop!=id: return "没有这个留种品种"
			var age = int(s.day)-int(d.seed.day)
			if age<7 or (age<28 and d.seed.sample): return "品种还在培育中"
			# Late pick-up never forfeits the three samples.
			var qty = 0 if d.seed.sample else 3
			if age>=28: qty += 6+3*int(_bond(d,"su")==3)
			if s.strains[id].size()+qty>64: return "优选种袋已满，先播种再来"
			var genes = _cultivar(d.seed.genes,d.seed.focus)
			for n in qty: s.strains[id].push_front(genes.duplicate())
			d.seed.sample = true
			if age>=28:
				d.varieties[id] = [int(s.day),genes]
				d.seed = {}
			answer = "收下%s优选种 ×%d · %s"%[Story.CROPS[id],qty,f.gene_name(genes)]
		_: return "小镇指令无效"
	d.rev = (int(d.rev)+1)%REV_MOD
	s.district = d
	f.stat("district_"+op,1,18 if op in ["build","descend","unload"] else 4)
	if "audio" in a and a.audio: a.audio.sound("reward")
	return answer

# The five pages share the same route chart and the same immutable host quotes.
const Ink = preload("res://src/district_ink.gd")
const Chart = preload("res://src/district_art.gd")
const INK := "284548"
const TEAL := "16665b"
const RED := "a13d2b"
const HONEY := "ffdc88"
const PAPER := "fff4d4"
const COCOA := "72452b"
const MINT := "bfecd3"
const TABS := ["镇图","联运","矿井","居民","留种"]
const BADGES := ["map","gear","pick","heart","seed"]
var _tab := 0
var _at := "s"
var _route := ""
var _car := 0
var _npc := "qiao"
var _drill := false
var _crop := "wheat"
var _parent := 0
var _focus := 0

func reset() -> void:
	_tab = 0
	_at = "s"
	_route = ""
	_car = 0
	_npc = "qiao"
	_drill = false
	_crop = "wheat"
	_parent = 0
	_focus = 0

func _turn(a,i:int) -> void:
	_tab = i
	a.refresh(false)

func _inspect(a,k:String) -> void:
	_at = k
	_turn(a,0)

func _change_route(a,k:String) -> void:
	var d = _record(a.farm.s)
	if d.ticket: return
	if k=="s": _route = ""
	elif k in _route: _route = _route.left(_route.find(k))
	elif not d.works.has(KEY[k]):
		_inspect(a,k)
		return
	elif _route_ok(d,_route+k): _route += k
	else:
		a.toast("请沿轨道选相邻车站 · 点已选站可撤回")
		return
	a.refresh(false)

func _choose(a,field:String,value) -> void:
	match field:
		"car": _car = value
		"npc": _npc = value
		"drill": _drill = value
		"crop":
			_crop = value
			_parent = 0
		"parent": _parent = value
		"focus": _focus = value
	a.refresh(false)

static func _cmd(a,op:String,id:String,ask:String="") -> Callable:
	var fn = a.do.bind("district",_args(a.farm.s,op,id))
	return fn if not ask else a.ask.bind(ask,fn)

static func _panel(ui,box,dark:=false,pad:=13):
	var style = ui.frame("22484b","173c3c",13,2,2,pad) if dark else ui.frame(PAPER,"bd874f",13,2,2,pad)
	return ui.panel(box,style)

static func _btn(ui,box,title,action,kind:="green",width:=0,enabled:=true,icon:="",height:=52):
	var b = ui.btn(box,title,action,icon,kind,width,height)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = not enabled
	return b

static func _stock(ui,to,f,cost):
	var row = ui.h(to,5)
	for id in cost:
		var qty = int(f.s.inv.get(id,0))
		var need = cost[id]
		ui.sprite(row,id,25)
		ui.label(row,f.items[id].name+(" ×%d"%need if qty>=need else " %d/%d"%[qty,need]),17,TEAL if qty>=need else RED)
	return row

static func _clock(day:int) -> String:
	return "%d年%s%d日"%[int((day-1)/28)+1,["春","夏","秋","冬"][int((day-1)/7)%4],(day-1)%7+1]

func _chart(a,body,d:Dictionary):
	var ui = a.ui
	var path = d.ticket.get("path","") if _tab==0 or d.ticket else _route
	var next = ""
	var planning = _tab==1 and d.works.size()>=2
	if planning and not d.ticket:
		for k in KEY:
			if _route_ok(d,path+k): next += k
	var press:Callable
	if not planning: press = func(k): _inspect(a,k)
	else: press = func(k): _change_route(a,k)
	Chart.new().setup(ui,_panel(ui,body,true,5),LINES,KEY,STOPS,d.works,path,_at if _tab==0 else {2:"a",4:"g"}.get(_tab,""),next,press)

func render(a,_page:String,body) -> void:
	var d = _record(a.farm.s)
	var ui = a.ui
	var row = ui.h(body,8)
	for i in TABS.size():
		var title = TABS[i]
		if i==1 and d.ticket and int(a.farm.s.day)-int(d.ticket.day)>=_manifest(d.ticket).days: title += " · 到站"
		if i==4 and d.seed and int(a.farm.s.day)-int(d.seed.day)>=(28 if d.seed.sample else 7): title += " · 领种"
		ui.fill(_btn(ui,row,title,_turn.bind(a,i),"green" if _tab==i else "cream",0,true,BADGES[i]))
	match _tab:
		0: _buildings(a,body,d)
		1: _rail(a,body,d)
		2: _mine(a,body,d)
		3: _people(a,body,d)
		4: _seeds(a,body,d)

func _buildings(a,body,d):
	var ui = a.ui
	var f = a.farm
	var id = KEY[_at]
	var site = STOPS[id]
	var built = d.works.has(id)
	var gate = _gate(d,id)
	_chart(a,body,d)
	var card = ui.v(_panel(ui,body),4)
	var row = ui.h(card,12)
	var notes = ui.fill(ui.v(row,4))
	var top = ui.h(notes,14)
	ui.label(top,site.title,24,INK)
	ui.label(top,"%s 落成"%_clock(d.works[id]) if built else ("待建  ·  %d 星币"%site.fee),18,TEAL if built else COCOA)
	ui.label(notes,site.text,18,COCOA,true)
	if built:
		var dest = {"garden":4,"shaft":2}.get(id,1)
		_btn(ui,row,["","规划联运","下井寻矿","","委托留种"][dest],_turn.bind(a,dest),"green",162,true,BADGES[dest])
	else:
		_stock(ui,notes,f,site.cost)
		if gate:
			_btn(ui,row,gate,Callable(),"cream",154,false)
		else:
			var request = "支付 %d 星币与%s，建造%s？"%[site.fee,_str(f,site.cost),site.title]
			_btn(ui,row,"开工",_cmd(a,"build",id,request),"gold",154,f.s.money>=site.fee and not _short(f,site.cost),"hammer")
	if id!="station":
		var desc = "每节车厢    %s   →   %s"%[_str(f,site.take),_str(f,site.give)]
		ui.label(card,desc,17,TEAL,true)
	var strip = ui.h(_panel(ui,body,true,11),12)
	ui.sprite(strip,"clock",28)
	ui.label(strip,_clock(f.s.day)+"   ·   建成 %d / 7   ·   联运 %d 趟"%[d.works.size(),d.trips],18,HONEY)
	ui.space(strip)
	ui.label(strip,"轻触图上的建筑，查看图纸与加工配方",17,PAPER)

func _locked(a,body,k:String,hint:String):
	var ui = a.ui
	var row = ui.h(_panel(ui,body),12)
	ui.sprite(row,"hammer",46)
	ui.label(row,hint,19,INK,true)
	_btn(ui,row,"查看"+STOPS[KEY[k]].title,_inspect.bind(a,k),"gold",168)

func _rail(a,body,d):
	var ui = a.ui
	var f = a.farm
	if not d.works.has("station") or d.works.size()<2:
		_chart(a,body,d)
		var k = "s" if not d.works.has("station") else "m"
		_locked(a,body,k,"在镇图建好车站与任一支线，便能沿着铁轨安排货车加工。")
		return
	if _route and not _route_ok(d,_route): _route = ""
	var path = d.ticket.path if d.ticket else _route
	var ticket = d.ticket if d.ticket else _ticket(f.s,d,path,_car)
	var ship = _manifest(ticket)
	var days = int(ship.days)-(int(f.s.day)-int(ticket.day))
	var charge = _charge(d,path)
	var reserve = _reserve(f.s,d)
	_chart(a,body,d)
	if not d.ticket:
		var cars = ui.h(body,7)
		for c in 3:
			var hint = [" · 标准"," · 双倍"," · 1 天"][c]
			ui.fill(_btn(ui,cars,EXPRESS[c]+hint,_choose.bind(a,"car",c),"green" if _car==c else "cream",0,true,["cart","coal","gear"][c],46))
		_btn(ui,cars,"清空路线",_change_route.bind(a,"s"),"plain",128,path!="","",46)
	var sheet = ui.v(_panel(ui,body,false,11),3)
	if not path:
		ui.label(sheet,"从红铜车站出发，依次点带「+」的邻站。每站限停一次，点已选站可撤回。",19,INK,true)
		ui.label(sheet,"车上的货优先用于下一站加工，只需从背包补足差额。终点卸货后原路返程。",17,COCOA,true)
	else:
		var row = ui.h(sheet,12)
		var text = ui.fill(ui.v(row,2))
		var headings = []
		for k in path: headings.append(STOPS[KEY[k]].title)
		ui.label(text," → ".join(headings),18,INK,true)
		if d.ticket:
			ui.label(text,"%s 发车   ·   %s   ·   %s 可签收"%[_clock(ticket.day),EXPRESS[int(ticket.car)],_clock(int(ticket.day)+int(ship.days))],18,COCOA,true)
			_btn(ui,row,"签收货物" if days<=0 else "还有 %d 天"%days,_cmd(a,"unload",path),"gold",148,days<=0)
		else:
			var why = _short(f,ship.take)
			if _car==2 and reserve<charge: why = "发条作业还差 %d 次"%(charge-reserve)
			ui.label(text,"装车   "+_str(f,ship.take)+("  ·  "+why if why else ""),17,RED if why else COCOA,true)
			var msg = "%s装车消耗%s。%s确认出发？"%[EXPRESS[_car],_str(f,ship.take),"还需兑现 %d 次发条作业。"%charge if _car==2 else ""]
			_btn(ui,row,"发车 · %d 天"%ship.days,_cmd(a,["train","heavy","fast"][_car],path,msg),"gold",148,not why)
		ui.label(text,"回程   %s  ·  +%d 星币"%[_str(f,ship.give),ship.fare],17,TEAL,true)
	var strip = ui.h(_panel(ui,body,true,10),12)
	ui.sprite(strip,"gear",30)
	var help = "当日捎客至%s，车资多 24 星币"%STOPS[KEY[ship.demand]].title
	if ticket.car==1: help = "双倍货量，每站烧一份煤，多用 1 天"
	if ticket.car==2: help = "工坊作业可抵快车运力，现存 %d 次%s"%[reserve," · 本趟需 %d 次"%charge if path and not d.ticket else ""]
	if d.ticket: help = "货物与车资按发车时结算，到站后会替你保管"
	ui.label(strip,help,17,PAPER,true)

func _mine(a,body,d):
	var f = a.farm
	var ui = a.ui
	if not d.works.has("shaft"):
		_chart(a,body,d)
		_locked(a,body,"a","开井后从任一地表格下镐。打通升降井就能继续深入，原矿会直接装进背包。")
		return
	var ticket = _exit(f.s,d)
	var reach = int(d.cut)&(1<<ticket)
	var bar = ui.h(_panel(ui,body,true,10),10)
	ui.sprite(bar,"pick",35)
	ui.label(bar,"第 %d 层"%(d.depth+1),22,HONEY)
	ui.label(bar,"体力 %d  ·  煤 %d"%[f.s.energy,f.s.inv.get("coal",0)],18,PAPER,true)
	_btn(ui,bar,"手镐",_choose.bind(a,"drill",false),"gold" if not _drill else "green",120,true,"pick",46)
	_btn(ui,bar,"钻机",_choose.bind(a,"drill",true),"gold" if _drill else "green",120,true,"gear",46)
	_btn(ui,bar,"下层",_cmd(a,"descend","","进入下一层，未开采的矿石将留在这里。确定下井？"),"gold",110,reach!=0,"",46)
	var box = _panel(ui,body,true,12)
	var field = ui.grid(box,COLS)
	field.add_theme_constant_override("h_separation",6)
	field.add_theme_constant_override("v_separation",6)
	for c in COUNT:
		var dug = int(d.cut)&(1<<c)
		var open = _front(int(d.cut),c)
		var item = _stone(f.s,d.depth,c)
		var title = ""
		var icon = ""
		var mine = Callable()
		var kind = "dark"
		if dug:
			icon = "check" if c==ticket else ""
		elif open:
			mine = _cmd(a,"drill" if _drill else "pick",str(c))
			title = "1煤" if _drill else "%d力"%_dig_cost(d,c)
			icon = item
			kind = "green" if _drill else "cream"
		if c==ticket:
			kind = "gold"
			title = "井口" if not open else "挖井"
		var tile = ui.fill(_btn(ui,field,title,mine,kind,0,true,icon,58))
		tile.add_theme_font_size_override("font_size",17)
		if not open:
			tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tile.modulate = Color("c8fff4") if dug else Color("9e8776")
			if dug and c!=ticket: tile.modulate = Color("bffbea")
			if c!=ticket: Ink.new().mount(ui,tile,"tunnel" if dug else "rock",c)
	var info = ui.v(_panel(ui,body,false,9),1)
	var tip = "带 1 枚齿轮，每次烧 1 份煤，向下凿穿最多两格，不费体力。" if _drill else "点亮格下镐，逐格挖到金色井口。越深，星晶出现的机会越大。"
	ui.label(info,tip,18,INK,true)
	ui.label(info,"每过 5 层可得星晶与齿轮。下一层若暂时不去，巷道会原样保留。",16,COCOA,true)

func _people(a,body,d):
	var f = a.farm
	var ui = a.ui
	var row = ui.h(body,10)
	var list = ui.v(row,7)
	for i in ROSTER.size():
		var id = ROSTER.keys()[i]
		var active = id==_npc
		var button = _btn(ui,list,"",_choose.bind(a,"npc",id),"green" if active else "cream",210,true,"",80)
		Ink.new().mount(ui,button,id)
		ui.anchor(ui.label(button,Story.PEOPLE[id].name,21,PAPER if active else INK),0,0,1,0,80,4,0,40)
		ui.anchor(ui.label(button,PLACES[schedule(f.s,id,f.weather())[0]],17,MINT if active else COCOA),0,0,1,0,80,34,-4,70)
	var details = ui.fill(ui.v(row,7))
	var board = ui.v(_panel(ui,details,true,11),2)
	var status = schedule(f.s,_npc,f.weather())
	var who = Story.PEOPLE[_npc]
	var now = int(f.s.hour)
	var level = _bond(d,_npc)
	var top = ui.h(board,12)
	ui.label(top,"%s  ·  %s"%[who.name,who.role],21,HONEY)
	ui.space(top)
	ui.label(top,"此刻在%s  ·  %s"%[PLACES[status[0]],status[1]],17,PAPER)
	for i in 4:
		var slot = schedule({"hour":SHIFT[i],"day":f.s.day,"district":d},_npc,f.weather())
		var current = now>=SHIFT[i] and now<SHIFT[i+1]
		var tint = HONEY if current else MINT
		var line_ = ui.h(board,12)
		ui.label(line_,"%02d – %02d 时"%[SHIFT[i],SHIFT[i+1]],17,tint)
		ui.label(line_,PLACES[slot[0]],17,tint).custom_minimum_size.x = 112
		ui.label(line_,slot[1],17,tint,true)
	var card = ui.v(_panel(ui,details),4)
	ui.label(card,"共同回忆   %d / 3   ·   %s%s"%[level,"已获得   " if level==3 else "集齐后   ",PERKS[_npc]],18,TEAL,true)
	if level<3:
		var task = BONDS[_npc][level]
		var quote = ui.h(card,10)
		var notes = ui.fill(ui.v(quote,4))
		ui.label(notes,task[2],19,INK,true)
		_stock(ui,notes,f,task[1])
		if not d.works.has(task[0]):
			_btn(ui,quote,"先建"+STOPS[task[0]].title,_inspect.bind(a,KEY.find_key(task[0])),"cream",145)
		else:
			var wait = level and d.friends[_npc][1]==f.s.day
			_btn(ui,quote,"明天再约" if wait else "一起去",_cmd(a,"visit",_npc),"gold",140,not wait and not _short(f,task[1]))
	else:
		ui.label(card,who.bio,18,COCOA,true)
	if level:
		for i in range(level-1,-1,-1):
			var item = BONDS[_npc][i]
			var note = ui.v(_panel(ui,details,false,11),1)
			ui.label(note,item[2],18,TEAL,true)
			ui.label(note,item[3],17,COCOA,true)
	else:
		ui.label(card,"每位伙伴每天能赴约一次。完成后提升好感，故事会收录在这里。",17,COCOA,true)

func _seeds(a,body,d):
	var ui = a.ui
	var f = a.farm
	if not d.works.has("garden"):
		_chart(a,body,d)
		_locked(a,body,"g","将田里收过的亲本托付给苏芽。一季后领试种，一年后领下一代优选种。")
		return
	if d.seed:
		var seed = d.seed
		var crop = seed.crop
		var child = _cultivar(seed.genes,seed.focus)
		var age = int(f.s.day)-int(seed.day)
		var card = ui.v(_panel(ui,body,true),7)
		var top = ui.h(card,14)
		ui.sprite(top,crop,52)
		var line_ = ui.fill(ui.v(top,1))
		ui.label(line_,Story.CROPS[crop]+"  ·  "+FOCUS[int(seed.focus)]+"系",22,HONEY)
		ui.label(line_,"苏芽在 %s 收到了你的亲本。今天是留种的第 %d 天。"%[_clock(seed.day),age+1],17,PAPER,true)
		ui.label(card,"亲本   %s   →   新株   %s   ·   %s"%[f.gene_name(seed.genes),f.gene_name(child),f.gene_info(child)],18,MINT,true)
		var timebar = ui.h(card,5)
		for i in 28:
			var mark = ui.fill(ColorRect.new())
			mark.custom_minimum_size.y = 14 if (i+1)%7==0 else 10
			mark.color = Color("ffd785" if i<age else "426c67")
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			timebar.add_child(mark)
		var row = ui.h(_panel(ui,body),12)
		var qty = 6+3*int(_bond(d,"su")==3)
		var detail = ui.fill(ui.v(row,4))
		ui.label(detail,"%s    试种 ×3    %s"%[_clock(int(seed.day)+7),"已领" if seed.sample else ""],19,TEAL)
		ui.label(detail,"%s    年度留种 ×%d"%[_clock(int(seed.day)+28),qty],19,INK)
		var ready = 28 if seed.sample or age>=28 else 7
		_btn(ui,row,("领取留种" if age>=28 else "领取试种") if age>=ready else "还有 %d 天"%(ready-age),_cmd(a,"reap",crop),"gold",166,age>=ready)
	else:
		var row = ui.h(_panel(ui,body,true,10),6)
		for crop in Story.CROPS:
			var icon = _btn(ui,row,"",_choose.bind(a,"crop",crop),"gold" if _crop==crop else "green",55,true,crop,54)
			ui.fill(icon)
			icon.tooltip_text = Story.CROPS[crop]
		var card = ui.v(_panel(ui,body),8)
		var stock = f.s.bank[_crop]
		ui.label(card,"选择一株%s亲本  ·  收获时记录最近的八株，每次委托消耗两份作物。"%Story.CROPS[_crop],19,INK,true)
		if not stock: ui.label(card,"尚无亲本。去田里收获一次"+Story.CROPS[_crop]+"吧。",18,RED,true)
		else:
			_parent = mini(_parent,stock.size()-1)
			var parents = ui.h(card,6)
			for n in stock.size():
				ui.fill(_btn(ui,parents,"第 %d 株"%(n+1),_choose.bind(a,"parent",n),"green" if n==_parent else "cream",0,true,"",46))
			var genes = stock[_parent]
			var next = _cultivar(genes,_focus)
			ui.label(card,"亲本   %s   ·   %s"%[f.gene_name(genes),f.gene_info(genes)],18,COCOA,true)
			var goals = ui.h(card)
			for i in 3:
				ui.fill(_btn(ui,goals,FOCUS[i],_choose.bind(a,"focus",i),"green" if i==_focus else "cream"))
			var launch = ui.h(card,10)
			var notes = ui.fill(ui.v(launch,3))
			ui.label(notes,"新株   %s   ·   %s"%[f.gene_name(next),f.gene_info(next)],18,TEAL,true)
			ui.label(notes,"留种 7 天得试种 ×3，满 28 天再领全年收成。",17,COCOA,true)
			var enough = f.s.inv.get(_crop,0)>=2
			var msg = "托付给苏芽两份%s，锁定苗圃 28 天。确认留种？"%Story.CROPS[_crop]
			_btn(ui,launch,"委托苏芽" if enough else "作物不足",_cmd(a,["yield","early","dry"][_focus],_tag(_crop,genes),msg),"gold",160,enough,"seed")
	if d.varieties:
		var album = ui.v(_panel(ui,body),5)
		ui.label(album,"苏芽的留种册  ·  每种作物保留最新一页",19,TEAL,true)
		for crop in d.varieties:
			var entry = d.varieties[crop]
			var line_ = ui.h(album,8)
			ui.sprite(line_,crop,30)
			ui.label(line_,"%s  ·  %s    %s    %s"%[Story.CROPS[crop],_clock(entry[0]),f.gene_name(entry[1]),f.gene_info(entry[1])],17,COCOA,true)
