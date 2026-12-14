extends "res://src/neighbors_lore.gd"
## The household belongs to the farm. Commands always carry the page revision
## and day that the player saw. Reading scenes never advances a relationship.
const Journal=preload("res://src/story.gd")
const LIMIT = 9007199254740991
const MOD = 1100001
const PLACES = {"garden":"花圃","cottage":"农舍","mill":"风车下","tower":"钟楼","station":"车站","market":"集市","dock":"河埠","bridge":"木桥"}
const TIMES = ["06","10","14","17","21"]
const EMPTY = {"visits":0,"talk":0,"gifts":0,"gift":0,"reply":0}
const START = {"dates":[],"lead":"","pact":""}
const INK = "473028"
const PINE = "24554d"
const RED = "a3432e"
var requested = ""
var selected = "he"
var tab = 0
var recall = -1

func reset():
 selected = requested if requested in PEOPLE else "he"
 requested = ""
 tab = 0
 recall = -1

static func state(s):
 if s.has("neighbors"):return s.neighbors
 return {"v":1,"rev":0,"people":{},"projects":{},"resident":"","lived":{},"moved":0,"aid":0,"claim":0}

static func _whole(n,lo=0,hi=LIMIT):
 return (n is int or n is float) and is_finite(n) and n>=lo and n<=hi and n==int(n)

static func bond(d,id):
 var p=d.people.get(id,EMPTY)
 if not p.visits:return 0
 var n=int(p.visits)+2*int(p.gifts)+int(p.reply!=0)
 for key in d.people:
  if PEOPLE[key].friend==id and d.people[key].reply:n+=1
 var q=d.projects.get(PEOPLE[id].tale,START)
 n+=2*int(q.lead==id)+int(q.dates.size()==5)+int(q.pact=="both")
 return mini(12,n)

static func _ready_for_home(d,id):
 return d.people.get(id,EMPTY).reply and bond(d,id)>=7 and d.projects.get(PEOPLE[id].tale,START).dates.size()==5

static func valid(s):
 if not s.get("stats") is Dictionary or not _whole(s.get("day"),1):return false
 var d=state(s)
 if not d is Dictionary or d.size()!=9 or not _whole(d.get("v"),1,1) or not _whole(d.get("rev"),0,MOD-1):return false
 for k in ["people","projects","lived"]:
  if not d.get(k) is Dictionary:return false
 for k in ["moved","aid","claim"]:
  if not _whole(d.get(k),0,int(s.day)):return false
 var total={"neighbor_supper":0,"neighbor_talk":0,"neighbor_gift":0,"neighbor_chapter":0,"neighbor_project":0,"neighbor_home":d.lived.size()}
 for id in d.people:
  var p=d.people[id]
  if not PEOPLE.has(id) or not p is Dictionary or p.size()!=5:return false
  if not _whole(p.get("talk"),1,s.day) or not _whole(p.get("visits"),1,p.talk):return false
  if not _whole(p.get("gift"),0,s.day) or not _whole(p.get("gifts"),int(p.gift>0),p.gift):return false
  if not _whole(p.get("reply"),0,2):return false
  if p.visits==1 and p.gifts and int(p.gift)-int(p.talk)+1<p.gifts:return false
  total.neighbor_talk+=int(p.visits)
  total.neighbor_gift+=int(p.gifts)
 var first_project=LIMIT
 for key in d.projects:
  var q=d.projects[key]
  if not TALES.has(key) or not q is Dictionary or q.size()!=3+int(q.has("guest")) or not q.get("dates") is Array:return false
  var t=TALES[key]
  var stage=q.dates.size()
  if stage<1 or stage>5 or not q.get("lead") is String or not q.get("pact") is String:return false
  if (q.lead not in t.pair if stage>=2 else q.lead!=""):return false
  if (q.pact not in ["both","solo"] if stage>=4 else q.pact!=""):return false
  var prior=0
  for i in stage:
   if not _whole(q.dates[i],prior+int(i in [0,2,4]),s.day):return false
   prior=int(q.dates[i])
  for id in t.pair:
   if not d.people.has(id):return false
   if d.people[id].visits==1 and d.people[id].talk>q.dates[0]:return false
   if q.pact=="both" and not d.people[id].reply:return false
  if q.has("guest"):
   if stage!=5 or not Journal.PEOPLE.has(q.guest) or not SUPPER[key].has(q.guest):return false
   if not _introduced(s,q.guest):return false
   total.neighbor_supper+=1
  total.neighbor_chapter+=stage
  total.neighbor_project+=int(stage==5)
  if stage==5:first_project=mini(first_project,int(q.dates[4]))
 for t in TALES:
  total[TALES[t].stat]=int(d.projects.get(t,START).dates.size()==5)
 for k in total:
  if not _whole(s.stats.get(k,0),total[k],total[k]):return false
 if not d.get("resident") is String or (d.resident and not d.lived.has(d.resident)):return false
 if d.lived.is_empty() and (d.aid or d.moved):return false
 if d.claim and (not total.neighbor_project or d.claim<first_project):return false
 for id in d.people:
  if d.people[id].reply and bond(d,id)<4:return false
 for id in d.lived:
  if not PEOPLE.has(id) or not _ready_for_home(d,id):return false
  if not _whole(d.lived[id],d.projects[PEOPLE[id].tale].dates[4],d.moved):return false
 return true

static func _introduced(s,id):
 var story=s.get("story",{})
 if not story is Dictionary or not story.get("people") is Dictionary:return false
 var p=story.people.get(id)
 return p is Dictionary and _whole(p.get("visits"),1,s.day) and _whole(p.get("points"),0,Journal.MAX_POINTS)

static func shift(hour):
 return 4 if hour<6 or hour>=21 else int(hour>=10)+int(hour>=14)+int(hour>=17)

static func schedule(s,id,weather,slot=-1):
 var i=shift(s.hour) if slot<0 else slot
 var info=PEOPLE[id]
 var d=state(s)
 if d.resident==id and i in [0,4]:
  return ["cottage","给新苗浇水"] if not i else ["cottage","在客房等你回家"]
 if i==4:return [info.home,"收工，点亮窗灯"]
 if i==3 and (int(s.day)-1)%7==4:return ["market","给节日长桌添一把椅子"]
 if weather in ["rain","snow"] and i in [0,1,3]:return info.rain
 var story=d.projects.get(info.tale,START)
 var n=story.dates.size()
 if i==3 and story.has("guest"):return ["market","给"+Journal.PEOPLE[story.guest].name+"留一把椅子"]
 if i==1 and n>=2 and (story.lead==id or story.pact=="both"):
  var job=TALES[info.tale][story.lead]
  return [job.site,"和老搭档轮班值守" if n==5 and story.pact=="both" else job.job]
 if i==2 and d.people.get(id,EMPTY).reply:
  var peer=PEOPLE[info.friend]
  if d.people[id].reply==1:
   # A caller can be visiting another caller. If the chain closes,
   # everyone meets at the market instead of walking in circles.
   var next=info.friend
   for step in PEOPLE.size():
    var reply=d.people.get(next,EMPTY).reply
    if not reply:return [PEOPLE[next].rounds[2][0],"去找"+peer.name+"说说知心话"]
    next=PEOPLE[next].friend
    if reply==2:return [PEOPLE[next].home,"陪"+peer.name+"一起看家"]
   return ["market","和"+peer.name+"一起赴邻里茶会"]
  return [peer.home,"替"+peer.name+"照看住处"]
 return info.rounds[i]

# Only the first eight planted, dry beds need a check each morning. Waiting
# for the first such bed lets a player sow after sleeping through the night.
static func tick(f):
 var s=f.s
 if not s.has("neighbors") or s.planet!=0 or s.hour<6 or s.hour>=21:return
 var d=s.neighbors
 if not d.resident or d.moved>=s.day or d.aid>=s.day or int(s.rest_ticks)%10:return
 var count=0
 for k in s.plots:
  var plant=s.plots[k]
  if plant.id and plant.growth<1 and f._needs_water(plant):
   plant.wet=80.
   f.dirty.emit(k)
   count+=1
   if count==8:break
 if count:
  d.aid=int(s.day)
  f.notice.emit("%s帮忙浇了 %d 格新苗"%[PEOPLE[d.resident].name,count])

static func args(s,op,key="",choice=""):
 return [op,key,choice,int(state(s).rev),int(s.day)%MOD]

static func _supplies(d):
 var box={}
 for key in d.projects:
  var q=d.projects[key]
  if q.dates.size()!=5:continue
  var goods=TALES[key][q.lead].parcel
  for item in goods:box[item]=box.get(item,0)+goods[item]*(2 if q.pact=="both" else 1)
 if d.resident:
  var extra=PEOPLE[d.resident].parcel
  for item in extra:box[item]=box.get(item,0)+extra[item]
 return box

static func _goods(f,items):
 var labels=[]
 for id in items:labels.append(f.items[id].name+"×"+str(items[id]))
 return "  ".join(labels)

static func _task(s,r):
 return s.stats.get(r.stat,0)>=r.target or s.stats.get(r.alternate,0)>0

static func _gate(f,t,q,choice):
 var s=f.s
 var d=state(s)
 var n=q.dates.size()
 match n:
  0:
   if choice!="begin":return "先了解事情的来龙去脉"
   for id in t.pair:
    if not d.people.has(id):return "先与%s聊聊"%PEOPLE[id].name
  1:
   if not choice in t.pair:return "请选一份提议"
  2:
   if choice!="work":return "请核对方案"
   if q.dates[-1]>=s.day:return "明天再来，等他们备好工具"
   var r=t[q.lead]
   if not _task(s,r):return "请先达成任一目标"
   for id in r.cost:
    var need=r.cost[id]-int(s.inv.get(id,0))
    if need>0:return "还缺%s×%d"%[f.items[id].name,need]
  3:
   if not choice in ["solo","both"]:return "请选一份约定"
   if choice=="both":
    for id in t.pair:
     if not d.people[id].reply:return "先回应%s的心事"%PEOPLE[id].name
  4:
   if choice!="finish":return "请看最新的约定"
   if q.dates[-1]>=s.day:return "明天再来见证结局"
  _:return "这段故事已圆满落幕"
 return ""

static func _supper_gate(f,key,guest):
 var s=f.s
 if not SUPPER.has(key) or not Journal.PEOPLE.has(guest) or not SUPPER[key].has(guest):return "请核对请帖"
 var q=state(s).projects.get(key,START)
 if q.dates.size()!=5:return "先完成《"+TALES[key].name+"》"
 if q.has("guest"):return "这桌客人已经到齐"
 if not _introduced(s,guest):return "先认识"+Journal.PEOPLE[guest].name
 for item in SUPPER[key][guest][0]:
  var missing=SUPPER[key][guest][0][item]-s.inv.get(item,0)
  if missing>0:return "还缺"+f.items[item].name+"×"+str(int(missing))
 return ""

static func execute(f,a):
 var s=f.s
 if not a is Array or a.size()!=5 or not a[0] is String or not a[1] is String or not a[2] is String or not _whole(a[3],0,MOD-1) or not _whole(a[4],0,MOD-1):return "邻里指令有误"
 if not valid(s):return "邻里记录有误"
 var d=state(s)
 if a[3]!=d.rev or a[4]!=int(s.day)%MOD:return "邻里有了新消息，请重新查看"
 var op=a[0]
 var id=a[1]
 var pick=a[2]
 var day=int(s.day)
 var msg=""
 var counters=[]
 if op=="chapter":
  if not TALES.has(id):return "没有这段故事"
  var t=TALES[id]
  var q=d.projects.get(id,START.duplicate(true))
  var denied=_gate(f,t,q,pick)
  if denied:return denied
  match q.dates.size():
   0:msg="翻开《"+t.name+"》"
   1:
    q.lead=pick
    msg=PEOPLE[pick].name+"领头 · "+t[pick].title
   2:
    var cost=t[q.lead].cost
    for item in cost:f._gain(item,-cost[item])
    msg="材料送到，工程顺利完工"
   3:
    q.pact=pick
    msg="约定写好了 · "+t[pick]
   4:
    counters.append_array(["neighbor_project",t.stat])
    msg="约定生效 · "+t.effect
  q.dates.append(day)
  d.projects[id]=q
  counters.append("neighbor_chapter")
 elif op=="supper":
  var denied=_supper_gate(f,id,pick)
  if denied:return denied
  var cost=SUPPER[id][pick][0]
  for item in cost:f._gain(item,-cost[item])
  d.projects[id]["guest"]=pick
  var friend=s.story.people[pick]
  friend.points=mini(Journal.MAX_POINTS,int(friend.points)+2)
  counters.append("neighbor_supper")
  msg=Journal.PEOPLE[pick].name+"入席 · 每日多得 8 星币"
 elif op=="claim":
  if id or pick or d.claim==day:return "今天已经取过物资了"
  var goods=_supplies(d)
  if not goods:return "完成一段故事后再来"
  for item in goods:
   if s.inv.get(item,0)>LIMIT-goods[item]:return "背包已满"
  var coins=8*int(s.stats.get("neighbor_supper",0))
  if s.money>LIMIT-coins:return "星币已满"
  for item in goods:f._gain(item,goods[item])
  s.money=int(s.money)+coins
  msg="收到 "+_goods(f,goods)+(" 和 %d 星币"%coins if coins else "")
  d.claim=day
 else:
  if not PEOPLE.has(id):return "不认识这位邻居"
  var p=d.people.get(id,EMPTY.duplicate())
  var info=PEOPLE[id]
  if op!="talk" and not p.visits:return "先聊聊再说吧"
  var full=bond(d,id)==12
  match op:
   "talk":
    if pick or p.talk==day:return "今天已经聊过了"
    if s.stats.get("neighbor_talk",0)>=LIMIT:return "记录已满"
    p.talk=day
    p.visits+=1
    counters.append("neighbor_talk")
    msg=info.name+(" · 一起坐了一会儿" if full else " · 好感 +1")
   "gift":
    if p.gift==day:return "今天已经送过礼了"
    if pick not in info.likes or s.inv.get(pick,0)<1:return "背包里没有这件礼物"
    if s.stats.get("neighbor_gift",0)>=LIMIT:return "记录已满"
    f._gain(pick,-1)
    p.gift=day
    p.gifts+=1
    counters.append("neighbor_gift")
    msg=info.name+"说「"+info.thanks+"」"
   "reply":
    if pick not in ["a","b"] or p.reply or bond(d,id)<3:return "先听听对方的心事"
    p.reply=1 if pick=="a" else 2
    msg="有了共同的回忆 · "+info.name+"与"+PEOPLE[info.friend].name
   "invite":
    if pick or d.resident or not _ready_for_home(d,id):return "客房未空出，或还不够熟悉"
    if not d.lived.has(id):
     counters.append("neighbor_home")
     d.lived[id]=day
    d.resident=id
    d.moved=day
    msg=info.name+"搬到了农舍，明早开始帮忙"
   "leave":
    if pick or d.resident!=id:return "这位邻居没有住在农舍"
    d.resident=""
    msg=info.name+"回到原来的住处，随时可以再邀请"
   _:return "邻里指令有误"
  d.people[id]=p
 d.rev=(int(d.rev)+1)%MOD
 s["neighbors"]=d
 for k in counters:f.stat(k,1,0)
 return msg

const Portrait=preload("res://src/neighbors_ink.gd")
const IVORY="fff5d2"

func _choose(a,id,i=0):
 selected=id
 tab=i
 recall=-1
 a.refresh(false)

func _locate(a,id):
 if a.farm.s.planet!=0:
  a.toast("回到星穗谷后就能见到"+PEOPLE[id].name)
  return
 var pos=a.world.people[id].position
 a.survey_to(pos.x,pos.z)

func _recall(a,i):
 recall=i
 a.refresh(false)

func _cmd(a,op,id="",choice=""):
 return a.do.bind("neighbors",args(a.farm.s,op,id,choice))

func _action(a,box,text,cb,icon="",tone="green",enabled=true,h=52):
 var b=a.ui.fill(a.ui.btn(box,text,cb,icon,tone,0,h))
 b.disabled=not enabled
 return b

func _label(a,parent,line,size=19,tint=INK):
 return a.ui.label(parent,line,size,tint,true)

func _box(u,parent,bg="fff1cf",edge="c98a4a",pad=14):
 return u.v(u.panel(parent,u.frame(bg,edge,12,2,2,pad)),7)

func render(a,_page,body):
 var u=a.ui
 var s=a.farm.s
 var d=state(s)
 var info=PEOPLE[selected]
 var faces=u.h(body,6)
 for id in PEOPLE:
  var sel=id==selected
  var tile=u.fill(u.btn(faces,"",_choose.bind(a,id),"","green" if sel else "cream",0,82))
  var pic=Portrait.new(id,true,bond(d,id)>=7)
  tile.add_child(pic)
  u.anchor(pic,0,.5,0,.5,1,-38,73,34)
  var text=u.label(tile,PEOPLE[id].name,20,IVORY if sel else INK)
  u.anchor(text,0,0,1,.5,76,4,-4,3)
  var noted=d.people.get(id,EMPTY).talk==s.day
  var sub="同住" if d.resident==id else ("已聊" if noted else "可交谈")
  var msg=u.label(tile,sub,16,"ffdc82" if sel else PINE)
  u.anchor(msg,0,.5,1,1,76,-4,-3,-8)
 var row=u.h(body,12)
 var left=_box(u,row,"254d4b","14333a",13)
 left.get_parent().custom_minimum_size.x=281
 var line=u.h(left,8)
 u.label(line,info.name,25,IVORY)
 u.space(line)
 u.label(line,info.trade,18,"f5ce81")
 var face=Portrait.new(selected,false,bond(d,selected)>=7)
 face.custom_minimum_size=Vector2(240,229)
 left.add_child(face)
 if not u.reduced:face.animate()
 var n=bond(d,selected)
 var warm=u.h(left,8)
 u.sprite(warm,"heart",25)
 for i in 12:
  var pip=u.fill(u.panel(warm,u.frame("ffac63" if i<n else "133f42","ffdc92" if i<n else "427673",4,1,0,0)))
  pip.custom_minimum_size=Vector2(5,15)
  pip.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 var mood=["初见","相识","朋友","知己","家人般的朋友"][int(n>0)+int(n>=3)+int(n>=7)+int(n==12)]
 var rel=u.h(left,6)
 u.label(rel,mood,18,IVORY)
 u.space(rel)
 u.label(rel,"好感 %d / 12"%n,18,"ffcf85")
 var dest=schedule(s,selected,a.farm.weather())
 var spot=u.h(left,6)
 u.label(spot,"%02d:%02d   %s"%[int(s.hour),int(fmod(s.hour,1.)*60.),PLACES[dest[0]]],17,IVORY)
 u.space(spot)
 u.btn(spot,"定位",_locate.bind(a,selected),"map","gold",0,41).disabled=s.planet!=0
 var right=u.fill(u.v(row,9))
 var tabs=u.h(right,6)
 for i in 5:
  _action(a,tabs,["见面","心事","故事","农舍","长桌"][i],_choose.bind(a,selected,i),["sun","heart","book","home","stew"][i],"green" if tab==i else "gold",true,48)
 match tab:
  0:_meet(a,right,d,info)
  1:_confidence(a,right,d,info)
  2:_story(a,right,d,info)
  3:_house(a,right,d,info)
  4:_supper(a,right,d,info)

func _meet(a,right,d,info):
 var u=a.ui
 var s=a.farm.s
 var p=d.people.get(selected,EMPTY)
 var card=_box(u,right)
 var said=p.talk==s.day
 var room=12-bond(d,selected)
 var pos=schedule(s,selected,a.farm.weather())
 _label(a,card,PLACES[pos[0]]+"   ·   "+pos[1],18,PINE)
 var text=info.hello
 if p.visits>=2:
  text=info.daily[(int(p.visits)-2)%3]
  if bond(d,selected)>=7 and int(p.visits)%4==0:text=info.close
 _label(a,card,"「"+text+"」",20)
 var row=u.h(card,9)
 _action(a,row,"今天聊过了" if said else ("聊一聊   +1" if room else "聊一聊"),_cmd(a,"talk",selected),"check" if said else "heart","green",not said)
 var title=TALES[info.tale]
 _action(a,row,"读故事  ·  "+title.name,_choose.bind(a,selected,2),title.icon,"gold")
 var gifts=_box(u,right,"ffe6a6")
 var header=u.h(gifts)
 u.label(header,"今日已送礼" if p.gift==s.day else ("送一份心意   +%d"%mini(2,room) if room else "送一份心意"),18,PINE)
 u.space(header)
 u.label(header,"先打招呼" if not p.visits else "每天限送一件",17,"894f30")
 var options=u.h(gifts,8)
 for item in info.likes:
  var count=int(s.inv.get(item,0))
  _action(a,options,"送"+a.farm.items[item].name+"  ×1  ·  有"+("999+" if count>999 else str(count)),_cmd(a,"gift",selected,item),item,"cream",count and p.visits and p.gift!=s.day,46)
 var stops=u.h(right,5)
 for i in 5:
  var place=schedule(s,selected,a.farm.weather(),i)[0]
  var current=i==shift(s.hour)
  var cell=_box(u,stops,"3a6667" if current else "ffedbc","295351" if current else "c9904f",7)
  cell.get_parent().size_flags_horizontal=Control.SIZE_EXPAND_FILL
  cell.add_theme_constant_override("separation",0)
  u.center(u.label(cell,TIMES[i]+" 时",15,"ffda89" if current else "8b5331"))
  u.center(u.label(cell,PLACES[place],18,IVORY if current else INK))

func _confidence(a,right,d,info):
 var u=a.ui
 var p=d.people.get(selected,EMPTY)
 var card=_box(u,right)
 var peer=PEOPLE[info.friend]
 var invited=u.h(card)
 var face=Portrait.new(info.friend,true)
 face.custom_minimum_size=Vector2(60,58)
 invited.add_child(face)
 u.label(invited,info.name+"和"+peer.name,21,PINE)
 u.space(invited)
 u.btn(invited,"去看"+peer.name,_choose.bind(a,info.friend),"","cream",0,44)
 _label(a,card,"「"+info.question+"」",20)
 if p.reply:
  _label(a,card,"你说  ·  "+info.reply[int(p.reply)-1],18,RED)
  _label(a,card,info.memory[int(p.reply)-1],20)
 else:
  var enough=bond(d,selected)>=3
  _label(a,card,"回应后双方好感各 +1，下午会去拜访或帮忙看家。" if enough else "好感达到 3 即可回应。先聊一聊，再送一件喜欢的礼物。",18,PINE)
  var replies=u.h(card)
  for i in 2:
   var line=info.reply[i]
   var msg="对%s说「%s」？这会成为永久回忆，%s以后下午会%s。"%[info.name,line,info.name,("去拜访"+peer.name) if i==0 else ("替"+peer.name+"看家")]
   _action(a,replies,line,a.ask.bind(msg,_cmd(a,"reply",selected,["a","b"][i])),"","green" if i==0 else "sky",enough)
 var t=TALES[info.tale]
 var other=t.pair[1] if selected==t.pair[0] else t.pair[0]
 var c=_box(u,right,"ffe5a1")
 var duet=u.h(c)
 var q=d.projects.get(info.tale,START)
 var note="正为同一件事发愁"
 if q.pact:note="一起值守" if q.pact=="both" else "各自轮班"
 elif q.lead:note=PEOPLE[q.lead].name+"牵头"
 _label(a,duet,"和"+PEOPLE[other].name+"  ·  "+note,18,PINE)
 u.btn(duet,"《"+t.name+"》",_choose.bind(a,selected,2),t.icon,"gold",0,47)

func _chapter_button(a,box,key,q,choice,text,confirm="",tone="green"):
 var problem=_gate(a.farm,TALES[key],q,choice)
 var cmd=_cmd(a,"chapter",key,choice)
 var callback=a.ask.bind(confirm,cmd) if confirm else cmd
 return _action(a,box,text,callback,"",tone,not problem)

func _story(a,right,d,info):
 var u=a.ui
 var s=a.farm.s
 var key=info.tale
 var t=TALES[key]
 var q=d.projects.get(key,START)
 var n=q.dates.size()
 var card=_box(u,right)
 var heading=u.h(card)
 u.sprite(heading,t.icon,34)
 u.label(heading,t.name,23,PINE)
 u.space(heading)
 for id in t.pair:
  u.btn(heading,PEOPLE[id].name,_choose.bind(a,id),"","cream" if id==selected else "gold",0,42)
 u.label(heading,"%d / 5"%n,17,RED)
 var r=t.get(q.lead,{})
 var last=n==5
 var scene=recall if last and recall>=0 else n
 var story_text=t.start
 match scene:
  1:story_text=t.turn
  2:story_text=PEOPLE[q.lead].name+"带头，"+r.title+"。"+("工具已经备齐了。" if s.day>q.dates[1] else "他们约好明天一起动手。")
  3:story_text=r.discovery+"\n"+t.pact
  4:story_text=t.joint if q.pact=="both" else t.apart
  5:story_text=r.ending
 _label(a,card,story_text,20)
 var c=_box(u,right,"ffe4a5")
 match n:
  0:
   var denied=_gate(a.farm,t,q,"begin")
   _label(a,c,"两位当事人都认识了，去听听他们的打算。" if not denied else denied+"，听完两个人的心声再做决定。",18,PINE)
   _chapter_button(a,c,key,q,"begin","一起商量")
  1:
   for id in t.pair:
    var offer=t[id]
    var line=PEOPLE[id].name+"  ·  "+offer.title
    var goods=_goods(a.farm,offer.parcel)
    var confirm="选定「%s」？需%s，且要%s或%s。完成后每日带来%s。主事人好感 +2，选择后无法更改。"%[offer.title,_goods(a.farm,offer.cost),offer.action,offer.alternative,goods]
    _chapter_button(a,c,key,q,id,line+"    每日 "+goods,confirm,"green" if id==t.pair[0] else "sky")
  2:
   var task="累计"+r.action+" 或 "+r.alternative
   _label(a,c,("已达到目标  ·  " if _task(s,r) else "目标  ·  ")+task,18,PINE)
   var denied=_gate(a.farm,t,q,"work")
   _label(a,c,"交付 "+_goods(a.farm,r.cost)+("    "+denied if denied else ""),18,RED)
   _chapter_button(a,c,key,q,"work","把材料送过去")
  3:
   var denied=_gate(a.farm,t,q,"both")
   _label(a,c,"共同值守会让两人好感各 +1，这段故事的每日回礼翻倍。"+(denied+"。" if denied else ""),17,PINE)
   var row=u.h(c)
   for choice in ["solo","both"]:
    var msg="决定「%s」？%s结局与今后的日程将永久保留。"%[t[choice],"各自轮班只送一份物资。" if choice=="solo" else "两人一起值守，这段故事的每日回礼翻倍。"]
    _chapter_button(a,row,key,q,choice,t[choice],msg,"sky" if choice=="solo" else "green")
  4:
   var denied=_gate(a.farm,t,q,"finish")
   _chapter_button(a,c,key,q,"finish",denied if denied else "见证结局  ·  兑现约定")
  5:
   var row=u.h(c,5)
   for i in 6:_action(a,row,["起因","分歧","方案","动工","约定","结局"][i],_recall.bind(a,i),"","green" if scene==i else "cream",true,43)
   _action(a,c,"去农舍看今天的物资",_choose.bind(a,selected,3),"home","gold",true,47)
 _label(a,right,("约定生效  ·  " if last else "完成奖励  ·  ")+t.effect,18,PINE)

func _house(a,right,d,info):
 var u=a.ui
 var c=_box(u,right)
 var current=d.resident
 var target=current if current else selected
 var owner=PEOPLE[target]
 var rewards=_goods(a.farm,owner.parcel)
 var row=u.h(c)
 u.sprite(row,"home",35)
 _label(a,row,"农舍客房  ·  "+(owner.name+"同住中" if current else "空着"),22,PINE)
 if current and current!=selected:u.btn(row,"去找"+owner.name,_choose.bind(a,current),"","cream",0,42)
 _label(a,c,"%s住下后每天带来%s。次日起，白天会在山谷帮忙浇灌最多 8 格缺水的幼苗。"%[owner.name,rewards],19)
 if current:
  var title="今天已浇水" if d.aid==a.farm.s.day else "第 %d 天入住"%d.moved
  _action(a,c,title+"   ·   送"+owner.name+"回家",a.ask.bind("请%s搬回原处？好感和回忆都会保留，随时可以再邀请。"%owner.name,_cmd(a,"leave",current)),"","cream",true,45)
 else:
  var yes=_ready_for_home(d,selected)
  _action(a,c,"请"+info.name+"搬进客房" if yes else "需好感 7、回应心事并完成故事",_cmd(a,"invite",selected),"heart","green",yes,48)
 var box=_box(u,right,"ffe6a5")
 var goods=_supplies(d)
 var ready=goods and d.claim!=a.farm.s.day
 _label(a,box,"邻里送来的物资   ·   每日领取一次",18,PINE)
 var coins=8*int(a.farm.s.stats.get("neighbor_supper",0))
 _label(a,box,(_goods(a.farm,goods)+("   星币×%d"%coins if coins else "")) if goods else "完成任一故事后，就能收到邻居们送来的礼物。",19)
 _action(a,box,"收入背包" if ready else ("今天已领取" if goods else "暂无物资"),_cmd(a,"claim"),"bag","gold",ready,47)

func _visit(a,id):
 a.npc=id
 a.open("friends")

func _supper(a,right,d,info):
 var u=a.ui
 var strip=u.h(right)
 var key=info.tale
 for k in TALES:
  var status=d.projects.get(k,START)
  var mark="check" if status.has("guest") else TALES[k].icon
  _action(a,strip,TALES[k].name,_choose.bind(a,TALES[k].pair[0],4),mark,"green" if k==key else "cream",true,44)
 var q=d.projects.get(key,START)
 var party=SUPPER[key]
 var box=_box(u,right)
 if q.has("guest"):
  var name0=Journal.PEOPLE[q.guest].name
  _label(a,box,"第四把椅子   ·   "+name0+"入席",22,PINE)
  _label(a,box,party[q.guest][1],20)
  var fillers=int(a.farm.s.stats.neighbor_supper)
  if fillers==3:
   _label(a,box,"最后一桌散了。你正要收碗，他们又搬来一把椅子。「忙了这么久，该轮到我们给你做顿饭了。」",18,RED)
  _action(a,box,"去农舍领长桌分红  ·  每日 %d 星币"%(fillers*8),_choose.bind(a,selected,3),"coin","gold")
 elif q.dates.size()!=5:
  _label(a,box,"第四把椅子   ·   尾声",22,PINE)
  _label(a,box,"故事落幕后，你和两位邻居会在集市摆一张长桌，留一个位子，邀请一位谷中伙伴讲讲他们没说完的事。",20)
  _action(a,box,"读《"+TALES[key].name+"》   ·   %d / 5"%q.dates.size(),_choose.bind(a,selected,2),"book","green")
 else:
  _label(a,box,party.intro,19)
  for guest in party:
   if guest=="intro":continue
   var row=u.h(box)
   var cost=_goods(a.farm,party[guest][0])
   var name0=Journal.PEOPLE[guest].name
   var denied=_supper_gate(a.farm,key,guest)
   _label(a,row,name0+"   ·   "+cost,18,PINE)
   if not _introduced(a.farm.s,guest):
    u.btn(row,"去认识"+name0,_visit.bind(a,guest),"heart","cream",174,47)
   else:
    var confirm="用%s请%s入席？每桌只能选一人，选定后无法更改。"%[cost,name0]
    var b=u.btn(row,denied if denied else "请"+name0+"入席",a.ask.bind(confirm,_cmd(a,"supper",key,guest)),"stew","green",174,47)
    b.disabled=not denied.is_empty()
  _label(a,box,"每桌可邀请一人。来客好感最多 +2，农舍每日多收 8 星币分红。",17,RED)
