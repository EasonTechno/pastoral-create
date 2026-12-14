extends RefCounted
## Migratory survey. World markers are overlays; neither terrain nor crop slots
## are reserved. The host resolves every choice from the catalog and the day.
const STEPS = [[], [0], [0], [1], [2], [3], [4, 5]]
const NAMES = ["星穗谷", "绯樱星", "赤砂星"]
const TITLES = ["白鹭的航线", "送花人的信", "追光的船队"]
const SEASON = ["春", "夏", "秋", "冬"]
const EMBLEMS = ["leaf", "sun", "pumpkin", "crystal"]
const PALETTES = [
	["92cfbb","d2e7a4","acd388","78b88b","275957","ffe1a0"],
	["9ec8d6","ffdccc","efb8b4","d68ca3","563954","ffdfac"],
	["9abfc6","ffe1a0","efb572","d88460","653d32","fff1b8"]
]
# X, Z, site, specimen, icon, field note, two approaches.
# Each approach contains its verb, cost and return. The choice is preserved
# in the collection and affects which materials the site yields on revisits.
const SITES = [
	[7,-3,"桥头旧灯","白鹭的脚环","lamp","一只白鹭落在桥栏上。脚环的背面，画着两条通往谷外的细线。",
		["点亮河灯","wood",1,"seed_berry",4],["架个鸟巢","wheat",2,"fish",2]],
	[-22,-4,"白露草甸","露水羽毛","leaf","草叶向西倾倒。把沾了晨露的羽毛放在掌心，竟能听见溪流声。",
		["压一页草样","plank",2,"seed_cotton",5],["放一碟果子","berry",2,"wool",2]],
	[26,17,"南风岗","空心风笛","wood","风从山洞里吹出三短一长的笛音，白鹭也跟着叫了起来。",
		["拼起笛管","copper",2,"trout",2],["编一条笛穗","cotton",3,"glass",4]],
	[-20,25,"红石坡","雏鸟足印","ore","浅浅的三趾足印藏在老矿车的轨道间，雨季前得留一份拓片。",
		["烧制泥模","brick",3,"iron",3],["撒粉拓印","flour",2,"koi",1]],
	[38,-18,"芦苇哨站","候鸟木牌","wood","守夜人的木牌上还留着七个缺口。第七声钟响时，群鸟就要启程。",
		["补好木窗","glass",3,"gear",2],["给守夜人送饭","stew",1,"crystal",2]],
	[-39,-24,"老橡树","树洞信笺","book","树洞深处有只铜盒。泛黄的信纸上抄着湖心观测台的经纬。",
		["换一枚铜锁","gear",2,"crystal",3],["用果汁显字","juice",2,"plate",4]],
	[0,-39,"湖心观测台","归航星图","map","群鸟掠过水面，水波连成一幅星图。白鹭往更远的粉色天空飞去。",
		["修复望远镜","glass",6,"chip",2],["挂起引路灯","lamp",1,"crystal",4]],
	[-2,3,"落樱驿站","落花邮戳","heart","驿站门前积满了花。薄薄的邮戳下，藏着送花人最后一封信。",
		["盖上邮戳","berry",2,"seed_grape",8],["疏通邮筒","plank",4,"iron",4]],
	[-27,-5,"月影花圃","月下花籽","seed","夜里才开的花，白天把香气藏进种子。风一吹，香气就散了。",
		["缝一个香袋","cotton",5,"koi",2],["密封玻璃瓶","glass",4,"gear",3]],
	[26,15,"桃雨山坡","琉璃花瓣","glass","花瓣落进石缝，过了十个春天就会变得透明，叮当作响。",
		["铺绒布接花","wool",3,"crystal",3],["把花瓣装框","plank",8,"copper",8]],
	[-20,29,"织云台","花染披肩","wool","织机旁留着半片披肩。纬线的颜色，恰好就是天边的晚霞。",
		["织完披肩","wool",5,"chip",2],["重染丝线","grape",5,"crystal",4]],
	[36,-17,"镜花潭","双月倒影","moon","水里明明有两个月亮。等涟漪平静，第二轮月亮竟是一面银镜。",
		["放下捞网","cotton",6,"gear",4],["请锦鲤引路","koi",1,"plate",5]],
	[-39,-24,"纸鸢原","云雀纸鸢","cloud","纸鸢在风中打转，尾巴上缀着一句小字。请把春天寄到沙海。",
		["装回尾翼","plate",3,"crystal",5],["接好引线","cable",6,"chip",2]],
	[0,-37,"云端信箱","春日回信","book","送花人寄出的信终于有了回音。信封里夹着一粒温热的红沙。",
		["送上花露","juice",6,"chip",3],["修好发报机","chip",1,"crystal",6]],
	[4,-2,"驼铃埠","旧船铜铃","coin","这里没有海，埠头却系着小船。沙丘一动，远处就传来铃声。",
		["打磨铜铃","sand",5,"copper",6],["给船夫送面包","bread",2,"crystal",3]],
	[-25,-4,"回声沙丘","风蚀螺壳","sand","把螺壳贴近耳边，能听见船队出海那天的号角声。",
		["浸润螺壳","milk",3,"gear",4],["制作共鸣箱","plank",6,"iron",6]],
	[26,17,"日晷石阵","正午刻度","sun","正午时分，石碑的影子会指向一条早已干涸的河床。",
		["铸一枚指针","iron",4,"crystal",4],["以红砖记时","brick",8,"plate",4]],
	[-20,25,"蓝盐湖","蓝盐结晶","water","浅水里有一层蓝盐。盐粒中封存着一朵来自绯樱星的花。",
		["搭起晒盐架","wood",12,"crystal",3],["冷藏样本","glass",6,"chip",2]],
	[39,-14,"沉船沙港","双桅船锚","gear","一只船锚露出沙面，锚链下压着一份满是星星的航海日志。",
		["组装绞盘","gear",4,"chip",3],["熔开锚链","coal",10,"plate",6]],
	[-36,-24,"灯塔遗址","日光棱镜","solar","最后一座灯塔熄灭了。塔顶的棱镜里还盛着半杯阳光。",
		["接通电源","solar",1,"crystal",7],["重做镜架","plate",5,"chip",3]],
	[2,-37,"星海船坞","黎明船票","rocket","船队驶向天边，留下最后一张船票。背面印着一片金色的麦田。",
		["校准航线","chip",3,"crystal",9],["升起棉帆","cotton",12,"gear",8]]
]
const COINS = [18,35,35,55,55,85,160]
const STAMPS = [
	["露草拓片","河湾暖风","金穗书签","初雪脚印"],
	["樱色信封","青梅铃铛","红叶纸笺","霜花剪影"],
	["绿洲芽尖","日光碎片","晚霞沙漏","蓝冰盐花"]
]
const DIRECTIONS = [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const COMPASS = ["北","东","南","西"]
const INK = "343a39"
const GREEN = "256058"
const BROWN = "825034"
var _tab := 0
var _picked := -1
var _pin := -1
var _pending := -1
var _from_nav := -1
var _view := -1

func select(id: int) -> void:
	_pending = id if id >= 0 and id < SITES.size() else -1

func reset() -> void:
	_picked = _pending
	_pin = _pending
	_pending = -1
	_view = -1
	_tab = 0

func _whole(value, low: int, high: int) -> bool:
	return (value is int or value is float) and is_finite(value) and low <= value and value <= high and int(value) == value

func _has(s, id: int) -> bool:
	return s.get("expedition",{}).get("sites",{}).has(str(id))

func _unlocked(s, id: int) -> bool:
	for local in STEPS[id % 7]:
		if not _has(s, id-id%7+local):
			return false
	return true

func _count(s, planet: int) -> int:
	var n := 0
	for i in 7:
		n += int(_has(s,planet*7+i))
	return n

func _stamp_count(s,planet: int) -> int:
	var mask := int(s.get("expedition",{}).get("seals",{}).get(str(planet),0))
	return int(mask&1!=0)+int(mask&2!=0)+int(mask&4!=0)+int(mask&8!=0)

func _season(day: int) -> int:
	return floori((day-1)/7.)%4

func _icon(id: int) -> String:
	return SITES[id][4]

func _survey(s) -> Dictionary:
	if not s.has("expedition"):
		s.expedition = {"sites":{},"seals":{},"hunts":{}}
	return s.expedition

func validate(s: Dictionary) -> bool:
	if not s.has("expedition"):
		return true
	var table = s.expedition
	if not table is Dictionary or table.size()!=3 or not _whole(s.get("day"),1,9007199254740991):
		return false
	for key in ["sites","seals","hunts"]:
		if not table.get(key) is Dictionary:
			return false
	if table.sites.size()>SITES.size() or table.seals.size()>3 or table.hunts.size()>3:
		return false
	for k in table.sites:
		if not k is String or k.length()>2 or not k.is_valid_int() or str(int(k))!=k or int(k)<0 or int(k)>=SITES.size():
			return false
		if not _whole(table.sites[k],0,1) or not _unlocked(s,int(k)):
			return false
	for k in table.seals:
		if k not in ["0","1","2"] or not _whole(table.seals[k],1,15) or _count(s,int(k))<3:
			return false
	for k in table.hunts:
		if k not in ["0","1","2"]:
			return false
		var info = table.hunts[k]
		if not info is Array or info.size()!=3 or not _whole(info[0],1,int(s.day)) or not _whole(info[1],0,20) or not _whole(info[2],0,511):
			return false
		var id := int(info[1])
		if id/7 != int(k) or not _has(s,id) or _count(s,int(k))<3:
			return false
		var trail:=_trail(int(info[0]),id)
		if int(info[2]) & (1<<trail.start):return false
		if int(info[2]) & (1<<trail.answer):
			if (int(table.seals.get(k,0)) & (1<<_season(int(info[0]))))==0:
				return false
	return true

# Once someone digs, freeze the day's destination even if another player
# surveys a new site mid-puzzle. The shared nine-bit mask is bounded in size.
func _hunt(s, planet: int) -> Array:
	var row = s.get("expedition",{}).get("hunts",{}).get(str(planet))
	if row and row[0]==s.day:
		return [int(row[0]),int(row[1]),int(row[2])]
	var n := _count(s,planet)
	if n<3:
		return []
	var target := (int(s.day)*5+planet*2)%n
	for id in range(planet*7,planet*7+7):
		if _has(s,id):
			if not target:
				return [int(s.day),id,0]
			target-=1
	return []

func _trail(day: int,id: int) -> Dictionary:
	var seed := posmod((day%19073)*4621 + id*9283,19073)
	var start := seed%9
	var p := Vector2i(start%3,start/3)
	var visit := [p]
	var steps := []
	for i in 3:
		var valid_dirs := []
		for j in 4:
			var q = p+DIRECTIONS[j]
			if q.x>=0 and q.x<3 and q.y>=0 and q.y<3 and q not in visit:
				valid_dirs.append(j)
		seed = (seed*503+121)%19073
		var j = valid_dirs[seed%valid_dirs.size()]
		steps.append(COMPASS[j])
		p += DIRECTIONS[j]
		visit.append(p)
	return {"start":start,"answer":p.y*3+p.x,"steps":"  ·  ".join(steps)}

func _solved(h: Array) -> bool:
	return not h.is_empty() and (int(h[2]) & (1<<_trail(h[0],h[1]).answer))!=0

func markers(s: Dictionary) -> Array:
	var results := []
	var planet := int(s.planet)
	var target := _hunt(s,planet)
	var current: int = target[1] if target and not _solved(target) else -1
	for id in range(planet*7,planet*7+7):
		if _unlocked(s,id):
			var site: Array = SITES[id]
			results.append({"id":id,"x":site[0],"z":site[1],"name":site[2],"icon":_icon(id),"done":_has(s,id),"ready":id==current})
	return results

func _reward(id: int) -> int:
	return COINS[id%7]+(id/7)*12

func _prize(s,id: int) -> Array:
	var approach: Array = SITES[id][6+int(s.expedition.sites[str(id)])]
	var count := _count(s,id/7)
	return [approach[3],maxi(1,ceili(approach[4]*.5)),30+8*count+12*(id/7)]

# The camera is client-local (and shared parties have different centers).
# The host checks the rank graph, current planet, payment and day, not the
# host's viewport. Commands never contain prices, rewards or other mutable data.
func perform(a,args: Array) -> String:
	if args.size()!=4 or not args[0] is String or not _whole(args[1],0,20) or not _whole(args[2],0,8) or not _whole(args[3],0,999999):
		return "考察指令有误"
	var farm = a.farm
	var s = farm.s
	var id := int(args[1])
	var choice := int(args[2])
	var planet := id/7
	var key := str(planet)
	if not validate(s) or int(s.day)%1000000!=args[3] or int(s.planet)!=planet:
		return "考察地点或日期已变更，请重新定位"
	if args[0]=="record":
		if _has(s,id):
			return "已收录这处地标"
		if choice>1 or not _unlocked(s,id):
			return "请先完成前一站考察"
		var offer = SITES[id][6+choice]
		if s.inv.get(offer[1],0)<offer[2]:
			return "还缺%s ×%d" % [farm.items[offer[1]].name,offer[2]-s.inv.get(offer[1],0)]
		if not farm._spend(3):
			return "需要 3 点体力，先吃点东西吧"
		farm._gain(offer[1],-offer[2])
		farm._gain(offer[3],offer[4])
		s.money+=_reward(id)
		_survey(s).sites[str(id)]=choice
		farm.stat("survey",1,10+2*(id%7))
		if s.expedition.sites.size()==21:
			s.money+=840
			farm.stat("survey_complete",1,50)
			return "三颗星球的航线已连通！额外获得 840 星币"
		return "收录「%s」 · %s ×%d · +%d 星币" % [SITES[id][3],farm.items[offer[3]].name,offer[4],_reward(id)]
	if args[0]!="dig":
		return "无法辨认考察指令"
	var h := _hunt(s,planet)
	if not h or id!=h[1] or _solved(h):
		return "请查看今天的藏宝图"
	if choice==_trail(h[0],h[1]).start:
		return "金星是起点"
	if int(h[2]) & (1<<choice):
		return "这个位置已经找过了"
	if not farm._spend(1):
		return "寻宝需要 1 点体力"
	h[2]|=1<<choice
	s.expedition.hunts[key]=h
	if not _solved(h):
		return "这里只埋着几颗石子，再看看线索吧"
	var prize := _prize(s,id)
	var count := _stamp_count(s,planet)
	var stamp := _season(int(s.day))
	s.expedition.seals[key] = int(s.expedition.seals.get(key,0)) | (1<<stamp)
	farm._gain(prize[0],prize[1])
	s.money+=prize[2]
	farm.stat("survey_cache",1,12)
	if count==3 and _stamp_count(s,planet)==4:
		farm._gain("chip",2)
		s.money+=240
		return "四季印章集齐 · 额外获得芯片 ×2 和 240 星币"
	return "找到宝箱！%s ×%d · +%d 星币 · %s" % [farm.items[prize[0]].name,prize[1],prize[2],STAMPS[planet][stamp]]

func _choose(a,id: int) -> void:
	_picked=id
	_tab=0
	a.refresh(false)

func _turn(a, tab: int) -> void:
	_tab=tab
	if tab==1:
		var h:=_hunt(a.farm.s,int(a.farm.s.planet))
		if h:_picked=h[1]
	elif _picked/7!=int(a.farm.s.planet):
		_picked=-1
	a.refresh(false)

func _locate(a,id: int) -> void:
	_from_nav=id
	a.survey_to(SITES[id][0],SITES[id][1])

func _at(a,id: int) -> bool:
	return id==_pin or Vector2(SITES[id][0],SITES[id][1]).distance_to(a.world.survey_center)<=6.5

func _focus(a,planet: int) -> void:
	var s=a.farm.s
	if _picked>=0 and _picked/7==planet:return
	var candidates:=markers(s)
	var nearest := -1
	var best := 6.5
	var next := -1
	var treasure := -1
	for m in candidates:
		if _from_nav==m.id and _at(a,m.id):
			_picked=m.id
			_from_nav=-1
			if m.ready:_tab=1
			return
		if m.ready:treasure=m.id
		if m.done and not m.ready:continue
		if next==-1 and not m.done:next=m.id
		var d:=Vector2(m.x,m.z).distance_to(a.world.survey_center)
		if d<best:
			nearest=m.id
			best=d
	_from_nav=-1
	_picked=nearest if nearest>=0 else next if next>=0 else treasure if treasure>=0 else planet*7
	if _picked==treasure:_tab=1

func _tabs(a,body):
	var s=a.farm.s
	var count:=0
	for i in 3:count+=_stamp_count(s,i)
	var h:=_hunt(s,int(s.planet))
	var tabs=a.ui.h(body,8)
	var labels=["考察路线   %d / 7" % _count(s,int(s.planet)), "今日寻宝" + ("   已领取" if _solved(h) else "   可开启" if h else ""), "四季图鉴   %d / 12" % count]
	for i in 3:
		a.ui.fill(a.ui.btn(tabs,labels[i],_turn.bind(a,i),["map","chest","book"][i],"green" if _tab==i else "cream",0,55))

func _dot(canvas: Control,p: Vector2,r: float,tone: Color):
	canvas.draw_circle(p,r,tone,true,-1,true)

func _pen(canvas: Control, p: Vector2,q: Vector2,col: Color,width: float):
	canvas.draw_line(p,q,col,width,true)

func _pin_pos(id: int) -> Vector2:
	return Vector2(206+SITES[id][0]*4.06,182+SITES[id][1]*3.72)

func _island(canvas: Control,p: Vector2,size: Vector2,seed: int,c: Array):
	var pts:=PackedVector2Array()
	for i in 40:
		var a:=i*TAU/40.
		var r:=1.+.093*sin(3*a+seed)+.078*sin(5*a+seed)+.045*sin(7*a+seed*1.5)
		pts.append(p+Vector2(cos(a),sin(a))*size*r)
	var trace:=pts.duplicate()
	trace.append(pts[0])
	canvas.draw_polyline(trace,Color("f7f6d5a0"),11.,true)
	canvas.draw_polyline(trace,Color(c[3]),5.,true)
	canvas.draw_colored_polygon(pts,Color(c[1]))
	for i in pts.size():
		pts[i]=p.lerp(pts[i],.78)
	canvas.draw_colored_polygon(pts,Color(c[2]))

func _draw_chart(canvas: Control,planet: int,done: Array,active: int):
	var c=PALETTES[planet]
	var ink:=Color(c[4])
	var rect:=Rect2(Vector2.ZERO,canvas.size)
	canvas.draw_rect(rect,Color(c[0]))
	for i in 31:
		var x:=fmod(56+i*71,392.)
		var y:=fmod(i*31+7.,328.)
		_pen(canvas,Vector2(x,y),Vector2(x+13,y),Color("fffff685"),2.)
		_pen(canvas,Vector2(x+6,y+4),Vector2(x+16,y+4),Color("fffff685"),1.)
	_island(canvas,Vector2(127,151),Vector2(131,141),17+planet,c)
	_island(canvas,Vector2(314,197),Vector2(103,142),27+planet,c)
	for k in 7:
		var pos:=_pin_pos(planet*7+k)
		_dot(canvas,pos,30.,Color(c[1]))
	# Contour lines, triangular hills, waves and folded paper grid.
	for i in 6:
		_pen(canvas,Vector2(i*83,0),Vector2(i*83,canvas.size.y),Color("855a3220"),1.)
		_pen(canvas,Vector2(0,i*72),Vector2(canvas.size.x,i*72),Color("855a3220"),1.)
	for at in [Vector2(22,100),Vector2(31,244),Vector2(273,96),Vector2(152,99),Vector2(217,256),Vector2(352,202)]:
		for j in 2:
			var p: Vector2=at+Vector2(j*13,j*4)
			var v:=Vector2(0,10+5*j)
			var d:=Vector2(10+2*j,0)
			canvas.draw_colored_polygon(PackedVector2Array([p-d,p-v,p+d]),Color(c[3]))
			canvas.draw_colored_polygon(PackedVector2Array([p-d*.43-v*.57,p-v,p+d*.43-v*.57]),Color("fffbdc"))
	for i in 7:
		var end:=_pin_pos(planet*7+i)
		for j in STEPS[i]:
			var start:=_pin_pos(planet*7+j)
			var control:Vector2=Vector2(-6,222) if i==5 else (start+end)*.5
			var segments:=29 if i==5 else maxi(9,roundi(start.distance_to(end)/14.)*2-1)
			for k in range(0,segments,2):
				var t:=float(k)/segments
				var p0:=start.lerp(control,t).lerp(control.lerp(end,t),t)
				t+=1./segments
				var p1:=start.lerp(control,t).lerp(control.lerp(end,t),t)
				_pen(canvas,p0,p1,Color("fff7d5"),6.)
				_pen(canvas,p0,p1,ink if done[j] else Color("9875549c"),2.)
	# Miniature groves and flowering shrubs help orient the folded chart.
	for center in [Vector2(87,116),Vector2(132,61),Vector2(196,216),Vector2(244,265),Vector2(312,152),Vector2(361,264),Vector2(174,237)]:
		for j in 3:
			var point:Vector2=center+Vector2(10*j-9,4-(j%2)*8)
			_pen(canvas,point,point+Vector2.DOWN*10,ink,2.5)
			_dot(canvas,point,7,Color(c[3]))
			_dot(canvas,point+Vector2(-1,-3),5,Color(c[2]).lerp(ink,.28))
			_dot(canvas,point+Vector2(-2,-5),2.2,Color(c[5]))
	# A two-tone mail boat on the channel, with a small foam trail.
	var dock:=Vector2(207,287)
	canvas.draw_colored_polygon(PackedVector2Array([dock+Vector2(-15,0),dock+Vector2(15,0),dock+Vector2(8,7),dock+Vector2(-9,7)]),ink)
	_pen(canvas,dock,dock+Vector2.UP*25,ink,2.)
	canvas.draw_colored_polygon(PackedVector2Array([dock+Vector2(-2,-24),dock+Vector2(-14,-3),dock+Vector2(-2,-3)]),Color("fffce0"))
	canvas.draw_colored_polygon(PackedVector2Array([dock+Vector2(2,-21),dock+Vector2(14,-3),dock+Vector2(2,-3)]),Color("d4523d"))
	_pen(canvas,dock+Vector2(-18,9),dock+Vector2(19,9),Color("fff9e0"),2.)
	_pen(canvas,dock+Vector2(-11,13),dock+Vector2(7,13),Color("fff9e0"),2.)
	var p:=Vector2(370,35)
	canvas.draw_arc(p,19.,0.,TAU,32,ink,1.5,true)
	for j in 4:
		var v:=Vector2.UP.rotated(j*PI*.5)
		var w:=v.rotated(PI*.5)
		canvas.draw_colored_polygon(PackedVector2Array([p+v*(25. if j==0 else 16.),p+w*4,p-w*4]),Color("ba5139") if not j else ink)
	_dot(canvas,p,3.,Color("fff0c5"))
	var pos:=_pin_pos(active)
	_dot(canvas,pos,35.,Color("fffbe4"))
	canvas.draw_arc(pos,34.,0.,TAU,56,Color("e0832b"),3.,true)
	canvas.draw_rect(rect,ink,false,2.)

func _chart(a,row,planet: int,h: Array):
	var ui=a.ui
	var s=a.farm.s
	var box=ui.panel(row,ui.frame(PALETTES[planet][4],"233d38",14,2,2,10))
	var side=ui.v(box,5)
	var title=ui.h(side,7)
	ui.sprite(title,["home","leaf","crystal"][planet],28)
	ui.label(title,NAMES[planet],21,"fff2cc")
	ui.space(title)
	ui.label(title,TITLES[planet],18,"ffe3aa")
	var paper=Control.new()
	paper.custom_minimum_size=Vector2(412,332)
	paper.clip_contents=true
	paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
	side.add_child(paper)
	var done:=[]
	for i in 7:done.append(_has(s,planet*7+i))
	paper.draw.connect(_draw_chart.bind(paper,planet,done,_picked))
	for i in 7:
		var id:=planet*7+i
		var ready: bool=h and not _solved(h) and id==h[1]
		var visible_here:=_unlocked(s,id)
		var icon: String="chest" if ready else "check" if done[i] else _icon(id) if visible_here else ""
		var b=ui.btn(paper,"" if icon else str(i+1),_choose.bind(a,id),icon,"gold",56,56)
		var fill="ffbf43" if id==_picked or ready else "266459" if done[i] else "fff4c5" if visible_here else "ead7ac"
		for state in ["normal","hover","pressed"]:
			var bg=Color(fill).lightened(.17) if state=="hover" else Color(fill).darkened(.13) if state=="pressed" else Color(fill)
			b.add_theme_stylebox_override(state,ui.frame(bg,"63462b" if visible_here else "a1845a",29,3,2,4))
		b.position=_pin_pos(id)-Vector2(28,28)
	ui.center(ui.label(side,"点选站点   ·   深绿已收录   ·   数字待解锁",17,"fff4cd"))

func _detail(ui,row):
	var content=ui.card(row)
	ui.fill(content.get_parent())
	return content

func _intro(a,panel,id: int,allow: bool):
	var ui=a.ui
	var site: Array=SITES[id]
	var line=ui.h(panel,9)
	ui.sprite(line,_icon(id),42)
	var titles=ui.fill(ui.v(line,0))
	ui.label(titles,site[2],24,INK)
	ui.label(titles,"%02d   /   X %d    Z %d" % [id%7+1,site[0],site[1]],16,BROWN)
	if allow:
		ui.btn(line,"定位",_locate.bind(a,id),"map","sky",113,53)

func _site(a,col,id: int,h: Array):
	var s=a.farm.s
	var ui=a.ui
	var data=SITES[id]
	var ready:=_unlocked(s,id)
	_intro(a,col,id,ready)
	if not ready:
		ui.label(col,"这段航线还没画上地图。",21,INK,true)
		ui.label(col,"先完成下列站点的考察",18,BROWN)
		for dep in STEPS[id%7]:
			var other: int=id-id%7+dep
			var done:=_has(s,other)
			ui.btn(col,("已收录  " if done else "查看  ")+SITES[other][2],_choose.bind(a,other),"check" if done else "map","cream" if done else "green")
		return
	ui.label(col,data[5],19,INK,true)
	if _has(s,id):
		var choice=data[6+int(s.expedition.sites[str(id)])]
		var found=ui.h(ui.panel(col,ui.frame("d8ecce","91b484",10,2,0,11)))
		ui.sprite(found,"check",32)
		ui.label(found,"已收录   "+data[3],21,GREEN)
		ui.label(col,"当时选择了「%s」。以后在这里寻宝，还能找到%s。" % [choice[0],a.farm.items[choice[3]].name],18,BROWN,true)
		if h and not _solved(h) and h[1]==id:
			ui.btn(col,"查看藏宝图",_turn.bind(a,1),"chest","gold")
		for spot in markers(s):
			if not spot.done:
				ui.btn(col,"下一站   "+spot.name,_choose.bind(a,spot.id),"map","green")
				return
		ui.btn(col,"查看四季图鉴",_turn.bind(a,2),"book","green")
		return
	var near:=_at(a,id)
	var title=ui.h(col,6)
	ui.label(title,"二选一  ·  体力 −3",18,BROWN)
	ui.space(title)
	ui.sprite(title,"coin",24)
	ui.label(title,"+%d" % _reward(id),21,GREEN)
	for i in 2:
		var opt=data[6+i]
		var have=int(s.inv.get(opt[1],0))
		var can: bool=have>=opt[2] and s.energy>=3
		var line=ui.h(ui.panel(col,ui.frame("fff9de","d6b272",10,2,0,9)),6)
		var requirement=ui.fill(ui.v(line,2))
		var used=ui.h(requirement,5)
		ui.sprite(used,opt[1],25)
		ui.label(used,"用%s ×%d   现有 %d" % [a.farm.items[opt[1]].name,opt[2],mini(have,99999)],17,GREEN if have>=opt[2] else "a13527")
		var reward=ui.h(requirement,5)
		ui.sprite(reward,opt[3],25)
		ui.label(reward,"得%s ×%d" % [a.farm.items[opt[3]].name,opt[4]],17,INK)
		var b=ui.btn(line,opt[0],a.do.bind("expedition",["record",id,i,int(s.day)%1000000]),"","green" if not i else "gold",166,58)
		b.disabled=not near or not can
	if near:
		ui.label(col,"首次选择会决定本站日后的宝箱物产。",17,BROWN,true)
	else:
		ui.btn(col,"定位后点地图上的考察标记",_locate.bind(a,id),"map","green")

func _cache(a,row,h: Array):
	var ui=a.ui
	var s=a.farm.s
	var planet:=int(s.planet)
	var id:=int(h[1])
	var clue:=_trail(h[0],id)
	var won:=_solved(h)
	var near:=_at(a,id)
	var sheet=ui.v(ui.panel(row,ui.frame(PALETTES[planet][4],"233d38",16,3,2,17)),9)
	ui.center(ui.label(sheet,"北",19,"fff1b6"))
	var grid=ui.grid(sheet,3)
	for i in 9:
		var start: bool=clue.start==i
		var success: bool=won and i==clue.answer
		var scratched: bool=(h[2]&(1<<i))!=0
		var blank:=not start and not success and not scratched
		var symbol="chest" if success else "star" if start else "stone" if scratched else ""
		var b=ui.btn(grid,"" if not blank else "？",a.do.bind("expedition",["dig",id,i,int(s.day)%1000000]),symbol,"gold" if success or start else "cream",111,94)
		b.add_theme_constant_override("icon_max_width",55)
		b.add_theme_font_size_override("font_size",32)
		b.disabled=not blank or won or not near
		b.add_theme_color_override("icon_disabled_color",Color.WHITE)
		if not blank:
			b.add_theme_stylebox_override("disabled",ui.frame("205b52" if start or success else "adbdac","755038",11,2,3,7))
	ui.center(ui.label(sheet,"南",19,"fff1b6"))
	var col=_detail(ui,row)
	_intro(a,col,id,true)
	var prize:=_prize(s,id)
	var season:=_season(int(s.day))
	if won:
		ui.label(col,"宝箱已开启",25,GREEN)
		ui.label(col,"已盖上「%s」印章。明天会有新的线索。" % STAMPS[planet][season],20,INK,true)
		ui.btn(col,"查看四季图鉴",_turn.bind(a,2),"book","green")
	else:
		ui.label(col,"从金星起步，每次走一格，点终点挖宝。",19,INK,true)
		var path=ui.panel(col,ui.frame("fce09e","d5a358",12,2,1,11))
		ui.center(ui.label(path,clue.steps,26,INK))
		ui.label(col,"上北下南，左西右东。每挖一次消耗 1 点体力。",17,BROWN,true)
		if not near:
			ui.btn(col,"前往藏宝点",_locate.bind(a,id),"map","green")
	if not won:
		var line=ui.h(col,7)
		ui.sprite(line,prize[0],30)
		ui.label(line,"%s ×%d" % [a.farm.items[prize[0]].name,prize[1]],19,INK)
		ui.sprite(line,"coin",27)
		ui.label(line,"+%d" % prize[2],19,INK)
	ui.label(col,"%s季印章  ·  %s" % [SEASON[season],STAMPS[planet][season]],18,GREEN)
	ui.label(col,"每颗星球每天一箱，所有人共享。",17,BROWN,true)

func _album(a,body):
	var ui=a.ui
	var s=a.farm.s
	var n:int=s.get("expedition",{}).get("sites",{}).size()
	var strip=ui.h(ui.panel(body,ui.frame("275957","153c39",12,2,1,11)),8)
	ui.sprite(strip,"trophy",34)
	ui.label(strip,"标本  %d / 21" % n,20,"ffe2a4")
	ui.space(strip)
	ui.label(strip,"集齐标本奖励 840 星币。每星集齐四季印章，再得芯片 ×2 和 240 星币。",17,"fff8dc")
	var cards=ui.h(body,10)
	for planet in 3:
		var card=ui.v(ui.fill(ui.panel(cards,ui.frame("fff0c9","d6a264",11,2,2,16))),6)
		var title=ui.h(card,7)
		ui.sprite(title,["home","leaf","crystal"][planet],32)
		ui.label(title,NAMES[planet],22,INK)
		ui.space(title)
		ui.label(title,"%d / 7" % _count(s,planet),18,BROWN)
		var stamps=ui.h(card,6)
		var bits:=int(s.get("expedition",{}).get("seals",{}).get(str(planet),0))
		for i in 4:
			var seen=(bits&(1<<i))!=0
			var icon=ui.v(ui.fill(ui.panel(stamps,ui.frame(PALETTES[planet][5] if seen else "f6e7c3","ceac71",10,1,0,5))),0)
			var img=ui.sprite(icon,EMBLEMS[i],33)
			img.modulate.a=1. if seen else .26
			img.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
			ui.center(ui.label(icon,STAMPS[planet][i].left(2) if seen else SEASON[i],16,GREEN if seen else BROWN))
		for i in 7:
			var id:=planet*7+i
			var entry=ui.h(card,7)
			var seen:=_has(s,id)
			var picture=ui.sprite(entry,_icon(id),25)
			picture.modulate.a=1. if seen else .28
			ui.label(entry,SITES[id][3] if seen else "未记录",17,INK if seen else BROWN)
			ui.space(entry)
			ui.label(entry,"%02d" % (i+1),16,BROWN)
		if planet==int(s.planet):
			ui.btn(card,"查看路线",_turn.bind(a,0),"map","green",0,50)
		else:
			ui.btn(card,"打开星图",a.open.bind("map"),"rocket","cream",0,50)

func render(a,_page: String,body):
	var planet:=int(a.farm.s.planet)
	var h:=_hunt(a.farm.s,planet)
	if _view<0 and _pin>=0 and h and h[1]==_pin and not _solved(h):
		_tab=1
	_view=planet
	_focus(a,planet)
	_tabs(a,body)
	if _tab==2:
		_album(a,body)
		return
	var row=a.ui.h(body,12)
	if _tab==1 and h:
		_cache(a,row,h)
		return
	_chart(a,row,planet,h)
	var col=_detail(a.ui,row)
	if _tab==0:
		_site(a,col,_picked,h)
	else:
		a.ui.sprite(col,"chest",68).size_flags_horizontal=Control.SIZE_SHRINK_CENTER
		a.ui.center(a.ui.label(col,"解锁每日寻宝",24,INK))
		a.ui.label(col,"在这颗星球考察任意三处地标，每天就能在一处旧址找到宝箱。",20,INK,true)
		a.ui.label(col,"已考察 %d / 3   ·   新宝箱会带来当地的四季印章。" % _count(a.farm.s,planet),18,BROWN,true)
		a.ui.btn(col,"继续考察",_turn.bind(a,0),"map","green")

func build(a) -> void:
	render(a,"expedition",a.body)
