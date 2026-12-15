extends "res://src/decor_book.gd"
## A living, shared garden. Crown artisans visit only after the surrounding
## flowers bloom. Store creation timestamps so no per-cell timer runs each tick.
const World=preload("res://src/world.gd")
const CAP=512
const LIMIT=999940
const MAX=9007199254740991
const BONUS=[
	"wheat","bread","juice","wool","gear","seed_pea","sunflower","cotton",
	"wood","sand","fish","glass","plank","trout","rice","melon",
	"berry","potato","egg","carrot","corn","seed_buckwheat","kale","brick",
	"grape","beet","tomato","flax","milk","grass","seed_pepper","pumpkin",
	"seed_berry","soy","stone","coal","copper","ore","radish","pea"
]
# The flower boat rotates through the entire nursery before repeating.
# 73 and 160 are coprime, so all 160 designs get an opportunity.
const LETTERS=["made_brass","made_valve","made_silk","made_dye","made_varnish","made_rivet","made_porcelain","made_gem","made_paper"]
const EMPTY={"rev":0,"maps":{},"book":{},"stamps":0,"sent":0}
static func state(s):return s.get("decor",EMPTY)
static func cells(s):return state(s).maps.get(str(int(s.planet)),{})
static func busy(s,x,z):
	return s.has("decor") and cells(s).has(World.key(x,z))
static func _integer(n,m=MAX):
	return (n is int or n is float) and n>=0 and n<=m and int(n)==n
static func point(k:String):return Vector2i(int(k.get_slice(",",0)),int(k.get_slice(",",1)))
static func _site(k):
	if not k is String or k.length()>16 or k.count(",")!=1:return false
	if not k.get_slice(",",0).is_valid_int() or not k.get_slice(",",1).is_valid_int():return false
	var p=point(k)
	return abs(p.x)<=LIMIT and abs(p.y)<=LIMIT and k==World.key(p.x,p.y)
static func valid(s):
	if not s.has("decor"):return true
	var d=s.decor
	if not d is Dictionary or d.size()!=EMPTY.size() or not _integer(d.get("rev"),999999):return false
	if not d.get("maps") is Dictionary or d.maps.size()>3:return false
	if not d.get("book") is Dictionary or d.book.size()>TOTAL:return false
	if not _integer(d.get("stamps")) or not _integer(d.get("sent"),s.day):return false
	for key in d.book:
		if not key is String or key.length()>4 or not key.is_valid_int() or str(int(key))!=key:return false
		if not _integer(int(key),TOTAL-1) or not _integer(d.book[key],1):return false
	for planet in d.maps:
		var map=d.maps[planet]
		if not planet in ["0","1","2"] or not map is Dictionary or map.size()>CAP:return false
		for k in map:
			if not _site(k):return false
			var c=map[k]
			if not c is Dictionary or c.size()!=6:return false
			if not _integer(c.get("id"),TOTAL-1) or not d.book.has(str(int(c.id))) or not _integer(c.get("dir"),3):return false
			if not _integer(c.get("day"),s.day) or c.day<1 or not _integer(c.get("picked"),s.day):return false
			if not _integer(c.get("t"),1440) or not c.get("care") is bool:return false
			if not flower(c.id) and c.care:return false
	return true

static func minute(s):return int(s.hour*60)
static func period(s,id):
	var stature=HEIGHT[family(id)][num(id)]
	return (12+stature/4)*(1 if int((s.day-1)/7)%4==season_for(id) else 2)

static func remaining(s,c):
	if c.day<s.day or c.care:return 0
	return maxi(0,period(s,c.id)-(minute(s)-int(c.t)))

static func mature(s,c):return remaining(s,c)==0

static func bouquet(s,p,c):
	# Compact square neighbourhood, including diagonal beds.
	var map=cells(s)
	var types={}
	var special=false
	var r=distance(c.id)
	for x in range(p.x-r,p.x+r+1):
		for z in range(p.y-r,p.y+r+1):
			var other=map.get(World.key(x,z))
			if not other or not flower(other.id) or not mature(s,other):continue
			types[other.id]=true
			if family(other.id)==partner(c.id):special=true
	return [types.size(),special]

static func album(s):
	var left=0
	var right=0
	for id in state(s).book:
		if flower(int(id)):right+=1
		else:left+=1
	return [left,right]

static func site(s,p):
	if abs(p.x)>LIMIT or abs(p.y)>LIMIT:return "请回到地图边界内"
	var k=World.key(p.x,p.y)
	if cells(s).has(k):return "已经布置过，点它查看"
	if World.protected_tile(s,p.x,p.y) or World.water(s,p.x,p.y):return "请在岸上空地营造"
	if s.plots.has(k) or s.machines.has(k) or s.props.has(k):return "请避开农田和设备"
	if World.feature(s,p.x,p.y)!="":return "请另选一处空地"
	if s.get("works",{}).get("maps",{}).get(str(int(s.planet)),{}).get("cells",{}).has(k):return "请避开大地机械"
	if cells(s).size()>=CAP:return "本星花园已满，请先收起其他设计"
	return ""

static func affordable(s,id):
	if s.money<cost(id):return false
	var recipe=requirement(id)
	for item in recipe:
		if s.inv.get(item,0)<recipe[item]:return false
	return true

static func commission(s):return BUILDINGS+((int(s.day)-1)%FLOWERS*73+20)%FLOWERS
static func workshop(s):return LETTERS[(int(s.day)-1)%LETTERS.size()]

static func requested_site(s,pressed):
	var desired=commission(s)
	var local=cells(s)
	for k in local:
		var c=local[k]
		if c.id==desired and (not pressed or c.picked==s.day):return k
	return ""

static func _enter(s):
	if not s.has("decor"):s.decor=EMPTY.duplicate(true)
	s.decor.rev=(int(s.decor.rev)+1)%1000000
	var world=str(int(s.planet))
	if not s.decor.maps.has(world):s.decor.maps[world]={}
	return s.decor.maps[world]

static func _give(f,id,count):
	f.s.inv[id]=mini(MAX,int(f.s.inv.get(id,0))+count)

static func _stamp(s,count):
	s.decor.stamps=mini(MAX,int(s.decor.stamps)+count)

static func harvest(f,p,c):
	var s=f.s
	var id=int(c.id)
	if c.picked==s.day:return "今天已领过，明早再来"
	var outcome=""
	if flower(id):
		if not mature(s,c):return "还在长叶，试试浇水"
		var n=1+int(season_for(id)==f.season())
		_enter(s)
		_stamp(s,n)
		f.stat("floral_press",1,1)
		outcome=title(id)+" · 压花票 +%d"%n
	else:
		var b=bouquet(s,p,c)
		if b[0]==0:return "周围 %d 格内需要开花的植物"%distance(id)
		var order=produce(id)
		var extra=BONUS[form(id)]
		var count=1+int(b[0]>=3 and season_for(id)==f.season())
		_enter(s)
		_give(f,order,count)
		outcome="匠人回礼 · %s ×%d"%[f.items[order].name,count]
		if b[1]:
			_give(f,extra,1)
			outcome+="  "+f.items[extra].name+" ×1"
		f.stat("garden_visit",1,1)
	c.picked=int(s.day)
	s.decor.book[str(id)]=1
	return outcome

static func execute(f,args):
	# [operation, design, x, z, direction, active farm, revision, day]
	if not args is Array or args.size()!=8 or not args[0] is String:return "营造指令无效"
	for i in range(1,8):
		var v=args[i]
		if not (v is int or v is float) or abs(v)>1100000 or not is_finite(v) or v!=int(v):return "营造参数无效"
	var s=f.s
	if args[5]!=s.planet or args[6]!=state(s).rev or args[7]!=int(s.day)%1000000:return "花园已变化，请重新选择"
	if not _integer(args[1],TOTAL-1) or not _integer(args[4],3):return "这份图样已失效"
	var id=int(args[1])
	var p=Vector2i(args[2],args[3])
	var dir=int(args[4])
	var k=World.key(p.x,p.y)
	var c=cells(s).get(k)
	var op=args[0]
	if op=="mail":
		var d=state(s)
		if d.sent==s.day:return "花船明早再来"
		if d.stamps<5:return "还需要 %d 张压花票"%(5-int(d.stamps))
		_enter(s)
		d.sent=s.day
		d.stamps-=5
		var prize=produce((int(s.day)+6)%CROWNS)
		_give(f,prize,2)
		s.money=mini(MAX,int(s.money)+40)
		f.stat("floral_mail",1,3)
		var note="花船来信 · 40 星币  "+f.items[prize].name+" ×2"
		if requested_site(s,true):
			var gift=workshop(s)
			_give(f,gift,1)
			f.stat("floral_special",1,2)
			note+="  "+f.items[gift].name+" ×1"
		return note
	if op=="put":
		var fail=site(s,p)
		if fail:return fail
		if not flower(id) and roundi(s.player.x)==p.x and roundi(s.player.z)==p.y:return "请避开农庄主"
		if not affordable(s,id):return "星币或材料不足"
		var map=_enter(s)
		s.money-=cost(id)
		var recipe=requirement(id)
		for item in recipe:f._gain(item,-recipe[item])
		map[k]={"id":id,"dir":dir,"day":int(s.day),"t":minute(s),"care":false,"picked":0}
		if not s.decor.book.has(str(id)):s.decor.book[str(id)]=0
		f.stat("garden_plant" if flower(id) else "garden_build",1,0)
		return ("种下了" if flower(id) else "建成了")+title(id)
	if not c or c.id!=id:return "请选择花园中的目标"
	match op:
		"pick":return harvest(f,p,c)
		"water":
			if not flower(id) or mature(s,c):return "无需再浇水"
			if s.energy<1:return "请先恢复体力"
			_enter(s)
			s.energy-=1
			c.care=true
			return title(id)+"已盛放，点采集制作压花票"
		"rotate":
			_enter(s)
			c.dir=(int(c.dir)+1)%4
			return "调整了朝向"
		"erase":
			_enter(s).erase(k)
			var amount=cost(id)/2
			s.money=mini(MAX,int(s.money)+amount)
			var recipe=requirement(id)
			for item in recipe:_give(f,item,recipe[item])
			return "返还材料与 %d 星币"%amount
	return "没有这项营造操作"

static func tick(f):
	# Water-gardens irrigate an adjacent dry crop at each rest pulse.
	var s=f.s
	if not s.has("decor") or int(s.rest_ticks)!=0 or not cells(s):return
	var local=cells(s)
	var count=0
	for k in local:
		var c=local[k]
		if not flower(c.id) or family(c.id)!=5 or not mature(s,c):continue
		var p=point(k)
		for delta in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
			var q=p+delta
			var key=World.key(q.x,q.y)
			var field=s.plots.get(key)
			if field and f._needs_water(field):
				field.wet=80.
				f.dirty.emit(key)
				count+=1
				break
		if count>=8:break
