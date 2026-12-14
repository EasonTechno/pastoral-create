extends RefCounted
## A shared season of plays. Rehearsal choices, attendance and stage permits
## belong to the farm. Page turns, previews and lighting cues stay local.
const CAST := ["qiao","su","lu","yu"]
const NAMES := ["桥叔","苏芽","莉露","阿屿"]
const ICONS := ["gear","leaf","stew","map"]
const PLAYS := ["慢一分钟","没写名字的种子","第十三把椅子","寄给昨天的信"]
const TRAITS := [["守时","随心"],["扎根","远行"],["照料","坦白"],["守望","启程"]]
const BALANCE := ["从容","共生","相知","如约"]
# Each scene has two replies. A decision carries a specific line into the next
# scene, a personal letter into the archive and a vote into the final act.
# [title, stage direction, opening, [answer, reply, next memory, letter] x 2]
const SCRIPT := [
 [
  ["迟到的秒针","桥叔从袖口倒出一枚小小的齿轮。",
   "师父留给我的表，每天慢一分钟。他那样的人，怎么会算错？",
   ["试着把表调准","好。你扶稳灯，我的手最近总有点抖。","调准以后，我看见了齿轮底下的刻字。",
    "表走准了。灯下还有你扶着灯罩留下的指印。我没擦，留着它，手就不那么抖。"],
   ["听听那一分钟","你听，这里少响了两下。像有人轻轻吸了一口气。","昨晚我守着那段安静，发现了一行刻字。",
    "今天我让午饭晚了一分钟。窗外那只燕子刚好飞完一圈。我想，师父也许看过它。"]],
  ["门后的刻痕","放大镜下，依稀可见一个「等」字。",
   "小时候我磨蹭，师父总说不等我。可我跑到渡口，船从没开走。",
   ["去找当年的船票","我记得票夹放在哪儿。那只兜，七年没翻过了。","船票背后，师父画了个小人。",
    "最早那张票，角上有两道牙印。小时候腾不出手，只好叼着票牵他。我那时真小。"],
   ["在渡口等一班船","就这么空着手去？也好，今天我请你坐第一排。","渡口墙上的小人还没被雨冲掉。",
    "船长认出了我。我以为他会先问钟的事。他却问，今天还晕船吗？"]],
  ["袖口的孩子","小人背着一只比自己还高的钟。",
   "原来他知道我背不动。可后来我接了铺子，还是不敢请人帮忙。",
   ["把工具分给学徒","那小家伙早就看上我的蓝柄钳子了。","学徒修好了发条，递给我最后一颗螺丝。",
    "今天店门口多了一块歪歪扭扭的「招学徒」。我钉得不齐，就让他来改吧。"],
   ["把钟卸下，坐一会儿","肩膀忽然这么轻，倒有些不习惯。","昨天歇足了，今天的活儿倒提前做完了。",
    "我在台阶上坐到日落。路过的孩子把书包也卸了，说他要跟我学这一门手艺。"]],
  ["留白的钟面","幕布升起前，台下有个孩子正往里跑。",
   "报幕的点到了。这回，轮到我来决定这一分钟。",
   ["准点敲钟，替他留座","我会让第一声钟响得长一点。够他跑到前排。","那把椅子有人坐了。",
    "你替他举着节目单的时候，我看见了自己的小时候。谢谢你，把那一排留给小个子。"],
   ["等他喘匀气再开始","那就把这一分钟，送给还在路上的人。","台下的人跟着我们一起等。",
    "我在表背刻了个「等」字。下一任钟表匠要是也好奇，就把我们的事讲给他听。"]],
 ],
 [
  ["纸袋上的海","苏芽把一只起了皱的种子袋摊在膝上。",
   "她说，等种子开花就回来。可这是我姐姐寄来的最后一袋，封口连日期也没有。",
   ["在老花盆里种下","那只盆缺了个角。小时候我俩一人扶一边。","旧盆里钻出一粒嫩芽。",
    "我把花盆挪到窗台。缺口朝着床，这样我醒来第一眼就能看见里面那点绿。"],
   ["沿河岸撒半袋","要是它们先到了海边，能不能替我捎个口信？","河滩上长出一行小脚印似的芽。",
    "涨潮的时候，我以为种子全漂走了。退潮后数了数，一粒都不少。它们比我会游泳。"]],
  ["两片小叶","叶子的背面，藏着一道浅浅的银边。",
   "观察簿上找不到这种草。我一直想问她，为什么偏偏把它寄给我。",
   ["画下每一根叶脉","借你的铅笔。要最细的那支，叶尖还有一条岔路。","我顺着画下来的叶脉找到了花苞。",
    "今天画坏了六张纸。第七张上，叶脉和我们小时候画的河道一模一样。"],
   ["寄一片叶子去海边","信封写「沿岸第一座灯塔」，说不定有人认识它。","灯塔寄来一张花期表。",
    "灯塔管理员不认识姐姐，可把岛上开花的日子都抄给我了。地图上又多了一位朋友。"]],
  ["风把答案吹来","细小的花冠朝着四面八方张开。",
   "我才想起来，姐姐走之前说想看全世界的花。那时候我赌着气，一句也没回她。",
   ["给花留一块试验田","就在门前。她走到桥头，一眼就能望见。","门前已经排满了小小的花牌。",
    "来帮忙的邻居给花取了十七个名字。我留了一块空牌子，给你，也给她。"],
   ["把剩下的种子装进背包","背带有点长。你会打那个不容易散的结吗？","背包已经收好，夹层里有返程票。",
    "绳结我学会了。它越拉越紧，想解开又只要轻轻一提。我们也能这样吗？"]],
  ["台口的风","一粒带绒毛的种子落在苏芽的手心。",
   "花已经开了。我想，约好的日子，或许也可以由我来选。",
   ["在谷里办一场花展","这次我要把邀请函写得很大，连天上的人都能看清。","花展的第一排摆满了空盆。",
    "我没再在日历上画叉。今天给来客讲花的故事，讲到一半忽然发现，我已经在笑了。"],
   ["带一朵花去赴约","我会给你寄信。这回，每一封都写上日期。","第一张车票已经打好孔。",
    "第一封信还没出镇就想写了。你看，我终于明白，路上也有人会想念这里的风。"]],
 ],
 [
  ["多出来的碗","莉露把十三只汤碗摆成一圈。",
   "今晚只有十二位客人。每次多摆的这一只，收摊的时候都凉透了。",
   ["盛进保温桶留给晚班","修桥的人还在河边。你帮我把盖子拧紧呀。","晚班的人把汤桶送回来了。",
    "保温桶的把手上绑了一小束野花。那个总是赶不上晚饭的人，原来还会编花。"],
   ["把这一碗端给你自己","给我？等等，我得先把围裙解下来。","昨晚我第一次坐在客人的位置。",
    "原来我煮的汤有点咸。原来坐着等人端饭，是这么好的一件事。"]],
  ["汤勺背面","勺柄上，有一道被磨平的划痕。",
   "我小时候够不到桌子，奶奶就在勺柄上刻了我的身高。现在我记不清她的汤是什么味道了。",
   ["挨家去问老客人","你记菜名，我来敲门。问错了也能讨块饼吃。","大伙各写了一张配方。",
    "桥叔说汤里有土豆，苏芽坚持是甜菜。他们有一点说得一样，奶奶盛汤总要盛满。"],
   ["先写下你最想吃的菜","我想吃烤得有点焦的南瓜。别笑，我连皮都喜欢。","我写的菜单上，第一道是烤南瓜。",
    "我把自己爱吃的也写进菜单了。写完这行字，比扛回一袋面粉还费力气。"]],
  ["熄火练习","一阵风扑灭了餐车上最后一簇火苗。",
   "客人都在等。我听见自己肚子响，才发现从清晨起就没吃过东西。",
   ["请邻居轮班接勺","桥叔，面包别切得像齿轮那么薄！剩下的交给你们啦。","今天有人提前替我点了炉子。",
    "新来的帮厨把香料罐倒过来放。我忍住没纠正他，因为他撒进去的量刚刚好。"],
   ["挂起休息十分钟的牌子","我去坐到河边。等会儿记得来叫我。","休息牌背面写满了大家的留言。",
    "我真的什么也没干，光看小鱼在水里转圈。回来的时候，锅里的汤还热着呢。"]],
  ["那把椅子","幕前，最后一把椅子还空着。",
   "如果我也坐下，谁喊开饭呢？",
   ["让全场一起喊","好！数到三。等我先给自己盛一碗。","最后一排的声音最大。",
    "开饭那声喊，把屋檐上的鸟都吓飞了。后来它们又落回来，啄走了我掉的面包渣。"],
   ["坐下后，轻轻说给自己听","开饭啦，莉露。你今天也辛苦了。","第一口汤刚刚好。",
    "我给椅背缝了枚小南瓜，以后再忙也认得我的座位。明天请你坐我旁边。"]],
 ],
 [
  ["退回的蓝信封","阿屿的邮袋里只剩一封信。",
   "收件人是十年前的我。连字迹都一模一样，我却一点也不记得写过它。",
   ["一起核对旧邮戳","沿河第三站。那是我第一次送错信的地方。","旧邮戳把我带到了第三站。",
    "我在柜台下找到一盒废邮戳。把它们挨个盖在纸上，就是从家走到车站的路。"],
   ["先拆开看一眼","封口贴得这么牢。小时候的我可真怕人偷看。","信里夹了一张第三站的站台票。",
    "纸上只有一句话，你长大以后还怕出发吗？我给小时候的自己画了个鬼脸。"]],
  ["无人售票处","站台柱子上，还留着铅笔画的翅膀。",
   "那年我把给船长的信送到了火车上。追了一整夜，回家才知道，父亲在站台上等了一整夜。",
   ["把站台的灯重新点亮","灯罩里全是小飞虫。原来那晚，他也不是独自一个人。","站台灯照亮了一本旧簿子。",
    "在灯下坐了很久。到第七班车进站时，我想起父亲那晚穿的是双拖鞋。"],
   ["追一段当年的铁路","这次我会告诉家里，几点出发，几点回来。","沿着铁轨，我在小屋里捡到一本旧簿子。",
    "小时候以为铁路没有尽头。其实转过那座山，就能看见我家厨房的炊烟。"]],
  ["空着的那一格","簿子里，失物领取人的签名栏空了一格。",
   "失物是一只蓝色邮袋。父亲替我找回来了，为什么没签字呢？",
   ["替小小的阿屿保管它","嗯。那时候的我，连名字都还写不正。","我把那只邮袋叠好，垫在枕头下。",
    "昨晚枕头底下沙沙响。我梦见父亲在门口抖伞，笑着问，今天跑了多远？"],
   ["亲手在簿子上签名","你看，我这回终于把最后那一笔写直了。","签完名，我把邮袋重新背上了。",
    "原来留白是为了让我自己回来领。签完名，我又多写了一句，失主已经长大。"]],
  ["寄信的人","蓝信封里滑出一张空白的回执。",
   "小家伙问我还怕不怕出发。你说，我该怎么写回信？",
   ["就说有人一直为你留灯","怕呀。可只要看得见那盏灯，就知道该往哪儿飞。","站台的灯又亮了一晚。",
    "我把回执塞进了站台的砖缝。下次你路过，看看灯有没有亮着。"],
   ["就说你已经学会辨认星星","我会怕，也会走。天上每一颗星都能给我指一次路。","新航线在纸上连成了星座。",
    "我把第一颗星叫作第三站。这样就算走到很远的地方，也还是从这里出发。"]],
 ],
]
# Ending title, final stage direction, commemorative prop.
const FINALS := [
 [
  ["长长的第一声","孩子刚坐下，指针恰好归零。桥叔把蓝柄钳子交给了第一位学徒。","蓝柄钳子"],
  ["两只怀表","一只准点，一只慢一分钟。孩子选了慢的那只，桥叔说，另一只我替你戴。","双链怀表"],
  ["给晚到的人","舞台安静了一整分钟。等最后一阵脚步声停下，桥叔才笑着掀开幕布。","空白钟面"],
 ],
 [
  ["等风花园","苏芽在窗台上铺开一张谷地图。每一处新芽，都是写给远方的一封信。","缺角花盆"],
  ["会旅行的家","她把旧花盆分成两半，一半留在河边，一半缝在背包上。两边都开了花。","半片陶土"],
  ["下一站花期","苏芽踏上渡船，第一封信却比船先离岸。信纸里包着一粒带绒毛的种子。","银边叶片"],
 ],
 [
  ["长桌没有尽头","所有人轮流接过汤勺。莉露坐在中央，第一次有人问她，还要再添一碗吗？","木柄汤勺"],
  ["轮到我了","莉露把围裙递给下一位厨师。餐车侧面贴起了新排班表，每个人都有午休。","轮班围裙"],
  ["南瓜椅子","她在最喜欢的位置坐好，认真吃完了自己的晚饭。今晚最后一只碗也空了。","南瓜坐垫"],
 ],
 [
  ["第三站的灯","阿屿接手了那间小小的售票处。每个第一次独自上路的孩子，都能领一封蓝色的信。","旧站灯芯"],
  ["准时回家","他飞完一条绕谷一周的航线。邮戳首尾相接，父亲在最后一个圆圈里画了张笑脸。","圆环邮戳"],
  ["星星知道地址","阿屿在邮袋上绣了一双翅膀。天亮时，星图上多了一条从第三站出发的细线。","蓝色邮袋"],
 ],
]

const OPEN=3
const MOD=1100001
const MAX_NUM=9007199254740991
const SETS=[
 ["花田台",0,{},0,38],
 ["暮色站",180,{"plank":6,"copper":3},20,52],
 ["星幕厅",460,{"glass":6,"gear":4,"crystal":2},80,68],
]
const MEALS=[["自带茶水",{},0],["田园点心",{"wheat":4,"carrot":2},7],["幕间晚餐",{"bread":2,"juice":2,"egg":1},15]]
const FARES=[4,7,10]
const TEAL="225854"
const BROWN="6e4537"
const RED="ad402c"
const GOLD="ffe591"
const INK="20384a"
const CREAM="fff5d5"

var _tab=0
var _actor=0
var _mail=0
var _poster=0
var _rewind=-1
var _plan=[0,1,0]
enum Receipt { NONE, PENDING, REVIEW }
var _receipt=Receipt.NONE

func reset():
 _tab=0
 _actor=0
 _mail=0
 _poster=0
 _rewind=-1
 _plan=[0,1,0]
 _receipt=Receipt.NONE

static func _ledger(s):
 if s.has("theatre"):return s.theatre
 return {"rev":0,"fans":0,"sets":0,"cast":{},"booking":{},"last":{}}

static func _part(g,id):
 return g.cast.get(id,{"path":"","day":0,"mail":0,"posters":0,"runs":0,"best":0,"shown":false})

static func _whole(v,low=0,high=MAX_NUM):
 return (v is int or v is float) and is_finite(v) and v>=low and v<=high and int(v)==v

static func _end(path:String)->int:
 var bias=2*path.count("1")-path.length()
 return 0 if bias<0 else (1 if bias==0 else 2)

static func _total(mask:int)->int:
 var n=0
 while mask>0:
  n+=mask&1
  mask>>=1
 return n

static func _collection(g,field:String):
 var n=0
 for person in g.cast.values():n+=_total(int(person[field]))
 return n

static func _week(day:int)->int:
 return int((day-1)/7)

static func _dow(day:int)->int:
 return (day-1)%7+1

static func _number(g,day:int):
 return (int(g.rev)+(day%MOD)*131)%MOD

static func _ready(g,day:int)->bool:
 return _dow(day)>=6 and (g.last.is_empty() or _week(g.last.day)!=_week(day))

static func _next(g,day:int):
 if _ready(g,day):return 0
 return (6-_dow(day)) if _dow(day)<6 else (13-_dow(day))

static func valid(s:Dictionary)->bool:
 if not s.has("theatre"):return true
 var g=s.theatre
 if not g is Dictionary or g.size()!=6 or not _whole(s.get("day"),OPEN):return false
 if not _whole(g.get("rev"),0,MOD-1) or not _whole(g.get("fans")) or not _whole(g.get("sets"),0,2):return false
 for k in ["cast","booking","last"]:
  if not g.get(k) is Dictionary:return false
 if g.fans<SETS[int(g.sets)][3]:return false
 var shows=0
 for id in g.cast:
  var p=g.cast[id]
  if id not in CAST or not p is Dictionary or p.size()!=7:return false
  if not p.get("path") is String or p.path.length()>4 or not p.get("shown") is bool:return false
  if not _whole(p.get("day"),OPEN,int(s.day)) or not _whole(p.get("mail"),1,255):return false
  if not _whole(p.get("posters"),0,7) or not _whole(p.get("runs"),0,_week(s.day)+1) or not _whole(p.get("best"),0,5):return false
  if p.day<OPEN+p.path.length()-1:return false
  if (p.runs>0)!=(p.best>0) or (p.runs>0)!=(p.posters>0) or _total(int(p.posters))>p.runs:return false
  if p.shown and (p.path.length()!=4 or not (int(p.posters)&(1<<_end(p.path)))):return false
  for i in p.path.length():
   if p.path[i] not in ["0","1"] or not (int(p.mail)&(1<<(i*2+int(p.path[i])))):return false
  if not p.runs and _total(int(p.mail))!=p.path.length():return false
  shows+=int(p.runs)
 if shows>_week(s.day)+int(_dow(s.day)>=6):return false
 if (shows==0)!=g.last.is_empty() or (shows==0)!=(g.fans==0):return false
 var q=g.booking
 if not q.is_empty():
  if q.size()!=2 or q.get("id") not in CAST or not _whole(q.get("code"),0,8+int(g.sets)*9):return false
  if _part(g,q.id).path.length()!=4:return false
 var r=g.last
 if not r.is_empty():
  if r.size()!=8 or r.get("id") not in CAST or not _whole(r.get("day"),6,int(s.day)) or _dow(r.day)<6:return false
  if not _whole(r.get("ending"),0,2) or not _whole(r.get("code"),0,8+int(g.sets)*9):return false
  if not _whole(r.get("seats"),1,100) or not _whole(r.get("stars"),1,5) or not _whole(r.get("money"),1,1200) or not _whole(r.get("gain"),1,100):return false
  if not (int(_part(g,r.id).posters)&(1<<int(r.ending))):return false
  if r.money!=int(r.seats)*FARES[int(r.code/3)%3] or r.gain>g.fans:return false
  if r.stars>_part(g,r.id).best or shows>_week(r.day)+1:return false
 return true

static func _short(f,goods:Dictionary)->String:
 for id in goods:
  var gap=goods[id]-int(f.s.inv.get(id,0))
  if gap>0:return "还缺%s ×%d"%[f.items[id].name,gap]
 return ""

static func _adjust(f,goods:Dictionary,direction:int):
 for id in goods:f.s.inv[id]=int(f.s.inv.get(id,0))+goods[id]*direction

static func _quote(g,id,code:int,day:int):
 var p=_part(g,id)
 var ending=_end(p.path)
 var set_id=int(code/9)
 var fare=int(code/3)%3
 var food=code%3
 var premiere=not (int(p.posters)&(1<<ending))
 var matching=ending==set_id
 var growth=mini(6,int(g.fans/40.))
 var season=int((day-1)/7)%4
 var favorite=CAST[season]==id
 var capacity=SETS[set_id][4]+2*growth
 var demand=25+growth*3+7*set_id+[9,0,-11][fare]+MEALS[food][2]
 demand+=int(matching)*7+int(premiere)*4+int(favorite)*5
 var seats=mini(capacity,demand)
 var stars=clampi(1+int(matching)+int(seats*4>=capacity*3)+int(favorite)+food+int(fare==0),1,5)
 var fans=stars*3+int(seats/5)+int(premiere)*4+int(fare==0)*4
 return {"id":id,"day":day,"ending":ending,"code":code,"seats":seats,"stars":stars,"money":seats*FARES[fare],"gain":fans}

# The intent is [verb, resident, choice or packed production, date revision].
# Booking puts actual supplies in escrow. No resources are spent by previews.
func execute(farm,args)->String:
 var s=farm.s
 if not args is Array or args.size()!=4 or not args[0] is String or args[1] not in CAST or not _whole(args[2],0,26) or not _whole(args[3],0,MOD-1):return "剧场操作无效"
 if not valid(s):return "剧场记录有误"
 var day=int(s.day)
 if day<OPEN:return "第 3 天开放排练"
 var g=_ledger(s)
 if args[3]!=_number(g,day):return "剧场日程已更改，请核对后再试"
 var op=args[0]
 var id=args[1]
 var n=int(args[2])
 var p=_part(g,id)
 var actor=CAST.find(id)
 var msg=""
 var xp=0
 match op:
  "choose":
   if p.path.length()>=4 or n>1:return "这一幕已经排完"
   if p.day>=day:return "明天再来排练下一幕吧"
   var bit=1<<(p.path.length()*2+n)
   xp=4 if not (int(p.mail)&bit) else 0
   if xp and s.money>MAX_NUM-40:return "剧场账目已达上限"
   p.path+=str(n)
   p.day=day
   p.mail=int(p.mail)|bit
   g.cast[id]=p
   msg=NAMES[actor]+"写来了一封信" if xp else "已记下这次的选择"
  "rewind":
   if n>=4 or not p.shown or g.booking.get("id")==id:return "演出后才可重排，已定档的剧目请先撤档"
   p.path=p.path.left(n)
   p.shown=false
   msg="从第 %d 幕重排，回信与海报保留"%(n+1)
  "build":
   if n!=int(g.sets)+1 or n>2:return "请按顺序搭建舞台"
   var venue=SETS[n]
   if g.fans<venue[3]:return "还需 %d 人气"%(venue[3]-int(g.fans))
   if s.money<venue[1]:return "还差 %d 星币"%(venue[1]-int(s.money))
   var need=_short(farm,venue[2])
   if need:return need
   _adjust(farm,venue[2],-1)
   s.money=int(s.money)-venue[1]
   g.sets=n
   xp=15
   msg=venue[0]+"已搭好，今后可随时选用"
  "reserve":
   if not g.booking.is_empty():return "已有剧目待演"
   if p.path.length()!=4:return "请先排完四幕"
   if int(n/9)>g.sets:return "尚未搭建这个舞台"
   var goods=MEALS[n%3][1]
   var need=_short(farm,goods)
   if need:return need
   _adjust(farm,goods,-1)
   g.booking={"id":id,"code":n}
   msg="《%s》已定档，周末来开演吧"%FINALS[actor][_end(p.path)][0]
  "cancel":
   if g.booking.get("id")!=id or n!=int(g.booking.code):return "演出排期已更改"
   var goods=MEALS[n%3][1]
   for key in goods:
    if int(s.inv.get(key,0))>MAX_NUM-goods[key]:return "背包已满，请留出食材空间"
   _adjust(farm,goods,1)
   g.booking={}
   msg="已撤档，备餐材料原数退回"
  "show":
   if g.booking.get("id")!=id or n!=int(g.booking.code):return "请先确认本场演出"
   if not _ready(g,day):return "每周限演一次，周六或周日开幕"
   var result=_quote(g,id,n,day)
   if s.money>MAX_NUM-result.money-40 or g.fans>MAX_NUM-result.gain:return "剧场账目已达上限"
   s.money=int(s.money)+result.money
   g.fans=int(g.fans)+result.gain
   g.last=result
   g.booking={}
   p.shown=true
   p.posters=int(p.posters)|(1<<int(result.ending))
   p.runs=int(p.runs)+1
   p.best=maxi(p.best,result.stars)
   xp=18
   msg="谢幕 · %d 位观众 · 票房 +%d · 人气 +%d"%[result.seats,result.money,result.gain]
  _:return "剧场操作无效"
 g.rev=(int(g.rev)+1)%MOD
 s.theatre=g
 if xp:farm.stat("theatre_"+op,1,xp)
 return msg

# Spectators may browse past letters and try out prices without publishing
# state. Commands bind their exact rehearsal/day so even a second thumb on
# another screen cannot buy, rewind or settle a different production.
func _open(a,tab,actor=-1):
 _tab=tab
 _rewind=-1
 _receipt=Receipt.NONE
 if actor>=0:
  _actor=actor
 var g=_ledger(a.farm.s)
 if tab==1 and g.booking:_actor=CAST.find(g.booking.id)
 var p=_part(g,CAST[_actor])
 if tab==2:
  _mail=0
  for n in 8:
   if int(p.mail)&(1<<n):_mail=n
  if p.path:_mail=(p.path.length()-1)*2+int(p.path[-1])
 if tab==3:
  _poster=_end(p.path) if p.path.length()==4 else 0
  if p.posters and not (int(p.posters)&(1<<_poster)):
   for n in 3:
    if int(p.posters)&(1<<n):_poster=n
 a.refresh(false)

func _payload(a,op,n):
 var s=a.farm.s
 return [op,CAST[_actor],n,_number(_ledger(s),s.day)]

func _send(a,payload):
 if payload[0]=="show":_receipt=Receipt.PENDING
 if payload[0]=="rewind":
  _tab=0
  _rewind=-1
 if "audio" in a and a.audio:a.audio.sound("reward" if payload[0]=="show" else "click")
 a.do("theatre",payload)

func _intent(a,op,n,ask=""):
 var fn=_send.bind(a,_payload(a,op,n))
 return fn if ask=="" else a.ask.bind(ask,fn)

func _select(a,key,value):
 if key=="mail":_mail=value
 elif key=="poster":_poster=value
 elif key=="rewind":_rewind=value
 else:_plan[int(key)]=value
 a.refresh(false)

static func _box(ui,to,fill=CREAM,edge="c68a50",padding=13):
 return ui.panel(to,ui.frame(fill,edge,14,2,2,padding))

static func _button(ui,parent,label,action,style="green",height=54,enabled=true):
 var b=ui.fill(ui.btn(parent,label,action,"",style,0,height))
 b.disabled=not enabled
 b.add_theme_font_size_override("font_size",19)
 return b

static func _text(ui,to,t,color=INK,size=20):
 return ui.label(to,t,size,color,true)

static func _badge(ui,parent,label,fill="286459"):
 var box=ui.panel(parent,ui.frame(fill,fill,8,0,0,7))
 box.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 return ui.center(ui.label(box,label,17,CREAM))

static func _ingredients(f,cost):
 var parts=[]
 for item in cost:parts.append("%s ×%d"%[f.items[item].name,cost[item]])
 return "、".join(parts)

static func _schedule(g,day):
 var gap=_next(g,day)
 return "今天可演" if not gap else "%d 天后可演"%gap

static func _stars(n:int):
 return "★".repeat(n)+"☆".repeat(5-n)

func render(a,_page,body):
 var ui=a.ui
 var s=a.farm.s
 var g=_ledger(s)
 if _tab==1:
  if _receipt==Receipt.PENDING:
   _receipt=Receipt.NONE if g.booking else Receipt.REVIEW
  if not g.last:_receipt=Receipt.NONE
  if g.booking and not _receipt:_actor=CAST.find(g.booking.id)
 var day=int(s.day)
 var top=ui.h(body,8)
 var tabs=["个人排练","周末剧场","回信  %d / 32"%_collection(g,"mail"),"海报  %d / 12"%_collection(g,"posters")]
 for i in 4:
  ui.fill(ui.btn(top,tabs[i],_open.bind(a,i),["heart","clock","book","trophy"][i],"green" if i==_tab else "cream",0,52))
 if _tab!=1 or (not g.booking and not _receipt):
  var cast_row=ui.h(body,7)
  for i in 4:
   var role=_part(g,CAST[i])
   var state="%d / 4"%role.path.length()
   if _tab==2:state="%d / 8"%_total(role.mail)
   elif _tab==3:state="%d / 3"%_total(role.posters)
   elif role.shown:state="已上演"
   elif role.path.length()==4:state="可演出"
   elif role.day==day:state="已排练"
   var b=ui.fill(ui.btn(cast_row,NAMES[i]+"   "+state,_open.bind(a,_tab,i),ICONS[i],"gold" if i==_actor else "cream",0,52))
   b.add_theme_font_size_override("font_size",18)
 var p=_part(g,CAST[_actor])
 var wrap=ui.h(body,12)
 var framed=_box(ui,wrap,"122d43","6a392e",5)
 var stage=Stage.new()
 stage.who=_actor
 stage.mood=_end(p.path)
 stage.talking=_tab==0 and day>=OPEN
 stage.venue=_poster if _tab==3 else stage.mood
 if _tab==1:
  stage.venue=int(g.booking.code/9) if g.booking else _plan[0]
  if _receipt and g.last:
   stage.who=CAST.find(g.last.id)
   stage.venue=int(g.last.code/9)
   stage.mood=int(g.last.ending)
   stage.confetti=true
 elif _tab==2:
  stage.mood=2*(_mail%2)
 elif _tab==3:
  stage.mood=_poster
  stage.confetti=bool(int(p.posters)&(1<<_poster))
 stage.custom_minimum_size=Vector2(336,340)
 framed.add_child(stage)
 var content=ui.v(ui.fill(_box(ui,wrap,CREAM,"bb7b48",16)),7)
 if _tab==0:_rehearsal(a,content,g,p,day)
 if _tab==1:_production(a,content,g,p,day)
 if _tab==2:_letters(a,content,p)
 if _tab==3:_posters(a,content,g,p)

func _heading(ui,c,title,tag):
 var row=ui.h(c)
 ui.label(row,title,24,INK)
 ui.space(row)
 _badge(ui,row,tag)

func _speech(ui,c,words):
 var box=_box(ui,c,"f7e5b8","d9b579",12)
 var line=_text(ui,box,"「"+words+"」",INK,21)
 if DisplayServer.get_name()!="headless" and line.is_inside_tree():
  line.visible_ratio=.12
  line.create_tween().tween_property(line,"visible_ratio",1.,minf(.92,words.length()*.027))

func _rehearsal(a,c,g,p,day):
 var ui=a.ui
 var n=p.path.length()
 var tone="还没开口" if not n else [TRAITS[_actor][0],BALANCE[_actor],TRAITS[_actor][1]][_end(p.path)]
 _heading(ui,c,"《"+PLAYS[_actor]+"》",NAMES[_actor]+"  ·  "+tone)
 if day<OPEN:
  _text(ui,c,"第 3 天开幕  ·  还有 %d 天"%(OPEN-day),TEAL,22)
  _speech(ui,c,SCRIPT[_actor][0][2])
  _text(ui,c,"四位邻居各有四幕往事。每天能陪每人排一幕，替他们做选择，收下私人回信。",BROWN,19)
  _text(ui,c,"从第 3 天起连续排练，刚好赶上第一场周六演出。每周可在周六或周日开演一次。",TEAL,18)
  return
 if _rewind>=0:
  _text(ui,c,"从哪一幕重新排起？这一幕起的选择会被重写，旧海报和回信永久保留。",BROWN,19)
  var grid=ui.grid(c,2)
  for i in 4:
   var label="%d   %s"%[i+1,SCRIPT[_actor][i][0]]
   _button(ui,grid,label,_intent(a,"rewind",i,"从第 %d 幕重排《%s》？"%[i+1,PLAYS[_actor]]),"gold",66)
  _button(ui,c,"保留原剧本",_select.bind(a,"rewind",-1),"cream",54)
  return
 if n==4:
  var end=_end(p.path)
  var finale=FINALS[_actor][end]
  _text(ui,c,"结局   ·   "+finale[0],TEAL,22)
  _speech(ui,c,SCRIPT[_actor][3][3+int(p.path[-1])][1])
  _text(ui,c,finale[1],BROWN,19)
  var repeat="海报已收藏" if p.shown else "首演后解锁重排"
  _text(ui,c,"适合"+SETS[end][0]+"   ·   "+_schedule(g,day)+"   ·   "+repeat,TEAL,17)
  var row=ui.h(c,8)
  _button(ui,row,"查看回信",_open.bind(a,2),"cream")
  if p.shown and g.booking.get("id")!=CAST[_actor]:
   _button(ui,row,"重新排练",_select.bind(a,"rewind",1),"plain")
  _button(ui,row,"查看排期" if g.booking else "筹办演出",_open.bind(a,1),"gold")
  return
 if n>0 and p.day==day:
  var act=SCRIPT[_actor][n-1]
  var answer=act[3+int(p.path[-1])]
  _text(ui,c,"第 %d 幕   ·   %s"%[n,act[0]],TEAL,21)
  _text(ui,c,"你的选择   "+answer[0],BROWN,18)
  _speech(ui,c,answer[1])
  _text(ui,c,"今日排练结束。明天继续第 %d 幕「%s」。"%[n+1,SCRIPT[_actor][n][0]],TEAL,18)
  _button(ui,c,"拆开"+NAMES[_actor]+"的回信",_open.bind(a,2),"gold")
  return
 var act=SCRIPT[_actor][n]
 _text(ui,c,"第 %d 幕   ·   %s"%[n+1,act[0]],TEAL,21)
 _text(ui,c,act[1],BROWN,18)
 var memory=SCRIPT[_actor][n-1][3+int(p.path[-1])][2] if n>0 else ""
 _speech(ui,c,memory+act[2])
 var choices=ui.h(c,8)
 for i in 2:
  var b=_button(ui,choices,act[3+i][0],_intent(a,"choose",i),"green" if i==0 else "gold",64)
  b.add_theme_font_size_override("font_size",18)
 _text(ui,c,"每人每天一幕。你的选择将改变回信与结局。",BROWN,17)

func _letters(a,c,p):
 var ui=a.ui
 _heading(ui,c,NAMES[_actor]+"的信匣","回信  %d / 8"%_total(p.mail))
 var grid=ui.grid(c,4)
 for i in 8:
  var got=bool(int(p.mail)&(1<<i))
  var name_="%d · %s"%[int(i/2)+1,"甲" if i%2==0 else "乙"]
  _button(ui,grid,name_,_select.bind(a,"mail",i),"gold" if i==_mail else "cream",48,got)
 if int(p.mail)&(1<<_mail):
  var act=SCRIPT[_actor][int(_mail/2)]
  var branch=act[3+_mail%2]
  _text(ui,c,act[0]+"   ·   "+branch[0],TEAL,19)
  _text(ui,c,branch[3],BROWN,21)
 else:
  _text(ui,c,"每幕有甲乙两封信。排练时选择一条路，另一封信可在演出后重排收集。",BROWN,20)
 _button(ui,c,"回到排练室",_open.bind(a,0),"green",50)

func _posters(a,c,g,p):
 var ui=a.ui
 _heading(ui,c,"《"+PLAYS[_actor]+"》","演过 %d 场"%p.runs)
 var row=ui.h(c,8)
 for i in 3:
  var word=[TRAITS[_actor][0],BALANCE[_actor],TRAITS[_actor][1]][i]
  _button(ui,row,word+("  ✓" if int(p.posters)&(1<<i) else ""),_select.bind(a,"poster",i),"green" if _poster==i else "cream",50)
 var end=FINALS[_actor][_poster]
 if int(p.posters)&(1<<_poster):
  _text(ui,c,"海报 %02d   ·   %s"%[_actor*3+_poster+1,end[0]],TEAL,23)
  _text(ui,c,end[1],BROWN,19)
  _text(ui,c,"纪念物  "+end[2]+"     最高口碑  "+_stars(p.best),RED,18)
 else:
  var guide=["至少三次选左侧答复","左右各选两次","至少三次选右侧答复"][_poster]
  _text(ui,c,"未收录   ·   "+guide,TEAL,20)
  _text(ui,c,"排完四幕后在周末上演相应结局。演出后可以从任意一幕开始重排。",BROWN,19)
 var foot=ui.h(c)
 _button(ui,foot,"查看剧本",_open.bind(a,0),"cream")
 if g.last:_button(ui,foot,"上场回顾",_review.bind(a),"gold")

func _review(a):
 _tab=1
 _receipt=Receipt.REVIEW
 a.refresh(false)

func _production(a,c,g,p,day):
 var ui=a.ui
 var f=a.farm
 if _receipt and g.last:
  var r=g.last
  var actor=CAST.find(r.id)
  var end=FINALS[actor][int(r.ending)]
  _heading(ui,c,"《"+end[0]+"》",_stars(r.stars))
  _text(ui,c,"第 %d 周  ·  %s主演  ·  %s"%[_week(r.day)+1,NAMES[actor],SETS[int(r.code/9)][0]],BROWN,18)
  _text(ui,c,end[1],INK,21)
  var receipt=ui.v(_box(ui,c,"214c50","163645"),6)
  _text(ui,receipt,"入场 %d 人   ·   票房 %d 星币"%[r.seats,r.money],GOLD,22)
  _text(ui,receipt,"人气 +%d   ·   累计 %d   ·   纪念物 %s"%[r.gain,g.fans,end[2]],CREAM,18)
  var btns=ui.h(c)
  _button(ui,btns,"收藏海报",_open.bind(a,3,actor),"gold")
  _button(ui,btns,"下一场",_open.bind(a,1),"green")
  return
 _heading(ui,c,"第 %d 周  ·  %s"%[_week(day)+1,_schedule(g,day)],"人气 %d"%g.fans)
 if p.path.length()!=4:
  _text(ui,c,"请先陪"+NAMES[_actor]+"排完四幕。",TEAL,22)
  _text(ui,c,"每周六或周日演一场。先选好舞台、票价与餐点，再把剧目定档。错过周末的排期可以留到下一周。",BROWN,19)
  _text(ui,c,"四季偏爱不同的演员。春天是桥叔，夏天是苏芽，秋天是莉露，冬天是阿屿。",BROWN,18)
  var row=ui.h(c)
  _button(ui,row,"去排练",_open.bind(a,0),"gold")
  if g.last:_button(ui,row,"上场回顾",_review.bind(a),"green")
  return
 var code=int(g.booking.code) if g.booking else _plan[0]*9+_plan[1]*3+_plan[2]
 var slot=int(code/9)
 var meal=code%3
 var fare=int(code/3)%3
 var end=_end(p.path)
 var venue=SETS[slot]
 var goods=MEALS[meal][1]
 var quote=_quote(g,CAST[_actor],code,day+_next(g,day))
 var details="《%s》   推荐%s    预计 %d 人 · %d 星币"%[FINALS[_actor][end][0],SETS[end][0],quote.seats,quote.money]
 _text(ui,c,details,TEAL,18)
 if g.booking:
  _text(ui,c,NAMES[_actor]+"主演   ·   已定档",INK,23)
  _text(ui,c,"%s   ·   票价 %d 星币   ·   %s"%[venue[0],FARES[fare],MEALS[meal][0]],BROWN,20)
  _text(ui,c,"预计人气 +%d   ·   %s"%[quote.gain,_stars(quote.stars)],RED,20)
  _text(ui,c,"每周六或周日限演一次。已留好的餐点可以撤档退回。",BROWN,18)
  var buttons=ui.h(c)
  _button(ui,buttons,"撤档",_intent(a,"cancel",code,"取消本场演出并退还备餐材料？"),"cream")
  _button(ui,buttons,"拉开帷幕" if _ready(g,day) else "等待周末",_intent(a,"show",code),"gold",60,_ready(g,day))
  return
 for i in 3:
  var tabs=ui.h(c,8)
  var title=ui.label(tabs,["舞台","票价","餐点"][i],18,BROWN)
  title.custom_minimum_size.x=45
  for j in 3:
   var caption=SETS[j][0] if i==0 else (str(FARES[j])+" 星币" if i==1 else MEALS[j][0])
   _button(ui,tabs,caption,_select.bind(a,i,j),"green" if _plan[i]==j else "cream",49)
 if slot>g.sets:
  _text(ui,c,"搭建需 %d 人气、%d 星币、%s"%[venue[3],venue[1],_ingredients(f,venue[2])],BROWN,17)
  var ready=g.fans>=venue[3] and f.s.money>=venue[1] and not _short(f,venue[2]) and slot==int(g.sets)+1
  var label="先搭建暮色站" if slot>int(g.sets)+1 else "永久搭建"+venue[0]
  _button(ui,c,label,_intent(a,"build",slot,"花费 %d 星币和所示材料搭建%s？"%[venue[1],venue[0]]),"gold",52,ready)
 else:
  var need=_short(f,goods)
  _text(ui,c,"预计人气 +%d   ·   %s"%[quote.gain,_ingredients(f,goods) if goods else "无需备餐材料"],BROWN,17)
  _button(ui,c,need if need else "确认定档",_intent(a,"reserve",code),"gold",52,not need)

# Paper theatre. Scenery and curtains are retained canvas commands. Only the
# small puppet layer redraws, at a deliberately stepped animation cadence.
class Stage extends Control:
 const DARK="42283a"
 const GOLDEN="ffda73"
 const SNOW="fff6d4"
 const SKIN="ffd2a2"
 const ROUGE="ed9274"
 const HAIR=["48616a","174e4a","8d343b","403459"]
 const LIGHT=["83959a","3e9872","da5f41","766193"]
 const COAT=["2b7079","729e39","bd3d37","365ea0"]
 var who=0
 var venue=0
 var mood=0
 var talking=false
 var confetti=false
 var t=0.
 var layer=Control.new()
 var canvas

 func _ready():
  mouse_filter=Control.MOUSE_FILTER_IGNORE
  clip_contents=true
  layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
  add_child(layer)
  layer.draw.connect(_puppet)
  resized.connect(_resize)
  _resize()

 func _resize():
  layer.size=size
  queue_redraw()
  layer.queue_redraw()

 func _process(dt):
  var last=int(t*16.)
  t+=dt
  if is_visible_in_tree() and int(t*16.)!=last:layer.queue_redraw()

 func poly(points,col,edge=DARK,weight=2.7):
  var pts=PackedVector2Array()
  for i in range(0,points.size(),2):pts.append(Vector2(points[i],points[i+1]))
  canvas.draw_colored_polygon(pts,Color(col))
  if edge!="":
   pts.append(pts[0])
   canvas.draw_polyline(pts,Color(edge),weight,true)

 func oval(x,y,rx,ry,c,edge=DARK,w=2.8,rot=0.):
  var pts=PackedVector2Array()
  for n in 28:
   var angle=n*TAU/28.
   pts.append(Vector2(x,y)+Vector2(rx*cos(angle),ry*sin(angle)).rotated(rot))
  canvas.draw_colored_polygon(pts,Color(c))
  if edge!="":
   pts.append(pts[0])
   canvas.draw_polyline(pts,Color(edge),w,true)

 func dot(x,y,r,c,edge="",w=2.5):
  canvas.draw_circle(Vector2(x,y),r,Color(c),true,-1,true)
  if edge!="":canvas.draw_circle(Vector2(x,y),r,Color(edge),false,w,true)

 func rect(x,y,w,h,c):
  canvas.draw_rect(Rect2(x,y,w,h),Color(c))

 func line(x,y,u,v,c=DARK,w=3.):
  canvas.draw_line(Vector2(x,y),Vector2(u,v),Color(c),w,true)

 func arc(x,y,r,a,b,c=DARK,w=3.):
  canvas.draw_arc(Vector2(x,y),r,a,b,18,Color(c),w,true)

 func star(x,y,r,c):
  poly([x,y-r,x+r*.28,y-r*.25,x+r*.87,y,x+r*.28,y+r*.25,x,y+r,x-r*.28,y+r*.25,x-r*.87,y,x-r*.28,y-r*.25],c,"")

 func _draw():
  canvas=self
  draw_set_transform(Vector2.ZERO,0.,size/Vector2(336,348))
  var skies=[["63ccdb","fbe8b0","649d77","478365"],["ea877a","ffda93","af6867","84506a"],["212951","746699","554071","34385a"]][venue]
  for i in 14:
   draw_rect(Rect2(0,i*18,336,19),Color(skies[0]).lerp(Color(skies[1]),i/13.))
  if venue==2:
   dot(88,89,44,"f49181")
   oval(88,89,65,12,"ffffff00","ffe295",4,-.44)
   arc(88,89,38,3.6,5.7,"ffcf8e",8)
   dot(105,97,9,"c6617b")
   for i in 32:star(35+(i*37)%262,39+(i*43)%138,2+i%3,"ffec9e")
  else:
   dot(247,104,45,"fff4b9")
   dot(247,104,38,"ffdc7b")
   for n in [0,1]:
    var x=80+n*148
    var y=91+n*30
    dot(x-22,y,10,"fff5d6")
    dot(x,y-4,17,"fff5d6")
    dot(x+21,y,11,"fff5d6")
    oval(x,y+6,44,6,"fff5d6","")
  poly([0,209,44,136,82,174,128,110,203,176,258,140,312,179,336,128,336,282,0,282],skies[2],"")
  poly([0,209,40,175,88,203,128,169,197,209,245,167,287,182,337,151,337,300,0,300],skies[3],"")
  for i in 10:
   var x=i*34
   var y=226-((i*19)%45)
   rect(x,y,32,61,"e49b64" if venue!=2 else "634975")
   poly([x-4,y+1,x+15,y-16,x+36,y+1],"883d4b" if venue!=2 else "332f54","")
   rect(x+7,y+7,8,10,"ffe999")
   rect(x+20,y+7,6,10,"ffe999")
  if venue==1:
   rect(18,146,14,112,"5c3452")
   line(25,158,103,98,"633757",6)
   line(0,99,136,99,"412e49",6)
   line(73,99,73,128,"542b41",3)
   dot(73,134,19,"ffdb7f","603843",5)
   line(73,134,73,120,"603843",2)
   line(73,134,82,141,"603843",2)
  for i in 12:
   var x=i*30
   dot(x,264+(i*17)%18,34,"3c715d" if venue!=2 else "353358")
   for j in 3:
    dot(x+j*6,246+(i*13+j*16)%30,3,"ffcf67")
  rect(0,279,336,69,"6e3545")
  for i in 9:line(i*36+18,279,i*48-27,348,"382b3e",2)
  for side in [0,1]:
   draw_set_transform(Vector2(side*size.x,0),0.,Vector2((1-2*side)*size.x/336.,size.y/348.))
   poly([0,0,109,0,97,44,76,104,37,181,63,327,0,342],"7e2542","492136",3)
   poly([0,0,75,0,43,108,23,181,50,312,3,317],"bc3244","")
   poly([24,0,57,0,30,104,15,154],"eb5551","")
   poly([22,189,37,268,26,289,11,216],"df4e41","")
   arc(5,17,86,.07,1.51,"fcd071",4)
   poly([0,164,40,171,36,188,0,178],"ffa84a")
   line(1,168,35,175,"ffeb98",4)
   line(36,181,45,215,"ffbd44",4)
   dot(45,214,6,GOLDEN,DARK)
   poly([45,217,54,235,39,237],"e28b32")
  draw_set_transform(Vector2.ZERO,0.,size/Vector2(336,348))
  for x in [0,83,168,252,336]:
   dot(x,-28,79,"852642",DARK,3)
   dot(x,-32,76,"d34448")
   arc(x,-32,76,.58,2.56,"ffca5c",4)
   arc(x,-35,72,.8,2.36,"91233d",8)
  for x in range(12,336,26):dot(x,12,4,GOLDEN)
  poly([130,5,206,5,192,41,168,57,144,41],"b4603e")
  poly([138,8,198,8,187,36,168,49,149,36],"265150","ffdf7e",3)
  star(168,26,17,GOLDEN)
  line(0,339,336,339,"e89849",6)
  for x in range(8,336,22):dot(x,340,4,SNOW)

 func _puppet():
  canvas=layer
  var unit=minf(size.x/336.,size.y/350.)
  var y=size.y*.55+sin(t*2.4)*2*unit
  layer.draw_set_transform(Vector2(size.x*.5,y),0.,Vector2.ONE*unit)
  for i in 16:
   var x=sin(i*74.21)*119.
   var yy=sin(i*23.)*105.+sin(t*1.5+i)*6
   star(x,yy,3.+sin(t*2.5+i)*1.7,"fff5b7")
  _body()
  layer.draw_set_transform(Vector2(size.x*.5,y),sin(t*1.75)*.024,Vector2.ONE*unit)
  _head()
  layer.draw_set_transform(Vector2(size.x*.5,y+unit*sin(t*2.)*2.),0.,Vector2.ONE*unit)
  _prop()
  if confetti:
   layer.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
   for i in 36:
    var at=Vector2(16.+(i*53)%304+6*sin(i+t*1.7),fmod(i*31.+t*(22+i%21),size.y))
    var delta=Vector2(3.4,2.1).rotated(i+t*2.8)
    layer.draw_line(at-delta,at+delta,Color(["ffde56","fff7bd","77f9ed","ff9070"][i%4]),4,true)

 func _body():
  oval(0,134,107,15,"381f3b80","")
  for side in [-1,1]:
   var x=side*28
   oval(x,110,18,24,"385061")
   oval(x+side*4,124,23,13,"723e34")
   line(x-12,131,x+14,131,"cf7c43",3)
  oval(0,73,59,49,COAT[who],DARK,4)
  oval(0,97,48,19,"331c452f","")
  for side in [-1,1]:
   oval(side*52,69,16,31,COAT[who],DARK,3,side*.54)
  if who==0:
   poly([-34,34,34,34,40,101,-40,101],"b66037")
   line(-27,42,-27,63,GOLDEN,4)
   line(27,42,27,63,GOLDEN,4)
  elif who==1:
   poly([-53,41,0,25,53,41,28,69,0,57,-28,69],"fbe48d")
   for i in range(-2,3):dot(i*12,101-abs(i)*2,3,SNOW)
  elif who==2:
   poly([-34,35,34,35,46,106,-46,106],SNOW)
   line(-34,99,34,99,"ed7451",5)
  else:
   poly([-51,31,43,31,112,32,91,48,111,61,43,55,-21,76],"fc9c50")
   line(64,43,88,41,GOLDEN,4)
   poly([31,39,48,48,-30,107,-46,99],"98503a")

 func _head():
  var hair=HAIR[who]
  var light=LIGHT[who]
  oval(0,-7,79,70,hair,DARK,4)
  if who!=0:
   for side in [-1,1]:
    oval(63*side,6,22,42,hair,DARK,3,side*.4)
    if who!=3:dot(57*side,-54,26,hair,DARK,3)
  for side in [-1,1]:
   dot(68*side,5,15,SKIN,DARK)
   dot(69*side,6,7,ROUGE)
  oval(0,-3,68,55,SKIN,DARK,3)
  arc(0,-17,64,.94,2.2,"fbb583",5)
  if who==0:
   for side in [-1,1]:
    oval(50*side,-38,19,32,hair,DARK,3,side*-.6)
   oval(-15,-52,45,21,light,DARK,3,-.28)
   oval(0,-61,32,18,hair,"")
  elif who==1:
   oval(-33,-42,39,19,hair,DARK,3,-.43)
   oval(32,-45,40,18,hair,DARK,3,.62)
   oval(25,-53,20,5,light,"",0,.62)
   _daisy(-60,-39,1.)
   _daisy(60,-37,.73)
   line(3,-68,7,-90,"367046",5)
   oval(-5,-88,14,7,"8aca56",DARK,2,.54)
   oval(18,-95,15,7,"b4df5a",DARK,2,-.57)
  elif who==2:
   for side in [-1,1]:
    dot(45*side,-34,24,hair,DARK)
    dot(28*side,-45,23,hair,DARK)
   dot(0,-46,23,hair)
   oval(0,-74,60,21,SNOW,DARK,3)
   for i in [-1,1,0]:
    dot(i*45,-83+abs(i)*5,28 if i else 35,SNOW,DARK,3)
   oval(0,-81,55,21,SNOW,"")
   poly([-59,-71,59,-71,54,-54,-55,-54],SNOW)
   line(-53,-65,55,-65,"e3b787",4)
   dot(26,-66,10,"e34f48",DARK,2)
   oval(32,-76,8,4,"78b747",DARK,2,-.6)
  else:
   poly([-67,-34,-58,-2,-37,-25,-31,-14,14,-42,7,-17,49,-37,63,-7,70,-40,46,-62,-22,-72],hair)
   oval(0,-68,69,31,"426eae",DARK,4)
   oval(-18,-82,36,6,"74afcf","")
   poly([-65,-59,60,-59,75,-44,48,-38,-73,-42],"21355d")
   line(-61,-59,58,-59,GOLDEN,4)
   dot(0,-63,17,"d87b3f",DARK,3)
   star(0,-63,14,"ffe77f")
  var blink=fmod(t+who*.35,3.04)<.135 and t>.3
  for side in [-1,1]:
   var x=side*30
   oval(48*side,15,11,5.6,"f68874","")
   var lift=-17+(1-mood)*3
   line(x-10,lift-side*2,x+9,lift+side*2,hair,4.1)
   if blink:
    arc(x,8,9,3.3,6.1,DARK,3)
   else:
    oval(x,0,8,12,DARK,"")
    oval(x,6,5,4,["c0764d","6dba76","da784a","9282c4"][who],"")
    dot(x-2,-5,3.2,"fff9dc")
    dot(x+4,2,1.5,"fff9dc")
   if who==0:
    dot(x,1,20,"ffffff19",DARK,4)
    arc(x,1,18,3.7,4.9,SNOW,2)
  if who==0:
   line(-10,-3,10,-3,DARK,4)
   for side in [-1,1]:
    oval(14*side,25,19,9,light,DARK,2,side*.34)
   oval(0,14,11,7,"efa072",DARK,2)
  var lip=36 if who==0 else 21
  if talking and t<2.6 and sin(t*16)>-.25:
   oval(0,lip+2,7,5.5,"b6383c",DARK,2)
   oval(0,lip+4,4,2,ROUGE,"")
  elif mood==0:
   line(-5,lip+3,5,lip+3,DARK,2.7)
  else:
   arc(0,lip-2,7,0.14,3.0,DARK,2.8)

 func _daisy(x,y,k):
  for i in 5:
   var dir=i*TAU/5.
   dot(x+9*cos(dir)*k,y+9*sin(dir)*k,6*k,SNOW)
  dot(x,y,6*k,"ffaf3e")

 func _prop():
  match who:
   0:
    dot(0,57,6,"bd7c39",DARK)
    dot(0,82,23,"d57632",DARK,3)
    dot(0,81,19,SNOW,GOLDEN,3)
    line(0,81,-10,75,DARK,3)
    line(0,81,sin(t*2)*14,81-cos(t*2)*14,"a84141",2)
    dot(0,81,3,DARK)
   1:
    poly([-26,73,26,73,20,105,-20,105],"bd573c")
    line(-18,79,17,79,"f4af57",4)
    var x=sin(t*2.)*3.
    line(0,73,x,54,"35724b",4)
    oval(x+14,63,12,6,"82bc49",DARK,2,-.33)
    _daisy(x-8,55,.84)
   2:
    oval(0,84,40,20,"367b85")
    oval(0,77,40,11,"ffd578",DARK,3)
    dot(-12,77,6,"f28b42")
    dot(6,76,5,"8bb74d")
    dot(17,79,3,SNOW)
    for i in 3:
     var v=fmod(t*16.+8*i,22.)
     dot((i-1)*10+sin(v*.3)*3,69-v,3.+v*.13,"fff6d6bb")
   3:
    poly([-34,62,34,62,34,101,-34,101],"b9e5ed")
    poly([-34,62,0,89,34,62],SNOW)
    dot(0,85,10,"b94346",DARK,2)
    star(0,85,7,GOLDEN)
  var dist=[30,30,41,36][who]
  for side in [-1,1]:
   oval(side*dist,84,11,12,SKIN,DARK,2.8)
