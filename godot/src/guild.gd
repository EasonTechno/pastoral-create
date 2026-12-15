extends RefCounted
## The council's order board, public works, shipping ledger and token shop.
## The only write path is perform(). Quotes come from the authoritative farm.
## A farm without this optional record is an untouched pre-council save.

const CREAM := "fff6d8"
const INK := "263e40"
const TEAL := "1e6b5d"
const RUST := "a33829"
const MUTED := "75533b"
const BRASS := "994b21"
const LEVELS := [0, 6, 16, 36, 72, 128, 204]
const TITLES := ["新芽社员", "田间行商", "谷仓管事", "商队领航", "星穗理事", "远洋会长", "星港领主"]
const LIMIT := 9007199254740991
const REV_MOD := 1100001

# Each daily line has a separate calendar. Unlocking a new line never replaces
# a previously quoted manifest. All farms on a given date see the same needs.
const ORDERS := {
 "field": [
  ["磨坊的晨班", {"wheat":4}],
  ["莉露的汤锅", {"carrot":3, "potato":2}],
  ["野餐的饭团", {"rice":4, "carrot":1}],
  ["花园试吃会", {"tomato":3, "corn":3}],
  ["河岸烤摊", {"corn":4, "potato":2}],
  ["秋灯雕刻课", {"pumpkin":3, "beet":1}],
  ["树下的午茶", {"berry":3, "grape":2}],
  ["旅人消暑茶", {"melon":2, "berry":1}],
  ["苏芽的苗圃", {"beet":4, "cotton":2}],
  ["雪夜的小灶", {"potato":6, "tomato":2}],
  ["春种交换会", {"rice":4, "wheat":4}],
 ],
 "kitchen": [
  ["早市的热汤", {"carrot":2, "potato":3}],
  ["牧场布丁", {"egg":2, "milk":1}],
  ["旧车站的午餐", {"bread":2, "juice":1}],
  ["渔家晚饭", {"fish":2, "rice":3}],
  ["风车下的餐桌", {"stew":2, "bread":1}],
  ["月光蛋糕", {"flour":3, "egg":2, "berry":2}],
  ["给邮差的便当", {"trout":2, "tomato":4}],
  ["焦糖甜点", {"beet":3, "flour":2, "milk":2}],
  ["港口迎宾宴", {"pumpkin":3, "fish":2, "juice":3}],
 ],
 "maker": [
  ["集市的新长凳", {"wood":5, "stone":4}],
  ["校时用的铜环", {"gear":2, "copper":2}],
  ["食堂新灶台", {"brick":5, "iron":2}],
  ["回廊的窗", {"plank":8, "glass":4}],
  ["井边护栏", {"fence":6, "iron":1}],
  ["夜航信标", {"lamp":2, "glass":3}],
  ["送货的传送带", {"belt":8, "gear":1}],
  ["首班矿车", {"chest":2, "gear":2, "iron":4}],
 ],
 "fair": [
  ["手作集的彩灯", {"lamp":4, "glass":5, "wool":3}],
  ["春日花车", {"cotton":8, "plank":12, "gear":4}],
  ["星环观测夜", {"glass":8, "plate":4, "chip":1}],
  ["红砂矿展", {"crystal":3, "copper":8, "iron":6}],
  ["赏鱼大会", {"koi":2, "trout":4, "fish":6}],
  ["丰收长桌", {"stew":3, "bread":5, "juice":4}],
  ["河滩电影院", {"solar":2, "cable":8, "chip":2}],
  ["冰河夜市", {"grape":9, "melon":6, "juice":5}],
  ["星穗机械展", {"assembler":1, "gear":4, "iron":4}],
  ["大棚里的春天", {"sprinkler":2, "glass":12, "plank":8}],
  ["花田织锦", {"cotton":12, "wool":4, "berry":5}],
  ["育种博览会", {"rare_wheat":2, "wheat":16, "flour":4}],
  ["穿过田野的信", {"belt":8, "ironBox":1, "cable":8}],
 ],
}
# Title, ticket reward, required lifetime renown, icon.
const LINES := {
 "field":["田园", 2, 0, "wheat"],
 "kitchen":["餐车", 3, 0, "stew"],
 "maker":["工坊", 3, 2, "gear"],
 "fair":["盛会", 6, 16, "trophy"],
}
# Tier 2 also grants a choice. Either path can be changed later for tickets.
# Stage fields: upgrade, renown, fee, materials, repeat benefit.
const SITES := {
 "market": {
  "name":"河畔集市", "icon":"cart", "story":"给摊位撑起布篷，让早班渡船捎上第一篮新麦。",
  "steps":[
   ["彩布货棚",0,90,{"wood":6,"stone":4},"开通渡船 · 委托报酬 +10%"],
   ["临水灯市",12,350,{"cotton":8,"lamp":2,"brick":6},"委托报酬 +20%"],
   ["百家长廊",65,1250,{"plank":32,"glass":18,"wool":6},"委托报酬 +30%"],
  ],
  "paths":[["拍卖席","委托再加 8% 星币"],["票号","每单多 1 张商票"]],
 },
 "mill": {
  "name":"山谷风车", "icon":"flour", "story":"让风帆重新吃满山风，把面粉送上北行的列车。",
  "steps":[
   ["补好帆布",6,150,{"flour":3,"plank":6,"iron":2},"开通列车 · 商路报酬 +10%"],
   ["换装机芯",24,540,{"gear":6,"plate":3,"brick":6},"商路报酬 +20%"],
   ["金穗风帆",88,1600,{"plate":12,"gear":15,"cotton":20},"商路报酬 +30%"],
  ],
  "paths":[["联合货运","出发时再加 15% 星币"],["机修所","每次带回 2 个齿轮"]],
 },
 "tower": {
  "name":"钟楼邮局", "icon":"clock", "story":"在塔顶架起导航灯，迎接越过星环的第一艘飞艇。",
  "steps":[
   ["星光信标",16,280,{"gear":3,"glass":5,"copper":6},"开通飞艇 · 每趟多 1 票"],
   ["空港栈桥",48,870,{"chip":3,"iron":10,"glass":8},"每趟多 2 票"],
   ["星环之眼",128,2400,{"crystal":12,"chip":8,"plate":15},"每趟多 3 票"],
  ],
  "paths":[["顺风图","长途商路缩短 1 天"],["观星台","每次带回 1 颗星晶"]],
 },
 "cottage": {
  "name":"暖灯农舍", "icon":"home", "story":"缝好窗边的软垫，留一张桌子给忙碌的送货人。",
  "steps":[
   ["炉边小桌",2,120,{"egg":2,"bread":1,"wood":5},"每次交付委托恢复 4 体力"],
   ["屋檐花园",18,390,{"plank":8,"milk":3,"wool":3},"每次交付委托恢复 8 体力"],
   ["丰收客栈",72,1100,{"stew":8,"cotton":12,"brick":14},"每次交付委托恢复 12 体力"],
  ],
  "paths":[["外带餐盒","交单附赠 1 份面包"],["牧场直送","交单附赠 1 份牛奶"]],
 },
}
# Each return advances its route to the next cargo manifest.
const ROUTES := {
 "river":{
  "name":"白帆渡船", "to":"芦花港", "site":"market", "days":1, "pay":128, "tickets":3,
  "cargo":[{"wheat":6,"carrot":3}, {"rice":5,"egg":2}, {"bread":2,"juice":2}, {"fish":4,"corn":5}],
  "item":"glass","qty":2, "tint":"bce7d6", "rim":"6daba1",
 },
 "rail":{
  "name":"铜铃列车", "to":"松针岭", "site":"mill", "days":2, "pay":136, "tickets":5,
  "cargo":[{"iron":5,"gear":2,"plank":8}, {"brick":8,"glass":8,"copper":5}, {"belt":12,"iron":4,"coal":6}, {"plate":4,"wool":3,"cable":8}],
  "item":"crystal","qty":2, "tint":"f8d4a3", "rim":"c08358",
 },
 "sky":{
  "name":"星穗飞艇", "to":"星环驿", "site":"tower", "days":3, "pay":145, "tickets":8,
  "cargo":[{"chip":2,"juice":4,"bread":4}, {"crystal":6,"wool":4,"stew":3}, {"plate":6,"gear":5,"solar":2}, {"chip":4,"cotton":12,"melon":6}],
  "item":"chip","qty":3, "tint":"d9dbf7", "rim":"9290c4",
 },
}
# Ticket shop packages use ordinary items so crafting, sale and placement all
# work the same way as for goods obtained without the guild.
const GOODS := {
 "tools":["修缮木箱",4,0,0,{"plank":8,"brick":3,"glass":2}],
 "farm":["田间水站",7,6,0,{"sprinkler":1,"solar":1,"cable":3}],
 "rail":["货运列车",10,16,1,{"belt":12,"ironBox":1,"gear":3}],
 "fine":["星晶精炼",14,36,2,{"refinery":1,"compressor":1}],
 "harvest":["自动农田",20,72,2,{"harvester":1,"battery":1,"fastBelt":4}],
 "power":["恒星电站",32,128,3,{"reactor":1,"crystal":4}],
}

var _page := 0
var _site := "market"
var _seed := 0

func reset() -> void:
 _page=0
 _site="market"
 _seed=0

static func _record(s:Dictionary) -> Dictionary:
 return s.get("guild",{"v":1,"rev":0,"renown":0,"tickets":0,"sites":{},"choices":{},"last":{},"trips":{},"rounds":{}})

static func rank(s:Dictionary,id:String) -> int:
 return int(s.get("guild",{}).get("sites",{}).get(id,0))

static func _path(g:Dictionary,id:String) -> int:
 return int(g.choices.get(id,0))

static func _whole(value,lo:int,hi:int) -> bool:
 return (value is int or value is float) and is_finite(value) and value>=lo and value<=hi and int(value)==value

func validate(s:Dictionary) -> bool:
 if not s.has("guild"):return true
 var g=s.guild
 if not g is Dictionary or g.size()!=9:return false
 if not _whole(g.get("v"),1,1) or not _whole(g.get("rev"),0,REV_MOD-1):return false
 if not _whole(g.get("renown"),0,LIMIT) or not _whole(g.get("tickets"),0,int(g.renown)):return false
 if not _whole(s.get("day"),1,LIMIT):return false
 for key in ["sites","choices","last","trips","rounds"]:
  if not g.get(key) is Dictionary:return false
 for key in g.sites:
  if not SITES.has(key) or not _whole(g.sites[key],1,3):return false
  if g.renown<SITES[key].steps[int(g.sites[key])-1][1]:return false
 for key in g.choices:
  if not SITES.has(key) or g.sites.get(key,0)<2 or not _whole(g.choices[key],1,2):return false
 for key in g.last:
  if not LINES.has(key) or not _whole(g.last[key],1,int(s.day)) or g.renown<LINES[key][2]:return false
 for key in g.rounds:
  if not ROUTES.has(key) or not _whole(g.rounds[key],1,int(s.day)-1):return false
  if not g.sites.has(ROUTES[key].site):return false
 for key in g.trips:
  var t=g.trips[key]
  if not ROUTES.has(key) or not g.sites.has(ROUTES[key].site):return false
  if not t is Dictionary or t.size()!=6:return false
  if not _whole(t.get("start"),1,int(s.day)) or not _whole(t.get("days"),maxi(1,ROUTES[key].days-1),ROUTES[key].days):return false
  if not _whole(t.get("money"),1,1000000000) or not _whole(t.get("tickets"),ROUTES[key].tickets,ROUTES[key].tickets+3):return false
  if not t.get("gears") is bool or not t.get("gem") is bool:return false
 return true

# Client buttons capture both the order day and the shared ledger revision.
# The host won't spend another player's changed quote or charge a double tap.
static func _args(s:Dictionary,op:String,id:String) -> Array:
 return [op,id,int(_record(s).rev),int(s.day)%REV_MOD]

static func _worth(f,cost:Dictionary) -> int:
 var subtotal=0
 for item in cost:
  subtotal+=int(f.price(item))*int(cost[item])
 return subtotal

static func _short(f,cost:Dictionary) -> String:
 for id in cost:
  var n=int(cost[id])-int(f.s.inv.get(id,0))
  if n>0:return "还缺%s ×%d"%[f.items[id].name,n]
 return ""

static func _pay(f,cost:Dictionary) -> void:
 for key in cost:f.s.inv[key]=int(f.s.inv[key])-int(cost[key])

static func _line(f,g:Dictionary,id:String) -> Dictionary:
 var pool=ORDERS[id]
 var order=pool[(int(f.s.day)-1)%pool.size()]
 var rate=115+rank(f.s,"market")*10+(8 if _path(g,"market")==1 else 0)
 return {"title":order[0],"cargo":order[1],"money":ceili(_worth(f,order[1])*rate/100.0),
  "tickets":LINES[id][1]+int(_path(g,"market")==2)}

static func _manifest(_f,g:Dictionary,id:String) -> Dictionary:
 var route=ROUTES[id]
 var times=int(g.rounds.get(id,0))
 var cargo=route.cargo[times%route.cargo.size()].duplicate()
 var tier=mini(2,times/4)
 for key in cargo:cargo[key]=int(cargo[key])*(tier+1)
 return cargo

static func _trip(f,g:Dictionary,id:String,cargo:Dictionary) -> Dictionary:
 var route=ROUTES[id]
 var percent=route.pay+rank(f.s,"mill")*10+(15 if _path(g,"mill")==1 else 0)
 return {"start":int(f.s.day),"days":maxi(1,route.days-int(_path(g,"tower")==1)),
  "money":ceili(_worth(f,cargo)*percent/100.),"tickets":route.tickets+rank(f.s,"tower"),
  "gears":_path(g,"mill")==2,"gem":_path(g,"tower")==2}

static func _returns(g:Dictionary,id:String,t:Dictionary) -> Dictionary:
 var route=ROUTES[id]
 var turns=int(g.rounds.get(id,0))
 var qty=route.qty*(1+mini(2,turns/4))*(2 if turns%3==2 else 1)
 var items={route.item:qty}
 if t.gears:items["gear"]=2
 if t.gem:items["crystal"]=int(items.get("crystal",0))+1
 return items

static func _strings(f,cost:Dictionary) -> String:
 var names=[]
 for id in cost:names.append("%s ×%d"%[f.items[id].name,cost[id]])
 return "、".join(names)

static func _reward(f,g:Dictionary,cash:int,tickets:int,items:Dictionary) -> void:
 f.s.money=int(f.s.money)+cash
 g.renown=int(g.renown)+tickets
 g.tickets=int(g.tickets)+tickets
 for key in items:f._gain(key,int(items[key]))

func perform(a,args:Array) -> String:
 var f=a.farm
 var s=f.s
 if args.size()!=4 or not args[0] is String or not args[1] is String or not _whole(args[2],0,REV_MOD-1) or not _whole(args[3],0,REV_MOD-1):
  return "商会操作无效"
 if not validate(s):return "商会账册有误"
 var op=args[0]
 var id=args[1]
 var g=_record(s)
 if args[2]!=g.rev or args[3]!=int(s.day)%REV_MOD:return "商会已更新，请核对新报价"
 var result=""
 match op:
  "order":
   if not LINES.has(id) or g.renown<LINES[id][2]:return "声望不足，先交付普通委托"
   if g.last.get(id,0)==s.day:return "今天已交付，明天再来"
   var offer=_line(f,g,id)
   var shortage=_short(f,offer.cargo)
   if shortage:return shortage
   var extra={}
   var bonus=_path(g,"cottage")
   if bonus:extra["bread" if bonus==1 else "milk"]=1
   _pay(f,offer.cargo)
   _reward(f,g,offer.money,offer.tickets,extra)
   g.last[id]=int(s.day)
   s.energy=mini(100,int(s.energy)+rank(s,"cottage")*4)
   result="交付完成 · +%d 星币 · +%d 商票"%[offer.money,offer.tickets]
   if extra:result+=" · "+_strings(f,extra)
  "repair":
   if not SITES.has(id):return "没有这处地标"
   var stage=rank(s,id)
   if stage>=3:return "地标已修缮完毕"
   var step=SITES[id].steps[stage]
   if g.renown<step[1]:return "还需 %d 声望"%(step[1]-int(g.renown))
   if s.money<step[2]:return "还差 %d 星币"%(step[2]-int(s.money))
   var shortage=_short(f,step[3])
   if shortage:return shortage
   _pay(f,step[3])
   s.money=int(s.money)-step[2]
   g.sites[id]=stage+1
   result="已修好%s · %s"%[step[0],step[4]]
   if stage==1:result+=" · 请选择经营方向"
  "path1","path2":
   if not SITES.has(id) or rank(s,id)<2:return "修到 2 级再选择经营方向"
   var n=1 if op=="path1" else 2
   if n==_path(g,id):return "正在经营该方向"
   var fee=4 if _path(g,id)>0 else 0
   if g.tickets<fee:return "改换方向需要 4 张商票"
   g.tickets=int(g.tickets)-fee
   g.choices[id]=n
   result="开始经营%s · %s"%SITES[id].paths[n-1]
  "send":
   if not ROUTES.has(id):return "没有这条商路"
   if g.trips.has(id):return "这条商路已有货物在途"
   if rank(s,ROUTES[id].site)<1:return "请先修缮"+SITES[ROUTES[id].site].name
   var cargo=_manifest(f,g,id)
   var shortage=_short(f,cargo)
   if shortage:return shortage
   var trip=_trip(f,g,id,cargo)
   if trip.money<=0 or trip.money>1000000000:return "货物报价超出范围"
   _pay(f,cargo)
   g.trips[id]=trip
   result="%s已出发 · %d 天后回港"%[ROUTES[id].name,trip.days]
  "collect":
   if not g.trips.has(id):return "商队还未出发"
   var trip=g.trips[id]
   var remaining=int(trip.days)-(int(s.day)-int(trip.start))
   if remaining>0:return "还需 %d 天回港"%remaining
   var extra=_returns(g,id,trip)
   _reward(f,g,int(trip.money),int(trip.tickets),extra)
   g.trips.erase(id)
   g.rounds[id]=int(g.rounds.get(id,0))+1
   result="已回港 · +%d 星币 · +%d 商票 · %s"%[trip.money,trip.tickets,_strings(f,extra)]
  "buy":
   if not GOODS.has(id):return "没有这份礼盒"
   var offer=GOODS[id]
   if g.renown<offer[2] or s.tech<offer[3]:return "请先达到所需声望与科技"
   if g.tickets<offer[1]:return "商票不足"
   g.tickets=int(g.tickets)-offer[1]
   _reward(f,g,0,0,offer[4])
   result="已兑换 · "+offer[0]
  "seeds":
   if not f.crops.has(id) or not s.strains.has(id):return "没有这个品种"
   if g.renown<16:return "获得 16 声望后可兑换"
   if g.tickets<8:return "需要 8 张商票"
   if s.strains[id].size()>60:return "优选种袋快满了，先播种吧"
   g.tickets=int(g.tickets)-8
   for i in 3:s.strains[id].push_front([2,2,0])
   result="优质丰产、特早熟、耐旱 · %s优选种 ×3"%f.crops[id].name
  _:return "商会操作无效"
 g.rev=(int(g.rev)+1)%REV_MOD
 s.guild=g
 f.stat("guild_"+op,1,18 if op in ["repair","collect"] else (8 if op=="order" else 0))
 if "audio" in a and a.audio:a.audio.sound("reward")
 return result

# Shop and ledger views. All command buttons bind immutable quotes; navigation
# and illustration state stay local and never touch a farm's simulation RNG.
func build(a) -> void:
 render(a,"guild",a.body)

func _turn(a,index:int) -> void:
 _page=index
 a.refresh(false)

func _inspect(a,id:String) -> void:
 _site=id
 _turn(a,1)

func _cycle(a,dir:int) -> void:
 _seed=posmod(_seed+dir,a.farm.crops.size())
 a.refresh()

static func _quote(a,op:String,id:String,question:String="") -> Callable:
 var payload=_args(a.farm.s,op,id)
 if question.is_empty():return a.do.bind("guild",payload)
 return a.ask.bind(question,a.do.bind("guild",payload))

static func _card(ui,to,fill:String="fff6d9",border:String="d7ab69",pad:int=14):
 return ui.panel(to,ui.frame(fill,border,14,2,2,pad))

static func _button(ui,row,title:String,cb,kind:String,minimum:int,enabled:=true):
 var b=ui.btn(row,title,cb,"",kind,minimum,55)
 b.disabled=not enabled
 b.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 return b

static func _ink(ui,row,id:String,text:String,tone:String=INK,size:=18):
 var box=ui.h(row,5)
 ui.sprite(box,id,size+7)
 return ui.label(box,text,size,tone)

static func _stock(ui,row,f,cost:Dictionary):
 for item in cost:
  var have=int(f.s.inv.get(item,0))
  var enough=have>=cost[item]
  var amount="×%d"%cost[item] if enough else "%d/%d"%[have,cost[item]]
  _ink(ui,row,item,"%s %s"%[f.items[item].name,amount],TEAL if enough else RUST,18)

static func _num(value:int) -> String:
 if value>=100000000:return "%.1f亿"%(value/100000000.)
 if value>=100000:return "%.1f万"%(value/10000.)
 return str(value)

func _header(a,parent,g):
 var ui=a.ui
 var s=a.farm.s
 var level=0
 while level<LEVELS.size()-1 and g.renown>=LEVELS[level+1]:level+=1
 var band=ui.h(_card(ui,parent,"234b4b","173a3e",9),10)
 _art(band,"seal",67,53)
 var plaque=ui.v(band,0)
 ui.label(plaque,TITLES[level],21,"ffdc85")
 var renown="声望 %s"%_num(int(g.renown))
 if level<LEVELS.size()-1:renown+=" / %d"%LEVELS[level+1]
 ui.label(plaque,renown,17,"c2f1d1")
 var left=Control.new()
 left.mouse_filter=Control.MOUSE_FILTER_IGNORE
 left.custom_minimum_size=Vector2(6,0)
 band.add_child(left)
 var text=[
  "每日换单，交货赚商票。每张商票也提升 1 点声望。",
  "修好地标，全庄共享收益。升至 2 级可选经营方向。",
  "回农舍休息可推进一天。商队回港后货款永久保留。",
  "花掉商票不会降低声望。礼盒可重复兑换。",
 ]
 ui.label(band,text[_page],18,"fff5da",true)
 var tickets=_card(ui,band,"fece76","f6ae54",10)
 tickets.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 var row=ui.h(tickets,8)
 _art(row,"ticket",40,31)
 ui.label(row,"商票  %s"%_num(int(g.tickets)),20,"653623")
 var tabs=ui.h(parent,8)
 var ready=0
 for id in g.trips:
  var pay=g.trips[id]
  if int(s.day)-int(pay.start)>=pay.days:ready+=1
 var names=["今日委托","小镇修缮","商路"+("  ·  %d 趟回港"%ready if ready else "运输"),"商票铺"]
 for i in 4:
  var icon=["book","craft","map","market"][i]
  var b=ui.fill(ui.btn(tabs,names[i],_turn.bind(a,i),icon,"green" if _page==i else "cream",0,52))
  b.icon=_icons.get_badge(icon,ui)
  b.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func render(a,_page_id:String,body) -> void:
 var g=_record(a.farm.s)
 _header(a,body,g)
 match _page:
  0:_orders(a,body,g)
  1:_repair(a,body,g)
  2:_routes(a,body,g)
  3:_shop(a,body,g)

func _orders(a,body,g):
 var ui=a.ui
 var f=a.farm
 for id in LINES:
  var line=LINES[id]
  var offer=_line(f,g,id)
  var ready=_short(f,offer.cargo).is_empty()
  var done=g.last.get(id,0)==f.s.day
  var locked=g.renown<line[2]
  var paper="e1eed1" if done else ("eee4c9" if locked else CREAM)
  var card=_card(ui,body,paper,"84ad7f" if done else "cfaa70",12)
  var row=ui.h(card,15)
  var tint={"field":"d3e8a7","kitchen":"ffd3a4","maker":"bce6de","fair":"dadbf9"}[id]
  var badge=_card(ui,row,tint,"ffffff73",9)
  badge.size_flags_vertical=Control.SIZE_SHRINK_CENTER
  var tag=ui.h(badge,5)
  ui.sprite(tag,"check" if done else line[3],33)
  ui.label(tag,line[0],19,INK)
  var lines=ui.fill(ui.v(row,3))
  var title=ui.h(lines,14)
  ui.label(title,offer.title,21,INK)
  ui.space(title)
  _ink(ui,title,"coin","+%d"%offer.money,BRASS)
  ui.label(title,"商票 +%d"%offer.tickets,18,TEAL)
  if done:
   ui.label(lines,"已经签收，明天再来取新单。",18,TEAL)
  else:
   _stock(ui,ui.h(lines,15),f,offer.cargo)
  if done:
   _button(ui,row,"已交付",Callable(),"cream",147,false)
  elif locked:
   _button(ui,row,"%d 声望开启"%line[2],Callable(),"cream",147,false)
  else:
   _button(ui,row,"交付" if ready else "备货中",_quote(a,"order",id),"gold",147,ready)

func _repair(a,body,g):
 var ui=a.ui
 var f=a.farm
 var s=f.s
 var columns=ui.h(body,12)
 var list=ui.v(columns,8)
 for id in SITES:
  var info=SITES[id]
  var n=rank(s,id)
  var b=ui.btn(list,"%s    %d / 3"%[info.name,n],_inspect.bind(a,id),info.icon,"green" if id==_site else "cream",242,77)
  b.add_theme_constant_override("h_separation",18)
 var site=SITES[_site]
 var stage=rank(s,_site)
 var card=ui.fill(_card(ui,columns,CREAM,"c28b4d",15))
 var right=ui.v(card,8)
 var title=ui.h(right,8)
 ui.label(title,site.name,24,INK)
 ui.space(title)
 for i in 3:
  var label=ui.label(title,"  %d  "%(i+1),18,"fff5da" if i<stage else MUTED)
  label.add_theme_stylebox_override("normal",ui.frame("2b7664" if i<stage else "e8d6ad","c59863",8,0,0,3))
 var benefit=site.story if not stage else "生效中   ·   "+site.steps[stage-1][4]
 ui.label(right,benefit,18,TEAL,true)
 var step_box=ui.v(_card(ui,right,"fae6b7","e0b66a",11),6)
 if stage<3:
  var step=site.steps[stage]
  var name_row=ui.h(step_box,8)
  ui.label(name_row,"%d 级   %s"%[stage+1,step[0]],21,INK)
  ui.space(name_row)
  ui.label(name_row,step[4],17,BRASS)
  _stock(ui,ui.h(step_box,12),f,step[3])
  var action=ui.h(step_box,9)
  _ink(ui,action,"coin","%d 星币"%step[2],TEAL if s.money>=step[2] else RUST)
  if step[1]>0:
   ui.label(action,"  %d 声望"%step[1],18,TEAL if g.renown>=step[1] else RUST)
  ui.space(action)
  var allowed=s.money>=step[2] and g.renown>=step[1] and _short(f,step[3]).is_empty()
  var question="交付所示材料和 %d 星币，修缮%s吗？"%[step[2],site.name]
  _button(ui,action,"开始修缮" if allowed else "尚未集齐",_quote(a,"repair",_site,question),"gold",160,allowed)
 else:
  _ink(ui,step_box,"trophy","%s · 地标修缮完毕"%site.steps.back()[0],TEAL,21)
  ui.label(step_box,site.story,18,MUTED,true)
 var branch=_path(g,_site)
 var note="升至 2 级可选" if stage<2 else ("改选花费 4 张商票" if branch else "任选一个，首次免费")
 ui.label(right,"经营方向   ·   "+note,18,MUTED)
 var paths=ui.h(right,9)
 for i in 2:
  var path=site.paths[i]
  var chosen=branch==i+1
  var prompt="改为经营「%s」，支付 4 张商票？"%path[0]
  var cb=_quote(a,"path%d"%(i+1),_site,prompt if branch else "")
  var name_=("已选  ·  " if chosen else "")+path[0]
  var b=ui.fill(_button(ui,paths,name_+"\n"+path[1],cb,"green" if chosen else ("cream" if branch else "gold"),0,stage>=2 and (not branch or g.tickets>=4 or chosen)))
  b.add_theme_font_size_override("font_size",18)
  b.custom_minimum_size.y=68

func _routes(a,body,g):
 var ui=a.ui
 var f=a.farm
 var s=f.s
 for id in ROUTES:
  var info=ROUTES[id]
  var active=g.trips.has(id)
  var cargo=_manifest(f,g,id)
  var quote=g.trips[id] if active else _trip(f,g,id,cargo)
  var goods=_returns(g,id,quote)
  var names=_strings(f,goods)
  var qty=int(g.rounds.get(id,0))
  var open=rank(s,info.site)>0
  var remaining=int(quote.days)-(int(s.day)-int(quote.start))
  var ready=_short(f,cargo).is_empty()
  var card=ui.h(_card(ui,body,CREAM if open else "eee4c9",info.rim,12),12)
  var art=_card(ui,card,info.tint,info.rim,6)
  art.size_flags_vertical=Control.SIZE_SHRINK_CENTER
  _art(art,id,116,76)
  var lines=ui.fill(ui.v(card,3))
  var title=ui.h(lines,9)
  ui.label(title,"%s  ·  %s"%[info.name,info.to],21,INK)
  ui.label(title,"第 %d 趟"%(qty+1),16,MUTED)
  ui.space(title)
  _ink(ui,title,"coin","+%d"%quote.money,BRASS)
  ui.label(title,"商票 +%d"%quote.tickets,18,TEAL)
  if not active:
   _stock(ui,ui.h(lines,12),f,cargo)
  else:
   _progress(ui,lines,quote.days,remaining)
  var perk="  ·  主货双份" if qty%3==2 else ""
  ui.label(lines,"返程带回  "+names+perk,17,TEAL,true)
  var last=ui.v(card,3)
  last.alignment=BoxContainer.ALIGNMENT_CENTER
  last.custom_minimum_size.x=163
  if not open:
   ui.center(ui.label(last,"先修好"+SITES[info.site].name,17,MUTED))
   ui.fill(_button(ui,last,"前往修缮",_inspect.bind(a,info.site),"cream",150))
  elif active:
   ui.center(ui.label(last,"已抵达" if remaining<=0 else "%d 天后抵达"%remaining,17,TEAL))
   ui.fill(_button(ui,last,"收货款" if remaining<=0 else "运输中",_quote(a,"collect",id),"gold",150,remaining<=0))
  else:
   ui.center(ui.label(last,"往返 %d 天"%quote.days,17,MUTED))
   ui.fill(_button(ui,last,"装货出发" if ready else "备货中",_quote(a,"send",id),"green",150,ready))

static func _progress(ui,parent,days:int,remaining:int):
 var row=ui.h(parent,8)
 var done=days-maxi(0,remaining)
 for i in days:
  var p=ui.fill(ui.panel(row,ui.frame("328a70" if done>i else "dfcfa1","a5895b",5,0,0,2)))
  p.custom_minimum_size.y=11
  p.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 ui.label(row,"航程 %d / %d 天"%[done,days],17,MUTED)

func _shop(a,body,g):
 var ui=a.ui
 var f=a.farm
 var seeds=f.crops.keys()
 _seed=clampi(_seed,0,seeds.size()-1)
 var crop=seeds[_seed]
 var top=ui.h(_card(ui,body,"d7eac4","89a768",10),9)
 _button(ui,top,"‹",_cycle.bind(a,-1),"cream",56)
 var seed_row=ui.h(top,7)
 seed_row.custom_minimum_size.x=145
 ui.sprite(seed_row,crop,41)
 ui.label(seed_row,f.crops[crop].name,21,INK)
 _button(ui,top,"›",_cycle.bind(a,1),"cream",56)
 var text=ui.fill(ui.v(top,2))
 ui.label(text,"星冠优选种 ×3",21,INK)
 ui.label(text,"优质丰产、特早熟、耐旱。播种时优先使用。",17,TEAL,true)
 var lock=g.renown<16
 _button(ui,top,"16 声望开启" if lock else "8 票兑换",_quote(a,"seeds",crop),"green",161,not lock and g.tickets>=8)
 var grid=ui.grid(body,2)
 for id in GOODS:
  var kit=GOODS[id]
  var block=ui.h(_card(ui,ui.fill(ui.v(grid,0)),CREAM,"d6ac6f",10),8)
  ui.sprite(block,kit[4].keys()[0],41)
  var lines=ui.fill(ui.v(block,1))
  ui.label(lines,kit[0],20,INK)
  ui.label(lines,_strings(f,kit[4]),16,MUTED,true)
  var locked=g.renown<kit[2] or f.s.tech<kit[3]
  var label="%d 票兑换"%kit[1]
  if g.renown<kit[2]:label="%d 声望"%kit[2]
  elif f.s.tech<kit[3]:label=f.tech_names[kit[3]]
  _button(ui,block,label,_quote(a,"buy",id),"gold",116,not locked and g.tickets>=kit[1])

# Vector postage illustrations rasterized once for the whole session.
const ART = {
 "seal": """
 <path d="M4 24L36 28L39 53L19 51L15 46L24 45L10 42L7 36L21 36L5 32Z" fill="#f2b24b"/>
 <path d="M112 24L80 28L77 53L97 51L101 46L92 45L106 42L109 36L95 36L111 32Z" fill="#f2b24b"/>
 <path d="M7 27L31 31M109 27L85 31" stroke="#ffed9c"/>
 <path d="M35 53L27 72L43 67L47 75L55 59M81 53L89 72L73 67L69 75L61 59" fill="#e5673c"/>
 <circle cx="58" cy="35" r="32" fill="#ed9647"/>
 <circle cx="58" cy="34" r="29" fill="#ffda71" stroke="#ffefaa"/>
 <circle cx="58" cy="35" r="23" fill="#275562"/>
 <circle cx="58" cy="35" r="19" stroke="#43847c" fill="none"/>
 <path d="M58 16L62 28L76 29L65 38L68 52L58 44L47 51L50 38L40 29L54 28Z" fill="#ffbf4f" stroke="#a2642d"/>
 <path d="M58 16V35L40 29L54 28ZM58 35L76 29L65 38L68 52ZM58 35V44L47 51Z" fill="#fff7ad" stroke="none"/>
 """,
 "ticket":"""
 <g transform="rotate(-12 58 38)">
 <path d="M7 13H109V28Q92 38 109 48V63H7V48Q24 38 7 28Z" fill="#c44f32" stroke="#6f382e" stroke-width="5"/>
 <path d="M15 19H101V26Q86 38 101 50V57H15V50Q30 38 15 26Z" fill="none" stroke="#ff9f5d"/>
 <path d="M51 22L57 32L70 33L60 42L63 53L51 47L40 53L42 42L33 33L46 32Z" fill="#fff0ab" stroke="none"/>
 <path d="M78 16V23M78 30V36M78 43V49M78 55V61" stroke="#ffdf94" stroke-width="4"/>
 </g>
 """,
 "river":"""
 <path fill="#f9f7c9" stroke="none" d="M3 28Q10 20 16 21Q26 9 38 18Q46 17 51 28ZM113 35Q110 28 105 28Q92 10 80 35Z"/>
 <circle fill="#ffca73" stroke="none" cx="85" cy="16" r="12"/>
 <path d="M1 54Q28 48 42 53Q61 48 92 53Q103 51 115 54V64Q70 80 1 64Z" fill="#5eaea8" stroke="none"/>
 <path d="M52 9V56M53 12L67 15L53 19Z" stroke="#54342c" fill="#dc593e"/>
 <path d="M44 19Q20 29 16 48Q29 44 44 48Z" fill="#fff6cf"/>
 <path d="M43 36Q36 40 27 40L42 44ZM61 19Q78 41 93 46Q68 41 60 43Z" stroke="none" fill="#d9bb79"/>
 <path d="M58 18Q86 21 93 44Q76 40 58 46Q67 33 58 18Z" fill="#fff3d2"/>
 <path d="M59 20Q76 26 79 41L87 42Q80 25 59 20Z" fill="#eb6944" stroke="none"/>
 <path d="M17 52Q72 56 103 48L95 58Q79 68 31 64Z" fill="#bd6138"/>
 <path d="M26 56Q62 60 95 54" stroke="#ffcc60"/>
 <circle cx="67" cy="55" r="8" stroke="#6b4339" fill="#ed6544"/>
 <circle cx="67" cy="55" r="4" stroke="#fff0ca" stroke-width="3" fill="#634037"/>
 <path d="M4 60H14M16 66H46M57 70H90M99 60H113M91 65H107" stroke-width="3" stroke="#f2fff1"/>
 """,
 "rail":"""
 <circle cx="27" cy="24" r="14" fill="#fff4b9" stroke="none"/>
 <path d="M2 49L20 22L37 46L55 17L80 49L100 24L114 48V65H2Z" fill="#cb8d71" stroke="none"/>
 <path d="M12 33L20 22L28 33L20 30ZM45 31L55 17L66 32L56 28Z" fill="#ffe0b4" stroke="none"/>
 <path d="M45 13Q54 4 64 9Q70 2 78 6Q86 1 91 7Q100 10 94 15Q90 18 79 15Q69 19 65 14Q61 17 45 18Z" fill="#ffefd3" stroke="none"/>
 <path d="M3 68H113" stroke-width="4"/>
 <path d="M13 56H110M19 70V72M43 70V72M67 70V72M91 70V72" stroke="#815439" stroke-width="4"/>
 <path d="M32 34V23L29 18H45L42 23V34Z" fill="#424e5a"/>
 <rect x="20" y="34" width="48" height="20" rx="9" fill="#236c6b"/>
 <path d="M28 39H55M49 34V53M35 35V53" fill="none" stroke="#eeb754"/>
 <path fill="#d45c43" d="M58 24H87V54H58ZM19 50H92V58H13Z"/>
 <path d="M55 24L57 19H88L91 24Z" fill="#294b53"/>
 <path d="M64 28H80V41H64Z" fill="#c3edf3"/>
 <path d="M66 31L75 31L66 39Z" stroke="none" fill="#fff8da"/>
 <circle cx="20" cy="39" r="6" fill="#ffdb69"/>
 <circle cx="33" cy="58" r="9" fill="#ffb84d"/>
 <circle cx="58" cy="55" r="12" fill="#ffb84d"/>
 <circle cx="80" cy="59" r="8" fill="#ffb84d"/>
 <path d="M33 58L58 55L80 59" stroke-width="4"/>
 <path d="M92 39H109V54H92ZM94 39L108 53M108 40L93 54" fill="#efab67"/>
 """,
 "sky":"""
 <circle cx="94" cy="19" r="15" fill="#ffe7ae" stroke="none"/>
 <path d="M69 70Q71 61 80 63Q84 52 98 57Q113 58 115 70ZM1 61Q5 55 12 55Q22 45 32 54Q39 49 48 61Z" stroke="none" fill="#fff8ee"/>
 <g transform="rotate(-9 58 39)">
 <path d="M41 42L52 61H74L81 42M44 52H79" stroke="#6a4a4f" fill="none"/>
 <path d="M35 23L9 11L17 30L6 47L34 42Z" fill="#df5f4a"/>
 <path d="M10 29H26" stroke="#ffdc70" stroke-width="5"/>
 <path d="M20 30C33 4 89 1 107 30C98 59 35 56 20 30Z" fill="#f7975a"/>
 <path d="M20 30C38 16 89 9 107 30C92 45 39 41 20 30Z" fill="#ffe69c"/>
 <path d="M27 28Q65 11 99 26M50 13Q40 28 49 45M87 15Q97 31 85 45" fill="none" stroke="#fff0c6"/>
 <circle cx="67" cy="31" r="13" fill="#36596c"/>
 <path d="M67 20L70 28L78 31L70 34L67 43L64 34L56 31L64 28Z" fill="#ffdf77" stroke="none"/>
 <path d="M43 55L80 55L75 66H50Z" fill="#845253"/>
 <path d="M53 60H71" stroke="#ffda76"/>
 <path d="M41 60H39M37 55V65" stroke-width="3"/>
 </g>
 <path d="M14 6V14M10 10H18M105 40V48M101 44H109" stroke="#fffdf3"/>
 """
}
const SVG_HEAD='<svg xmlns="http://www.w3.org/2000/svg" width="116" height="76" viewBox="0 0 116 76"><g stroke="#353338" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round">'
var _stamps={}
var _icons=preload("res://src/hud_icons.gd").new()

func _art(parent,id:String,w:int,h:int) -> void:
 if not _stamps.has(id):
  var img=Image.new()
  if img.load_svg_from_string(SVG_HEAD+ART[id]+"</g></svg>",3.)!=OK:return
  img.generate_mipmaps()
  _stamps[id]=ImageTexture.create_from_image(img)
 var node=TextureRect.new()
 node.texture=_stamps[id]
 node.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 node.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 node.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 node.mouse_filter=Control.MOUSE_FILTER_IGNORE
 node.custom_minimum_size=Vector2(w,h)
 node.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 node.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
 parent.add_child(node)
