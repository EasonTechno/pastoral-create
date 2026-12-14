extends RefCounted
## Nine common works. Skills and items are earned in the existing simulations.
## One installed lens can focus the town's light at a time.
const PROJECTS=[
 ["南坡的第一束麦","wheat","harvest",3,"收获作物","seasons",{"wheat":3},[], "钟楼寄来一盏没有灯芯的灯。禾青说，只要三根麦秆，就能编出一根越烧越亮的芯。","麦灯照田，所有作物生长加快 12%。"],
 ["会呼吸的温室","leaf","eco_tend",2,"照护土地","seasons",{"seed_pea":2,"wood":3},[0],"旧玻璃上结着雾。把田里用过的草帘挂在窗边，夜露会沿着玻璃流回根部。","每八秒给三块干田送水。"],
 ["一整条河的齿轮","gear","works_build",5,"野外装配","works",{"wood":4,"copper":1},[0],"墨川把轮轴交给你。它比图板长得多，得把轴铺出工坊，传到对岸的菜地。","野外每完成十批产品，回收一份赤铜。"],
 ["等最后一位客人","heart","neighbor_talk",4,"与新邻居交谈","neighbors",{"bread":2},[0],"有人不习惯在人前说话。小店决意晚关一小时，留一张桌子等最后一位客人。","开设夜市，傍晚六点至清晨六点作物售价提高 20%。"],
 ["蜂房里的一封信","book","eco_pollinate",4,"收获授粉作物","seasons",{"sunflower":2,"glass":1},[1,3],"有人用玻璃瓶装了四只迷途的蜂。找一块有花也有庄稼的田，还它们一条回家的路。","手工采摘授粉作物时，多收两份果实。"],
 ["满载而归的车","iron","works_move",10,"输送货物","works",{"plank":3,"gear":1},[2],"一辆货车每天送来面包，回程时总是空着。桥叔提议，顺道带上大家想寄出去的包裹。","每三十次输送得到 12 星币邮资。"],
 ["窗沿的星星","rocket","colony",1,"建立聚落","cosmos",{"bread":1,"flax":2},[3,5],"夜里，远方第一次有人回了信。新聚落的孩子们没有见过麦浪，想用一袋矿砂换几粒种子。","星际航运每完成一次交易，谷里收到一份铁矿。"],
 ["把钟声借给大海","bell","neighbor_project",1,"完成邻里共议","neighbors",{"gear":2,"kale":2},[4,5],"河口的雾遮住灯塔。大家争论了一整个冬天，最后决定把钟楼的一半声音借给出海的人。","每八秒额外回复 2 点体力。"],
 ["九盏灯的约定","crystal","star_age",3,"推进星际纪元","cosmos",{"crystal":2,"chip":1,"bread":4},[6,7],"九粒火种在同一刻醒来。天空的光落回庄稼上，收割的人听见了另一颗星球的钟声。","九灯同辉，所有共建效果同时生效。"]
]
const LIMIT=9007199254740991
const BLANK={"done":[],"lens":-1,"rev":0,"counts":[0,0,0],"credit":[0,0,0]}
const COUNTERS=["works_produce","works_move","star_trade"]
const PERIOD=[10,30,1]
const EFFECT=[2,5,6]
var selected=0
var requested=-1

func reset():
 selected=requested
 requested=-1

static func state(s):
 return s.get("chronicle",BLANK)

static func active(s,n):
 if not s.has("chronicle"):return false
 return s.chronicle.lens==n or s.chronicle.lens==8

static func _int(v,lo,hi):
 return (v is float or v is int) and v>=lo and v<=hi and v==int(v)

# Godot decodes JSON numbers as floats. Array.has distinguishes them from
# ints, so compare values after validation and keep save data immutable.
static func built(d,n):
 for x in d.done:
  if (x is int or x is float) and x==n:return true
 return false

static func valid(s):
 if not s.has("chronicle"):return true
 var d=s.chronicle
 if not d is Dictionary or d.size()!=5 or not d.get("done") is Array or d.done.size()>9:return false
 if not _int(d.get("rev"),0,999999) or not _int(d.get("lens"),0,8) or not built(d,d.lens):return false
 var known=[]
 for n in d.done:
  if not _int(n,0,8) or int(n) in known:return false
  var q=PROJECTS[n]
  for k in q[7]:
   if k not in known:return false
  if s.stats.get(q[2],0)<q[3]:return false
  known.append(int(n))
 for key in ["counts","credit"]:
  if not d.get(key) is Array or d[key].size()!=3:return false
 for i in 3:
  if not _int(d.credit[i],0,PERIOD[i]-1) or not _int(d.counts[i],0,s.stats.get(COUNTERS[i],0)):return false
 return true

static func gate(f,n):
 var q=PROJECTS[n]
 var d=state(f.s)
 for other in q[7]:
  if not built(d,other):return "先点亮「%s」"%PROJECTS[other][0]
 if f.s.stats.get(q[2],0)<q[3]:return q[4]+"还未完成"
 for item in q[6]:
  if f.s.inv.get(item,0)<q[6][item]:return "还缺"+f.items[item].name
 return ""

static func settle(f):
 var s=f.s
 if not s.has("chronicle"):return
 var d=s.chronicle
 for i in 3:
  var total=int(s.stats.get(COUNTERS[i],0))
  var gain=total-int(d.counts[i])
  d.counts[i]=total
  if gain<=0 or not active(s,EFFECT[i]):continue
  var credit=int(d.credit[i])+gain
  var n=floori(float(credit)/PERIOD[i])
  d.credit[i]=credit%PERIOD[i]
  if not n:continue
  if i==1:s.money=mini(LIMIT,int(s.money)+n*12)
  else:
   var id="copper" if i==0 else "ore"
   s.inv[id]=mini(LIMIT,int(s.inv.get(id,0))+n)

static func tick(f):
 var s=f.s
 if not s.has("chronicle"):return
 if int(s.rest_ticks)%5==0:settle(f)
 if s.rest_ticks!=0:return
 if active(s,7):s.energy=mini(100,int(s.energy)+2)
 if active(s,1):
  var left=3
  for k in s.plots:
   if f._needs_water(s.plots[k]):
    s.plots[k].wet=80.
    f.dirty.emit(k)
    left-=1
    if not left:break

static func execute(f,args):
 var s=f.s
 var n=int(args[1])
 if n<0 or n>=9 or args[2]!=state(s).rev or int(s.day)%1000000!=args[3]:return "共建记录已更新"
 if built(state(s),n):
  if args[0]!="lens":return "已经交付过了"
  if built(s.chronicle,8):return "九盏灯已全部点亮"
  settle(f)
  s.chronicle.lens=n
  s.chronicle.rev=(int(s.chronicle.rev)+1)%1000000
  return PROJECTS[n][9]
 if args[0]!="fund":return "项目还未落成"
 var missing=gate(f,n)
 if missing:return missing
 if not s.has("chronicle"):
  s.chronicle=BLANK.duplicate(true)
  for i in 3:s.chronicle.counts[i]=int(s.stats.get(COUNTERS[i],0))
 else:settle(f)
 for item in PROJECTS[n][6]:f._gain(item,-PROJECTS[n][6][item])
 s.chronicle.done.append(n)
 s.chronicle.lens=n
 s.chronicle.rev=(int(s.chronicle.rev)+1)%1000000
 f.stat("town_lights",1,0)
 return "点亮第 %d 盏灯 · "%s.chronicle.done.size()+PROJECTS[n][0]

func _go(a,n):
 selected=n
 a.refresh(false)

func render(a,_page,body):
 var f=a.farm
 var u=a.ui
 var s=f.s
 var d=state(s)
 if selected<0:
  for n in 9:
   if built(d,n):continue
   if selected<0:selected=n
   if not gate(f,n):
    selected=n
    break
  if selected<0:selected=8
 var header=u.h(body)
 u.label(header,"钟楼的九盏灯",25,"214f49")
 u.label(header,"已点亮  %d / 9   ·   白天也看得见的星图"%d.done.size(),17,"815739")
 u.space(header)
 u.btn(header,"去钟楼",a.survey_to.bind(-3,-18),"map","green",142,48).disabled=s.planet!=0
 var row=u.h(body,14)
 var chart=Stars.new()
 chart.done=d.done.map(func(x):return int(x))
 chart.selected=selected
 chart.custom_minimum_size=Vector2(400,404)
 row.add_child(chart)
 for i in 9:
  var p=Stars.POINTS[i]
  var icon="check" if built(d,i) else PROJECTS[i][1]
  var b=u.btn(chart,"",_go.bind(a,i),icon,"gold" if i==selected else ("green" if built(d,i) else "cream"),58,52)
  b.position=p-Vector2(29,26)
  var t=u.label(chart,["麦灯","温室","水轮","夜市","蜂信","货车","星港","雾钟","同辉"][i],16,"ffeaaf")
  t.position=p+Vector2(-16,29)
 var side=u.fill(u.card(row))
 var q=PROJECTS[selected]
 u.label(side,"%02d   %s"%[selected+1,q[0]],23,"204e47")
 u.label(side,q[8],18,"664330",true)
 var focus=u.v(u.panel(side,u.frame("17494c","ba8138",10,2,2,12)))
 u.label(focus,"灯光效果   ·   "+q[9],18,"ffdf89",true)
 u.label(focus,"落成后可随时切换。第九盏灯亮起时，所有效果常驻。",16,"dbefcf",true)
 if not built(d,selected):
  var prog=u.h(side)
  u.label(prog,"%s     %d / %d"%[q[4],mini(q[3],int(s.stats.get(q[2],0))),q[3]],19,"235a4b")
  u.space(prog)
  u.btn(prog,"前往"+a.PAGES[q[5]][1],a.open.bind(q[5]),"","green",150,45)
  var goods=u.h(side)
  for item in q[6]:
   u.sprite(goods,item,28)
   u.label(goods,f.items[item].name+" ×%d"%q[6][item],16,"2e704c" if s.inv.get(item,0)>=q[6][item] else "a9402a")
  var deny=gate(f,selected)
  u.btn(side,deny if deny else "交付物资并点灯",a.do.bind("chronicle",["fund",selected,d.rev,int(s.day)%1000000]),"","gold",0,50).disabled=deny!=""
 else:
  u.space(side)
  u.btn(side,"灯光生效中" if active(s,selected) else "转动星盘，切换到这盏灯",a.do.bind("chronicle",["lens",selected,d.rev,int(s.day)%1000000]),"","gold",0,50).disabled=active(s,selected)

class Stars extends Control:
 const POINTS=[Vector2(52,62),Vector2(192,54),Vector2(72,177),Vector2(338,72),Vector2(245,158),Vector2(159,239),Vector2(62,320),Vector2(335,245),Vector2(241,336)]
 var done
 var selected
 func _draw():
  var rect=Rect2(Vector2.ZERO,size)
  var style=StyleBoxFlat.new()
  style.bg_color=Color("10383e")
  style.border_color=Color("9f6835")
  style.set_corner_radius_all(16)
  style.set_border_width_all(3)
  draw_style_box(style,rect)
  for r in [180.,171.,124.,79.,42.]:draw_arc(size*.5,r,0,TAU,100,Color("a5bca539"),1.5,true)
  for i in 60:
   var vec=Vector2.from_angle(TAU*i/60.)
   draw_line(size*.5+vec*175.,size*.5+vec*(163. if i%5==0 else 171.),Color("e3c06d87"),2,true)
   var c=Vector2(12+(i*113)%368,11+(i*137)%380)
   draw_circle(c,1.+float(i%3)*.35,Color("f6da8890"))
  for i in 9:
   for dep in PROJECTS[i][7]:
    var col=Color("f9bb5e") if dep in done else Color("99aba1")
    draw_dashed_line(POINTS[dep],POINTS[i],col,2.5,7.)
   if selected==i or i in done:draw_circle(POINTS[i],36,Color("fec65844"))
