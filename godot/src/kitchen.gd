extends RefCounted
## Windmill counter. All room members see the same guests and share one till.
## Browsing, changing a plate or looking at tomorrow never touches farm state.

const Story = preload("res://src/story.gd")
const GUESTS = ["qiao", "su", "lu", "yu"]
const FAMILIES = ["烘焙", "沙拉", "浓汤", "煎烤", "甜点", "饭团"]
const ICONS = ["bread","carrot","stew","potato","berry","rice"]
const ROOMS = ["路边小摊", "风车小馆", "花园餐厅", "星光露台", "山谷长桌"]
const REQUESTS = [
	["bread","egg","wheat","tomato","pumpkin","milk"],
	["carrot","corn","berry","tomato","beet","grape"],
	["corn","milk","pumpkin","fish","egg","tomato"],
	["potato","carrot","fish","egg","pumpkin","trout"],
	["berry","grape","melon","milk","egg","juice"],
	["rice","egg","fish","corn","tomato","trout"],
]
const WISHES = [
	"上午拧了两百圈发条，肚子又开始报时了。",
	"种子袋先放你这儿，我来尝尝春天。",
	"锅铲交给你。今天我坐在窗边等开饭。",
	"邮包就靠在门口，吃完这盘还得赶船。",
]
const REPLIES = [
	["你烤的这一盘，比我的怀表还准时。", "听，钟又走了。再给我留个靠窗的位置。"],
	["想把这盘菜的颜色也收进观察簿。", "我把明年的第一垄留给这道菜了。"],
	["锅边最后那一点汤汁，留给我。", "下次开席，把你的桌子也搬过来吧。"],
	["我把这张菜单寄给了赤砂星的朋友。", "下回经过山谷，隔着云也能认出这缕炊烟。"],
]
const PRESENTS = [
	["copper","gear","chip"], ["seed_berry","seed_melon","rare_grape"],
	["egg","milk","trout"], ["fish","crystal","koi"],
]
const STAMPS = [1, 3, 7]
# Required stars, distinct dishes, coins and materials.
const EXPAND = [
	[7, 3, 110, {"wood":4,"stone":3}],
	[22, 8, 315, {"plank":6,"brick":3,"glass":2}],
	[48, 13, 680, {"gear":4,"iron":5,"cotton":5}],
	[90, 19, 1260, {"plate":5,"chip":2,"crystal":4}],
]
# Six columns of five unlockable recipes. The first ingredient is the garnish.
const BOOK = {
	"toast": ["麦香厚吐司", {"bread":1}, 42],
	"nest": ["流心蛋面包", {"egg":1,"flour":1}, 48],
	"flat": ["番茄薄底饼", {"tomato":2,"flour":1,"milk":1}, 61],
	"spiral": ["金瓜螺旋卷", {"pumpkin":1,"egg":1,"flour":2}, 75],
	"loaf": ["星莓皇冠包", {"rare_berry":1,"milk":1,"bread":1}, 94],

	"slaw": ["胡萝卜花园", {"carrot":2}, 22],
	"summer": ["夏日三色杯", {"corn":1,"tomato":1,"potato":1}, 34],
	"vine": ["葡萄田沙拉", {"grape":2,"beet":1,"milk":1}, 53],
	"orchard": ["蜜瓜晨露", {"melon":1,"berry":1,"juice":1}, 63],
	"garden": ["红宝石果园", {"rare_beet":1,"grape":2,"tomato":2}, 84],

	"chowder": ["金穗玉米羹", {"corn":1,"wheat":1}, 29],
	"gold": ["奶香南瓜汤", {"pumpkin":1,"milk":1}, 48],
	"sun": ["番茄蛋花汤", {"tomato":2,"egg":2,"carrot":1}, 56],
	"river": ["河湾鲜鱼汤", {"fish":2,"potato":2,"milk":1}, 73],
	"tureen": ["雪夜白浓汤", {"trout":1,"rare_potato":1,"stew":1}, 95],

	"chips": ["月牙薯角", {"potato":2}, 25],
	"grill": ["田野双拼", {"carrot":1,"pumpkin":1}, 35],
	"pan": ["渔夫煎鱼", {"fish":1,"tomato":1,"potato":1}, 52],
	"trout": ["松木烤鳟鱼", {"trout":1,"corn":2,"grape":1}, 78],
	"steak": ["金秋大拼盘", {"rare_pumpkin":1,"stew":1,"egg":1}, 97],

	"jam": ["双莓小挞", {"berry":2,"wheat":1}, 32],
	"pearl": ["葡萄奶冻", {"grape":2,"milk":1}, 47],
	"ice": ["瓜田雪顶", {"melon":1,"juice":1,"milk":1}, 59],
	"cake": ["星莓千层", {"berry":2,"flour":2,"egg":1}, 74],
	"jewel": ["紫晶慕斯", {"rare_grape":1,"juice":2,"milk":1}, 90],

	"ball": ["新米饭团", {"rice":2}, 25],
	"rice": ["金蛋饭团", {"egg":1,"rice":2}, 39],
	"sea": ["鲜鱼手卷", {"fish":1,"rice":2,"carrot":1}, 58],
	"lunch": ["车站便当", {"tomato":1,"corn":2,"rice":3}, 68],
	"bento": ["星河鳟鱼卷", {"trout":2,"rare_rice":1,"egg":1}, 100],
}
const CREAM = "fff5cf"
const INK = "533526"
const GREEN = "21695b"
const RED = "ad4329"
const GOLD = "985211"
const REV_MOD = 1100001

var _tab = 0
var _guest = 0
var _family = 0
var _chosen = ""
var _extra = false

func reset():
	_tab = 0
	_guest = 0
	_family = 0
	_chosen = ""
	_extra = false

func _fresh(day: int) -> Dictionary:
	return {"day":day, "orders":{}, "meal":"", "made":{}, "stars":0, "sold":0,
		"regulars":{}, "tier":0, "revision":0, "purchases":0}

func _state(s: Dictionary) -> Dictionary:
	if not s.has("kitchen"):
		return _fresh(int(s.day))
	var k: Dictionary = s.kitchen.duplicate(true)
	if k.day != s.day:
		k.day = int(s.day)
		k.orders.clear()
		k.meal = ""
	return k

func _group(id: String) -> int:
	return floori(BOOK.keys().find(id) / 5.0)

func _tier(id: String) -> int:
	return BOOK.keys().find(id) % 5

func _menu(style: int) -> Array:
	return BOOK.keys().slice(style * 5, style * 5 + 5)

func _style(day: int, seat: int) -> int:
	# A different pair of groups takes a break each day.
	return (seat + day - 1 + floori((day - 1) / 7.0) * 2) % 6

func _request(day: int, seat: int) -> String:
	var style = _style(day, seat)
	var n = (floori((day - 1) / 6.0) + (day - 1) * (seat + 1)) % 6
	return REQUESTS[style][n]

func _natural(id: String, ingredient: String) -> bool:
	return BOOK[id][1].has(ingredient) or BOOK[id][1].has("rare_" + ingredient)

func _num(v, low: int, high: int) -> bool:
	return (v is int or v is float) and is_finite(v) and v >= low and v <= high and v == int(v)

func validate(s: Dictionary) -> bool:
	if not s.has("kitchen"):
		return true
	var k = s.kitchen
	if not k is Dictionary or k.size() != _fresh(1).size() or not _num(s.get("day"), 1, 9007199254740991):
		return false
	if not _num(k.get("day"),1,int(s.day)) or not _num(k.get("tier"),0,4):
		return false
	var day = int(k.day)
	if not _num(k.get("sold"),0,day*4) or not _num(k.get("stars"),int(k.sold)*2,int(k.sold)*3):
		return false
	if not k.get("regulars") is Dictionary or not k.get("orders") is Dictionary or not k.get("made") is Dictionary:
		return false
	if not k.get("meal") is String or not _num(k.get("revision"),0,9007199254740991):
		return false
	var perfect = 0
	for guest in k.regulars:
		if guest not in GUESTS or not _num(k.regulars[guest],1,day):
			return false
		perfect += int(k.regulars[guest])
	if perfect != int(k.stars) - 2 * int(k.sold):
		return false
	var made = 0
	for id in k.made:
		if not id is String or not BOOK.has(id) or _tier(id) > k.tier or not _num(k.made[id],1,day*2):
			return false
		made += int(k.made[id])
	if not _num(k.get("purchases"),0,int(k.revision)) or made != k.revision - k.tier - k.purchases:
		return false
	if not _num(made - k.sold, int(not k.meal.is_empty()), day - int(k.meal.is_empty())):
		return false
	if not k.meal.is_empty() and not k.made.has(k.meal):
		return false
	if k.orders.size() > k.sold or int(k.sold) > (day-1)*4 + k.orders.size():
		return false
	for guest in k.orders:
		var plate = k.orders[guest]
		var seat = GUESTS.find(guest)
		if seat < 0 or not plate is Array or plate.size() != 2 or not plate[0] is String:
			return false
		if not k.made.has(plate[0]) or not _num(plate[1],2,3) or _group(plate[0]) != _style(day,seat):
			return false
		if k.made[plate[0]] < 1 + int(k.meal == plate[0]) or (plate[1] == 3 and not k.regulars.has(guest)):
			return false
	if k.tier > 0:
		var need = EXPAND[int(k.tier)-1]
		if k.stars < need[0] or k.made.size() < need[1]:
			return false
	return true

func _enough(s, cost) -> bool:
	for item in cost:
		if s.inv.get(item,0) < cost[item]:
			return false
	return true

func _quote(f, k, seat: int, id: String, extra: bool) -> Dictionary:
	var cost = BOOK[id][1].duplicate()
	var wish = _request(int(k.day),seat)
	var matches = _natural(id,wish)
	if extra and not matches:
		cost[wish] = 1
	var stars = 3 if matches or extra else 2
	var value = 0
	var seasonal = false
	for item in cost:
		value += cost[item] * f.price(item)
		var crop = item.trim_prefix("rare_")
		if f.crops.has(crop) and f.crops[crop].season == f.season():
			seasonal = true
	var mastered = k.made.get(id,0) >= 3
	var factor = 1.24 + .25 * (stars-2) + .08 * int(seasonal) + .05 * int(mastered)
	return {"cost":cost,"stars":stars,"coins":roundi(value*factor),"seasonal":seasonal,
		"mastered":mastered,"natural":matches,"wish":wish,"value":value}

func _basket(f, cost):
	var missing = {}
	var total = 0
	var names = []
	for item in cost:
		var needed = int(cost[item])-int(f.s.inv.get(item,0))
		if needed <= 0:continue
		if f.price(item,true) == 0:return {}
		missing[item] = needed
		total += f.price(item,true)*needed
		names.append("%s ×%d"%[f.items[item].name.left(6),needed])
	return {"goods":missing,"total":total,"text":"、".join(names)}

func _recipe_for(f,k,verb,id):
	if verb == "taste":
		return BOOK[id][1]
	for seat in GUESTS.size():
		var guest = GUESTS[seat]
		if verb in ["serve/"+guest,"extra/"+guest] and not k.orders.has(guest) and _group(id)==_style(k.day,seat):
			return _quote(f,k,seat,id,verb.begins_with("extra/")).cost
	return {}

func perform(a, args: Array) -> String:
	var f = a.farm
	var s = f.s
	if args.size() != 4 or not args[0] is String or not args[1] is String:
		return "订单无效"
	var k = _state(s)
	var today = int(s.day)%REV_MOD
	var serial = int(k.revision)%REV_MOD
	if not _num(args[2],today,today) or not _num(args[3],serial,serial):
		return "菜单已更新，请重新选菜"
	var action = args[0]
	var id = args[1]
	var reply = ""
	if action.begins_with("buy:"):
		if not BOOK.has(id) or _tier(id) > k.tier or action.count(":") != 2:
			return "请重新选菜"
		var ingredients = _recipe_for(f,k,action.get_slice(":",1),id)
		var cart = _basket(f,ingredients)
		if not cart or cart.total < 1 or str(cart.total)!=action.get_slice(":",2):
			return "库存变了，请重新确认价格"
		if s.money < cart.total:return "采购星币不足"
		s.money -= cart.total
		for item in cart.goods:f._gain(item,cart.goods[item])
		k.purchases += 1
		reply = "食材备齐 · 花了 %d 星币" % cart.total
	elif action == "expand":
		if id != "mill" or k.tier >= EXPAND.size():
			return "餐厅已建成"
		var need = EXPAND[int(k.tier)]
		if k.stars < need[0] or k.made.size() < need[1]:
			return "多试几道新菜，攒够口碑再扩建"
		if s.money < need[2] or not _enough(s,need[3]):
			return "扩建材料或星币不足"
		s.money -= need[2]
		for item in need[3]:
			s.inv[item] -= need[3][item]
		k.tier = int(k.tier)+1
		reply = "开张啦 · %s解锁六道新菜" % ROOMS[k.tier]
	else:
		if not BOOK.has(id) or _tier(id) > k.tier:
			return "请先扩建餐厅"
		var cost = BOOK[id][1]
		if action == "taste":
			if k.meal: return "今天已吃过工作餐"
			if s.energy >= 100: return "体力已满，留到干完农活吧"
			if not _enough(s,cost): return "食材不足"
			var gain = mini(100-int(s.energy),BOOK[id][2])
			s.energy += gain
			k.meal = id
			reply = "%s · 体力 +%d" % [BOOK[id][0],gain]
			f.stat("eat",1,0)
		else:
			var seat = GUESTS.find(action.trim_prefix("serve/").trim_prefix("extra/"))
			if seat < 0: return "订单无效"
			var guest = GUESTS[seat]
			if action not in ["serve/"+guest,"extra/"+guest]: return "订单无效"
			if k.orders.has(guest): return "这桌已经上菜"
			if _group(id) != _style(int(k.day),seat): return "请按客人点的菜系制作"
			var deal = _quote(f,k,seat,id,action.begins_with("extra/"))
			cost = deal.cost
			if not _enough(s,cost): return "食材不足"
			k.orders[guest] = [id,deal.stars]
			k.sold += 1
			k.stars += deal.stars
			s.money += deal.coins
			reply = "%s · +%d 星币 · 口碑 +%d" % [BOOK[id][0],deal.coins,deal.stars]
			if deal.stars == 3:
				var count = int(k.regulars.get(guest,0))+1
				k.regulars[guest] = count
				if s.has("story") and s.story.people[guest].talk > 0:
					a.story._improve(s,guest,1)
				if count in STAMPS:
					var gift = PRESENTS[seat][STAMPS.find(count)]
					f._gain(gift,1)
					reply += " · 获得" + f.items[gift].name
			f.stat("serve",1,5)
		for item in cost:
			s.inv[item] -= cost[item]
		k.made[id] = int(k.made.get(id,0))+1
		f.stat("cook",1,6 if k.made[id] == 1 else 2)
	k.revision = int(k.revision)+1
	s.kitchen = k
	a.audio.sound("reward" if action == "expand" else ("sell" if action.begins_with("buy:") else "craft"))
	return reply

# Hand-drawn shapes on a checked tablecloth. No sprite sheet is loaded for food.
class Plate extends Control:
	const FOOD = {"corn":"ffcb37","tomato":"ed5843","carrot":"fc8c30","beet":"bf3855",
		"berry":"e64358","pumpkin":"fb9530","potato":"ffd06d","grape":"a070bc",
		"egg":"f7b72d","milk":"fff9dd","melon":"99d872","rice":"fffbe4",
		"juice":"e46182","fish":"e48a55","trout":"f38d68","bread":"fdb944"}
	var group: int
	var tier: int
	var tint: Color

	func init(index: int, level: int, item: String):
		group = index
		tier = level
		tint = Color(FOOD.get(item.trim_prefix("rare_"),"efb157"))
		custom_minimum_size = Vector2(208,190)
		size_flags_vertical = SIZE_EXPAND_FILL
		mouse_filter = MOUSE_FILTER_IGNORE
		clip_contents = true
		return self

	func dot(x,y,r,col):
		draw_circle(Vector2(x,y),r,Color(col),true,-1,true)

	func ball(x,y,r,col):
		var tone = Color(col)
		dot(x,y+1,r+1,tone.darkened(.38))
		dot(x,y-1,r,tone)
		dot(x-r*.3,y-r*.45,maxf(r*.28,1.),tone.lightened(.59))

	func segment(x,y,u,v,weight,col):
		draw_line(Vector2(x,y),Vector2(u,v),Color(col),weight,true)

	func leaf(x,y,rot,hue):
		var pts = PackedVector2Array()
		for point in [Vector2(-10,0),Vector2(-4,-5),Vector2(3,-5),Vector2(10,0),Vector2(3,5),Vector2(-4,5)]:
			pts.append(Vector2(x,y)+point.rotated(rot))
		draw_colored_polygon(pts,Color(hue))
		draw_line(Vector2(x,y),Vector2(x,y)+Vector2(-9,0).rotated(rot),Color("c7ec78"),1.,true)

	func circle(r,col,w):
		draw_arc(Vector2.ZERO,r,0,TAU,80,Color(col),w,true)

	func patch(x,y,w,h,r,c):
		var box = StyleBoxFlat.new()
		box.bg_color = Color(c)
		box.set_corner_radius_all(r)
		box.anti_aliasing = true
		draw_style_box(box,Rect2(x,y,w,h))

	func _draw():
		var cloth = Color("b34a3e") if group % 2 == 0 else Color("27756b")
		draw_rect(Rect2(Vector2.ZERO,size),cloth)
		for i in range(0,ceili(maxf(size.x,size.y)),24):
			draw_rect(Rect2(i,0,12,size.y),Color("ffefc52d"))
			draw_rect(Rect2(0,i,size.x,12),Color("ffefc52d"))
		var scale_factor = minf(size.x/208.,size.y/194.)
		draw_set_transform(size*.5,0,Vector2.ONE*scale_factor)
		for x in [-92,92]:
			patch(x-3,-30,6,82,3,"80432d")
			patch(x-3,-34,6,68,3,"ffda93")
			patch(x-4,6,8,50,4,"773d2b")
			patch(x-2,7,4,44,2,"d77f42")
		for u in [-6,0,6]:
			segment(-92+u,-29,-92+u,-55,3,"fff1cc")
		patch(-99,-36,14,10,4,"ffde9f")
		patch(83,-54,18,28,10,"ffde9f")
		patch(87,-51,12,21,6,"fff3d1")
		dot(2,5,80,"42273271")
		dot(0,2,79,"6b3c30")
		dot(0,0,77,"e1b37d")
		dot(0,-3,75,"fff4de")
		circle(70,"dd8944",2)
		circle(65,"318273",3)
		dot(0,0,58,"e9d1a5")
		dot(1,3,56,"fff2d5")
		match group:
			0:
				patch(-41,-34,82,80,12,"713c26")
				patch(-40,-37,80,79,10,"db7727")
				patch(-36,-35,72,73,8,"ffc668")
				for x in [-20,0,20]:
					dot(x,-32,20,"a95320")
					dot(x,-34,17,"ef9432")
					dot(x,-33,14,"ffcc76")
				patch(-30,-30,60,62,9,"ffe59a")
				for i in 9:
					dot(-26 + (i*17)%54, -27 + (i*31)%58, 2, "e6ac55")
				if tier==0:
					patch(-16,-13,32,29,6,"efab48")
					patch(-15,-16,30,26,6,"fff6ae")
				elif tier==1:
					dot(5,1,24,"fffbe5")
					dot(-11,-7,18,"fffbe5")
					ball(3,-2,13,tint)
				else:
					for i in 5:
						ball(cos(i*TAU/5)*23,sin(i*TAU/5)*23,11,tint)
			1:
				for i in 18:
					var a = i*2.4
					var r = 48.*sqrt((i+1)/18.)
					leaf(cos(a)*r,sin(a)*r,a-.84,"3e994c" if i%2 else "82c952")
				for i in 12:
					var a = i*2.4
					var r = 39.*sqrt((i+1)/12.)
					ball(cos(a)*r,sin(a)*r,8+i%3,tint if i%3 else Color("ffe282"))
			2:
				dot(0,0,57,"8b452e")
				dot(0,-2,55,"ffe9ae")
				dot(0,-2,50,"82382b")
				dot(0,1,48,tint.darkened(.11))
				dot(0,5,44,tint)
				for i in 3:
					draw_arc(Vector2(1,2),16+8*i,i*2.05,i*2.05+4.,30,Color("fff4c7"),3.,true)
				for i in 9:
					ball(cos(i*2.4)*(22+2*i),sin(i*2.4)*(22+2*i),4,"da6d32" if i%3 else "fff7d5")
			3:
				for i in 4:
					var y = i*20-38
					patch(-39+abs(i-2)*4,y,79-abs(i-2)*7,18,9,"a14023")
					patch(-38+abs(i-2)*4,y-3,77-abs(i-2)*7,18,9,tint)
					for x in [-18,-7,4,15]:
						segment(x,y,x-4,y+10,3,"b75e2b")
				ball(34,23,11,"ea5033")
				ball(42,6,8,"f95a34")
			4:
				for i in 15:
					ball(cos(i*TAU/15)*42,sin(i*TAU/15)*42,10,"e49a43")
				dot(0,0,43,"b16532")
				dot(0,-2,41,"ffeeb5")
				for i in 11:
					ball(cos(i*TAU/11)*29,sin(i*TAU/11)*29,8,tint)
				ball(0,0,18,"ffffec")
				ball(-6,-4,9,tint)
			5:
				for offset in [Vector2(2,-19),Vector2(-23,14),Vector2(22,18)]:
					var x = offset.x
					var y = offset.y
					for i in 3:
						dot(x+(i-1)*10,y-15+abs(i-1)*15,16,"d79860")
						dot(x+(i-1)*10,y-17+abs(i-1)*15,15,"fffdf1")
					patch(x-21,y-14,42,25,8,"fffdf1")
					patch(x-11,y-4,22,20,3,"244c43")
					ball(x,y-14,7,tint if tier else Color("db4840"))
		leaf(-31,-37,.11,"529747")
		leaf(-26,-42,-1.1,"62ad51")
		leaf(-21,-34,1.2,"2c894b")
		leaf(29,31,-.4,"4ea549")
		leaf(25,26,.65,"6fae32")

func _select(a, index: int, seat: int = 0, family: int = 0, dish: String = "", extra: bool = false):
	_tab = index
	_guest = seat
	_family = family
	_chosen = dish
	_extra = extra
	a.refresh(false)

func _act(a, command: String, id: String, day: int, revision: int):
	a.do("kitchen", [command,id,day,revision])

func _action(a, k, command: String, id: String):
	return _act.bind(a,command,id,int(k.day)%REV_MOD,int(k.revision)%REV_MOD)

func _purchase(a,k,verb,id,cart):
	var note = "向集市补齐%s，合计 %d 星币。只买食材，稍后再开火。" % [cart.text,cart.total]
	a.ask(note,_action(a,k,"buy:%s:%d"%[verb,cart.total],id))

func build(a):
	render(a,"kitchen",a.body)

func _tint(ui, parent, color, edge, pad = 10):
	return ui.panel(parent,ui.frame(color,edge,14,2,2,pad))

func render(a, _page, body):
	var k = _state(a.farm.s)
	var ui = a.ui
	var tabs = ui.h(body,8)
	for i in 3:
		var names = ["今日来客   %d / 4" % k.orders.size(),"料理图鉴   %d / 30" % k.made.size(),"扩建与常客"]
		ui.fill(ui.btn(tabs,names[i],_select.bind(a,i),["stew","book","home"][i],"green" if _tab == i else "cream",0,54))
	var rep = ui.h(_tint(ui,tabs,"315756","1a4245"),6)
	ui.sprite(rep,"star",26)
	ui.label(rep,"口碑 %d" % k.stars,18,"ffdf93")
	match _tab:
		0: _service(a,k,body)
		1: _archive(a,k,body)
		2: _expand(a,k,body)

func _service(a,k,body):
	var ui = a.ui
	var row = ui.h(body,12)
	var guests = ui.v(row,8)
	var room = ui.v(_tint(ui,guests,"285a56","173e42",9),1)
	ui.center(ui.label(room,ROOMS[int(k.tier)],22,CREAM))
	ui.center(ui.label(room,"每天每桌一份",16,"aedfc9"))
	for i in 4:
		var npc = GUESTS[i]
		var done = k.orders.has(npc)
		var theme = "green" if _guest == i else ("cream" if done else "plain")
		var button = ui.btn(guests,"",_select.bind(a,0,i),"",theme,188,77)
		var map = AtlasTexture.new()
		map.atlas = preload("res://assets/portraits.png")
		map.region = Rect2((i+1)*256,0,256,256)
		var portrait = TextureRect.new()
		portrait.texture = map
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(portrait)
		ui.anchor(portrait,0,.5,0,.5,8,-35,75,32)
		var tag = ui.label(button,Story.PEOPLE[npc].name,21,CREAM if i == _guest else INK)
		ui.anchor(tag,0,0,1,0,80,5,-4,39)
		var choice = "已上菜" if done else FAMILIES[_style(int(k.day),i)]
		var order = ui.label(button,choice,17,"b6f3d2" if i == _guest else GREEN)
		ui.anchor(order,0,0,1,0,80,36,-4,63)
		if done:
			var stamp = ui.sprite(button,"check",26)
			ui.anchor(stamp,1,0,1,0,-38,12,-12,38)
	var side = ui.fill(ui.v(row,9))
	var selected = GUESTS[_guest]
	var style = _style(int(k.day),_guest)
	var wish = _request(int(k.day),_guest)
	var ready = k.orders.has(selected)
	var heading = ui.h(_tint(ui,side,"2a5857","183c41",12),10)
	var words = ui.fill(ui.v(heading,1))
	if ready:
		var score = int(k.orders[selected][1])
		ui.label(words,"口碑 +%d   ·   %s" % [score, "正合心意" if score==3 else "吃饱啦"],21,"ffdd89")
		ui.label(words,REPLIES[_guest][score-2],17,CREAM,true)
		ui.sprite(heading,"check",39)
	else:
		ui.label(words,"%s想吃%s，配上%s就能拿三星" % [Story.PEOPLE[selected].name,FAMILIES[style],a.farm.items[wish].name.left(6)],21,"ffdf94",true)
		ui.label(words,WISHES[_guest],17,CREAM,true)
		ui.sprite(heading,wish,45)
	var id = k.orders[selected][0] if ready else _recommended(a,k,style)
	_dish(a,k,side,id,selected)
	if not ready:
		_tray(a,k,side,style,id)
	else:
		var seats = ui.h(side,8)
		for i in 4:
			var seat = GUESTS[i]
			if not k.orders.has(seat):
				ui.fill(ui.btn(seats,"给%s上菜" % Story.PEOPLE[seat].name,_select.bind(a,0,i),ICONS[_style(int(k.day),i)],"gold",0,62))
		if k.orders.size()==4:
			ui.fill(ui.btn(seats,"今日收摊   ·   去做工作餐",_select.bind(a,1),"energy","green",0,62))
	ui.center(ui.label(side,"喜欢的配料可单独加一份。三星上菜能收集常客印章。",16,"67432c",true))

func _archive(a,k,body):
	var ui = a.ui
	var tabs = ui.h(body,7)
	for i in 6:
		ui.fill(ui.btn(tabs,FAMILIES[i],_select.bind(a,1,0,i),ICONS[i],"green" if _family == i else "cream",0,50))
	var id = _chosen if _chosen in _menu(_family) else _menu(_family)[0]
	_dish(a,k,body,id,"")
	_tray(a,k,body,_family,id)
	ui.center(ui.label(body,"每天可做一份工作餐恢复体力。每道菜累计做满三份，成为招牌菜，售价加成 5%。",17,"6b4329",true))

func _recommended(a,k,style):
	var chosen = _menu(style)
	if _chosen in chosen and _tier(_chosen)<=k.tier:
		return _chosen
	var best = chosen[0]
	var priority = -1
	for id in chosen:
		if _tier(id)>k.tier:break
		var rate = 10 * int(_enough(a.farm.s,BOOK[id][1])) + 4 * int(_natural(id,_request(int(k.day),_guest))) + 2 * int(not k.made.has(id))
		if rate > priority:
			priority = rate
			best = id
	return best

func _tray(a,k,parent,style,focus):
	var ui = a.ui
	var row = ui.h(parent,6)
	for id in _menu(style):
		var tier = _tier(id)
		var active = focus == id
		var done = k.made.get(id,0) >= 3
		var can = _enough(a.farm.s,BOOK[id][1])
		var theme = "green" if active else ("cream" if tier <= k.tier else "plain")
		var b = ui.fill(ui.btn(row,"",_select.bind(a,_tab,_guest,style,id),"",theme,0,77))
		b.disabled = tier > k.tier and _tab==0
		var name_label = ui.label(b,BOOK[id][0],18,CREAM if active else INK)
		ui.anchor(ui.center(name_label),0,0,1,0,2,6,-2,36)
		var status = "招牌" if done else ("做过 %d 次" % k.made[id] if k.made.has(id) else "可开火")
		if not can: status = "缺食材" if _tab==0 else ("未收录" if not k.made.has(id) else status)
		if tier>k.tier: status = "扩建 %d 次" % tier
		var tag = ui.label(b,status,16,"ffdf90" if active else (GREEN if tier <= k.tier and can else "84604a"))
		ui.anchor(ui.center(tag),0,0,1,0,2,36,-2,64)

func _supplies(a,parent,cost):
	var ui = a.ui
	var grid = ui.grid(parent,2)
	grid.add_theme_constant_override("h_separation",9)
	grid.add_theme_constant_override("v_separation",3)
	for item in cost:
		var amount = int(a.farm.s.inv.get(item,0))
		var enough = amount >= cost[item]
		var line = ui.fill(ui.h(grid,6))
		ui.sprite(line,item,30)
		var label = a.farm.items[item].name.left(6)
		var count = "99+" if amount > 99 else str(amount)
		ui.label(line,"%s  %s/%d" % [label,count,cost[item]],17,GREEN if enough else RED)

func _dish(a,k,parent,id,guest):
	var ui = a.ui
	var archive = guest.is_empty()
	var ready = k.orders.has(guest)
	var available = _tier(id) <= k.tier
	var info = BOOK[id]
	var deal = _quote(a.farm,k,_guest,id,_extra)
	var cost = info[1] if archive else deal.cost
	if ready:
		deal = _quote(a.farm,k,_guest,id,k.orders[guest][1]==3)
	var row = ui.h(_tint(ui,parent,"fff4d3","c3874b",12),16)
	row.custom_minimum_size.y = 199
	row.add_child(Plate.new().init(_group(id),_tier(id),info[1].keys()[0]))
	var box = ui.fill(ui.v(row,5))
	var head = ui.h(box,6)
	ui.label(head,info[0],25,INK)
	ui.space(head)
	if archive:
		ui.label(head,"已做 %d 次" % k.made.get(id,0),18,GOLD)
	else:
		var score = int(k.orders[guest][1]) if ready else deal.stars
		for i in score:ui.sprite(head,"star",26)
	if ready:
		ui.label(box,"今日已上菜   ·   做过 %d 次" % k.made.get(id,0),19,GREEN)
		var line = ui.h(box,7)
		for item in deal.cost:
			ui.sprite(line,item)
			ui.label(line,"× %d" % deal.cost[item],17,GOLD)
		ui.space(box).size_flags_vertical = Control.SIZE_EXPAND_FILL
		ui.btn(box,"查看常客回礼",_select.bind(a,2),"heart","green",0,52)
		return
	var note = ""
	if archive:
		note = "工作餐恢复 %d 体力   ·   当前 %d / 100" % [info[2],a.farm.s.energy]
	else:
		note = "原料值 %d" % deal.value
		if deal.seasonal:note += "   ·   当季 +8%"
		if deal.mastered:note += "   ·   招牌 +5%"
		if deal.natural:note += "   ·   自带配料"
	ui.label(box,note,17,GOLD,true)
	_supplies(a,box,cost)
	ui.space(box).size_flags_vertical = Control.SIZE_EXPAND_FILL
	var controls = ui.h(box,8)
	var missing = not _enough(a.farm.s,cost)
	var verb = "taste" if archive else (("extra/" if _extra else "serve/")+guest)
	if archive:
		if not available:
			ui.fill(ui.btn(controls,"扩建至%s解锁" % ROOMS[_tier(id)],_select.bind(a,2),"hammer","gold",0,56))
			return
		var hint = "做工作餐" if not k.meal else "今天已吃过"
		if not k.meal and a.farm.s.energy >= 100:hint = "体力已满"
		ui.fill(ui.btn(controls,hint,_action(a,k,"taste",id),"energy","green",0,56)).disabled = missing or not k.meal.is_empty() or a.farm.s.energy>=100
	else:
		if not deal.natural:
			var change = _select.bind(a,0,_guest,_group(id),id,not _extra)
			ui.btn(controls,"去配料" if _extra else "加配料",change,deal.wish,"green" if _extra else "cream",137,56)
		var caption = "上菜  +%d" % deal.coins
		ui.fill(ui.btn(controls,caption,_action(a,k,verb,id),"coin","gold",0,56)).disabled=missing
	if missing:
		var cart = _basket(a.farm,cost)
		if not cart:
			ui.btn(controls,"育种得精品",a.open.bind("breed"),"seed","sky",165,56)
		else:
			var buy = ui.btn(controls,"补齐 %d"%cart.total,_purchase.bind(a,k,verb,id,cart),"cart","sky",148,56)
			buy.disabled = a.farm.s.money < cart.total

func _expand(a,k,body):
	var ui = a.ui
	var tier = int(k.tier)
	var header = ui.h(_tint(ui,body,"255750","193b44",16),11)
	ui.sprite(header,"home",48)
	var history = ui.fill(ui.v(header,2))
	var title = ROOMS[tier] if tier==4 else ROOMS[tier]+"   →   "+ROOMS[tier+1]
	ui.label(history,title,23,CREAM)
	ui.label(history,"已接待 %d 人   ·   已解锁 %d 道料理" % [k.sold,(tier+1)*6],17,"b2e3c6")
	if tier<4:
		var need = EXPAND[tier]
		var ready = k.stars>=need[0] and k.made.size()>=need[1] and a.farm.s.money>=need[2] and _enough(a.farm.s,need[3])
		ui.label(header,"口碑 %d/%d    图鉴 %d/%d" % [k.stars,need[0],k.made.size(),need[1]],18,"ffdc90")
		ui.btn(header,"扩建  %d" % need[2],_action(a,k,"expand","mill"),"coin","gold",158,57).disabled=not ready
		var costs = ui.h(_tint(ui,body,"fff2ce","c48f55",10),9)
		ui.sprite(costs,"hammer",31)
		ui.label(costs,"所需材料",19,INK)
		for piece in need[3]:
			ui.space(costs)
			ui.sprite(costs,piece,30)
			var amount = int(a.farm.s.inv.get(piece,0))
			ui.label(costs,"%s  %d/%d" % [a.farm.items[piece].name.left(5),amount,need[3][piece]],18,GREEN if amount>=need[3][piece] else RED)
	else:
		ui.sprite(header,"trophy",48)
		ui.label(header,"全部新菜已解锁",19,"ffdf90")
	var heading = ui.h(body,9)
	ui.label(heading,"常客回礼",22,INK)
	ui.label(heading,"每次三星上菜盖一枚印章，已结识的伙伴好感 +1，回礼自动入包。",17,INK,true)
	var group = ui.grid(body,2)
	for i in 4:
		var count = int(k.regulars.get(GUESTS[i],0))
		var card = ui.v(_tint(ui,ui.fill(ui.v(group,0)),"fff1cd","c3874b",9),5)
		var top = ui.h(card,6)
		ui.sprite(top,"heart",28)
		ui.label(top,Story.PEOPLE[GUESTS[i]].name,20)
		ui.space(top)
		ui.label(top,"累计 %d 枚" % count,17,GREEN)
		var items = ui.h(card,8)
		for j in STAMPS.size():
			var won = count >= STAMPS[j]
			var reward = PRESENTS[i][j]
			var tag = ui.fill(ui.h(items,3))
			ui.sprite(tag,reward,26)
			var text = ("已领" if won else "%d 枚"%STAMPS[j])+" "+a.farm.items[reward].name.left(4)
			ui.label(tag,text,15,GREEN if won else GOLD)
