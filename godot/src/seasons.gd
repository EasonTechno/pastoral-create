extends RefCounted
## Per-plot state travels with the landscape. The exchange and the agronomy
## courses are farm-wide. Showing a preview never changes the farm or its RNG.
const Lights = preload("res://src/chronicle.gd")
const Catalog=preload("res://src/garden_catalog.gd")
const Garden=preload("res://src/garden.gd")
const MORE = {
	"pea":       {"name":"青豌豆",  "price":13, "seconds":57,  "yield":3, "season":0},
	"flax":      {"name":"蓝亚麻",  "price":23, "seconds":79,  "yield":2, "season":0},
	"sunflower": {"name":"向日葵",  "price":25, "seconds":98,  "yield":3, "season":1},
	"pepper":    {"name":"甜椒",    "price":22, "seconds":80,  "yield":3, "season":1},
	"buckwheat": {"name":"荞麦",    "price":15, "seconds":75,  "yield":3, "season":2},
	"soy":       {"name":"黄豆",    "price":18, "seconds":81,  "yield":3, "season":2},
	"kale":      {"name":"羽衣甘蓝", "price":18, "seconds":62,  "yield":2, "season":3},
	"radish":    {"name":"雪萝卜",  "price":20, "seconds":67,  "yield":2, "season":3},
}
static var GROUP = {
	"wheat":"禾谷", "carrot":"根菜", "potato":"茄果", "beet":"根菜", "pumpkin":"瓜类", "berry":"浆果",
	"corn":"禾谷", "tomato":"茄果", "melon":"瓜类", "grape":"浆果", "rice":"禾谷", "cotton":"纤维",
	"pea":"豆类", "flax":"纤维", "sunflower":"花田", "pepper":"茄果", "buckwheat":"花田", "soy":"豆类",
	"kale":"青菜", "radish":"根菜",
}.merged(Catalog.GROUP)
static var FORAGE = ["flax","sunflower","buckwheat"]+Catalog.FORAGE
static var FAVOR = {"pea":"rain","flax":"cloud","sunflower":"sun","pepper":"sun","buckwheat":"cloud","soy":"rain","kale":"snow","radish":"snow"}.merged(Catalog.FAVOR)
const SKY = {"sun":"晴朗","cloud":"多云","rain":"阵雨","snow":"飘雪"}
const MONTH = ["春","夏","秋","冬"]
# Three windows in each seven-day season. The group bonus is independent
# of the preferred season, so a mod changing a crop's season stays useful.
const TERMS = [
	["立春","豆类"],["春分","纤维"],["谷雨","禾谷"],
	["立夏","花田"],["夏至","茄果"],["大暑","瓜类"],
	["立秋","禾谷"],["秋分","豆类"],["霜降","浆果"],
	["立冬","青菜"],["冬至","纤维"],["大寒","根菜"],
]
const TERM_INDEX = [0,0,1,1,1,2,2]
const REV = 1000000
const LIMIT = 9007199254740991
const BLANK = {"rev":0,"day":0,"sold":{},"done":0,"book":{},"skills":0}
const SOIL = {"rich":60,"last":"","run":0,"bee":false,"straw":false}
const CARE = {
	"feed":["堆肥","wheat",2,"肥力 +35"],
	"mulch":["覆草","wood",1,"本茬保湿加速"],
	"pollinate":["放蜂","",14,"手收多得 1 份"],
}
# Cost, requirement, amount and effect. Completing a course is permanent.
const COURSE = [
	["绿肥还田","pea",60,"eco_tend",2,"照护田地","堆肥只需 1 份小麦，肥力增至 +50。"],
	["精准轮作","hoe",90,"eco_rotate",3,"轮作收获","换作物组后，手收再多得 1 份。"],
	["蜜蜂旅舍","sunflower",120,"eco_pollinate",4,"授粉收获","放蜂降至 6 星币，雨雪天也能自然授粉。"],
	["蓄水草帘","water",120,"eco_crop",8,"收获新作物","覆草后保持湿润，直到下一次收获。"],
	["巡回货车","cart",200,"eco_order",3,"交付农单","当天大量出货引起的跌价减半。"],
	["谷地育种师","flax",280,"variety",8,"采收不同新作物","所有喜好天气的作物全年提速 20%。"],
]
# Every season has a staple, a workshop supply and a garden basket.
const LETTERS = [
	[
		["风车下的早饭","刚磨的麦粉，拌上胡萝卜丁，给早班车装一篮热饼。",{"wheat":3,"carrot":2}],
		["织坊的蓝围裙","新来的织工想在围裙上绣一朵亚麻花。",{"flax":2,"cotton":2}],
		["河畔春游","豌豆饭刚刚好，再留两颗星莓做甜点。",{"pea":3,"rice":3,"berry":2}],
	],[
		["晚风烧烤摊","把玉米和番茄串起来，天黑前送到桥头吧。",{"corn":4,"tomato":2}],
		["向阳的相框","毕业合影少了几枝向日葵，还缺两块木板装框。",{"sunflower":4,"plank":2}],
		["井里的凉瓜","捞起冰过的甜瓜，切一碗彩椒沙拉。",{"pepper":4,"melon":2,"carrot":3}],
	],[
		["果园的灯笼","葡萄架下要开舞会，南瓜灯还差几只。",{"pumpkin":3,"grape":2}],
		["山路野餐盒","登山队想带些荞麦饼，夹上土豆泥。",{"buckwheat":3,"potato":3}],
		["丰收大锅汤","金黄的豆子炖到酥软，最后撒上甜椒丁。",{"soy":4,"pumpkin":3,"pepper":2}],
	],[
		["甜菜糖果屋","熬糖浆，再放几颗冻过的星莓。",{"beet":4,"berry":3}],
		["雪夜送菜车","给山坡上的守夜人送去绿叶菜和暖手棉。",{"kale":4,"cotton":3}],
		["炉边团圆锅","雪萝卜清甜，配着青菜豆子，能暖一屋子人。",{"radish":4,"kale":3,"soy":3}],
	],
]
const BAD = "农事指令无效"

static func extend(f):
	f.crops.merge(MORE.duplicate(true))
	f.crops.merge(Catalog.CROPS.duplicate(true))
	f.foods.merge({"pea":7,"pepper":9,"kale":6,"radish":8})

static func migrate(s):
	# Both pre-almanac (12) and pre-garden (20) saves are supported.
	# Require both journals to be complete before appending empty arrays.
	if not s is Dictionary or s.has("garden"):return
	if not s.get("bank") is Dictionary or not s.get("strains") is Dictionary:return
	var count=s.bank.size()
	if count not in [12,20] or s.strains.size()!=count or (count==12 and s.has("seasons")):return
	for i in count:
		var id=Catalog.OLD[i]
		if not s.bank.get(id) is Array or not s.strains.get(id) is Array:return
	for id in Catalog.ALL.slice(count):
		s.bank[id]=[]
		s.strains[id]=[]

static func _int(n,low:=0,high:=LIMIT):
	return (n is int or n is float) and is_finite(n) and n>=low and n<=high and int(n)==n

static func _plots_ok(plots):
	if not plots is Dictionary:return false
	for p in plots.values():
		if not p is Dictionary:return false
		if not p.has("loam"):continue
		var l=p.loam
		if not l is Dictionary or l.size()!=SOIL.size() or not _int(l.get("rich"),0,100) or not _int(l.get("run"),0,3):return false
		if not l.get("last") is String or not l.get("bee") is bool or not l.get("straw") is bool:return false
		if (l.run>0 and not GROUP.has(l.last)) or (l.run==0 and l.last!=""):return false
		if l.bee and not p.get("id",""):return false
	return true

static func valid(s):
	if not s is Dictionary or not _plots_ok(s.get("plots",{})) or not s.get("worlds",{}) is Dictionary:return false
	for land in s.get("worlds",{}).values():
		if not land is Dictionary or not _plots_ok(land.get("plots")):return false
	if not s.has("seasons"):return true
	var d=s.seasons
	if not d is Dictionary or d.size()!=BLANK.size() or not _int(d.get("rev"),0,REV-1):return false
	if not _int(s.get("day"),1) or not _int(d.get("day"),1,int(s.day)) or not _int(d.get("skills"),0,63) or not _int(d.get("done"),0,7):return false
	if not d.get("sold") is Dictionary or not d.get("book") is Dictionary:return false
	for id in d.sold:
		if not GROUP.has(id) or not _int(d.sold[id],1,60):return false
	var b=d.book
	if b.is_empty():return true
	if b.size()!=4 or not _int(b.get("day"),1,int(d.day)) or not _int(b.get("slot"),0,2):return false
	if not _int(b.get("coins"),1,1000000000) or not _int(b.get("start")):return false
	return b.day!=d.day or (int(d.done)&(1<<int(b.slot)))!=0

static func ledger(s):
	var d=s.get("seasons",BLANK).duplicate(true)
	if d.day!=s.day:
		d.day=int(s.day)
		d.sold={}
		d.done=0
	if d.book and s.day>d.book.day+2:d.book={}
	return d

static func _skill(s,i:int):
	return (int(s.get("seasons",BLANK).skills)&(1<<i))!=0

static func _stat(s,id):
	if id!="variety":return int(s.stats.get(id,0))
	var n=0
	for crop in FAVOR:n+=int(s.stats.get("harvest_"+crop,0)>0)
	return n

static func carry(p,next):
	if p.has("loam"):next.loam=p.loam

static func rotating(l,id):
	return l.last!="" and GROUP.get(id,"")!=GROUP[l.last]

static func term(day:int):
	return TERMS[_season(day)*3+TERM_INDEX[(day-1)%7]]

static func outlook(day:int):
	if _season(day)==3 and (day%2==0 or day%5==3):return "snow"
	if day%5==3:return "rain"
	return "cloud" if day%4==2 else "sun"

static func rate(f,p,sky):
	var s=f.s
	var mult=1.15 if GROUP[p.id]==term(int(s.day))[1] else 1.
	if s.stats.get("neighbor_ecology",0):mult*=1.10
	if FAVOR.has(p.id):
		if FAVOR[p.id]==sky:mult*=1.20
		if _skill(s,5):mult*=1.20
	if p.has("cultivar"):mult*=Garden.rate(f,p,sky)
	if not p.has("loam"):return mult
	var l=p.loam
	if l.straw:mult*=1.15
	if l.bee:mult*=1.1
	if rotating(l,p.id):mult*=1.2
	elif l.run>=2:mult*=.85
	if l.rich>=80:mult*=1.15
	elif l.rich<30:mult*=.8
	return mult

static func reap(f,_key,p,automatic:=false):
	var s=f.s
	var id=p.id
	var l=p.get("loam",SOIL).duplicate()
	var shift=rotating(l,id)
	if id in FAVOR:f.stat("eco_crop",1,0)
	if shift:f.stat("eco_rotate",1,0)
	if l.bee:f.stat("eco_pollinate",1,0)
	var bonus=int(l.bee)+int(l.rich>=80)+int(shift and _skill(s,1))
	if p.has("cultivar") and not automatic:bonus+=Garden.harvest(f,p)
	l.run=1 if shift else mini(3,int(l.run)+1)
	var delta=20 if GROUP[id]=="豆类" else (6 if shift else (-17 if l.run>=2 else -8))
	l.rich=clampi(int(l.rich)+delta,0,100)
	l.last=id
	l.straw=false
	l.bee=false
	p.loam=l
	# Industrial outputs have an established max-batch contract. Bonuses
	# reward hand picking. The same soil and growth rules apply to both.
	return 0 if automatic else bonus

static func _near(s,key,id):
	var x=key.get_slice(",",0).to_int()
	var z=key.get_slice(",",1).to_int()
	var plants={id:true}
	var nectar=false
	for dx in range(-1,2):
		for dz in range(-1,2):
			if not dx and not dz:continue
			var p=s.plots.get("%d,%d"%[x+dx,z+dz])
			if not p or not p.id:continue
			plants[p.id]=true
			if p.growth>=.3333333 and p.id in FORAGE and p.id!=id:nectar=true
	return [plants.size(),nectar]

static func tick(f):
	var s=f.s
	# Scan at most once every two seconds, no separate timers or RNG stream.
	if int(s.rest_ticks)%10!=0:return
	var fly=f.weather() in ["sun","cloud"] or _skill(s,2)
	var hold=_skill(s,3)
	var hive=int(s.get("apiary",{}).get("hive",0)) if s.get("apiary") is Dictionary else 0
	if not hold and not fly:return
	# Most farms have no nearby nectar yet. Avoid eight lookups per tile
	# unless a flower is actually present, especially on industrial farms.
	if fly:
		fly=false
		for k in s.plots:
			var plant=s.plots[k]
			if plant.id in FORAGE and plant.growth>=.3333333:
				fly=true
				break
	if not hold and not fly:return
	for key in s.plots:
		var p=s.plots[key]
		if not p.id:continue
		var l=p.get("loam",SOIL)
		if hold and l.straw:
			if not p.wet:f.dirty.emit(key)
			p.wet=80.
		if not fly or l.bee or p.growth<.3333333:continue
		var around=_near(s,key,p.id)
		if not around[1] or around[0]<(2 if hive else 3):continue
		if not p.has("loam"):p.loam=SOIL.duplicate()
		p.loam.bee=true

# Four auctions a day. Today’s sales depress the next quote for this crop
# only. Seed prices stay constant and premium produce follows the base quote.
static func _auction(f,id,slot:int):
	var s=f.s
	var demand=1.+(int(absi(hash("%s@%d/%d"%[id,s.day,slot]))%7)-3)*.03
	if f.crops[id].season==f.season():demand+=.09
	if FAVOR.get(id,"")==f.weather():demand+=.06
	var d=s.get("seasons",BLANK)
	var pressure=0 if d.day!=s.day else mini(int(d.sold.get(id,0)),60)
	return demand*(1.-pressure*(.0015 if _skill(s,4) else .003))

static func market(f,id):
	return _auction(f,id,floori(f.s.hour/6.))

static func sold(f,id,n):
	id=id.trim_prefix("rare_")
	if not GROUP.has(id):return
	var d=ledger(f.s)
	d.sold[id]=mini(60,int(d.sold.get(id,0))+int(n))
	d.rev=(int(d.rev)+1)%REV
	f.s.seasons=d

static func _price(f,id,slot:int):
	var slope=absi(hash("%s/%d"%[id,f.s.day]))%36
	var factor=1.5 if f.hot(id) else .85+slope*.01
	factor*=_auction(f,id,slot)
	if Lights.active(f.s,3) and slot in [0,3]:factor*=1.2
	return maxi(1,roundi(f.items[id].price*factor))

static func _season(day:int):
	return floori((day-1)/7.)%4

static func order(f,day:int,i:int):
	var r=LETTERS[_season(day)][i]
	var goods=r[2].duplicate()
	var crop=goods.keys()[0]
	goods[crop]+=int((day-1+i)%3)
	var total=0
	for id in goods:total+=int(goods[id])*f.price(id)
	return {"name":r[0],"story":r[1],"cost":goods,"crop":crop,"coins":roundi(total*1.24)+12}

static func _lack(f,cost):
	for id in cost:
		if f.s.inv.get(id,0)<cost[id]:return "还缺%s ×%d"%[f.items[id].name,cost[id]-f.s.inv.get(id,0)]
	return ""

static func _can_tend(p,id):
	var l=p.get("loam",SOIL)
	match id:
		"feed":return l.rich<100
		"mulch":return not l.straw
		"pollinate":return p.id!="" and not l.bee
	return false

static func patch(s,key,id):
	var x=key.get_slice(",",0).to_int()
	var z=key.get_slice(",",1).to_int()
	var out=[]
	for dx in range(-1,2):
		for dz in range(-1,2):
			var k="%d,%d"%[x+dx,z+dz]
			if s.plots.has(k) and _can_tend(s.plots[k],id):out.append(k)
	return out

static func _cost(s,id):
	if id=="feed" and _skill(s,0):return 1
	if id=="pollinate" and _skill(s,2):return 6
	return CARE[id][2]

static func _pay(f,goods,coins):
	var msg=_lack(f,goods)
	if msg:return msg
	if f.s.money>LIMIT-coins-40:return "星币已满"
	for id in goods:f._gain(id,-goods[id])
	f.s.money=int(f.s.money)+coins
	f.stat("eco_order",1,12)
	return ""

static func args_for(s,action,id:="",key:="",amount:=0):
	return [action,id,key,amount,int(s.get("seasons",BLANK).rev),int(s.day)%REV]

static func execute(f,args):
	if not args is Array or args.size()!=6:return BAD
	for i in 3:
		if not args[i] is String or args[i].length()>48:return BAD
	for i in range(3,6):
		if not _int(args[i],0,REV-1):return BAD
	var s=f.s
	if not valid(s):return BAD
	var d=ledger(s)
	if args[4]!=d.rev or args[5]!=int(s.day)%REV:return "农事记录已更新，请重试"
	var action=args[0]
	var id=args[1]
	var target=args[2]
	var n=int(args[3])
	var msg=""
	match action:
		"tend","reap","sow","water":
			var prefix="%d/"%int(s.planet)
			if not target.begins_with(prefix):return BAD
			var key=target.trim_prefix(prefix)
			if not s.plots.has(key):return "地块已变化"
			var p=s.plots[key]
			if action=="tend":
				if not CARE.has(id):return BAD
				var cells=patch(s,key,id)
				if not cells or cells.size()!=n:return "可照护的地块已变化"
				var cost=_cost(s,id)
				var item=CARE[id][1]
				if item:
					if s.inv.get(item,0)<cost:return "需要%s ×%d"%[f.items[item].name,cost]
					f._gain(item,-cost)
				else:
					if s.money<cost:return "还差 %d 星币"%(cost-s.money)
					s.money=int(s.money)-cost
				for cell in cells:
					var q=s.plots[cell]
					if not q.has("loam"):q.loam=SOIL.duplicate()
					match id:
						"feed":q.loam.rich=mini(100,int(q.loam.rich)+(50 if _skill(s,0) else 35))
						"mulch":
							q.loam.straw=true
							if _skill(s,3):q.wet=80.
						"pollinate":q.loam.bee=true
					f.dirty.emit(cell)
				f.stat("eco_tend",1,2)
				msg="%s完成 · 照护了 %d 块田"%[CARE[id][0],n]
			else:
				if not GROUP.has(id) or n!=0:return BAD
				if action=="sow" and p.id:return "要先收获这块田"
				if action!="sow" and (p.id!=id or (p.growth>=1.)!=(action=="reap")):return "地块已变化"
				if action=="water" and not f._needs_water(p):return "土地已经湿润"
				var before=s.energy
				msg=f.act(key.get_slice(",",0).to_int(),key.get_slice(",",1).to_int(),"seed_"+id if action=="sow" else ("can" if action=="water" else "hand"))
				if s.energy==before:return msg
		"learn":
			if id!="" or target!="" or n>=COURSE.size():return BAD
			var course=COURSE[n]
			if _skill(s,n):return "已经掌握这项技术"
			if _stat(s,course[3])<course[4]:return "先完成练习目标"
			if s.money<course[2]:return "星币不足"
			s.money=int(s.money)-course[2]
			d.skills=int(d.skills)|(1<<n)
			f.stat("eco_tech",1,5)
			msg="掌握了"+course[0]
		"deliver","book":
			if n>=3 or target!="":return BAD
			if int(d.done)&(1<<n):return "今日已经处理过这份订单"
			if action=="book" and d.book:return "先完成正在进行的预订"
			var q=order(f,int(s.day),n)
			if id!=str(q.coins):return "市价有变，请重新确认"
			if action=="book":
				d.book={"slot":n,"start":_stat(s,"harvest_"+q.crop),"day":int(s.day),"coins":roundi(q.coins*1.3)}
				msg="已接预订 · 请再收获一株"+f.items[q.crop].name
			else:
				var why=_pay(f,q.cost,q.coins)
				if why:return why
				msg="交付成功 · +%d 星币"%q.coins
			d.done=int(d.done)|(1<<n)
		"fulfil":
			if not d.book or target or id or n!=0:return BAD
			var b=d.book
			var q=order(f,int(b.day),int(b.slot))
			if _stat(s,"harvest_"+q.crop)<=b.start:return "请先收获一株"+f.items[q.crop].name
			var why=_pay(f,q.cost,b.coins)
			if why:return why
			d.book={}
			msg="完成预订 · +%d 星币"%b.coins
		_:return BAD
	d.rev=(int(d.rev)+1)%REV
	s.seasons=d
	return msg

var _tab=0
var _crop="pea"
var _season_page=-1
var _focus=""
var _center=Vector2i.ZERO
var _market=""
var _cards={}
var _seed_page=0
var _price_page=0

func reset():
	_seed_page=0
	_price_page=0
	_tab=0
	_crop="pea"
	_season_page=-1
	_focus=""
	_center=Vector2i.ZERO
	_market=""

const INK="493326"
const LEAF="216556"
const RUST="9d452a"
const BROWN="815037"
const SAND="fff2cd"
const Canvas=preload("res://src/seasons_ink.gd")
const Sheaves=preload("res://src/sheaves.gd")
const TABS=[["巡田","leaf"],["种植历","seed"],["行情","cart"],["农单","book"],["农技","flask"]]

func _go(a,what,value):
	match what:
		"tab":_tab=value
		"seed":
			_crop=value
			_tab=0
		"seed_page":
			_seed_page=value
			_crop=_season_ids(a.farm)[5*value]
		"price_page":
			_price_page=value
			_market=a.farm.crops.keys()[16*value]
		"calendar":
			_seed_page=0
			_season_page=value
			if int(a.farm.crops[_crop].season)!=value or _season_ids(a.farm).find(_crop)>=5:
				for id in a.farm.crops:
					if int(a.farm.crops[id].season)==value:
						_crop=id
						if id in MORE:break
		"choose":
			_crop=value
			_season_page=int(a.farm.crops[value].season)
			_seed_page=floori(_season_ids(a.farm).find(value)/5.)
			_tab=1
		"inspect":_focus=value
		"look":
			_center+=value
			_center.x=clampi(_center.x,-1000000,1000000)
			_center.y=clampi(_center.y,-1000000,1000000)
			_focus=_nearest(a.farm.s,_center,true)
		"next":
			var s=a.farm.s
			if value==1:_next_field(s)
			else:
				_focus=_nearest(s,Vector2i(roundi(s.player.x),roundi(s.player.z)),false)
				if _focus:_center=_point(_focus)
		"market":_market=value
	a.refresh(false)

func _command(a,action,id:="",key:="",amount:=0):
	return a.do.bind("seasons",args_for(a.farm.s,action,id,key,amount))

func _point(k):
	return Vector2i(k.get_slice(",",0).to_int(),k.get_slice(",",1).to_int())

func _visible(p,center):
	return Rect2i(center-Vector2i(3,2),Vector2i(8,5)).has_point(p)

func _next_field(s):
	# Cycle whole connected fields, even if an older save has interleaved
	# rows from two fields. Large contiguous farms can still pan by hand.
	var sites={}
	for k in s.plots:sites[_point(k)]=k
	if not sites:return
	var fields=[]
	var at=-1
	for start in sites.keys():
		if not sites.has(start):continue
		var n=fields.size()
		var area=Rect2i(start,Vector2i.ONE)
		var stack=[start]
		var keys=[]
		while stack:
			var pos=stack.pop_back()
			if not sites.has(pos):continue
			if sites[pos]==_focus:at=n
			keys.append(sites[pos])
			sites.erase(pos)
			area=area.expand(pos)
			for side in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.UP]:
				if sites.has(pos+side):stack.append(pos+side)
		fields.append([area.get_center(),keys])
	var field=fields[(at+1)%fields.size()]
	_center=field[0]
	_focus=field[1][0]
	for k in field[1]:
		if Vector2(_point(k)-_center).length_squared()<Vector2(_point(_focus)-_center).length_squared():_focus=k
	if not _visible(_point(_focus),_center):_center=_point(_focus)

func _nearest(s,center,visible_only):
	var best=""
	var dist=INF
	for key in s.plots:
		var p=_point(key)
		if visible_only and not _visible(p,center):continue
		var v=Vector2(p-center).length_squared()
		if v<dist:
			best=key
			dist=v
	return best

func _paper(ui,parent,bg:=SAND,pad:=13,gap:=7):
	return ui.v(ui.fill(ui.panel(parent,ui.frame(bg,"c49255",12,2,2,pad))),gap)

func _tag(ui,parent,text,col:=INK,sz:=17):
	return ui.label(parent,text,sz,col,true)

func _button(ui,parent,text,command,icon:="",kind:="plain",height:=46):
	var b=ui.fill(ui.btn(parent,text,command,icon,kind,0,height))
	b.add_theme_font_size_override("font_size",17)
	return b

func _short(n):
	if n>=100000000:return "%.1f亿"%(n/100000000.)
	if n>=100000:return "%.1f万"%(n/10000.)
	return str(int(n))

func _icon(parent,id,width):
	if not _cards.has(id):_cards[id]=Sheaves.new().icon(id)
	var node=TextureRect.new()
	node.texture=_cards[id]
	node.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.custom_minimum_size=Vector2.ONE*width
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

func _meter(holder,percent,color):
	var band=ProgressBar.new()
	band.custom_minimum_size=Vector2(54,12)
	band.min_value=0.
	band.max_value=100.
	band.value=percent
	band.show_percentage=false
	band.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	band.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for state in ["background","fill"]:
		var style=StyleBoxFlat.new()
		style.set_corner_radius_all(4)
		style.bg_color=Color("dfc693" if state=="background" else color)
		band.add_theme_stylebox_override(state,style)
	holder.add_child(band)

func _inspect(a,body):
	var ui=a.ui
	var f=a.farm
	var s=f.s
	if _focus and not s.plots.has(_focus):_focus=_nearest(s,_center,true)
	var row=ui.h(body,10)
	var map=ui.v(ui.panel(row,ui.frame("204e48","143731",13,2,2,10)),4)
	var top=ui.h(map,6)
	ui.sprite(top,f.weather(),24)
	var now=term(int(s.day))
	ui.label(top,"%s%d日 · %s · %s"%[MONTH[f.season()],1+(int(s.day)-1)%7,now[0],SKY[f.weather()]],17,"ffefbe")
	ui.space(top)
	ui.sprite(top,"energy",23)
	ui.label(top,"%d   "%s.energy,18,"d5edc2")
	ui.label(top,"蓝点湿土  ·  底纹肥力",16,"b6e7cc")
	var scene=Canvas.new()
	scene.start(f.season(),f.weather(),ui.reduced,"map")
	for k in s.plots:
		var species=s.plots[k].id
		if species and not _cards.has(species) and _visible(_point(k),_center):
			_cards[species]=Sheaves.new().icon(species)
	scene.inspect(s,_center,_focus,_cards,func(key):_go(a,"inspect",key))
	map.add_child(scene)
	var bar=ui.h(map,6)
	for v in [["←",Vector2i(-6,0)],["↑",Vector2i(0,-4)],["↓",Vector2i(0,4)],["→",Vector2i(6,0)]]:
		var b=ui.btn(bar,v[0],_go.bind(a,"look",v[1]),"","cream",50,44)
		b.add_theme_font_size_override("font_size",21)
	_button(ui,bar,"最近田块",_go.bind(a,"next",0),"map","gold",44)
	_button(ui,bar,"换片田",_go.bind(a,"next",1),"","plain",44)
	ui.center(ui.label(map,"今日%s生长 +15%%    /    点地块照护，点箭头移图"%now[1],16,"d1f0c2"))
	var col=_paper(ui,row,SAND,13,5)
	if not _focus:
		_tag(ui,col,"这片地上还没有田垄。",LEAF,22)
		_tag(ui,col,"在农庄里用铜锄开垦松软的地面，回来就能在图上照护新田。也可以点「最近田块」回到身边。")
		_button(ui,col,"返回农庄",a.close,"hoe","green")
		return
	var p=s.plots[_focus]
	var l=p.get("loam",SOIL)
	var id=p.id if p.id else _crop
	var key="%d/"%int(s.planet)+_focus
	var head=ui.h(col,6)
	_icon(head,id,67)
	var note=ui.fill(ui.v(head,1))
	var name=f.items[id].name if p.id else "空田"
	var line_id=int(p.get("cultivar",-1)) if p.id else Garden.chosen(s,id)
	if p.id and line_id>=0:name+=" · "+Catalog.NAMES[id][line_id]
	var info="已成熟" if p.growth>=1. else ("生长 %d%%"%floori(p.growth*100) if p.id else "待播种")
	_tag(ui,note,"%s  ·  %s"%[name,info],LEAF,21)
	var prev=f.crops[l.last].name if l.last else "无"
	_tag(ui,note,"地块 %s     上茬 %s"%[_focus,prev],BROWN,16)
	var nutrients=ui.h(col,8)
	ui.label(nutrients,"肥力 %d"%l.rich,17,INK)
	_meter(nutrients,l.rich,"278763" if l.rich>=30 else "c96b3d")
	ui.label(nutrients,"已覆草" if l.straw else "未覆草",16,LEAF if l.straw else BROWN)
	ui.label(nutrients,"已授粉" if l.bee else "未授粉",16,LEAF if l.bee else BROWN)
	var hint="肥力达到 80，手收多 1 份。"
	if rotating(l,id):hint="轮作加速 20%，收获后养地。"
	elif l.run>=2:hint="连作减速 15%，换种别组作物恢复。"
	if p.id:
		var boost=roundi((rate(f,p,f.weather())-1.)*100.)
		var extra=int(l.rich>=80)+int(l.bee)+int(rotating(l,id) and _skill(s,1))
		if l.bee and Lights.active(s,4):extra+=2
		if line_id>=0:
			var boost_active=Garden._in_window(f,p,f.weather())
			if line_id==1:extra+=2+int(boost_active)
			hint="手收留果 ×%d · %s加成%s"%[1+int(boost_active)+int(line_id==2),Garden.CONDITIONS[Garden.window(id,line_id)],"生效" if boost_active else "未生效"]
		var count=int(f.crops[id]["yield"])+int(p.genes[0]>0)+extra
		_tag(ui,col,"手收 %d 份  ·  田间速度 %+d%%  ·  %s"%[count,boost,"湿润" if p.wet else "干燥"],INK)
	elif line_id>=0:_tag(ui,col,"待播 %s · %s · 余 %s 粒"%[f.items[id].name,Catalog.NAMES[id][line_id],_short(Garden.entry(s,id,line_id).seeds)])
	else:_tag(ui,col,"待播 %s  ·  %s组  ·  余 %s 粒"%[f.items[id].name,GROUP[id],_short(s.inv.get("seed_"+id,0)+s.strains[id].size())])
	_tag(ui,col,hint,LEAF,17)
	var controls=ui.h(col,6)
	if p.id:
		if p.growth>=1.:
			_button(ui,controls,"收获",_command(a,"reap",id,key),"hand","green").disabled=s.energy<1
		else:
			var dry=f._needs_water(p)
			_button(ui,controls,"浇水" if dry else "已浇水",_command(a,"water",id,key),"can","sky").disabled=not dry or s.energy<1
		_button(ui,controls,"查看种历",_go.bind(a,"choose",id),"seed","plain")
	else:
		_button(ui,controls,"播下"+f.items[id].name,_command(a,"sow",id,key),id,"green").disabled=s.energy<1 or (not s.inv.get("seed_"+id,0) and not s.strains[id] and line_id<0)
		_button(ui,controls,"换种",_go.bind(a,"choose",id),"seed","gold")
	var around=_near(s,_focus,id)
	var line=ui.h(col)
	ui.label(line,"周围九格  ·  一次照护",18,RUST)
	ui.space(line)
	ui.label(line,"混种 %d 种"%around[0] if p.id else "含中心地块",16,BROWN)
	for kind in CARE:
		var row2=ui.h(col,6)
		var c=CARE[kind]
		var price=_cost(s,kind)
		var cells=patch(s,_focus,kind)
		var cost=(f.items[c[1]].name+" ×%d"%price) if c[1] else "%d 星币"%price
		var effect=c[3]
		if kind=="feed" and _skill(s,0):effect="肥力 +50"
		if kind=="mulch":effect="生长 +15%" if not _skill(s,3) else "加速并保湿"
		_tag(ui,row2,cost+"  ·  "+effect,BROWN,16)
		var cash=s.inv.get(c[1],0) if c[1] else s.money
		var b=ui.btn(row2,"%s %d 格"%[c[0],cells.size()],_command(a,"tend",kind,key,cells.size()),c[1] if c[1] else "sunflower","gold" if cash>=price and cells else "cream",139,43)
		b.disabled=cash<price or not cells
	var bee_hint="混种三种作物，靠近开花蜜源可授粉。"
	if l.bee:bee_hint="生长 +10%，手收多 3 份（蜂灯）。" if Lights.active(s,4) else "蜜蜂来过了！生长 +10%，手收多 1 份。"
	elif p.id and around[1]:bee_hint="附近有开花蜜源，试着增加混种。"
	_tag(ui,col,bee_hint,LEAF,16)
	var foot=_paper(ui,body,"f8e6b8",13,4)
	_tag(ui,foot,"养地窍门  ·  豆类收完肥力 +20，换组轮作 +6。其他作物首茬消耗 8，连作消耗 17。肥力低于 30 会减速 20%，达到 80 提速 15%。",BROWN,16)
	_tag(ui,foot,"授粉  ·  蓝亚麻、向日葵、荞麦等花田作物是蜜源。九格内混种三种作物，目标作物和旁边的异种蜜源都长到三分之一后，晴天或多云可自然授粉。授粉提速 10%，手收多 1 份。升级花房的摇蜜机后只需混种两种。",BROWN,16)
	_tag(ui,foot,"生长  ·  田间速度单列农技、天气与土壤影响。浇水、基因、当季加速另计。离开菜单让时间流动，或去农舍休息，醒来即可收获。",BROWN,16)

func _season_ids(f):
	var ids=[]
	for id in f.crops:
		if f.crops[id].season==_season_page:ids.append(id)
	return ids

func _turn_page(a,col,action,index,pages):
	var ui=a.ui
	var bar=ui.h(col,8)
	_button(ui,bar,"上页",_go.bind(a,action,posmod(index-1,pages)),"","cream",42)
	ui.label(bar,"%d / %d"%[index+1,pages],17,LEAF)
	_button(ui,bar,"下页",_go.bind(a,action,posmod(index+1,pages)),"","cream",42)

func _calendar(a,body):
	var f=a.farm
	var ui=a.ui
	var s=f.s
	var row=ui.h(body,10)
	var left=_paper(ui,row,SAND,11,4)
	var bar=ui.h(left,5)
	for i in 4:
		var label=MONTH[i]+("·今" if i==f.season() else "季")
		var b=ui.btn(bar,label,_go.bind(a,"calendar",i),"","green" if i==_season_page else "plain",84,46)
		ui.fill(b)
	_tag(ui,left,"适种季加速 25%  ·  其他季节也能播种",BROWN)
	var seeds=_season_ids(f)
	for id in seeds.slice(_seed_page*5,_seed_page*5+5):
		var c=f.crops[id]
		var line=ui.h(left,6)
		_icon(line,id,47)
		var label=ui.fill(ui.v(line,0))
		_tag(ui,label,c.name+"  ·  "+GROUP[id],LEAF if id==_crop else INK,17)
		_tag(ui,label,"%d 秒   ·   产量 %d"%[c.seconds,c["yield"]],BROWN,16)
		var state="选中" if _crop==id else "查看"
		ui.btn(line,state,_go.bind(a,"choose",id),"","green" if _crop==id else "cream",86,44)
	_turn_page(a,left,"seed_page",_seed_page,ceili(seeds.size()/5.))
	var right=_paper(ui,row,SAND,11,4)
	var art=Canvas.new()
	art.start(int(f.crops[_crop].season),FAVOR.get(_crop,"sun"),ui.reduced,"seed")
	if not _cards.has(_crop):_cards[_crop]=Sheaves.new().icon(_crop)
	art.herbs([_cards[_crop]],1)
	right.add_child(art)
	var head=ui.h(right,5)
	_icon(head,_crop,53)
	var info=ui.fill(ui.v(head,3))
	var title=f.crops[_crop].name+"  ·  "+GROUP[_crop]
	_tag(ui,info,title,LEAF,22)
	_tag(ui,info,"%s季适种   ·   %s"%[MONTH[int(f.crops[_crop].season)],"已经收录" if s.stats.get("harvest_"+_crop,0) else "尚未收获"],BROWN)
	var note="与其他作物组轮作，生长加速 20%。"
	if _crop in FORAGE:note="蜜源作物，混种后能吸引蜜蜂为邻田授粉。"
	if GROUP[_crop]=="豆类":note="豆类能养地，收获后这块田的肥力增加 20。"
	if FAVOR.has(_crop):note+="遇到%s再加速 20%%。"%SKY[FAVOR[_crop]]
	_tag(ui,right,note,INK,17)
	var seed="seed_"+_crop
	_tag(ui,right,"普通种 %s 粒   ·   优选种 %d 粒   ·   种价 %d"%[_short(s.inv.get(seed,0)),s.strains[_crop].size(),f.price(seed,true)],LEAF)
	var order_row=ui.h(right,6)
	for n in [1,5]:
		var cost=n*f.price(seed,true)
		var b=_button(ui,order_row,"买 %d 粒 · %d"%[n,cost],a.do.bind("trade",[seed,n,1]),"coin","gold")
		b.disabled=cost>s.money
	_button(ui,right,"回到巡田，准备播种",_go.bind(a,"seed",_crop),"hoe","green",44)
	var collected=0
	for id in f.crops:collected+=int(s.stats.get("harvest_"+id,0)>0)
	_tag(ui,right,"收集进度  ·  作物 %d / %d"%[collected,f.crops.size()],BROWN,16)
	var days=ui.h(body,6)
	var offset=posmod(_season_page-f.season(),4)*7
	var first=int(s.day)-(int(s.day)-1)%7+offset
	for day in range(first,first+7):
		var sky=outlook(day)
		var badge=term(day)
		var now=day==s.day
		var box=_paper(ui,days,"e1efbd" if now else "fff0ca",6,2)
		var date=ui.h(box,4)
		ui.space(date)
		ui.sprite(date,sky,22)
		ui.label(date,("今天" if now else "%d日"%(1+(day-1)%7))+" "+badge[0],16,LEAF if now else INK)
		ui.space(date)
		box.set_meta("tip",SKY[sky]+" · "+badge[0])
		ui.center(ui.label(box,badge[1]+" +15%",16,LEAF))

func _prices(a,body):
	var f=a.farm
	var s=f.s
	var ui=a.ui
	var slot=floori(s.hour/6.)
	var row=ui.h(body,11)
	var book=_paper(ui,row,SAND,11)
	var head=ui.h(book,6)
	ui.sprite(head,"leaf",28)
	ui.label(head,"谷地收购价",21,LEAF)
	ui.space(head)
	for id in f.crops:
		if f.hot(id):
			_tag(ui,head,"热卖  "+f.items[id].name,RUST)
			break
	var grid=ui.grid(book,4)
	for id in f.crops.keys().slice(_price_page*16,_price_page*16+16):
		var price=f.price(id)
		var b=_button(ui,grid,str(price),_go.bind(a,"market",id),id,"green" if _market==id else ("gold" if f.hot(id) else "cream"),54)
		b.custom_minimum_size.x=87
		b.set_meta("tip",f.items[id].name+"  ·  收购 %d 星币"%price)
	_turn_page(a,book,"price_page",_price_page,ceili(f.crops.size()/16.))
	var note="适种季加价 9%，新作物遇到偏好天气再加 6%。"
	if Lights.active(s,3):note="点亮夜市后，夜市和晚市的报价提高 20%。"
	_tag(ui,book,"每日四场，每六小时换价。"+note,BROWN,16)
	var col=_paper(ui,row)
	var line=ui.h(col,5)
	_icon(line,_market,52)
	_tag(ui,line,f.items[_market].name+"  ·  %s %d 时"%[["夜市","早市","午市","晚市"][slot],int(s.hour)],LEAF,19)
	ui.label(line,"%d 星币"%f.price(_market),20,RUST)
	var graph=Canvas.new()
	graph.start(f.season(),f.weather(),ui.reduced,"price")
	var values=[]
	for i in 4:values.append(_price(f,_market,i))
	graph.forecast(values,slot)
	col.add_child(graph)
	var ledger_now=ledger(s)
	var sold_count=int(ledger_now.sold.get(_market,0))
	_tag(ui,col,"今日供货 %d%s 件  ·  按当前供货量估算四场报价"%[sold_count,"+" if sold_count==60 else ""],BROWN,16)
	_tag(ui,col,"一次成交按当前价，后续报价随供货下调，次日重置。精品收购价是普通的 3 倍。",BROWN,16)
	for id in [_market,"rare_"+_market]:
		var bar=ui.h(col,7)
		var n=int(s.inv.get(id,0))
		var amount=mini(n,99999)
		var label="精品" if id!=_market else "普通"
		_tag(ui,bar,"%s ×%s"%[label,_short(n)],LEAF,17)
		ui.btn(bar,"卖 1 件",a.do.bind("trade",[id,1,0]),"","cream",86,44).disabled=n<1
		var verb="全售" if amount==n else "售 99999 件"
		var all=ui.btn(bar,verb+" · "+_short(amount*f.price(id)),a.do.bind("trade",[id,amount,0]),"","green",144,44)
		all.disabled=n<1

func _goods(ui,col,f,q):
	for id in q.cost:
		var line=ui.h(col,5)
		ui.sprite(line,id,27)
		_tag(ui,line,f.items[id].name,INK,17)
		var n=f.s.inv.get(id,0)
		ui.label(line,"%s / %d"%[_short(n),q.cost[id]],16,LEAF if n>=q.cost[id] else RUST)

func _orders(a,body):
	var ui=a.ui
	var f=a.farm
	var s=f.s
	var d=ledger(s)
	var receipt=_paper(ui,body,"ffebbc",12,3)
	if d.book:
		var b=d.book
		var q=order(f,int(b.day),int(b.slot))
		var line=ui.h(receipt)
		var fresh=_stat(s,"harvest_"+q.crop)>b.start
		var desc=ui.fill(ui.v(line,2))
		_tag(ui,desc,"预订  ·  %s   /   含今日还剩 %d 天"%[q.name,3+int(b.day)-int(s.day)],LEAF,19)
		var list=[]
		for id in q.cost:list.append(f.items[id].name+" ×%d"%q.cost[id])
		var msg="已收获新鲜"+f.items[q.crop].name if fresh else "需再收获一株"+f.items[q.crop].name
		_tag(ui,desc,"  ·  ".join(list)+"    "+msg,BROWN,16)
		var need=_lack(f,q.cost)
		ui.btn(line,need if need else "交付预订 · %d"%b.coins,_command(a,"fulfil"),"coin","green",176,48).disabled=not fresh or not need.is_empty()
	else:
		_tag(ui,receipt,"现货直接交，或接下预订锁定加价 30% 的酬金。",LEAF,18)
		_tag(ui,receipt,"预订后再收获一株主料，三天内交齐货物。只可持有一单，逾期自动取消，不扣星币。",BROWN,16)
	var row=ui.h(body,10)
	for i in 3:
		var q=order(f,int(s.day),i)
		var done=(int(d.done)&(1<<i))!=0
		var col=_paper(ui,row,SAND,11,5)
		var scene=Canvas.new()
		scene.start(f.season(),["sun","cloud",f.weather()][i],ui.reduced,"letter")
		var images=[]
		for id in q.cost:
			if id in f.crops and not _cards.has(id):_cards[id]=Sheaves.new().icon(id)
			if _cards.has(id):images.append(_cards[id])
		scene.herbs(images,i)
		col.add_child(scene)
		_tag(ui,col,q.name,LEAF,20)
		_tag(ui,col,q.story,BROWN,16)
		_goods(ui,col,f,q)
		var space=Control.new()
		space.size_flags_vertical=Control.SIZE_EXPAND_FILL
		col.add_child(space)
		var command=_command(a,"deliver",str(q.coins),"",i)
		_button(ui,col,"已处理" if done else "现交  ·  %d 星币"%q.coins,command,"coin","green",43).disabled=done or not _lack(f,q.cost).is_empty()
		var label="预订  ·  %d 星币"%roundi(q.coins*1.3)
		_button(ui,col,label,_command(a,"book",str(q.coins),"",i),q.crop,"gold",43).disabled=done or not d.book.is_empty()

func _courses(a,body):
	var ui=a.ui
	var s=a.farm.s
	var grid=ui.grid(body,2)
	for i in COURSE.size():
		var q=COURSE[i]
		var ok=_skill(s,i)
		var col=_paper(ui,grid,"e9ecc1" if ok else SAND,12,6)
		var row=ui.h(col,6)
		ui.sprite(row,q[1],36)
		_tag(ui,row,q[0],LEAF,20)
		var count=mini(q[4],_stat(s,q[3]))
		var label="已掌握" if ok else "研习 · %d"%q[2]
		var b=ui.btn(row,label,_command(a,"learn","","",i),"check" if ok else "coin","green" if ok else "gold",132,44)
		b.disabled=ok or s.money<q[2] or count<q[4]
		_tag(ui,col,q[6],INK,17)
		var progress=ui.h(col,8)
		ui.label(progress,"%s  %d / %d"%[q[5],count,q[4]],16,BROWN)
		_meter(progress,100.*count/q[4],"329270")
	var message="练习目标从农庄开局累计。学成的农技跟随农庄，在其他星球也能使用。"
	if s.stats.get("neighbor_ecology",0):message+=" 邻里共建使所有作物额外提速 10%。"
	_tag(ui,body,message,BROWN,16)

func render(a,_page,body):
	var ui=a.ui
	var f=a.farm
	var s=f.s
	if _season_page<0:
		_season_page=f.season()
		_crop=["pea","sunflower","soy","radish"][_season_page]
		_focus=_nearest(s,Vector2i(roundi(s.player.x),roundi(s.player.z)),false)
		if _focus:
			_center=_point(_focus)
			if _focus=="-2,1":_center=Vector2i(-4,1)
			elif _focus=="2,1":_center=Vector2i(3,1)
		for id in f.crops:
			if f.hot(id):
				_market=id
				_price_page=floori(f.crops.keys().find(id)/16.)
	if not _market:_market=_crop
	var tabs=ui.h(body,7)
	for i in TABS.size():
		var tab=TABS[i]
		_button(ui,tabs,tab[0],_go.bind(a,"tab",i),tab[1],"green" if _tab==i else "cream",46)
	match _tab:
		0:_inspect(a,body)
		1:_calendar(a,body)
		2:_prices(a,body)
		3:_orders(a,body)
		4:_courses(a,body)
