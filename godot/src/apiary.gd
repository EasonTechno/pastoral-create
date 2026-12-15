extends RefCounted
## Perennial glasshouse. A preview is a copy, never a save mutation. The host
## advances all beds up to the command day before it changes a single plant.
const REV_MOD = 1100001
const LIMIT = 9007199254740991
const SEASONS = ["春","夏","秋","冬"]
const HONEY = ["桃花蜜","柑橘蜜","枫糖蜜","雪松蜜"]
const BOTTLES = ["ed7b68","f9b32d","d9652e","8e92dd"]
const SEASON_INK = ["ae4052","9d5c13","ab4a21","555998"]
const TRAITS = ["原种","早花","蜜腺","重瓣","长春","星晕"]
const EFFECTS = ["保留亲本的花色","提前一天开放","每日多产一滴蜜","采下多得一枝花","四季都算当季","每天多一滴蜜，采花多一枝"]
# Name, favourite season, corolla shape, rays, sunlight, petal, fold, parents.
# Each named pair is symmetric. Unlisted pairs keep the seed parent's species.
const FLOWERS = [
	["桃心雏菊",0,0,9,"fff8c2","ff98ab","c63d5b",-1,-1],
	["晴日金盏",1,1,12,"fff5a1","ffbc29","d8661b",-1,-1],
	["蓝鸢尾",0,3,6,"ece7ff","8f8ef7","5943ba",-1,-1],
	["糖霜百合",3,2,6,"ffffe9","d9faff","79b9bb",-1,-1],
	["红茶蔷薇",2,4,7,"ffd09f","f64d57","a42442",-1,-1],
	["薄荷铃",1,5,5,"faffab","66dfa2","14817a",-1,-1],
	["杏子绒球",0,4,8,"fff3b5","ffad70","ee5364",0,1],
	["蝶影",0,3,5,"ffdcea","ca99f5","8744ba",0,2],
	["落日花火",2,1,9,"ffe48c","fb7028","be2c20",1,4],
	["月光风铃",3,5,5,"fdfaff","86c6ff","675bde",2,3],
	["覆莓千层",3,4,6,"fff0c6","ff7da9","b83267",3,4],
	["青柠星",1,2,8,"ffffd6","cfec61","589836",1,5],
	["绣球雪",3,0,12,"ffffee","e3e4ff","afa2dd",0,3],
	["深海鸢尾",1,3,6,"b8fffc","24cadd","235dc6",2,5],
	["石榴灯",2,5,6,"ffd06e","ff627f","be2f4a",4,5],
	["赤焰秋菊",2,0,12,"ffdaad","eb4443","a62549",0,4],
	["香槟晨星",0,2,9,"fffbdb","ffe587","f1798e",6,7],
	["暮色流霞",2,3,8,"ffc98b","d45b86","542c9e",8,9],
	["玫瑰冰沙",0,4,9,"fff5e4","fe77b1","b63994",10,12],
	["琉璃海",1,1,10,"e8ff9a","51dabe","2272b0",11,13],
	["绯红锦缎",2,4,8,"ffbd6e","f14753","9d225a",14,15],
	["极地银铃",3,5,6,"ffffca","b7e4fa","9384e3",9,12],
	["日轮金冠",1,1,14,"fffcc4","ffd84d","fb7635",16,20],
	["星夜花环",3,2,10,"f4ffff","a08ffd","42439c",17,21]
]
const SOURCE = [["",0],["",0],["wheat",3],["carrot",2],["berry",2],["tomato",2]]
const TIER = ["原生","园艺","珍稀","传说"]
const FEES = [5,9,15,24]
const VALUES = [12,20,32,48]
const DAYS = [1,2,3,3]
const KEYS = ["wing","hive","lamp"]
const UPGRADES = {
	"wing":["温室花架","wood",["四个花床","八个花床","十二个花床"],
		[[3,125,{"wood":8,"stone":4}],[10,470,{"plank":10,"glass":4,"iron":4}]]],
	"hive":["摇蜜机","gear",["6 滴一瓶，上限 12 滴","5 滴一瓶，上限 20 滴","4 滴一瓶，上限 32 滴"],
		[[4,155,{"plank":6,"copper":3}],[12,590,{"gear":4,"crystal":2,"glass":3}]]],
	"lamp":["育花灯","lamp",["可培育园艺花","可培育珍稀花","解锁传说花与星晕"],
		[[8,270,{"glass":3,"coal":4,"iron":3}],[14,830,{"plate":3,"chip":1,"crystal":3}]]]
}
const INK = "4a3127"
const GREEN = "21665a"
const LIGHT = "fff4cd"
const RUST = "a54431"
const BRONZE = "93521c"
const BODY = "fff1cd"

var _tab = 0
var _bed = 0
var _first = 0
var _second = 1
var _seed = 0
var _gene = 0
var _pick = -1
var _result = {}

func reset():
	_tab=0
	_bed=0
	_first=0
	_second=1
	_seed=0
	_gene=0
	_pick=-1
	_result={}

static func _tier(i:int)->int:
	return 0 if i<6 else (1 if i<16 else (2 if i<22 else 3))

static func _season(day:int)->int:
	return floori((day-1)/7.)%4

static func _number(x:Variant,lo:int,hi:int)->bool:
	return (x is int or x is float) and is_finite(x) and x>=lo and x<=hi and int(x)==x

static func _mask(n:int)->int:
	return 1<<n

static func _count(k)->int:
	var count=0
	for mask in k.book:
		if mask:count+=1
	return count

static func _size(k)->int:
	return 4+4*int(k.wing)

static func _capacity(k)->int:
	return [12,20,32][int(k.hive)]

static func _ratio(k)->int:
	return 6-int(k.hive)

static func _fresh(day:int)->Dictionary:
	var k={"day":day,"rev":0,"beds":[],"book":[],"cuts":[],
		"nectar":[6,0,0,0],"jars":[0,0,0,0],"wing":0,"hive":0,"lamp":0,"last":0,"jobs":0}
	for slot in 12:k.beds.append([slot,0,day] if slot<2 else [])
	for i in FLOWERS.size():
		k.book.append(1 if i<2 else 0)
		k.cuts.append(0)
	return k

static func valid(s:Dictionary)->bool:
	if not s.has("apiary"):return true
	var k=s.apiary
	if not k is Dictionary or k.size()!=12 or not _number(s.get("day"),1,LIMIT):return false
	if not _number(k.get("day"),1,int(s.day)) or not _number(k.get("rev"),1,1100000):return false
	if not _number(k.get("last"),0,int(k.day)) or not _number(k.get("jobs"),0,int(k.last)):return false
	if (k.last==0)!=(k.jobs==0):return false
	for key in KEYS:
		if not _number(k.get(key),0,2):return false
	for key in ["book","cuts","beds","nectar","jars"]:
		var capacity=12 if key=="beds" else (FLOWERS.size() if key in ["book","cuts"] else 4)
		if not k.get(key) is Array or k[key].size()!=capacity:return false
	for i in FLOWERS.size():
		var bits=k.book[i]
		if not _number(bits,0,63) or not _number(k.cuts[i],0,LIMIT):return false
		if not bits:
			if i<2 or k.cuts[i]>0:return false
			continue
		if (int(bits)&1)==0 or ((int(bits)&32)!=0 and k.lamp<2):return false
		if _tier(i)>int(k.lamp)+1:return false
		if i>=6 and (not k.book[FLOWERS[i][7]] or not k.book[FLOWERS[i][8]]):return false
	for key in KEYS:
		if k[key]>0 and _count(k)<UPGRADES[key][3][int(k[key])-1][0]:return false
	for i in 4:
		if not _number(k.nectar[i],0,_capacity(k)) or not _number(k.jars[i],0,LIMIT):return false
	for i in 12:
		var b=k.beds[i]
		if not b is Array:return false
		if b.is_empty():continue
		if b.size()!=3 or i>=_size(k):return false
		if not _number(b[0],0,FLOWERS.size()-1) or not _number(b[1],0,5) or not _number(b[2],1,int(k.day)+3):return false
		if not (int(k.book[int(b[0])])&_mask(int(b[1]))):return false
	return true

static func _stamp(k)->int:
	return (int(k.rev)*31337+int(k.day))%REV_MOD

static func _bloom(k,i:int,day:int)->bool:
	return i>=0 and i<_size(k) and not k.beds[i].is_empty() and k.beds[i][2]<=day

static func _companion(k,i:int,day:int)->bool:
	var season=FLOWERS[int(k.beds[i][0])][1]
	for offset in [-4,-1,1,4]:
		var other=i+offset
		if abs(offset)==1 and floori(i/4.)!=floori(other/4.):continue
		if _bloom(k,other,day) and FLOWERS[int(k.beds[other][0])][1]!=season:return true
	return false

static func _flow(k,i:int,day:int)->int:
	if not _bloom(k,i,day):return 0
	var plant=k.beds[i]
	var gene=int(plant[1])
	var native=FLOWERS[int(plant[0])][1]
	var amount=1+int(_tier(int(plant[0]))>=2)
	amount+=int(_season(day)==native or gene==4)
	amount+=int(_companion(k,i,day))
	return amount+int(gene in [2,5])

static func _state(s:Dictionary)->Dictionary:
	var now=int(s.day)
	if not s.has("apiary"):return _fresh(now)
	var k=s.apiary.duplicate(true)
	if now<=int(k.day):return k
	# Flowers persist until cut. Each flowering colour fills its tank
	# within capacity days, so simulating longer absences is unnecessary.
	var cap=_capacity(k)
	for day in range(maxi(int(k.day)+1,now-cap+1),now+1):
		for i in _size(k):
			if not _bloom(k,i,day):continue
			var hue=FLOWERS[int(k.beds[i][0])][1]
			if k.nectar[hue]<cap:k.nectar[hue]=mini(cap,int(k.nectar[hue])+_flow(k,i,day))
	k.day=now
	return k

static func _grow(id:int,gene:int,day:int)->int:
	var days=DAYS[_tier(id)]-int(gene==1)
	if FLOWERS[id][1]==_season(day) or gene==4:days-=1
	return maxi(1,days)

static func _cuttings(plant,day:int)->int:
	return 1+int(int(plant[1]) in [3,5])+int(int(plant[1])==4 or FLOWERS[int(plant[0])][1]==_season(day))

static func _cross(k,left:int,right:int)->Dictionary:
	if left==right or not _bloom(k,left,k.day) or not _bloom(k,right,k.day):return {}
	var a=k.beds[left]
	var b=k.beds[right]
	var child=int(a[0])
	for j in range(6,FLOWERS.size()):
		var x=FLOWERS[j][7]
		var y=FLOWERS[j][8]
		if (a[0]==x and b[0]==y) or (a[0]==y and b[0]==x):
			child=j
			break
	var trait_id=_season(k.day)+1
	if a[1]!=0 and a[1]==b[1]:trait_id=int(a[1])
	if k.lamp==2 and a[1]>0 and b[1]>0 and a[1]!=b[1]:trait_id=5
	var blocked=""
	if _tier(child)>k.lamp+1:blocked="先把育花灯升到 %d 级"%(_tier(child)-1)
	elif int(k.book[child])&_mask(trait_id):blocked="已收录这个性状，试试其他亲本或换季"
	return {"id":child,"gene":trait_id,"blocked":blocked,"fee":10+10*_tier(child)}

static func _order(day:int,kind:int)->Dictionary:
	var first=(day-1)%6
	var id=first if kind==0 else (6+((day-1)*5)%18)
	var item=["wood","copper","coal","egg","milk","fish"][first] if kind==0 else ["gear","crystal","glass","plate","wool","trout"][first]
	return {"flower":id,"hue":FLOWERS[id][1],"stems":1+kind,"coin":48+kind*(65+18*_tier(id)),"item":item}

static func _total(k)->int:
	var n=0
	for x in k.nectar:n+=floori(x/float(_ratio(k)))
	return n

static func _excess(k)->int:
	var coins=0
	for id in FLOWERS.size():
		coins+=maxi(0,int(k.cuts[id])-2)*VALUES[_tier(id)]
	return coins

func execute(farm,args)->String:
	if not args is Array or args.size()!=4 or not args[0] is String or not args[1] is String:return "无效操作"
	if not _number(args[2],0,143) or not _number(args[3],0,1100000):return "无效操作"
	var s=farm.s
	var k=_state(s)
	if int(args[3])!=_stamp(k):return "花房已更新，请重新选择"
	var op=args[0]
	var id=args[1]
	var pos=int(args[2])
	var result=""
	var delta=0
	var energy_gain=0
	var change={}
	var xp=0
	var stat=""
	var count=1
	match op:
		"unlock":
			if id!="seed" or pos<2 or pos>=SOURCE.size() or k.book[pos]:return "请查看花种图鉴"
			change[SOURCE[pos][0]]=-SOURCE[pos][1]
			k.book[pos]=1
			stat="flower_book"
			xp=6
			result="收到%s的花种，可以反复栽培"%FLOWERS[pos][0]
		"plant","fill":
			if pos>=_size(k) or not k.beds[pos].is_empty() or not id.is_valid_int():return "请选空花床"
			var code=id.to_int()
			if id!=str(code) or code<0 or code>=FLOWERS.size()*6:return "花种无效"
			var flower=floori(code/6.)
			var gene=code%6
			if not (int(k.book[flower])&_mask(gene)):return "尚未收录此花种"
			var due=int(k.day)+_grow(flower,gene,k.day)
			var planted=0
			for i in _size(k):
				if (op=="fill" or i==pos) and k.beds[i].is_empty():
					k.beds[i]=[flower,gene,due]
					planted+=1
			delta=-planted*FEES[_tier(flower)]
			result="种下 %d 株%s，%d 天后开放"%[planted,FLOWERS[flower][0],due-k.day]
		"cut":
			if id!="flower" or not _bloom(k,pos,k.day):return "还没有开花"
			var flower=int(k.beds[pos][0])
			count=_cuttings(k.beds[pos],k.day)
			if k.cuts[flower]>LIMIT-count:return "花库已满"
			k.cuts[flower]+=count
			k.beds[pos]=[]
			stat="flowers"
			xp=3
			result="采得%s ×%d · 可送花礼"%[FLOWERS[flower][0],count]
		"move":
			var source=floori(pos/12.)
			var target=pos%12
			if id!="bed" or source==target or source>=_size(k) or target>=_size(k) or k.beds[source].is_empty():
				return "请选择花床"
			var old=k.beds[target]
			k.beds[target]=k.beds[source]
			k.beds[source]=old
			result="花床已调换"
		"cross":
			var left=floori(pos/12.)
			var right=pos%12
			var preview=_cross(k,left,right)
			if not preview or id!=str(preview.id):return "请选两株不同的开花植株"
			if preview.blocked:return preview.blocked
			if preview.gene==5:change["crystal"]=-1
			delta=-preview.fee
			k.book[preview.id]=int(k.book[preview.id])|1|_mask(preview.gene)
			k.beds[left][2]=int(k.day)+1
			k.beds[right][2]=int(k.day)+1
			stat="cross"
			xp=12
			result="新花种 · %s %s，亲本明天再开"%[TRAITS[preview.gene],FLOWERS[preview.id][0]]
		"spin":
			if pos!=0 or id!="all" or not _total(k):return "花蜜还不够装瓶"
			var unit=_ratio(k)
			count=_total(k)
			for i in 4:
				var n=floori(k.nectar[i]/float(unit))
				if k.jars[i]>LIMIT-n:return "蜜罐已满"
				k.nectar[i]-=n*unit
				k.jars[i]+=n
			stat="bottle"
			xp=mini(count*2,10)
			result="摇出蜂蜜 %d 瓶，余蜜留在蜂箱"%count
		"drink","sell":
			if pos>3 or id!="honey" or not k.jars[pos]:return "没有这瓶蜂蜜"
			k.jars[pos]-=1
			if op=="sell":
				delta=24
				result="出售%s · +24 星币"%HONEY[pos]
			else:
				var gain=mini(28,100-int(s.energy))
				if gain<=0:return "体力已满"
				energy_gain=gain
				result="%s · 体力 +%d"%[HONEY[pos],gain]
		"flowers":
			if id!="spare" or pos!=0:return "请重新确认"
			delta=_excess(k)
			if delta<=0:return "每种花保留两枝，没有余花"
			for i in FLOWERS.size():k.cuts[i]=mini(2,int(k.cuts[i]))
			result="余花已送到集市 · +%d 星币"%delta
		"gift":
			if pos>1 or id!="order" or k.last==k.day:return "今天的花礼已送出"
			var order=_order(k.day,pos)
			if k.cuts[order.flower]<order.stems or k.jars[order.hue]<1:return "请备齐鲜花与蜂蜜"
			k.cuts[order.flower]-=order.stems
			k.jars[order.hue]-=1
			k.jobs+=1
			k.last=k.day
			delta=order.coin
			stat="bouquet"
			xp=10
			change[order.item]=1
			if int(k.jobs)%4==0:change["crystal"]=int(change.get("crystal",0))+1
			result="送出花礼 · +%d 星币 · %s +1"%[delta,farm.items[order.item].name]
			if int(k.jobs)%4==0:result+=" · 另赠星晶"
		"upgrade":
			if id not in KEYS or pos!=k[id] or pos>=2:return "设施已更新"
			var step=UPGRADES[id][3][pos]
			if _count(k)<step[0]:return "先收集 %d 个花种"%step[0]
			for material in step[2]:
				change[material]=-step[2][material]
			delta=-step[1]
			k[id]+=1
			xp=15
			stat="glasshouse"
			result=UPGRADES[id][0]+" · "+UPGRADES[id][2][pos+1]
		_:return "无效操作"
	if s.money+delta<0:return "还差 %d 星币"%(-delta-s.money)
	if s.money+delta>LIMIT-(40 if xp>0 and s.xp+xp>=s.level*65 else 0):return "星币已满"
	for item in change:
		if s.inv.get(item,0)+change[item]<0:return "缺少"+farm.items[item].name
		if s.inv.get(item,0)>LIMIT-maxi(change[item],0):return "背包已满"
	if stat and s.stats.get(stat,0)>LIMIT-count:return "记录已满"
	k.rev=(int(k.rev)%1100000)+1
	s.apiary=k
	s.money+=delta
	s.energy+=energy_gain
	for item in change:farm._gain(item,change[item])
	if stat:farm.stat(stat,count,xp)
	return result

# Radial gouache petals. Only the large specimen redraws while blooming.
class Botanical extends Control:
	var spec=[]
	var trait_id=0
	var mode=""
	var opening=1.0
	var hue=""
	const LINE=Color("643b31")
	const GLINT=Color("fffed9")
	const PETALS=[
		[[-7,-6],[-13,-19],[-13,-27],[-8,-35],[-4,-36],[0,-33],[5,-37],[11,-33],[13,-25],[9,-13],[4,-5]],
		[[-5,-4],[-8,-23],[-6,-34],[0,-39],[5,-34],[6,-26],[3,-13],[2,-6]],
		[[-6,-3],[-12,-18],[-10,-26],[0,-41],[10,-27],[11,-19],[6,-3]],
		[[-6,-4],[-9,-18],[-18,-24],[-19,-34],[-12,-40],[-6,-38],[0,-41],[9,-37],[12,-30],[7,-15],[3,-6]],
		[[-6,-4],[-17,-11],[-21,-22],[-17,-32],[-8,-37],[4,-38],[14,-34],[19,-26],[18,-15],[6,-5]],
		[[-6,-3],[-16,-12],[-22,-24],[-14,-24],[-9,-35],[0,-30],[7,-36],[12,-25],[19,-23],[13,-13],[4,-4]]
	]
	func _ready():
		if mode in ["large","jar"]:
			create_tween().tween_method(_animate,.18,1.,.56).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	func _animate(value):
		opening=value
		queue_redraw()
	func shape(points,col,edge=null,w=1.6):
		var p=PackedVector2Array()
		for pt in points:p.append(Vector2(pt[0],pt[1]))
		draw_colored_polygon(p,col)
		if edge:
			p.append(p[0])
			draw_polyline(p,edge,w,true)
	func dot(x,y,r,c):
		draw_circle(Vector2(x,y),r,c,true,-1,true)
	func stroke(x,y,u,v,c,w=2.):
		draw_line(Vector2(x,y),Vector2(u,v),c,w,true)
	func bee(x,y):
		dot(x-4,y-5,5,LINE)
		dot(x+2,y-6,5,LINE)
		dot(x-4,y-5,3.6,GLINT)
		dot(x+2,y-6,3.6,GLINT)
		dot(x-4,y,6,LINE)
		dot(x+4,y,6,LINE)
		dot(x-2,y,5,Color("ffbd32"))
		stroke(x-2,y-5,x-4,y+4,LINE,2.5)
		dot(x+6,y-1,1,GLINT)
	func _bottle():
		var c=Color(hue)
		shape([[-23,-29],[-31,-18],[-31,30],[-26,35],[26,35],[31,30],[31,-18],[23,-29]],Color("fffde7"),LINE,2.8)
		shape([[-26,27],[-26,-11],[-3,-7],[8,-13],[26,-12],[26,27],[23,30],[-23,30]],c.darkened(.19))
		shape([[-26,24],[-26,-14],[-12,-11],[11,-16],[26,-14],[26,15],[10,26],[-16,28]],c)
		shape([[-26,-27],[-31,-37],[-24,-41],[25,-41],[31,-37],[26,-27],[16,-23],[4,-27],[-6,-23],[-14,-26]],Color("e76756"),LINE,2.)
		for x in [-20,-6,8,22]:stroke(x,-39,x-4,-29,GLINT,3)
		dot(0,6,17,LINE)
		dot(0,6,15,GLINT)
		bee(0,8)
		stroke(-22,-17,-22,11,GLINT,3.5)
		dot(-22,19,2,GLINT)
	func _wing():
		var dawn=trait_id==0
		var frame=Color("406b5a") if dawn else Color("785256")
		var glass=Color("95dddb") if dawn else Color("b7a0d9")
		var mist=Color("ccf4d9") if dawn else Color("edd1c6")
		var rim=Color("fff9d6")
		# Lean-to glass roof, sun glow, three layers of foliage, cedar rail.
		shape([[-74,34],[-74,-18],[-46,-42],[45,-42],[74,-18],[74,34]],glass,frame,2.7)
		shape([[-72,32],[-72,-11],[72,-11],[72,32]],mist)
		dot(22 if dawn else -27,-28,8,Color("ffef91") if dawn else rim)
		shape([[-71,24],[-71,11],[-30,1],[-2,13],[37,-6],[72,11],[72,30]],Color("80b98c") if dawn else Color("a481ac"))
		for x in [-43,-16,16,43]:
			stroke(x,-17,x*.64,-41,frame,2.1)
			stroke(x,-17,x,27,frame,2.3)
			stroke(x+3,-15,x+3,17,rim,1.5)
		stroke(-73,-17,73,-17,frame,3)
		stroke(-71,-14,70,-14,rim,1.2)
		for x in [-55,54]:
			stroke(x,30,x,44,LINE,9)
			stroke(x-1,30,x-1,44,Color("cf824e"),5.)
		for i in 5:
			var x=(i-2)*30
			var y=6 if i%2==0 else -2
			var petal=([Color("fff9db"),Color("ffab45"),Color("f26b71")] if dawn else [Color("ad86ed"),Color("f78bad"),Color("fff4bf")])[i%3]
			stroke(x,23,x,y,frame,3.)
			dot(x-6,11,5,Color("3e8966"))
			dot(x+6,10,5,Color("50884a"))
			for j in 5:
				var p=Vector2.RIGHT.rotated(TAU*j/5.)*5.
				dot(x+p.x,y+p.y,4.9,petal)
			dot(x,y,3.2,Color("e1782b"))
			shape([[x-10,16],[x+10,16],[x+7,28],[x-7,28]],Color("cd6740"),LINE,1.6)
			stroke(x-11,16,x+11,16,Color("f09b5c"),4.1)
		shape([[-80,27],[80,27],[78,35],[-77,35]],Color("cf824e"),LINE,2.5)
		stroke(-78,29,77,29,Color("f2ad64"),2.)
		if dawn:bee(-52,-25)
		else:bee(50,-22)
	func _draw():
		var scale_unit=minf(size.x,size.y)/100.
		if scale_unit<=0:return
		var base=Vector2(size.x*.5,size.y*.5)
		var f=Vector2.ONE*scale_unit
		draw_set_transform(base,0,f)
		if mode=="wing":
			_wing()
			return
		if mode in ["large","jar"]:
			dot(0,0,47,Color("f6d996"))
			dot(0,-2,45,Color("fffae2"))
			for j in 11:
				var p=Vector2.RIGHT.rotated(j*.571)*51.
				dot(p.x,p.y,1.35,Color("d69965"))
		if mode=="jar":
			draw_set_transform(base,(1.-opening)*.19,f*(.8+.2*opening))
			_bottle()
			return
		var pot=mode in ["bed","bud","empty"]
		if pot:
			shape([[-20,22],[-15,43],[-4,46],[13,44],[21,22]],Color("c8643f"),LINE,2.6)
			shape([[-17,26],[-13,40],[-5,42],[-1,28]],Color("f59553"))
			shape([[-23,17],[24,17],[23,25],[13,28],[-10,28],[-23,25]],Color("ffa760"),LINE,2.4)
			shape([[-23,17],[-12,14],[12,14],[24,17],[10,20],[-12,20]],LINE)
			if mode=="empty":
				stroke(-10,-10,10,-10,Color("b68754"),6.)
				stroke(0,-20,0,0,Color("b68754"),6.)
				return
			stroke(-2,18,1,-16,LINE,5.)
		var centre=base+Vector2(0,-14 if pot else -3)*scale_unit
		for side in [-1,1]:
			draw_set_transform(base+Vector2(0,18 if pot else 29)*scale_unit,0,f*Vector2(side,1))
			shape([[0,0],[4,-13],[18,-22],[31,-22],[40,-19],[31,-4],[19,3],[6,3]],Color("39805d"),Color("255945"),2.2)
			shape([[5,-4],[11,-15],[22,-20],[35,-18],[22,-13]],Color("92cb50"))
			stroke(2,-1,27,-13,Color("d0e96c"))
		var color=Color(spec[5])
		var edge=Color(spec[6])
		var glint=Color(spec[4])
		if mode=="bud":
			draw_set_transform(centre,0,f)
			shape([[-15,5],[-18,-7],[-8,-23],[2,-29],[13,-19],[17,-4],[10,6]],color,edge,3.)
			shape([[-18,0],[-21,-14],[0,3],[20,-13],[15,6],[0,15]],Color("65a547"),Color("226442"),2.)
			stroke(-11,-5,-4,-20,glint,4.)
			return
		var sz=(.89 if pot else 1.08)*opening
		var rays=spec[3]
		var layers=2 if spec[2] in [1,4] or trait_id==3 else 1
		for layer in layers:
			for j in rays:
				var turn=TAU*(j+.45*layer)/rays+.17+opening*.18
				var r=sz*(1. if layer==0 else .66)*(1.-.06*(j%3))
				draw_set_transform(centre,turn,f*r)
				shape(PETALS[spec[2]],color.lerp(glint,.16*layer),edge,1.9)
				shape([[-4,-8],[-4,-24],[0,-14],[4,-25],[3,-9],[0,-6]],edge)
				stroke(-3,-26,-1,-32,glint,2.8)
				if trait_id in [2,5]:dot(3,-26,2.,glint)
		draw_set_transform(centre,0,f*sz)
		dot(0,0,12,LINE)
		dot(0,-1,10,Color("f29722"))
		dot(-1,-3,8,Color("ffda51"))
		for i in 6:
			var p=Vector2.RIGHT.rotated(i*TAU/6)*6
			dot(p.x,p.y-1,1.4,Color("ad5722"))
		dot(-3,-5,2.8,GLINT)
		if trait_id==5:
			for x in [-32,34]:
				draw_set_transform(centre+f*Vector2(x,x*.72),0,f)
				shape([[0,-12],[3,-3],[9,0],[3,3],[0,12],[-3,3],[-9,0],[-3,-3]],GLINT,Color("ce8236"))
		if mode=="large":
			draw_set_transform(base,-.3,f)
			bee(-48.+9.*opening,-20+5*opening)

func _picture(parent,id,mode,gene=0,height=0):
	var art=Botanical.new()
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	art.mode=mode
	art.spec=FLOWERS[id]
	art.hue=BOTTLES[id%4]
	art.trait_id=gene
	art.custom_minimum_size.y=height
	parent.add_child(art)
	return art

func _switch(a,tab):
	_result={}
	_tab=tab
	_pick=-1
	a.refresh(false)

func _species(a,id):
	_seed=id
	var k=_state(a.farm.s)
	_gene=0
	for i in range(1,6):
		if int(k.book[id])&_mask(i):_gene=i
	_switch(a,4)

func _choose(a):
	var k=_state(a.farm.s)
	if not k.beds[_bed].is_empty():
		for i in _size(k):
			if k.beds[i].is_empty():
				_bed=i
				break
	_switch(a,0)

func _cycle(a,k):
	for i in 6:
		_gene=(_gene+1)%6
		if int(k.book[_seed])&_mask(_gene):break
	a.refresh(false)

func _place(a,i):
	if _tab==1:
		if _first==i:_first=-1
		elif _second==i:_second=-1
		elif _first<0:_first=i
		elif _second<0:_second=i
		else:
			_first=_second
			_second=i
		if _first<0:
			_first=_second
			_second=-1
	else:_bed=i
	_switch(a,_tab)

func _arrange(a):
	_pick=_bed if _pick<0 else -1
	a.refresh(false)

func _breed(a,k):
	_first=_bed
	_second=-1
	for i in _size(k):
		if i!=_first and _bloom(k,i,k.day):
			_second=i
			break
	_switch(a,1)

func _command(a,k,verb,id,pos):
	return a.do.bind("apiary",[verb,id,pos,_stamp(k)])

func _label(u,b,text,sz=19,col=INK):
	return u.center(u.label(b,text,sz,col))

func _button(u,b,text,cb,tone="green",icon="",enabled=true):
	var btn=u.fill(u.btn(b,text,cb,icon,tone,0,51))
	btn.disabled=not enabled
	return btn

func _card(u,parent):
	return u.v(u.fill(u.panel(parent,u.frame(BODY,"c0834a",12,2,2,12))),6)

func _push(u,col):
	u.space(col).size_flags_vertical=Control.SIZE_EXPAND_FILL

func render(a,_page,body):
	var u=a.ui
	var k=_state(a.farm.s)
	if _bed>=_size(k):_bed=0
	if not (int(k.book[_seed])&_mask(_gene)):_gene=0
	if not _bloom(k,_first,k.day):_first=-1
	if not _bloom(k,_second,k.day):_second=-1
	if _first<0:
		_first=_second
		_second=-1
	var tabs=u.h(body,7)
	var names=["温室","育花","蜂箱","花礼","图鉴 %d/24"%_count(k),"扩建"]
	var icons=["home","heart","juice","star","book","hammer"]
	for i in names.size():
		_button(u,tabs,names[i],_switch.bind(a,i),"green" if i==_tab else "cream",icons[i])
	var row=u.h(body,11)
	row.custom_minimum_size.y=441
	match _tab:
		0,1:_garden(a,k,row)
		2:_honey(a,k,row)
		3:_orders(a,k,row)
		4:_album(a,k,row)
		5:_upgrade(a,k,row)

func _garden(a,k,row):
	var u=a.ui
	var beds=u.v(row,8)
	var empty=0
	for i in _size(k):
		if k.beds[i].is_empty():empty+=1
	var desc="%s季  ·  花床 %d/%d     不同花季的邻株互相增蜜"%[SEASONS[_season(k.day)],_size(k)-empty,_size(k)]
	if _tab==1:desc="点两株盛开的花配对  ·  点亮的花床可取消"
	if _pick>=0:desc="调换位置  ·  选另一张花床，或再点一次取消"
	_label(u,beds,desc,19,GREEN)
	var grid=u.grid(beds,4)
	for i in _size(k):
		var active=(_first==i or _second==i) if _tab==1 else _bed==i
		var plant=k.beds[i]
		var open=_bloom(k,i,k.day)
		var kind="green" if active else "cream"
		var cb=_place.bind(a,i)
		if _pick>=0 and i!=_pick:cb=_command(a,k,"move","bed",_pick*12+i)
		var btn=u.btn(grid,"",cb,"",kind,126,126)
		if _tab==1 and not open:btn.disabled=true
		var name_="待种植"
		var id=int(plant[0]) if plant else 0
		var art=_picture(btn,id,("bed" if open else "bud") if plant else "empty",int(plant[1]) if plant else 0)
		u.anchor(art,0,0,1,1,4,3,-4,-29)
		if plant:
			name_=FLOWERS[id][0] if open else "%d 天后开"%(plant[2]-k.day)
			if _tab==1 and active:name_=("母 · " if _first==i else "父 · ")+name_
			if open:
				var amt=u.label(btn,"+%d"%_flow(k,i,int(k.day)+1),16,LIGHT if active else GREEN)
				u.anchor(amt,0,0,0,0,7,2,40,27)
		var c=_label(u,btn,name_,17 if name_.length()>5 else 19,LIGHT if active else INK)
		u.anchor(c,0,1,1,1,0,-33,0,-5)
	for level in range(int(k.wing),2):
		var step=UPGRADES.wing[3][level]
		var btn=u.btn(beds,"",_switch.bind(a,5),"","cream",531,126)
		var art=_picture(btn,level,"wing",level)
		u.anchor(art,0,0,0,1,7,4,198,-5)
		var head=u.label(btn,["晨光花架","暮色花架"][level]+"     +4 花床",23,GREEN)
		u.anchor(head,0,0,1,0,212,19,-10,59)
		var desc_=u.label(btn,"收集 %d 种花   ·   %d 星币  ›"%[step[0],step[1]],19,BRONZE)
		u.anchor(desc_,0,0,1,0,212,59,-10,104)
	var col=_card(u,row)
	if _tab==1:
		_pair(a,k,col)
		return
	var chosen=k.beds[_bed]
	if not chosen:
		if not k.book[_seed]:_seed=0
		_title(u,col,_seed,_gene)
		var fee=FEES[_tier(_seed)]
		_label(u,col,"%d 天开花   ·   每株 %d 星币"%[_grow(_seed,_gene,k.day),fee],20,GREEN)
		_label(u,col,EFFECTS[_gene],18,BRONZE)
		_push(u,col)
		var options=u.h(col,8)
		_button(u,options,"换花种",_switch.bind(a,4),"cream","book")
		_button(u,options,TRAITS[_gene]+" ›",_cycle.bind(a,k),"plain","",k.book[_seed]>1)
		var actions=u.h(col,8)
		_button(u,actions,"种下  %d"%fee,_command(a,k,"plant",str(_seed*6+_gene),_bed),"green","coin",a.farm.s.money>=fee)
		var request="用 %d 星币种满 %d 张空花床？\n%s · %s"%[fee*empty,empty,FLOWERS[_seed][0],TRAITS[_gene]]
		_button(u,actions,"种满  %d"%(fee*empty),a.ask.bind(request,_command(a,k,"fill",str(_seed*6+_gene),_bed)),"gold","coin",empty>1 and a.farm.s.money>=fee*empty)
		return
	var ready=_bloom(k,_bed,k.day)
	var flower=int(chosen[0])
	var hue=FLOWERS[flower][1]
	_title(u,col,flower,int(chosen[1]))
	var tomorrow=_flow(k,_bed,int(k.day)+1)
	_label(u,col,"日产 %d 滴%s   ·   存蜜 %d/%d"%[tomorrow,HONEY[hue],k.nectar[hue],_capacity(k)],19,GREEN)
	if k.nectar[hue]>=_capacity(k):
		_label(u,col,"蜂箱已满，去蜂箱摇蜜再收集",18,RUST)
	else:
		_label(u,col,"留花每天产蜜，采下可送花礼" if ready else "还有 %d 天开花"%(chosen[2]-k.day),18,BRONZE)
	_push(u,col)
	var sub=u.h(col,7)
	_button(u,sub,"取消调换" if _pick>=0 else "调换位置",_arrange.bind(a),"cream")
	_button(u,sub,"配对育花",_breed.bind(a,k),"gold","heart",ready)
	_button(u,col,"采花  +%d 枝   ·   花库余 %d 枝"%[_cuttings(chosen,k.day),k.cuts[flower]] if ready else "花苞生长中",_command(a,k,"cut","flower",_bed),"green","",ready)

func _title(u,col,id,gene):
	var flower=FLOWERS[id]
	_picture(col,id,"large",gene,126)
	_label(u,col,flower[0],26)
	_label(u,col,"%s    ·    %s季    ·    %s"%[TIER[_tier(id)],SEASONS[flower[1]],TRAITS[gene]],19,SEASON_INK[flower[1]])

func _sow_cross(a,k,preview):
	_result={"id":preview.id,"gene":preview.gene,"day":k.day}
	_command(a,k,"cross",str(preview.id),_first*12+_second).call()

func _place_result(a):
	_seed=_result.id
	_gene=_result.gene
	_choose(a)

func _pair(a,k,col):
	var u=a.ui
	var preview=_cross(k,_first,_second)
	if not preview:
		if _result and _result.day==k.day and int(k.book[_result.id])&_mask(_result.gene):
			_label(u,col,"新花种已收入图鉴",21,GREEN)
			_title(u,col,_result.id,_result.gene)
			_label(u,col,EFFECTS[_result.gene],19,GREEN)
			_label(u,col,"两株亲本将在明天重新绽放",18,BRONZE)
			_push(u,col)
			_button(u,col,"试种新品种",_place_result.bind(a),"green","seed")
			return
		if _first>=0:
			_title(u,col,int(k.beds[_first][0]),k.beds[_first][1])
			_label(u,col,"还差一株开花的父本",20,GREEN)
		else:
			_picture(col,6,"large",0,116)
			_label(u,col,"选一株开花的母本",24,GREEN)
		u.label(col,"图鉴里的配方可育出新花，其余配对保留母本花种。相同性状可以遗传。",18,BRONZE,true)
		_push(u,col)
		_button(u,col,"查看育花配方",_switch.bind(a,4),"green","book")
		return
	_title(u,col,preview.id,preview.gene)
	_label(u,col,EFFECTS[preview.gene],19,GREEN)
	_label(u,col,"同性状遗传  ·  其他随季节变化",17,BRONZE)
	_label(u,col,"两种不同的变种配对，灯满级可育星晕",17,BRONZE)
	_push(u,col)
	_label(u,col,preview.blocked if preview.blocked else "亲本明天再开，花种永久收录",18,RUST if preview.blocked else GREEN)
	var special=preview.gene==5
	var enough=a.farm.s.money>=preview.fee and (not special or a.farm.s.inv.get("crystal",0)>0)
	var text="育花   %d 星币"%preview.fee+("  +  1 星晶" if special else "")
	_button(u,col,text,_sow_cross.bind(a,k,preview),"green","heart",not preview.blocked and enough)

func _honey(a,k,row):
	var u=a.ui
	var body=u.fill(u.v(row,10))
	var line=u.h(body)
	u.label(line,"花蜜每 %d 滴装一瓶，满箱暂停收集"%_ratio(k),20,GREEN)
	u.space(line)
	var total=_total(k)
	u.btn(line,"摇蜜 · 装满 %d 瓶"%total,_command(a,k,"spin","all",0),"juice","green",242,54).disabled=total==0
	var cards=u.h(body,9)
	cards.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var tomorrow=[0,0,0,0]
	for i in _size(k):
		if k.beds[i]:tomorrow[FLOWERS[int(k.beds[i][0])][1]]+=_flow(k,i,int(k.day)+1)
	for i in 4:
		var col=_card(u,cards)
		_label(u,col,"%s  ×%d"%[HONEY[i],k.jars[i]],21,SEASON_INK[i])
		_picture(col,i,"jar",0,100)
		_label(u,col,"花蜜 %d/%d 滴"%[k.nectar[i],_capacity(k)],18)
		var remaining=_capacity(k)-k.nectar[i]
		_label(u,col,"%s花 · 明日 +%d 滴"%[SEASONS[i],mini(remaining,tomorrow[i])] if remaining else "蜂箱已满，请摇蜜",18,GREEN if remaining else RUST)
		_push(u,col)
		_button(u,col,"卖出  +24",_command(a,k,"sell","honey",i),"gold","coin",k.jars[i]>0)
		_button(u,col,"饮用  +%d"%mini(28,100-a.farm.s.energy),_command(a,k,"drink","honey",i),"green","energy",k.jars[i]>0 and a.farm.s.energy<100)

func _orders(a,k,row):
	var u=a.ui
	var body=u.fill(u.v(row,9))
	_label(u,body,"每天二选一    ·    已送 %d 份    ·    再送 %d 份获星晶"%[k.jobs,4-int(k.jobs)%4],20,GREEN)
	var cards=u.h(body)
	cards.size_flags_vertical=Control.SIZE_EXPAND_FILL
	for i in 2:
		var order=_order(k.day,i)
		var col=_card(u,cards)
		_label(u,col,"晨市小花束" if i==0 else "花艺师的委托",23,GREEN)
		_picture(col,order.flower,"large",0,102)
		_label(u,col,"%s  %d/%d    %s  %d/1"%[FLOWERS[order.flower][0],k.cuts[order.flower],order.stems,HONEY[order.hue],k.jars[order.hue]],20)
		_label(u,col,"+%d 星币  ·  %s ×1"%[order.coin,a.farm.items[order.item].name],19,BRONZE)
		_push(u,col)
		var line=u.h(col,8)
		_button(u,line,"看花种",_species.bind(a,order.flower),"cream","book")
		var ready=k.cuts[order.flower]>=order.stems and k.jars[order.hue]>0
		_button(u,line,"今日已送" if k.day==k.last else "送出花礼",_command(a,k,"gift","order",i),"green","heart",k.day!=k.last and ready)
	var footer=u.h(body)
	u.label(footer,"每种花留两枝，其余送往集市",19,BRONZE)
	u.space(footer)
	var excess=_excess(k)
	var msg="保留每种花各两枝，全部余花换 %d 星币？"%excess
	u.btn(footer,"卖余花  +%d"%excess,a.ask.bind(msg,_command(a,k,"flowers","spare",0)),"coin","gold",255,52).disabled=not excess

func _album(a,k,row):
	var u=a.ui
	var grid=u.grid(row,6)
	for id in FLOWERS.size():
		var known=k.book[id]>0
		var btn=u.btn(grid,"",_species.bind(a,id),"","green" if _seed==id else ("cream" if known else "plain"),86,103)
		var art=_picture(btn,id,"mini")
		if not known:
			art.spec=FLOWERS[id].duplicate()
			for j in range(4,7):art.spec[j]=Color(art.spec[j]).lerp(Color("eabf79"),.66)
			art.self_modulate=Color("f5dbb7")
			var lock=u.label(btn,"?",17,BRONZE if _seed!=id else LIGHT)
			u.anchor(lock,0,0,0,0,7,1,20,25)
		u.anchor(art,0,0,1,1,5,4,-5,-28)
		var title=_label(u,btn,FLOWERS[id][0],17,LIGHT if _seed==id else (INK if known else BRONZE))
		u.anchor(title,0,1,1,1,0,-32,0,-4)
	var col=_card(u,row)
	var flower=FLOWERS[_seed]
	_title(u,col,_seed,_gene)
	var bits=int(k.book[_seed])
	if _seed>=6:_label(u,col,"%s  ×  %s"%[FLOWERS[flower[7]][0],FLOWERS[flower[8]][0]],20,GREEN)
	elif not bits:
		var req=SOURCE[_seed]
		_label(u,col,"花商收购 · %s  %d/%d"%[a.farm.items[req[0]].name,a.farm.s.inv.get(req[0],0),req[1]],21,BRONZE)
	if bits:
		var n=0
		for i in 6:
			if bits&_mask(i):n+=1
		_label(u,col,"花库 %d 枝   ·   性状 %d/6"%[k.cuts[_seed],n],19,BRONZE)
		_label(u,col,EFFECTS[_gene],18,GREEN)
		_push(u,col)
		var buttons=u.h(col,8)
		_button(u,buttons,"换性状 ›",_cycle.bind(a,k),"cream","",n>1)
		_button(u,buttons,"去种植",_choose.bind(a),"green","seed")
	else:
		_push(u,col)
		if _seed<6:
			var req=SOURCE[_seed]
			_label(u,col,"兑换后可以反复栽培",18,BRONZE)
			_button(u,col,"兑换花种",_command(a,k,"unlock","seed",_seed),"green","seed",a.farm.s.inv.get(req[0],0)>=req[1])
		else:
			var level=_tier(_seed)-1
			_label(u,col,"需 %d 级育花灯"%level if level>0 else "亲本开花后即可配对",18,BRONZE)
			_button(u,col,"去育花",_switch.bind(a,1),"green","heart")

func _upgrade(a,k,row):
	var u=a.ui
	for key in KEYS:
		var data=UPGRADES[key]
		var level=int(k[key])
		var col=_card(u,row)
		var head=u.h(col)
		u.sprite(head,data[1],47)
		u.label(head,data[0]+"  ·  %d 级"%level,22,GREEN)
		_label(u,col,data[2][level],19,BRONZE)
		if level==2:
			_picture(col,16+KEYS.find(key),"large",5,175)
			_label(u,col,"已完成全部改良",21,GREEN)
			continue
		var step=data[3][level]
		_label(u,col,"升级后",18,GREEN)
		_label(u,col,data[2][level+1],20,INK)
		var enough=_count(k)>=step[0] and a.farm.s.money>=step[1]
		_label(u,col,"收集花种  %d / %d"%[_count(k),step[0]],19,GREEN if _count(k)>=step[0] else RUST)
		for item in step[2]:
			var qty=a.farm.s.inv.get(item,0)
			var want=step[2][item]
			var info=u.h(col,7)
			u.sprite(info,item,32)
			u.label(info,a.farm.items[item].name,19)
			u.space(info)
			u.label(info,"%d / %d"%[qty,want],18,GREEN if qty>=want else RUST)
			enough=enough and qty>=want
		_push(u,col)
		_button(u,col,"改良  %d 星币"%step[1],_command(a,k,"upgrade",key,level),"green","coin",enough)
