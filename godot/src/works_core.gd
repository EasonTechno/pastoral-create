extends RefCounted
## World-scale elevated mechanisms. Only decisions, stock and continuous
## physical state go in saves. The graph and meters are transient.
const World=preload("res://src/world.gd")
const Factory=preload("res://src/industry.gd")
const Bench=preload("res://src/clockwork.gd")
const Atlas=preload("res://src/works_atlas.gd")
const D=Bench.DIR
const CAP=1536
const BLUEPRINT=256
const LIMIT=999940
const BAD="机械指令无效"
static var GROUPS=[
	["wind","water","steam","traction","spring","shaft","elbow","junction"],
	["small","large","speed","brake","reverse","clutch","sensor","drum"],
	["feed","belt","split","sort","bin","drop","lift","bell"],
	["drill","mill","oven","press","saw","kiln","lathe","chef"],
	["bearing","slide","arm","reaper","pump","sower","fork","palm","rover"]
]
# Display name, icon, torque at 30 rpm, inspector text.
static var PART={
	"wind":["风帆","wind",0,"四面出轴。风力随天气改变，晴天 120 W，雨天 220 W。"],
	"water":["水轮","water",0,"装在水上或紧靠水面，稳定提供 180 W。"],
	"steam":["汽机","steam",0,"消耗背包的煤。带负载时每 30 秒一块，输出 360 W。"],
	"traction":["联轴器","traction",0,"连接旧工坊的牵引轮。每个星球的联轴器平分 90 W，跟随牵引轮正反转。"],
	"spring":["发条","spring",1,"吸收富余动力，停风或超载时补足 90 W。储满可独立输出 12 秒。"],
	"shaft":["直轴","shaft",1,"两端传动。沿地形拖动铺轴，自动装上拐角。"],
	"elbow":["弯轴","elbow",1,"连通相邻两侧，顺时针旋转来调整方向。"],
	"junction":["分动箱","junction",1,"四路同速传动。可以分流，也能合并转速相同的动力源。"],
	"small":["小齿轮","small",2,"12 齿。与大齿轮啮合时反向，转速是大齿轮的两倍。"],
	"large":["大齿轮","large",2,"24 齿。相邻齿轮反向转动，大齿带小齿可提速。"],
	"speed":["升速箱","speed",2,"顺箭头提速一倍。转速越高，需要的功率越大。"],
	"brake":["减速箱","brake",2,"顺箭头减半转速。用于重载工序或慢速巡田。"],
	"reverse":["换向箱","reverse",2,"让输出轴反转，可改变转台方向或校正回路。"],
	"clutch":["离合器","clutch",1,"按下停用可断开支路。在手稿用 relay 和频道编号，能同时控制多只离合器。"],
	"sensor":["感应箱","sensor",1,"按条件接通两端。串联需全部满足，并联满足一个即可。"],
	"drum":["滚筒","drum",1,"背面接动力。每圈向前走一拍，亮起的拍子接通出轴。"],
	"feed":["进料斗","sower",5,"每圈从背包取一件指定原料，沿箭头送出。停用即可停止取料。"],
	"belt":["输送带","shaft",3,"沿箭头送货，可转弯、合流。拖动铺一整段。反转时运输方向也反转。"],
	"split":["分流器","junction",4,"直行与右转交替出货。一路堵塞时自动切到另一路。"],
	"sort":["筛选器","sensor",4,"选定物品直行，其余右转。出口堵塞时原地等待。"],
	"bin":["货仓","press",1,"存放 120 件。用「收货」取回，或在出口方向加装提货臂。"],
	"drop":["收件箱","spring",4,"每圈把一份来料放入背包。可作为产线的终点。"],
	"lift":["提货臂","traction",8,"从身后的货仓或地面设备取一件，沿箭头送出。"],
	"bell":["铜铃","bell",5,"每圈敲响一次。切换音高，把滚筒串在前方来编曲。"],
	"drill":["钻机","saw",64,"每四圈钻取脚下的矿脉。普通地面出铁矿，赤砂星出星晶。"],
	"mill":["石磨","mill",24,"磨两份小麦成一袋面粉。原料从邻格送来。"],
	"oven":["烤炉","oven",32,"两袋面粉烤一只面包。箭头朝向下一站。"],
	"press":["冲床","press",56,"用铁锭和赤铜冲制齿轮。不同原料可以从不同方向送入。"],
	"saw":["圆锯","saw",32,"把一份原木锯成两片木板，沿箭头逐片送出。"],
	"kiln":["窑炉","steam",44,"切换铁锭、红砖或玻璃配方。要有煤与对应矿料。"],
	"lathe":["装配台","press",56,"制造木篱、钢板、芯片或飞船。高级配方需要相应科技。"],
	"chef":["炊具","oven",36,"混合多种农产品制成果汁或炖菜。可从多侧分别进料。"],
	"rover":["履带车","traction",0,"与机架和工具拼接。选中后点驾驶，用方向键移动。每块煤可走 60 格。"],
	"bearing":["转台","large",12,"带动相邻机架绕轴旋转，每八圈转一周。收成从箭头送出。"],
	"slide":["滑台","traction",12,"带机架沿箭头往复。可调整行程，搭建成排的巡田机。"],
	"arm":["机架","junction",3,"把相邻工具接成刚体。每组接一个转台或滑台。可拖动连续铺设。"],
	"reaper":["收割头","reaper",18,"经过成熟农田就收割，留根再生。收成进入转台或滑台。"],
	"pump":["喷头","pump",8,"跟随机架移动，经过干田就喷水。"],
	"sower":["播种头","sower",12,"经过空田时种下指定作物的普通种子，从背包取种。"],
	"fork":["装货钩","saw",10,"经过其他货仓或地面设备时抓取成品，送到自己的转台或滑台。"],
	"palm":["卸货钩","clutch",10,"把转台或滑台中一件货物放进经过的输送带、加工机或货仓。"]
}
static var JOBS={"mill":["flour"],"oven":["bread"],"saw":["plank"],"press":["gear"],"kiln":["iron","brick","glass"],"chef":["juice","stew"],"lathe":["fence","plate","chip","rocket"]}
static var TOOLS=["arm","reaper","pump","sower","fork","palm"]
static var HUBS=["bearing","slide","rover"]
static var LINK=["shaft","clutch","sensor","speed","brake","reverse","elbow","drum"]
const JOINTS=["固定杆","正转一周","反转一周","正转两周","反转两周","摇摆 90°","伸缩两格","伸缩四格"]
const SENSE=["白昼","夜晚","下雨","晴朗","小麦充足","面粉充足","煤炭充足","面包不足","邻仓有货","附近成熟","附近缺水","工坊运行"]
const MUSIC=["高音 E","高音 D","B","A","升 F","E","D","低音 B"]
static var SEEDS=["wheat","carrot","potato","beet","pumpkin","berry","corn","tomato","melon","grape","rice","cotton","pea","flax","sunflower","pepper","buckwheat","soy","kale","radish"]
const NAMES=["巡田风车","滑轨农场","风力面包房","矿山齿轮厂","木料分拣","钟楼乐队","田野巡游车"]
const NOTES=["把收割头伸到成熟农田。喷头随转台浇水，收成进入背包。","把机架对准菜畦。边收割边浇水，滑台上的收成落入货仓。","消耗背包小麦。每四份小麦自动磨粉、烘焙并交付一个面包。","钻机采矿，窑炉吃煤，冲床吃赤铜。煤和赤铜取自背包。","从背包取原木锯成木板，交替送到两只货仓。","两路滚筒轮替驱动铜铃。点滚筒改节拍，点铜铃换音高。","点履带车开始驾驶。三格宽的收割架经过麦田就收成，后喷头沿路灌溉。"]
const PRESETS=[
	[[0,0,"bearing"],[0,-1,"wind"],[0,1,"arm"],[0,2,"reaper"],[-1,0,"pump"],[-2,0,"reaper"],[1,0,"belt"],[2,0,"drop"]],
	[[0,0,"slide"],[0,-1,"wind"],[-1,0,"arm"],[-1,1,"reaper"],[-1,2,"arm"],[-1,3,"reaper"],[-1,4,"pump"],[-1,-1,"pump"],[1,0,"bin"]],
	[[-3,0,"feed"],[-2,0,"belt"],[-1,0,"mill"],[0,0,"belt"],[1,0,"oven"],[2,0,"belt"],[3,0,"drop"],[0,-1,"wind"]],
	[[-3,0,"drill"],[-2,0,"belt"],[-1,0,"kiln"],[-1,1,"feed",3,"coal"],[0,0,"belt"],[1,0,"press"],[1,1,"feed",3,"copper"],[2,0,"belt"],[3,0,"drop"],[0,-1,"wind"],[0,-2,"wind"],[1,-1,"wind"]],
	[[-2,0,"feed",0,"wood"],[-1,0,"saw"],[0,0,"split"],[1,0,"belt"],[2,0,"bin"],[0,1,"belt",1],[0,2,"bin"],[0,-1,"wind"]],
	[[-2,0,"wind"],[-1,0,"junction"],[-1,1,"elbow",3],[0,0,"drum",0,"",53],[1,0,"bell",0,"",3],[0,1,"drum",0,"",202],[1,1,"bell",0,"",5]],
	[[0,0,"rover"],[1,-1,"reaper"],[1,0,"reaper"],[1,1,"reaper"],[-1,0,"pump"],[-1,-1,"pump"],[-1,1,"pump"]]
]

# Definitions are built once, before editors, validators or simulations run.
# Product prices are derived per farm so mods can adjust the source materials.
const CHOICE=["feed","sort","reserve","shortage","selectfork","selectpalm","reject"]
const CROP=["sower","twins","nurse","picker"]
const ADJUST=["quota","value"]
const BRANCH=["sort","split","crosswise","bypass","fanout","quota"]
static var LABELS=["动力","变速","物流","加工","机架"]
static var CARGO=Factory.ITEMS.duplicate()
static var CARGO_SET={}
static var PRODUCTS={}
static var CHAPTER={}
static var TEETH={"small":12,"large":24}
static var CONVEYORS=["belt","split","sort"]
static var STROKE=["slide"]

static func _chapter(title,parts):
	LABELS.append(title)
	GROUPS.append(parts.keys())
	for id in parts:
		PART[id]=parts[id]
		CHAPTER[id]=GROUPS.size()-1

static func _static_init():
	if PRODUCTS:return
	var gears={}
	var boxes={}
	var cams={}
	for id in Atlas.TEETH:
		var teeth=Atlas.TEETH[id]
		TEETH[id]=teeth
		gears[id]=[Atlas.GEARS[gears.size()],"small" if teeth<15 else "large",1+ceili(teeth/12.),"%d 齿。啮合时反向，输出转速按主动轮与从动轮的齿数比变化。"%teeth]
	for id in Atlas.RATIOS:
		var ratio=Atlas.RATIOS[id]
		boxes[id]=[Atlas.BOXES[boxes.size()],"reverse" if ratio<0 else "speed" if ratio>1 else "brake",3 if absf(ratio)<=2 else 5,"沿箭头变速。输入 30 转/分，输出 %d 转/分。反接可逆变。"%roundi(ratio*30)]
	for id in Atlas.CAMS:
		var cam=Atlas.CAMS[id]
		cams[id]=[cam[0],"drum",2,"输入轴每转一圈走一拍。每 %d 拍循环，前 %d 拍接通输出。"%[cam[2],cam[1]]]
	_chapter("天候动力",Atlas.SOURCES)
	_chapter("精密齿系",gears)
	_chapter("齿比箱",boxes)
	_chapter("节拍轮",cams)
	_chapter("时序轴",Atlas.TIMERS)
	_chapter("逻辑门",Atlas.LOGIC)
	_chapter("输运",Atlas.ROUTERS)
	_chapter("分选",Atlas.SORTERS)
	_chapter("轨迹台",Atlas.TRAVEL)
	_chapter("农具钩爪",Atlas.HEADS)
	for bank in [boxes,cams,Atlas.TIMERS,Atlas.LOGIC]:LINK.append_array(bank.keys())
	for bank in [Atlas.SORTERS,Atlas.ROUTERS]:CONVEYORS.append_array(bank.keys())
	HUBS.append_array(Atlas.TRAVEL.keys())
	STROKE.append_array(Atlas.TRAVEL.keys())
	TOOLS.append_array(Atlas.HEADS.keys())
	for title in Atlas.PROCESSES:
		var parts={}
		for row in Atlas.PROCESSES[title]:
			var id="forge_"+row[0]
			var item="made_"+row[0]
			parts[id]=[row[1],row[8],row[3],"每 %d 圈制成 %s ×%d。%s"%[row[4],row[2],row[6],"基础工艺。" if not row[5] else "需要科技 %d 级。"%row[5]]]
			PRODUCTS[item]={"name":row[2],"turns":row[4],"tech":row[5],"count":row[6],"cost":row[7],"machine":id}
			JOBS[id]=[item]
			CARGO.append(item)
		_chapter(title,parts)
	for item in CARGO:CARGO_SET[item]=true

static func extend(f):
	SEEDS=f.crops.keys()
	for item in PRODUCTS:
		var r=PRODUCTS[item]
		var raw=0
		for input in r.cost:raw+=int(f.items[input].price)*int(r.cost[input])
		f.items[item]={"name":r.name,"price":ceili((raw*1.12+r.turns*(r.tech+1))/r.count)}

static func recipe(f,item):
	return PRODUCTS[item] if item in PRODUCTS else f.crafts[item]

static func key(p:Vector2i)->String:
	return World.key(p.x,p.y)

static func pos(k:String)->Vector2i:
	return Vector2i(int(k.get_slice(",",0)),int(k.get_slice(",",1)))

static func state(s)->Dictionary:
	return s.get("works",{"rev":0,"maps":{},"plan":{}})

static func land(s)->Dictionary:
	return state(s).maps.get(str(int(s.planet)),{"run":true,"cells":{}})

static func spec(id,d=0,item="",opt=-1)->Dictionary:
	if item=="":
		if id in CHOICE or id in CROP:item="wheat"
		elif JOBS.has(id):item=JOBS[id][0]
	if opt<0:opt=85 if id=="drum" else 5 if id in STROKE else 0
	return {"id":id,"d":d,"item":item,"opt":opt,"level":1 if id=="clutch" else 4,"on":true}

static func _install(plan):
	var t=plan.duplicate()
	t.merge({"bag":{},"out":{},"progress":0,"phase":0,"stock":0,"count":0,"step":0,"inlet":0})
	return t

static func number(v,low=0,high=9007199254740991):
	return (v is int or v is float) and is_finite(v) and v>=low and v<=high and int(v)==v

static func _good_item(id,item):
	if not item is String:return false
	if id in CHOICE:return CARGO_SET.has(item)
	if id in CROP:return item in SEEDS
	return item in JOBS[id] if JOBS.has(id) else item==""

static func _good_opt(id,opt):
	if id in ADJUST:return number(opt,0,1)
	if id=="arm":return number(opt,0,JOINTS.size()-1)
	if id=="feed":return number(opt,0,999)
	if id in STROKE:return number(opt,1,16)
	return number(opt,0,{"drum":255,"bell":7,"sensor":SENSE.size()*2-1}.get(id,0))

static func _valid_cells(cells,live)->bool:
	if not cells is Dictionary or cells.size()>(CAP if live else BLUEPRINT):return false
	for k in cells:
		if not k is String or k.length()>15 or not k.contains(","):return false
		var p=pos(k)
		if key(p)!=k or maxi(absi(p.x),absi(p.y))>(LIMIT if live else 63):return false
		var t=cells[k]
		if not t is Dictionary or t.size()!=(14 if live else 6)+int(t.has("mask")) or not t.get("id") is String or not PART.has(t.id):return false
		if not number(t.get("mask",15),0,15):return false
		if not number(t.get("d"),0,3) or not t.get("on") is bool or not _good_item(t.id,t.get("item")):return false
		if not _good_opt(t.id,t.get("opt")) or not number(t.get("level"),1,120):return false
		if not live:continue
		if not number(t.get("progress"),0,period(t)-1) or not number(t.get("phase"),0,2559):return false
		if not number(t.get("inlet"),0,3) or not number(t.get("count")) or not number(t.get("step"),0,7):return false
		if t.id in Atlas.CAMS and t.step>=Atlas.CAMS[t.id][2]:return false
		if not number(t.get("stock"),0,Atlas.FUEL[t.id][1] if t.id in Atlas.FUEL else 5400 if t.id=="spring" else 150 if t.id=="steam" else 60 if t.id=="rover" else 0):return false
		for name in ["bag","out"]:
			if not t.get(name) is Dictionary or t[name].size()>CARGO.size()+1:return false
			var total=0
			for item in t[name]:
				var qty=t[name][item]
				if not CARGO_SET.has(item) and item not in ["rocket","fence"]:return false
				if not number(qty,1,999 if name=="bag" else 224):return false
				total+=int(qty)
			if name=="bag":
				if total>7992 or (total and not JOBS.has(t.id)):return false
			else:
				var capacity=0
				if t.id in HUBS:capacity=200
				elif t.id=="bin":capacity=120
				elif t.id=="drill":capacity=24
				elif t.id=="drop":capacity=8
				elif JOBS.has(t.id):capacity=100
				elif t.id in CONVEYORS or t.id in ["lift","feed"]:capacity=1
				if total>capacity:return false
	return true

static func valid(s)->bool:
	if not s.has("works"):return true
	var w=s.works
	if not w is Dictionary or w.size()!=3 or not w.get("maps") is Dictionary:return false
	if not number(w.get("rev"),0,1000000) or not _valid_cells(w.get("plan"),false):return false
	for k in w.maps:
		if k not in ["0","1","2"]:return false
		var m=w.maps[k]
		if not m is Dictionary or m.size()!=2 or not m.get("run") is bool or not _valid_cells(m.get("cells"),true):return false
	return true

static func rotate(p:Vector2i,d:int)->Vector2i:
	for j in d&3:p=Vector2i(-p.y,p.x)
	return p

# A plain machine ID gives a continuous line. A suffix requests exactly N
# batches. Each feeder meters its own raw material, even across save/load.
static func line_order(id:String)->Dictionary:
	if not id.begins_with("forge_"):return {}
	var machine=id.get_slice("@",0)
	if not JOBS.has(machine):return {}
	var runs=0
	if id!=machine:
		runs=int(id.get_slice("@",1))
		if runs<1 or runs>120 or id!=machine+"@"+str(runs):return {}
	return {"machine":machine,"runs":runs}

# Quantify the whole upstream tree once. A reverse topological walk combines
# demand from sibling processes before rounding to batches or using stock.
static func manifest(f,item:String,batches:int,stock=true)->Dictionary:
	if not PRODUCTS.has(item) or batches<1 or batches>120:return {}
	var demand={item:batches*PRODUCTS[item].count}
	var plan=[]
	var seconds=0
	var order=PRODUCTS.keys()
	order.reverse()
	for out in order:
		if not demand.has(out):continue
		var have=int(f.s.inv.get(out,0)) if out!=item and stock else 0
		var need=maxi(0,int(demand[out])-have)
		demand.erase(out)
		if not need:continue
		var job=PRODUCTS[out]
		var runs=ceili(float(need)/job.count)
		plan.push_front([out,runs,runs*job.count-need])
		seconds+=runs*job.turns*2
		for input in job.cost:_change(demand,input,runs*int(job.cost[input]))
	return {"cost":demand,"lines":plan,"seconds":seconds}

static func stamp(s,id:String,p:Vector2i,d:int,mirror:int)->Dictionary:
	var book={}
	if id=="plan":book=state(s).plan
	elif id.begins_with("forge_"):
		var order=line_order(id)
		if not order:return {}
		id=order.machine
		# Two sails cover the largest complete line even in winter.
		# The machine faces the return box and accepts up to three feeds.
		book["0,0"]=spec(id)
		book["1,0"]=spec("drop")
		book["-2,0"]=spec("wind")
		book["-3,0"]=spec("wind")
		var index=0
		var cost=PRODUCTS[JOBS[id][0]].cost
		for raw in cost:
			var side=[2,3,1][index]
			book[key(D[side])]=spec("feed",(side+2)&3,raw,cost[raw]*order.runs)
			index+=1
	elif id in ["b0","b1","b2"]:
		var cells=s.get("clock",{}).get("books",[{}, {}, {}])[int(id.right(1))]
		for k in cells:
			var c=cells[k]
			var t=spec(c.id,int(c.dir))
			if t.id=="drum":t.opt=int(c.pins)
			if t.id=="clutch":t.on=c.engaged
			if t.id=="sensor":
				t.opt=[0,2,9,10,5,4,11,11][int(c.pins)&7]
				t.level=(int(c.pins)>>4)+1
				if int(c.pins)&8:t.opt+=SENSE.size()
			book[k]=t
	elif id in ["0","1","2","3","4","5","6"]:
		for row in PRESETS[int(id)]:
			book[World.key(row[0],row[1])]=spec(row[2],row[3] if row.size()>3 else 0,row[4] if row.size()>4 else "",row[5] if row.size()>5 else -1)
	var result={}
	for k in book:
		var t=book[k].duplicate()
		var q=pos(k)
		if mirror:
			# Sorters and splitters are handed, unlike straight belts.
			if t.id in ADJUST:t.opt=1-int(t.opt)
			elif t.id in BRANCH or t.id in Atlas.SORTERS:t.level=4 if t.level==1 else 1
			if t.has("mask"):
				var mask=int(t.mask)
				t.mask=(mask&5)|((mask&2)<<2)|((mask&8)>>2)
			q.x=-q.x
			t.d=(1 if t.id=="elbow" else 2)-int(t.d)
		t.d=posmod(int(t.d)+d,4)
		result[key(p+rotate(q,d))]=t
	return result

static func line_plan(id:String,p:Vector2i,end:Vector2i,cells:Dictionary)->Dictionary:
	var delta=(end-p).abs()
	if delta.x+delta.y>127 or p==end:return {}
	var path=[p]
	var q=p
	while q!=end:
		q+=Vector2i(signi(end.x-q.x),0) if q.x!=end.x else Vector2i(0,signi(end.y-q.y))
		path.append(q)
	var plan={}
	for i in path.size():
		q=path[i]
		var k=key(q)
		if cells.has(k) and (i==0 or i==path.size()-1):continue
		var d=D.find(path[i+1]-q if i+1<path.size() else q-path[i-1])
		var part=id
		if i>0 and id=="shaft" and path[i-1]-q!=-D[d]:
			var back=D.find(path[i-1]-q)
			part="elbow"
			if ((d+1)&3)!=back:d=back
		plan[k]=spec(part,d)
	return plan

static func can_place(s,cells,k):
	if s.get("decor",{}).get("maps",{}).get(str(int(s.planet)),{}).has(k):return false
	var p=pos(k)
	return maxi(absi(p.x),absi(p.y))<=LIMIT and not cells.has(k) and World.Islands.cell(s,p.x,p.y) not in ["X","a","b","c"] and not World.building(s,p.x,p.y) and World.feature(s,p.x,p.y) not in World.TREES

static func _return(f,t):
	var taken=0
	for stock in [t.bag,t.out]:
		for item in stock:
			f._gain(item,int(stock[item]))
			taken+=int(stock[item])
		stock.clear()
	t.progress=0
	return taken

static func execute(f,args:Array)->String:
	if args.size()!=8 or not args[0] is String or not args[1] is String:return BAD
	for i in range(2,8):
		if not number(args[i],-1000000,1000000):return BAD
	var s=f.s
	var w=state(s)
	if args[6]!=s.planet or args[7]!=w.rev:return "现场已变化，请再试一次"
	var m=land(s)
	var p=Vector2i(int(args[2]),int(args[3]))
	var k=key(p)
	var n=int(args[4])
	var r=int(args[5])
	var op=args[0]
	var id=args[1]
	var cells=m.cells
	var plan={}
	var note=""
	match op:
		"commission":
			if id!="made_airship" or n!=0 or r!=0:return BAD
			if s.tech<3:return "请先研究星际科技"
			if s.inv.get(id,0)<1:return "请先建造一艘月桂号星艇"
			f._gain(id,-1)
			f._gain("rocket",1)
			f.stat("craft_rocket",1,0)
			f.stat("craft",1,0)
			note="月桂号已入港，可在星图中前往其他星球"
		"drive":
			if n<0 or n>3 or r not in [0,1] or not cells.has(k) or cells[k].id!="rover":return BAD
			var failure=_drive(f,m,k,n,r)
			if failure:return failure
		"play":
			m.run=not m.run
			note="本星球机械已启动" if m.run else "本星球机械暂停"
		"put":
			if not PART.has(id) or n<0 or n>3:return BAD
			plan[k]=spec(id,n)
		"stamp":
			if n<0 or n>3 or r<0 or r>1:return BAD
			if id.begins_with("forge_"):
				var order=line_order(id)
				if not order:return BAD
				if f.s.tech<PRODUCTS[JOBS[order.machine][0]].tech:return "请先研究对应科技"
			plan=stamp(s,id,p,n,r)
		"line":
			if id not in ["shaft","belt","arm"]:return BAD
			plan=line_plan(id,p,Vector2i(n,r),cells)
		"copy","clear":
			var region=Rect2i(p,Vector2i(n,r)-p).abs()
			if region.size.x>=64 or region.size.y>=64:return "选区每边至多 64 格"
			region.size+=Vector2i.ONE
			var book={}
			for q in cells.keys():
				var pt=pos(q)
				if not region.has_point(pt):continue
				var t=cells[q]
				if op=="copy":
					var c=spec(t.id,int(t.d),t.item,int(t.opt))
					c.level=t.level
					c.on=t.on
					if t.has("mask"):c.mask=t.mask
					book[key(pt-region.position)]=c
				else:
					_return(f,t)
					cells.erase(q)
					book[q]=true
			if book.is_empty():return "选区内没有机械"
			if op=="copy":
				if book.size()>BLUEPRINT:return "每张图纸最多收藏 %d 件"%BLUEPRINT
				w.plan=book
			note=("已收藏 %d 件，库存与进度留在原处" if op=="copy" else "拆下 %d 件，余料放回背包")%book.size()
		"turn","toggle","erase","take","set","move","ports","refill":
			if not cells.has(k):return "这里没有机械"
			var t=cells[k]
			note=PART[t.id][0]
			match op:
				"refill":
					if t.id!="feed" or not t.opt or t.count<t.opt or t.out:return BAD
					t.count=0
					note+="已重置取料计数"
				"ports":
					if not number(n,0,15) or t.id in TOOLS or t.id in LINK or t.id=="rover":return BAD
					if n==15:t.erase("mask")
					else:t.mask=n
					note+="的传动接口已更新"
				"turn":
					t.d=(int(t.d)+1)&3
					note+="已转向"
				"toggle":
					t.on=not t.on
					note+="已接通" if t.on else "已断开"
				"erase":
					_return(f,t)
					cells.erase(k)
					note+="已拆下，余料放回背包"
				"take":
					note="已收取 %d 件原料与成品"%_return(f,t)
				"move":
					var dest=World.key(n,r)
					if not can_place(s,cells,dest):return "目的地被占用"
					cells[dest]=t
					cells.erase(k)
					note+="已移位"
				"set":
					if not _good_item(t.id,id) or not _good_opt(t.id,n) or not number(r,1,120):return BAD
					if id!=t.item:
						_return(f,t)
						t.item=id
						if t.id=="feed":t.count=0
					t.opt=n
					t.level=r
					note+="已调好"
		_:return BAD
	if op in ["put","line","stamp"]:
		if not plan:return "没有可铺设的零件"
		if plan.size()+cells.size()>CAP:return "本星机械达到 %d 件上限"%CAP
		for q in plan:
			if not can_place(s,cells,q):return "请避开已有机械、树木和房屋"
		for q in plan:cells[q]=_install(plan[q])
		f.stat("works_build",plan.size(),0)
		note="装上"+PART[id][0] if op=="put" else "已铺设 %d 件机械"%plan.size()
	w.maps[str(int(s.planet))]=m
	w.rev=(int(w.rev)+1)%1000001
	s["works"]=w
	return note


# Rivet sends one boolean per logical channel. No implicit creation of
# networks when a legacy farm runs a program that has no matching parts.
static func remote(f,slot,value)->int:
	if not number(slot,0,119) or not value is bool or not f.s.has("works"):return 0
	var changed=0
	for t in land(f.s).cells.values():
		if t.id=="clutch" and int(t.level)==int(slot)+1 and t.on!=value:
			t.on=value
			changed+=1
	if changed:f.s.works.rev=(int(f.s.works.rev)+1)%1000001
	return changed

static func qty(stock):
	var count=0
	for id in stock:count+=int(stock[id])
	return count

static func _change(stock,id,amount):
	var next=int(stock.get(id,0))+amount
	if next==0:stock.erase(id)
	else:stock[id]=next

static func _sense(f,cells,p,t):
	var opt=int(t.opt)
	var answer=_signal(f,cells,p,t,opt%SENSE.size())
	return not answer if opt>=SENSE.size() else answer

static func _signal(f,cells,p,t,mode):
	var s=f.s
	match mode:
		0:return s.hour>=6 and s.hour<18
		1:return s.hour<6 or s.hour>=18
		2:return f.weather()=="rain"
		3:return f.weather()=="sun"
		4,5,6:return s.inv.get(["wheat","flour","coal"][mode-4],0)>=t.level
		7:return s.inv.get("bread",0)<t.level
		8:
			for d in D:
				if qty(cells.get(key(p+d),{}).get("out",{}))>=t.level:return true
		9,10:
			for x in range(-3,4):
				for z in range(-3,4):
					var bed=s.plots.get(World.key(p.x+x,p.y+z))
					if bed and bed.id and (bed.growth>=1 if mode==9 else bed.wet<=0):return true
		11:return s.get("clock",{}).get("power",0)>0
	return false

static func _gate(f,cells,p,t):
	var h=f.s.hour
	match t.id:
		"morning":return h>=6 and h<10
		"noon":return h>=10 and h<14
		"dusk":return h>=14 and h<18
		"vigil":return h>=18
		"early":return h<6
		"even":return int(f.s.day)%2==0
		"odd":return int(f.s.day)%2==1
		"cycle":return fposmod(h,1.)<.5
		"reserve":return f.s.inv.get(t.item,0)>=t.level
		"shortage":return f.s.inv.get(t.item,0)<t.level
	var side=D[(int(t.d)+1)&3]
	var right=qty(cells.get(key(p+side),{}).get("out",{}))>=t.level
	var left=qty(cells.get(key(p-side),{}).get("out",{}))>=t.level
	match t.id:
		"batch":return right
		"hungry":return not right
		"both":return right and left
		"either":return right or left
		"xor":return right!=left
		"equal":return right==left
	return false

static func ports(t):
	var d=int(t.d)
	if t.id in LINK:return [d,(d+(1 if t.id=="elbow" else 2))&3]
	if t.id in TOOLS or t.id=="rover":return []
	if not t.has("mask"):return [0,1,2,3]
	var result=[]
	for side in 4:
		if int(t.mask)&(1<<side):result.append((d+side)&3)
	return result

static func _factor(t,d):
	if d==int(t.d):
		if t.id in Atlas.RATIOS:return Atlas.RATIOS[t.id]
		match t.id:
			"speed":return 2.
			"brake":return .5
			"reverse":return -1.
	return 1.

static func _ratio(t,b,d):
	if t.id in TEETH and b.id in TEETH:
		return -float(TEETH[t.id])/TEETH[b.id]
	return _factor(t,d)/_factor(b,(d+2)&3)

# A tool tree can contain articulated arms. Adjacent rigid sections can
# close loops, but a return path across a moving pivot would bind the crane.
static func bind_bodies(cells)->Dictionary:
	var bodies={}
	var seen={}
	var owners={}
	for k in cells:
		var t=cells[k]
		if t.id in HUBS:bodies[k]={"units":[],"jam":false,"torque":0,"paths":{},"hinged":false}
		elif t.id in TOOLS and not seen.has(k) and t.on:
			var todo=[k]
			var drives={}
			seen[k]=true
			var i=0
			while i<todo.size():
				var p=pos(todo[i])
				i+=1
				for vec in D:
					var q=key(p+vec)
					if seen.has(q) or not cells.has(q):continue
					var b=cells[q]
					if b.id in TOOLS and b.on:
						seen[q]=true
						todo.append(q)
					elif b.id in HUBS:drives[q]=true
			if drives.is_empty():continue
			for hub in drives:
				if not owners.has(hub):owners[hub]=[]
				owners[hub].append([todo,drives.size()>1])
	for hub in owners:
		var b=bodies[hub]
		for set_ in owners[hub]:
			if set_[1]:
				b.jam=true
				continue
			for q in set_[0]:
				var reach=(pos(q)-pos(hub)).length()
				if reach>24:b.jam=true
				b.units.append(q)
				if cells[q].id=="arm" and cells[q].opt:
					b.hinged=true
					b.torque+=7
				b.torque+=PART[cells[q].id][2]+floori(reach*.5)
		if b.hinged and not b.jam and cells[hub].id!="rover":_articulate(cells,hub,b)
	return bodies

static func _articulate(cells,hub,b):
	var queue=[hub]
	var origin=pos(hub)
	var parent={hub:""}
	var members={}
	for k in b.units:members[k]=true
	b.paths[hub]=[]
	var i=0
	while i<queue.size():
		var k=queue[i]
		i+=1
		var arm=cells[k]
		var path=b.paths[k]
		if arm.id=="arm" and arm.opt:
			if path.size()>=6:
				b.jam=true
				break
			# Child transforms act first, then their parents, then the hub.
			path=path.duplicate()
			path.push_front([Vector2(pos(k)-origin),int(arm.opt),Vector2(D[int(arm.d)])])
		for delta in D:
			var next=key(pos(k)+delta)
			if next==parent[k] or not members.has(next):continue
			if b.paths.has(next):
				if b.paths[next]!=path:
					b.jam=true
					break
				continue
			b.paths[next]=path
			parent[next]=k
			queue.append(next)
		if b.jam:break
	if b.jam:b.paths.clear()

static func joint_angle(mode,phase):
	if mode==5:return (1.-cos(TAU*phase))*PI*.25
	if mode in [1,2,3,4]:return TAU*phase*[0.,1.,-1.,2.,-2.][mode]
	return 0.

static func body_point(origin:Vector2,p:Vector2,t,phase:float,path=[])->Vector2:
	if t.id=="rover":return p
	var angle=phase*TAU
	for joint in path:
		if joint[1]>=6:p+=joint[2]*(1.-cos(angle))*(2. if joint[1]==7 else 1.)
		else:
			var pivot=origin+joint[0]
			p=pivot+(p-pivot).rotated(joint_angle(joint[1],phase))
	if t.id=="bearing":return origin+(p-origin).rotated(angle)
	var dir=Vector2(D[int(t.d)])
	var along=dir*float(t.opt)
	var across=along.orthogonal()
	var u=(1.-cos(angle))*.5
	var v=sin(angle)*.5
	match t.id:
		"orbital":return p+along*u+across*v
		"oval":return p+along*u+across*v*.5
		"weave":return p+along*u+across*sin(2.*angle)*.25
		"square":
			var s=fposmod(phase,1.)*4.
			return p+along*clampf(minf(s,3.-s),0.,1.)+across*clampf(minf(s-1.,4.-s),0.,1.)
		"diagonal":return p+(along+across)*u
		"camrail":return p+along*clampf((u-.1464466)*sqrt(2.),0.,1.)
		"rocker","spiral":
			var arm=p-origin+along*(u if t.id=="rocker" else sin(angle)*sin(angle))
			return origin+arm.rotated(body_rotation(t,phase))
	return p+along*u

static func body_rotation(t,phase:float,path=[]):
	var angle=TAU*phase if t.id in ["bearing","spiral"] else 0.
	if t.id=="rocker":angle=PI*.25*(1.-cos(TAU*phase))
	for joint in path:angle+=joint_angle(joint[1],phase)
	return angle

static func report(f,advance=false)->Dictionary:
	var m=land(f.s)
	var cells=m.cells
	var meters={}
	var bodies=bind_bodies(cells)
	var clocks=0
	var sky=f.weather()
	var wind=int({"sun":120,"cloud":160,"rain":220,"snow":84}.get(sky,120))
	if f.s.stats.get("neighbor_works",0)>0:wind=wind*6/5
	for k in cells:
		var t=cells[k]
		var p=pos(k)
		var active=t.on and m.run
		var issue=""
		if active and ((t.id=="sensor" and not _sense(f,cells,p,t)) or ((t.id in Atlas.TIMERS or t.id in Atlas.LOGIC) and not _gate(f,cells,p,t))):
			active=false
			issue="等待条件"
		if active and t.id=="water":
			var wet=World.water(f.s,p.x,p.y)
			for d in D:
				if wet:break
				wet=World.water(f.s,p.x+d.x,p.y+d.y)
			if not wet:issue="需要水面"
		if active and t.id=="traction":clocks+=1
		if active and bodies.get(k,{}).get("jam",false):
			active=false
			issue="机架冲突"
		if not active and not issue:issue="已断开" if m.run else "暂停"
		var sides=ports(t) if active else []
		if t.id in Atlas.CAMS and t.step>=Atlas.CAMS[t.id][1]:sides.erase(int(t.d))
		if t.id=="drum" and not (int(t.opt)&(1<<int(t.step))):sides.erase(int(t.d))
		if not sides and t.get("mask",15)==0 and active:issue="全部断开"
		meters[k]={"rpm":0.,"load":0,"power":0,"sides":sides,"issue":issue,"body":bodies.get(k,{}),"p":p,"hub":""}
	var seen={}
	var ordered=cells.keys()
	ordered.sort()
	var available={}
	for entry in Atlas.FUEL.values():available[entry[0]]=int(f.s.inv.get(entry[0],0))
	available.coal=int(f.s.inv.get("coal",0))
	for root in ordered:
		if seen.has(root) or not meters[root].sides:continue
		var todo=[root]
		seen[root]=1.
		var i=0
		var problem=""
		var base=0.
		var supply=0
		var steam=[]
		var springs=[]
		var reserve=0
		var fuel=available.duplicate()
		while i<todo.size():
			var k=todo[i]
			i+=1
			var a=meters[k]
			var t=cells[k]
			for d in a.sides:
				var q=key(a.p+D[d])
				if not meters.has(q) or not meters[q].sides.has((d+2)&3):continue
				var ratio=seen[k]*_ratio(t,cells[q],d)
				if absf(ratio)<1./32768 or absf(ratio)>32768:
					problem="传动比超限"
					ratio=signf(ratio)*clampf(absf(ratio),1./32768,32768.)
				if seen.has(q):
					if not is_equal_approx(seen[q],ratio):problem="回路卡齿"
				else:
					seen[q]=ratio
					todo.append(q)
			var watts=0
			var speed=30.
			match t.id:
				"wind":watts=wind
				"water":watts=180 if not a.issue else 0
				"solar":
					if f.s.hour>=6 and f.s.hour<18:watts=240 if sky=="sun" else 160
					else:a.issue="等待白昼"
				"lunar":
					if f.s.hour>=18 or f.s.hour<6:watts=180
					else:a.issue="等待夜幕"
				"rainwheel":
					if sky=="rain":watts=340
					else:a.issue="等待雨天"
				"cloudwheel":watts=290 if sky=="cloud" else 60
				"frostwheel":
					speed=-30.
					if sky=="snow":watts=380
					else:a.issue="等待雪天"
				"steam","woodfire","biofire","crystaldrive":
					var burn=Atlas.FUEL.get(t.id,["coal",150,360])
					if t.stock>0 or fuel[burn[0]]>0:
						if t.stock==0:fuel[burn[0]]-=1
						steam.append(k)
						watts=burn[2]
					else:a.issue="缺煤" if t.id=="steam" else "缺"+f.items[burn[0]].name
				"spring":
					springs.append(k)
					reserve+=mini(90,int(t.stock))
				"traction":
					speed=float(f.s.get("clock",{}).get("traction",0))
					if speed!=0:watts=90/clocks
					else:a.issue="牵引轮停转"
			if watts>0:
				var next=speed/seen[k]
				if base!=0 and not is_equal_approx(base,next):problem="并轴冲突"
				base=next
				supply+=watts
		if base==0 and reserve>0:
			for k in springs:
				if cells[k].stock:
					base=30./seen[k]
					break
		if base==0:problem="缺动力"
		var demand=0.
		for k in todo:
			var a=meters[k]
			var t=cells[k]
			a.rpm=seen[k]*base
			if absf(a.rpm)>120.00001:problem="超速"
			if base!=0 and absf(a.rpm)<.937499:problem="转速过低"
			demand+=(PART[t.id][2]+a.body.get("torque",0))*absf(a.rpm)/30.
		var load=ceili(demand-.000001)
		if load>supply+reserve and not problem:problem="超载"
		if not problem and demand>0:
			available=fuel
			if advance:
				for k in steam:
					var t=cells[k]
					if t.stock==0:
						var burn=Atlas.FUEL.get(t.id,["coal",150,360])
						f._gain(burn[0],-1)
						t.stock=burn[1]
					t.stock-=1
				var left=supply-load
				for k in springs:
					var t=cells[k]
					var change=clampi(left,-mini(90,int(t.stock)),mini(60,5400-int(t.stock)))
					t.stock+=change
					left-=change
		for k in todo:
			var a=meters[k]
			a.power=supply+reserve
			a.load=load
			if problem or not load:
				a.rpm=0.
				if not a.issue:a.issue=problem if problem else "空转"
	for hub in bodies:
		var a=meters[hub]
		for k in bodies[hub].units:
			var b=meters[k]
			b.hub=hub
			b.rpm=a.rpm
			b.issue=a.issue
			b.load=a.load
			b.power=a.power
	for k in meters:
		var a=meters[k]
		if not a.hub and not a.issue and cells[k].id in TOOLS:a.issue="未接机架"
	return meters

static func _room(c,item,f):
	if not c.on:return false
	if c.id in CONVEYORS:return not c.out
	match c.id:
		"drop":return qty(c.out)<8
		"bin":return qty(c.out)<120
		_:
			if JOBS.has(c.id):
				var cost=recipe(f,c.item).cost
				return qty(c.bag)<7992 and cost.has(item) and c.bag.get(item,0)<maxi(8,int(cost[item]))
	return false

static func _accept(t,item):
	_change(t.bag if JOBS.has(t.id) else t.out,item,1)

static func _grab(f,cells,k,dest,only=""):
	if qty(dest.out)>=24:return false
	var src=cells.get(k)
	if not src or src.id!="bin":src=f.s.machines.get(k)
	if not src:return false
	var stock=src.out if src.has("out") else src.output
	if not stock:return false
	var item=only if only else stock.keys()[0]
	if not stock.has(item):return false
	_change(stock,item,-1)
	_change(dest.out,item,1)
	return true

static func _operate_head(f,cells,p,t,hub,rotation=0.):
	var k=key(p)
	# A tool's working edge follows the same world-space transform as its
	# model. Multi-row heads visit each covered bed once per sample.
	if t.id in ["rainbar","arch","twins"]:
		var side=Vector2i(Vector2(D[(int(t.d)+1)&3]).rotated(rotation).round())
		var child={"id":{"rainbar":"pump","arch":"reaper","twins":"sower"}[t.id],"item":t.item}
		var used=false
		for lane in range(0 if t.id=="twins" else -1,2):
			if _operate_head(f,cells,p+side*lane,child,hub):used=true
		return used
	match t.id:
		"fork","selectfork":return _grab(f,cells,k,hub,t.item)
		"shuttle","palm","selectpalm":
			if t.id=="shuttle" and (cells.get(k,{}).get("id")=="bin" or f.s.machines.has(k)):return _grab(f,cells,k,hub)
			if not hub.out or not cells.has(k):return false
			var item=t.item if t.item else hub.out.keys()[0]
			if not hub.out.has(item):return false
			if not _room(cells[k],item,f):return false
			_accept(cells[k],item)
			_change(hub.out,item,-1)
			return true
		"reaper","picker":
			if t.id=="picker" and f.s.plots.get(k,{}).get("id")!=t.item:return false
			if qty(hub.out)>=100:return false
			var batch=f._auto_harvest(p.x,p.y)
			if not batch:return false
			for item in batch:_change(hub.out,item,int(batch[item]))
			f.stat("works_produce",1,0)
		"pump":
			if not f._water(p.x,p.y):return false
		"sower","nurse":
			var mat="seed_"+t.item
			var plot=f.s.plots.get(k)
			if not plot or plot.id or f.s.inv.get(mat,0)<1:return false
			f._gain(mat,-1)
			f.s.plots[k]=f._plot(t.item,0.,f._wild(),plot.wet)
			if plot.has("loam"):f.s.plots[k].loam=plot.loam
			if t.id=="nurse":f._water(p.x,p.y)
			f.stat("plant",1,0)
			f.dirty.emit(k)
		_:return false
	f.stat("works_tend",1,0)
	return true

# A drive command is atomic: preflight every transformed tile before
# moving inventory, burning fuel or touching a plot.
static func _drive(f,m,k,d,spin):
	var cells=m.cells
	var hub=cells[k]
	var body=bind_bodies(cells)[k]
	if not m.run or not hub.on:return "请先启动履带车"
	if body.jam:return "请拆开共用机架，最长允许 24 格"
	if not hub.stock and f.s.inv.get("coal",0)<1:return "背包需要一块煤"
	var origin=pos(k)
	var own=body.units.duplicate()
	own.append(k)
	var move={}
	for q in own:
		var end=origin+rotate(pos(q)-origin,1) if spin else pos(q)+D[d]
		var dest=key(end)
		if dest not in own and not can_place(f.s,cells,dest):return "前路有障碍，请换个方向"
		if World.water(f.s,end.x,end.y):return "履带无法渡水，请走桥面"
		if absf(World.height(f.s,end.x,end.y)-World.height(f.s,pos(q).x,pos(q).y))>1.1:return "地势太陡"
		move[dest]=cells[q]
	if not hub.stock:
		f._gain("coal",-1)
		hub.stock=60
	hub.stock-=1
	hub.count+=1
	for q in own:cells.erase(q)
	for dest in move:
		var part=move[dest]
		if spin:part.d=(int(part.d)+1)&3
		cells[dest]=part
		if part.id in TOOLS and _operate_head(f,cells,pos(dest),part,hub):part.count+=1
	f.stat("works_drive",1,0)
	return ""

static func _travel(f,cells,hub,a,old:int,delta:int):
	for k in a.body.units:
		var head=cells[k]
		if head.id=="arm":continue
		var p=Vector2(pos(k))
		var reach=1.+p.distance_to(Vector2(a.p))+float(hub.opt)*(2. if hub.id=="spiral" else 1.)
		var path=a.body.paths.get(k,[])
		for joint in path:
			reach+=4. if joint[1]>=6 else (Vector2(a.p)+joint[0]).distance_to(p)*(2. if joint[1] in [3,4] else 1.)
		var steps=ceili(absf(delta)*TAU*reach/1400.)
		var last=Vector2i(LIMIT+100,LIMIT+100)
		for i in range(1,steps+1):
			var phase=(old+float(i)*delta/steps)/2560.
			var q=Vector2i(body_point(Vector2(a.p),p,hub,phase,path).round())
			if last==q:continue
			last=q
			if _operate_head(f,cells,q,head,hub,body_rotation(hub,phase,path)):
				head.count+=1
				hub.count+=1

static func period(t):
	if t.id=="runner":return 80
	if t.id in CONVEYORS:return 160
	if t.item in PRODUCTS and t.id in JOBS:return 320*PRODUCTS[t.item].turns
	match t.id:
		"drill","lathe":return 1280
		"kiln","oven","chef","press":return 640
		"belt","split","sort","drop","feed","lift":return 160
	return 320

static func _craft(f,t):
	var r=recipe(f,t.item)
	if f.s.tech<r.tech or qty(t.out)+int(r.count)>maxi(24,int(r.count)):return false
	for item in r.cost:
		if t.bag.get(item,0)<r.cost[item]:return false
	for item in r.cost:_change(t.bag,item,-int(r.cost[item]))
	_change(t.out,t.item,int(r.count))
	f.stat("works_produce",1,0)
	f.stat("craft",1,0)
	f.stat("craft_"+t.item,int(r.count),0)
	return true

static func _cycle(f,cells,t,a):
	var p=a.p
	if t.id in Atlas.CAMS:
		t.step=posmod(int(t.step)+int(signf(a.rpm)),Atlas.CAMS[t.id][2])
		return true
	match t.id:
		"bell":return true
		"drum":
			t.step=posmod(int(t.step)+int(signf(a.rpm)),8)
			return true
		"feed":
			if t.opt>0 and t.count>=t.opt:return false
			if not t.out and f.s.inv.get(t.item,0)>0:
				f._gain(t.item,-1)
				_change(t.out,t.item,1)
				return true
		"drill":
			if qty(t.out)<24:
				var item=f._mined(p.x,p.y)
				if not item:
					item=World.feature(f.s,p.x,p.y)
					if item not in ["ore","stone","coal","copper","crystal"]:item="ore"
				_change(t.out,item,1)
				f.stat("works_produce",1,0)
				return true
		"lift":
			if not t.out:return _grab(f,cells,key(p-D[int(t.d)]),t)
		"drop":
			if t.out:
				var item=t.out.keys()[0]
				_change(t.out,item,-1)
				f._gain(item,1)
				return true
		_:
			if JOBS.has(t.id):return _craft(f,t)
	return false

static func _straight(f,t,item):
	match t.id:
		"sort":return item==t.item
		"reject":return item!=t.item
		"produce":return f.crops.has(item)
		"premium":return item.begins_with("rare_")
		"rock":return item in ["stone","ore","coal","sand","crystal","copper"]
		"goods":return PRODUCTS.has(item)
		"seafood":return item in ["fish","trout","koi"]
		"flock":return item in ["milk","egg","wool"]
		"value":return f.items[item].price>=t.level
	return true

static func side_exit(t):
	var reflected=t.opt==1 if t.id in ADJUST else t.level==1
	return (int(t.d)+(-1 if reflected else 1))&3

static func routes(f,t,item,rpm):
	var d=int(t.d)
	if t.id in ["belt","runner"] and rpm<0:d=(d+2)&3
	var branch=side_exit(t)
	var other=(branch+2)&3
	match t.id:
		"split":return [branch,d] if int(t.step)&1 else [d,branch]
		"fanout":
			var exits=[d,branch,other]
			var n=int(t.step)%3
			return [exits[n],exits[(n+1)%3],exits[(n+2)%3]]
		"crosswise":return [other,branch] if int(t.step)&1 else [branch,other]
		"bypass":return [d,branch]
		"quota":return [d if int(t.count)%(2*int(t.level))<t.level else branch]
	return [d if _straight(f,t,item) else branch]

static func _sent(t,side):
	if t.id=="split":t.step=int(side==int(t.d))
	if t.id=="fanout" or t.id=="crosswise":
		var branch=side_exit(t)
		t.step=(1 if side==int(t.d) else 2 if side==branch else 0) if t.id=="fanout" else int(side==branch)
	if t.id in CONVEYORS:t.count+=1

# Select all outgoing parcels before any transfer. Each device may receive
# one item this tick. Rotate the inlet after a successful merge.
static func _transport(f,cells,meters,ready):
	var arrivals={}
	for k in ready:
		var t=cells[k]
		if not t.out or t.id in ["bin","drop"]:continue
		var item=t.out.keys()[0]
		var span=2 if t.id=="bridge" else 3 if t.id=="chute" else 1
		for side in routes(f,t,item,meters[k].rpm):
			var q=key(meters[k].p+D[side]*span)
			var target=cells.get(q)
			if not target and item in Factory.ITEMS and f.s.machines.has(q):
				var machine=f.s.machines[q]
				if f.factory._room(machine,item)>0:
					f.factory._receive(machine,item,1)
					_change(t.out,item,-1)
					_sent(t,side)
					f.stat("works_move",1,0)
					break
			if not target or not _room(target,item,f):continue
			if not arrivals.has(q):arrivals[q]=["","","",""]
			if not arrivals[q][side]:arrivals[q][side]=k
			break
	for q in arrivals:
		var target=cells[q]
		for i in 4:
			var d=(int(target.inlet)+i)&3
			var k=arrivals[q][d]
			if not k:continue
			var t=cells[k]
			var item=t.out.keys()[0]
			_change(t.out,item,-1)
			_accept(target,item)
			target.inlet=(d+1)&3
			_sent(t,d)
			f.stat("works_move",1,0)
			break

static func tick(f):
	if not f.s.has("works"):return
	var m=land(f.s)
	if not m.run or not m.cells:return
	var cells=m.cells
	var meters=report(f,true)
	var ready=[]
	var order=cells.keys()
	order.sort()
	for k in order:
		var t=cells[k]
		var a=meters[k]
		if a.rpm==0 or t.id in TOOLS:continue
		var delta=roundi(a.rpm*32./30.)
		var prev=int(t.phase)
		t.phase=posmod(prev+delta,2560)
		if t.id in HUBS:_travel(f,cells,t,a,prev,delta)
		var span=period(t)
		t.progress=int(t.progress)+absi(delta)
		if t.progress>=span:
			t.progress=int(t.progress)%span
			if _cycle(f,cells,t,a):t.count+=1
			ready.append(k)
		# Feed individual parcels out of a multi-item batch independently
		# of the slow press cycle, on the half-turn of the drive shaft.
		elif t.out and t.id in JOBS and int(t.progress)%160<absi(delta):
			ready.append(k)
	_transport(f,cells,meters,ready)
