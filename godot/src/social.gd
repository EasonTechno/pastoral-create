extends "res://src/social_lore.gd"
## Shared town ledger. Only execute() commits a decision, never a view or
## an idle simulation frame. Positions and rehearsal games are client-local.
const FIRES=preload("res://src/social_fires.gd").FIRES
const PLACES=["garden","cottage","market","mill","tower","station","dock","bridge"]
const LOCATION=["花圃","农舍","集市","风车","钟楼","车站","河埠","木桥"]
const LIMIT=9007199254740991
const PERIOD=1000000
const BOOK={"rev":0,"readers":{},"stamps":{},"guest":-1,"collected":0}
const PAGE={"line":"","rest":0,"gift":0,"given":0}
var requested=-1
var requested_festival=-1
var today=0
var district=0
var season=-1
var selected=0
var tab=0
var event=-1
var recall=-1
var hints=[]
var message=""
var marks=""

func reset():
 selected=requested if requested>=0 and requested<CAST.size() else 0
 tab=int(requested>=0)
 event=-1
 district=int(selected/8)
 season=-1
 if requested_festival>=0 and requested_festival<FIRES.size():
  event=requested_festival
  season=int(event/8)
  tab=3
 requested_festival=-1
 requested=-1
 recall=-1
 hints.clear()
 message=""
 marks=""

static func state(s):
 return s.get("social",BOOK)

static func sheet(s,i):
 return state(s).readers.get(str(i),PAGE)

static func _int(n,minimum,maximum):
 return (n is int or n is float) and n>=minimum and n<=maximum and n==int(n)

static func _key(k,cap):
 return k is String and k.length()<=2 and k.is_valid_int() and str(int(k))==k and int(k)>=0 and int(k)<cap

static func active(day,i):
 return i>=0 and i<FIRES.size() and ((int(day)-1)%28)==(i/8)*7+mini(6,i%8)

static func valid(s):
 if not s.has("social"):return true
 var b=s.social
 if not b is Dictionary or b.size()!=BOOK.size() or not b.get("readers") is Dictionary or not b.get("stamps") is Dictionary:return false
 if not _int(b.get("rev"),0,PERIOD-1) or not _int(b.get("guest"),-1,CAST.size()-1) or not _int(b.get("collected"),0,s.day):return false
 if b.guest!=-1 and not b.readers.has(str(int(b.guest))):return false
 var count=0
 var gifts=0
 var complete=0
 for k in b.readers:
  var p=b.readers[k]
  if not _key(k,CAST.size()) or not p is Dictionary or p.size()!=PAGE.size() or not p.get("line") is String:return false
  if p.line.length()>16 or p.line.replace("a","").replace("b","")!="":return false
  if not _int(p.get("rest"),0,s.day) or not _int(p.get("gift"),0,s.day) or not _int(p.get("given"),int(p.gift>0),p.gift):return false
  if p.rest==0 and p.line.length()>=4 and not p.given:return false
  count+=p.line.length()
  gifts+=p.given
  if p.line.length()==16:complete+=1
 for k in b.stamps:
  var n=b.stamps[k]
  if not _key(k,FIRES.size()) or not _int(n,1,s.day) or not active(n,int(k)):return false
 return count==s.stats.get("fair_event",0) and gifts==s.stats.get("fair_gift",0) and complete==s.stats.get("fair_friend",0) and s.stats.get("fair_festival",0)>=b.stamps.size()

static func args(s,op,i,value=0):
 return [op,int(i),int(value),int(state(s).rev),int(s.day)%PERIOD]

static func stage(s,i):
 return sheet(s,i).line.length()

static func solar(line):
 var net=line.count("a")*2-line.length()
 return net>0 or (net==0 and line.ends_with("a"))

static func branch(i,line):
 return CAST[i].dawn if solar(line) else CAST[i].dusk

static func prompt(i,n,line):
 var txt=STORIES[i][n][0]
 if txt.contains("["):
  var choices=txt.get_slice("[",1).get_slice("]",0)
  txt=txt.replace("["+choices+"]",choices.get_slice("/",int(n>0 and line.substr(n-1,1)=="b")))
 return txt

static func shift(s,i,wet=false):
 var hour=s.hour
 if hour<6 or hour>=21:return 1 if state(s).guest==i else int(CAST[i].route[0])
 var n=int(hour>=10)+int(hour>=14)+int(hour>=17)
 if n==3 and active(s.day,i):return 2
 if wet and n==2:return [1,3,4,5][i%4]
 if n==2 and stage(s,i)==16:return int(CAST[i].route[1 if solar(sheet(s,i).line) else 3])
 return int(CAST[i].route[n])

static func visitors(s):
 var group=[]
 if not s.has("social"):return group
 if s.social.guest>=0:group.append(int(s.social.guest))
 for x in 4:
  var j=((int(s.day)-1)*4+x)%CAST.size()
  if not j in group:group.append(j)
 return group

static func tick(f):
 if f.s.has("social") and f.s.rest_ticks==0:
  var d=f.s.social
  if d.guest<0 or d.collected==f.s.day:return
  var i=int(d.guest)
  var p=sheet(f.s,i)
  if p.line.length()<16:return
  var item=branch(i,p.line)
  if f.s.inv.get(item,0)>=LIMIT:return
  d.collected=int(f.s.day)
  f._gain(item,1)
  f.notice.emit(CAST[i].name+"把今天的谢礼送来了 · "+f.items[item].name+" ×1")

static func right(day,i,n):
 return (i*7+n*5+int(day)%17+int(day/7)*n+int(i/2))%3

static func execute(f,args_):
 var s=f.s
 var invalid="请核对灯会手册"
 if not args_ is Array or args_.size()!=5 or not args_[0] is String:return invalid
 for x in range(1,5):
  if not _int(args_[x],0,PERIOD-1):return invalid
 var op=args_[0]
 var i=int(args_[1])
 var pick=int(args_[2])
 if args_[3]!=state(s).rev or args_[4]!=int(s.day)%PERIOD:return "灯会进度已更新，请再看一眼"
 if i>=CAST.size():return invalid
 var d=state(s).duplicate(true)
 var p=d.readers.get(str(i),PAGE.duplicate(true))
 var c=CAST[i]
 var result=""
 var stat=""
 match op:
  "read":
   var n=p.line.length()
   if n>=16 or pick>1:return invalid
   if p.rest==s.day:return "明天续篇，或赠送心意提前赴约"
   var path=p.line+("a" if pick==0 else "b")
   if n%4==3:
    var item=branch(i,path)
    if s.inv.get(item,0)>=LIMIT:return "背包已满"
    p.rest=int(s.day)
    f._gain(item,1)
    if n==15:f.stat("fair_friend",1,0)
    result="收到"+c.name+"的谢礼 · "+f.items[item].name+" ×1"
   else:result=c.name+"记住了你的选择 · "+STORIES[i][n][pick+1]
   p.line=path
   stat="fair_event"
   if d.guest<0:d.guest=i
   d.readers[str(i)]=p
  "gift":
   if pick:return invalid
   if p.rest!=s.day and p.line.length()<16:return "每四页相约，等到下一章再送心意吧"
   if p.gift==s.day:return "今天已经送过心意"
   if s.inv.get(c.gift,0)<=0:return "背包缺少"+f.items[c.gift].name
   f._gain(c.gift,-1)
   p.gift=int(s.day)
   p.given=int(p.given)+1
   p.rest=0
   d.readers[str(i)]=p
   stat="fair_gift"
   result="今天可以继续赴约" if p.line.length()<16 else "谢谢，替你恢复了五点体力"
   if p.line.length()>=16:s.energy=mini(100,int(s.energy)+5)
  "invite":
   if pick or (not p.line and not p.gift):return "先读一页来信或送一份心意"
   if d.guest==i:return "已经在谷里了"
   d.guest=i
   stat="fair_visit"
   result=c.name+"将常来谷里做客"
  "fair":
   if not active(s.day,i) or pick>=27:return "今天没有这场庆典"
   if d.stamps.get(str(i),0)==s.day:return "今天已经盖过章了"
   for r in 3:
    if pick%3!=right(s.day,i,r):return "仪式还没完成，再想一想"
    pick=int(pick/3)
   var item=FIRES[i][2]
   if s.inv.get(item,0)>=LIMIT:return "背包已满"
   var first=not d.stamps.has(str(i))
   d.stamps[str(i)]=int(s.day)
   s.money=mini(LIMIT,int(s.money)+(55 if first else 20))
   f._gain(item,1)
   stat="fair_festival"
   result="「%s」盖章 · %s ×1  星币 +%d"%[FIRES[i][0],f.items[item].name,55 if first else 20]
  _:return invalid
 d.rev=(int(d.rev)+1)%PERIOD
 s.social=d
 f.stat(stat,1,0)
 return result

const Portrait=preload("res://src/social_portrait.gd")
const PINE="24534f"
const GOLD="ffda86"
const CREAM="fff3d2"
const RED="943e2c"
const WARDS=["茶钟街","云桥巷","棠果埠","霜灯岭"]
const MONTHS=["春","夏","秋","冬"]

func _goto(a,t,i):
 tab=t
 recall=-1
 if t<2:
  selected=i
  district=int(i/8)
 else:
  season=int(i/8)
  event=i
 today=0
 a.refresh(false)

func _browse(a,n):
 recall=n
 a.refresh(false)

func _find(a,i):
 var id="fair_"+str(i)
 if not a.world.people.has(id):
  a.toast("客人还在路上，回到谷里再看看吧")
  return
 var p=a.world.people[id].position
 a.survey_to(p.x,p.z)

func _btn(u,parent,text,call,icon="",kind="cream",h=50):
 return u.fill(u.btn(parent,text,call,icon,kind,0,h))

func _paper(u,row,dark=false):
 var plate=u.panel(row,u.frame(PINE,"142f34",14,2,3,14) if dark else u.frame(CREAM,"c88a4d",14,2,3,16))
 if dark:plate.custom_minimum_size.x=278
 else:u.fill(plate)
 return u.v(plate,7)

func _pic(u,holder,i,small,charmed):
 var face=Portrait.new(i,small,charmed)
 holder.add_child(face)
 if small:u.anchor(face,0,.5,0,.5,1,-49,89,39)
 else:
  face.custom_minimum_size=Vector2(210,193)
  if not u.reduced:face.animate()

func _strip(u,row,count,cap):
 var band=u.h(row,4)
 for i in cap:
  var lit=i<count
  var pip=u.fill(u.panel(band,u.frame("f3a34c" if lit else "18403e","ffe193" if lit else "4a817b",4,1,0,0)))
  pip.custom_minimum_size=Vector2(5,12)
  pip.size_flags_vertical=Control.SIZE_SHRINK_CENTER

func render(a,_page,body):
 var u=a.ui
 var s=a.farm.s
 var now=int((int(s.day)-1)%28/7)
 if season<0:season=now
 var bar=u.h(body,7)
 _btn(u,bar,"街坊手记  %d / %d"%[s.stats.get("fair_event",0),CAST.size()*16],_goto.bind(a,0,selected),"book","green" if tab<=1 else "cream",48)
 _btn(u,bar,"节庆日历  %d / %d"%[state(s).stamps.size(),FIRES.size()],_goto.bind(a,2,season*8),"clock","green" if tab>=2 else "cream",48)
 var index=now*8+(int(s.day)-1)%7
 if index%8==6 and state(s).stamps.get(str(index),0)==s.day:index+=1
 _btn(u,bar,"今日  "+FIRES[index][0],_goto.bind(a,3,index),"star","gold",48)
 if tab%2==0:_tiles(a,body)
 elif tab==1:_read(a,body)
 else:_fair(a,body)

func _tiles(a,body):
 var u=a.ui
 var s=a.farm.s
 var b=state(s)
 var people=tab==0
 var groups=u.h(body,7)
 var group=district if people else season
 for k in 4:
  _btn(u,groups,WARDS[k] if people else MONTHS[k]+"日庆典",_goto.bind(a,tab,k*8),"","dark" if group==k else "plain",46)
 var tiles=u.grid(body,4)
 for i in range(group*8,group*8+8):
  var c=CAST[i]
  var n=stage(s,i)
  var done=(n==16) if people else b.stamps.has(str(i))
  var live=(b.guest==i) if people else active(s.day,i)
  var tile=_btn(u,tiles,"",_goto.bind(a,tab+1,i),"","green" if live else ("gold" if done else "cream"),144 if people else 132)
  var ink=CREAM if live else "4d3027"
  var accent=GOLD if live else PINE
  if people:
   _pic(u,tile,i,true,done)
   u.anchor(u.label(tile,c.name+("  · 客" if live else ""),22,ink),0,0,1,0,94,13,-3,48)
   u.anchor(u.label(tile,c.job,16,accent),0,0,1,0,94,46,-2,77)
   u.anchor(u.label(tile,"挚友" if done else ("初遇" if n==0 else "读至 %d 页"%n),17,accent),0,0,1,0,94,78,-2,107)
   var band=u.anchor(u.h(tile,5),0,1,1,1,17,-25,-17,-12)
   band.mouse_filter=Control.MOUSE_FILTER_IGNORE
   for j in 4:
    var line=ColorRect.new()
    line.mouse_filter=Control.MOUSE_FILTER_IGNORE
    line.color=Color("d77935" if not live else "f7c261") if j*4<n else Color("7b624553" if not live else "11302a")
    band.add_child(u.fill(line))
  else:
   var caption="%s %d 日   %s"%[MONTHS[season],mini(7,i%8+1),"已盖章" if done else ("今日" if live else "可排演")]
   u.anchor(u.center(u.label(tile,caption,17,accent)),0,0,1,0,0,7,0,36)
   u.anchor(u.center(u.label(tile,FIRES[i][0],21,ink)),0,0,1,0,0,39,0,73)
   u.anchor(u.sprite(tile,FIRES[i][2],31),.5,0,.5,0,-65,79,-34,110)
   u.anchor(u.label(tile,c.name+" 主持",16,accent),.5,0,.5,0,-23,78,79,113)
 var foot=u.h(u.panel(body,u.frame(PINE,"193431",10,2,2,13)),8)
 u.sprite(foot,"heart" if people else "trophy",29)
 u.label(foot,"每封信有四章。你的选择会改变回信、谢礼和结局。读完后可邀一位挚友每天来访。" if people else "每季七天，末日有两场庆典。平时可自由排演，节日当天完成三关就能盖章领礼。",18,CREAM,true)

func _read(a,body):
 var u=a.ui
 var f=a.farm
 var s=f.s
 var i=selected
 var c=CAST[i]
 var p=sheet(s,i)
 var n=p.line.length()
 var done=n>=16
 var wait=p.rest==s.day and not done
 var visiting=state(s).guest==i
 var row=u.h(body,11)
 var left=_paper(u,row,true)
 var title=u.h(left)
 u.label(title,c.name,26,CREAM)
 u.space(title)
 u.label(title,c.job,18,GOLD)
 _pic(u,left,i,false,done or p.given>0)
 _strip(u,left,n,16)
 var place=u.h(left,5)
 var goal=LOCATION[shift(s,i,f.weather() in ["snow","rain"])]
 u.label(place,("常驻" if visiting else "行程")+" · "+goal,17,CREAM)
 u.space(place)
 if i in visitors(s):
  u.btn(place,"定位",_find.bind(a,i),"map","gold",0,44).disabled=s.planet!=0
 else:
  u.btn(place,"轮值",Callable(),"clock","plain",0,44).disabled=true
 var gift=("%s ×1"%f.items[c.gift].name)
 var available=(wait or done) and p.gift!=s.day
 var caption="已送心意" if p.gift==s.day else (("回体 +5" if done else "续约")+" · "+gift)
 _btn(u,left,caption,a.do.bind("social",args(s,"gift",i)),c.gift,"gold",46).disabled=not available or s.inv.get(c.gift,0)<1
 _btn(u,left,"常驻谷中" if visiting else "邀请常驻",a.do.bind("social",args(s,"invite",i)),"home","sky",46).disabled=visiting or not n
 var right_box=_paper(u,row)
 var top=u.h(right_box)
 u.label(top,c.title,25,PINE)
 u.space(top)
 u.btn(top,"主办庆典",_goto.bind(a,3,i),"star","plain",0,44)
 var current=recall if recall>=0 and recall<n else n
 var last=current==16
 var page=mini(current,15)
 var info=u.h(right_box)
 u.label(info,"结局" if last else "第 %d 章   ·   第 %d 页"%[page/4+1,page+1],18,RED)
 u.space(info)
 u.label(info,"已读 %d / 16   ·   赠礼 %d 次"%[n,p.given],17,PINE)
 if not n:u.label(right_box,c.intro,18,"805133",true)
 var card=u.v(u.panel(right_box,u.frame("ffe3aa","dfb274",11,2,0,13)),6)
 card.get_parent().custom_minimum_size.y=88
 var passage=prompt(i,page,p.line) if not last else (c.sunset if solar(p.line) else c.moonset)
 if wait and current==n:passage="明天再来，或赠送"+f.items[c.gift].name+"提前续约。\n刚才的选择   ·   "+STORIES[i][n-1][1+int(p.line[-1]=="b")]
 u.label(card,passage,21,"4d3026",true)
 if current<n:
  u.label(right_box,"那时你选了   ·   "+STORIES[i][current][1+int(p.line[current]=="b")],21,PINE,true)
 elif last:
  u.label(right_box,"挚友 · "+("日光" if solar(p.line) else "月光")+"结局　　常驻后每天赠送 "+f.items[branch(i,p.line)].name,19,PINE,true)
 elif wait:
  var msg="下次约定在明天。今天的心意已经收到了。" if p.gift==s.day else "背包里还有 %d 份%s，送一份就能提前翻页。"%[s.inv.get(c.gift,0),f.items[c.gift].name]
  u.label(right_box,msg,18,PINE,true)
 else:
  var choices=u.h(right_box,8)
  for j in 2:
   _btn(u,choices,STORIES[i][n][j+1],a.do.bind("social",args(s,"read",i,j)),"moon" if j else "sun","sky" if j else "green",57)
  var score=p.line.count("a")
  u.label(right_box,"日光 %d · %s　　月光 %d · %s"%[score,f.items[c.dawn].name,n-score,f.items[c.dusk].name],17,RED,true)
  u.label(right_box,"每四页结算，累计票多的一方决定谢礼。平票看最后一票。",16,"7e5437",true)
 var gap=Control.new()
 gap.size_flags_vertical=Control.SIZE_EXPAND_FILL
 right_box.add_child(gap)
 var pages=u.h(right_box,6)
 _btn(u,pages,"街坊",_goto.bind(a,0,i),"book","plain",46)
 _btn(u,pages,"前一页",_browse.bind(a,current-1),"","cream",46).disabled=current<=0
 _btn(u,pages,"后一页",_browse.bind(a,current+1 if current+1<n else -1),"","cream",46).disabled=current>=n
 _btn(u,pages,"最新",_browse.bind(a,-1),"","green",46).disabled=current>=n

func _answer(a,i,day,round_no,pick):
 if event!=i or a.farm.s.day!=day or hints.size()!=round_no or tab!=3:return
 if pick!=right(day,i,round_no):
  message="再想一想，答案就藏在题面里。"
  if not str(pick) in marks:marks+=str(pick)
 else:
  hints.append(pick)
  marks=""
  message="答对啦！"
 a.refresh(false)

func _fair(a,body):
 var u=a.ui
 var s=a.farm.s
 var i=event
 var item=FIRES[i][2]
 var live=active(s.day,i)
 var b=state(s)
 var done=b.stamps.get(str(i),0)==s.day
 if today!=s.day:
  hints=[]
  message=""
  marks=""
  today=int(s.day)
 var step=hints.size()
 var row=u.h(body,11)
 var left=_paper(u,row,true)
 u.center(u.label(left,FIRES[i][0],25,CREAM))
 _pic(u,left,i,false,done or step==3)
 u.center(u.label(left,"%s季 %d 日   ·   %s"%[MONTHS[season],mini(7,i%8+1),"已盖章" if done else ("今日开幕" if live else "自由排演")],19,GOLD))
 _btn(u,left,"拜访 "+CAST[i].name,_goto.bind(a,1,i),"heart","gold")
 _btn(u,left,"回到日历",_goto.bind(a,2,i),"clock","cream")
 var desk=_paper(u,row)
 var legend=u.h(desk)
 u.sprite(legend,item,35)
 u.label(legend,a.farm.items[item].name+" ×1",20,PINE)
 u.space(legend)
 u.sprite(legend,"coin",27)
 u.label(legend,"历年回礼 +20" if b.stamps.has(str(i)) else "首次盖章 +55",18,RED)
 _strip(u,desk,3 if done else step,3)
 u.label(desk,FIRES[i][1],20,PINE,true)
 if step<3 and not done:
  var question=FIRES[i][3][step]
  u.label(desk,"第 %d 关   "%(step+1)+message,18,RED)
  u.label(desk,question[0],22,"4a3028",true)
  for j in 3:
   var offset=(j-right(s.day,i,step)+3)%3
   _btn(u,desk,question[1+offset],_answer.bind(a,i,today,step,j),"","cream",51).disabled=str(j) in marks
 else:
  u.center(u.label(desk,"三关齐过  ·  "+("印记已收藏" if done else "庆典圆满"),26,RED))
  if live and not done:
   _btn(u,desk,"盖章领取纪念礼",a.do.bind("social",args(s,"fair",i,hints[0]+hints[1]*3+hints[2]*9)),"trophy","green",62)
  elif not live:
   u.label(desk,"排演完成。请在%s季第 %d 天正式参加庆典，届时可获印章与礼品。"%[MONTHS[season],mini(7,i%8+1)],19,PINE,true)
   _btn(u,desk,"再排演一次",_goto.bind(a,3,i),"star","green")
  else:
   u.label(desk,"这一季的奖励已经领取。明年同日记得再来！",20,PINE,true)
  if i%8>=6:
   var other=i+1 if i%8==6 else i-1
   _btn(u,desk,"同日还有  ·  "+FIRES[other][0],_goto.bind(a,3,other),"star","gold")
