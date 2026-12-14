extends RefCounted
## Each commission is graded against four independent environments. A dry run
## never rewinds the player's simulation, burns fuel, or mutates a shared save.
const CW=preload("res://src/clockwork.gd")
const ORDERS=[
 ["雨停再开闸","pump","白天且没有下雨时才让喷灌车运转。","两个感应箱串接，一个看昼夜，一个检测雨水并取反。"],
 ["给夜班的面包","oven","面粉达到 2 袋且入夜时才开炉。","把面粉阈值设为 2，昼夜感应取反。"],
 ["双路警铃","bell","下雨或小麦达到 6 份时响铃。","同一个水轮分成两路，两路感应箱的输出用分动箱汇合。"],
]
const DAILY=["mill","traction","saw","bell","oven","pump"]
const MOD=1000001

static func brief(day,i):
 if i<3:return ORDERS[i]
 var id=DAILY[(int(day)*5+1)%DAILY.size()]
 var stock=2+(int(day)*7)%11
 var pace=[15,30,60][floori(float(day)/2.)%3]
 var term="白天" if int(day)%2==1 else "夜晚"
 return ["第 %d 天 · 驻场发明家"%day,id,"%s仅在%s且小麦达到 %d 份时，以每分钟 %d 转运行。"%[CW.PARTS[id].name,term,stock,pace],"用水轮提供稳定动力，调整传动比来达到目标转速。"]

static func evaluate(f,i):
 var day=int(f.s.day)
 var spec=brief(day,i)
 var cells=f.clockwork.state(f.s).cells
 var goal=""
 var sensors=0
 var result={"ok":false,"message":"","rows":[]}
 for k in cells:
  var id=cells[k].id
  if id=="sensor":sensors+=1
  if id==spec[1]:
   if goal:
    result.message="试车时请只保留一台"+CW.PARTS[id].name
    return result
   goal=k
 if not goal or sensors<2:
  result.message="请安装至少两个感应箱和一台"+CW.PARTS[spec[1]].name
  return result
 var trial=CW.new()
 var score=0
 var need=2+(day*7)%11
 for n in 4:
  var a=(n&2)!=0
  var b=(n&1)!=0
  var rain=(i==0 and b) or (i==2 and a)
  var sun=true if i==2 else (a if i!=3 or day%2==1 else not a)
  var flour=2 if i!=1 or b else 1
  var stock=6 if i<2 else ((need if b else need-1) if i==3 else (6 if b else 5))
  var expected=[a and not b,not a and b,a or b,a and b][i]
  var name_=("白天" if sun else "夜晚")+" · "
  if i==0:name_+="阵雨" if rain else "晴天"
  if i==1:name_+="%d 袋面粉"%flour
  if i==2:name_=("阵雨" if rain else "晴天")+" · "
  if i>=2:name_+="%d 份小麦"%stock
  var copy=CW._assemble(CW._draft(cells),{})
  var s={"hour":11. if sun else 22.,"day":3 if rain else 1,"planet":0,"plots":{},
   "inv":{"coal":8,"flour":flour,"wheat":stock},"clock":{"cells":copy,"running":true}}
  var rpm=absf(trial.report(s)[goal].rpm)
  var target=[15,30,60][floori(float(day)/2.)%3] if i==3 else 0
  var pass_=((is_equal_approx(rpm,target) if target else rpm>0.) if expected else rpm==0.)
  if pass_:score+=1
  result.rows.append([name_,("运转" if not target else "%d 转"%target) if expected else "停止",rpm,pass_])
 result.ok=score==4
 result.message="通过 %d / 4 组测试"%score
 return result

static func claimed(s,i):
 var key="automaton_%d"%i
 return s.stats.get(key,0)>0 if i!=3 else s.stats.get(key,0)==s.day

static func claim(f,i,rev,day):
 if i<0 or i>3:return "赛题不存在"
 if rev!=f.clockwork.state(f.s).rev or day!=int(f.s.day)%MOD:return "已换图或跨日，请重新试车"
 if claimed(f.s,i):return "这份奖励已领取"
 var result=evaluate(f,i)
 if not result.ok:return result.message
 if f.s.money>9007199254740000:return "星币已满"
 f.s.stats["automaton_%d"%i]=int(f.s.day)
 f.s.money+=180 if i==3 else 300
 f.stat("invention_trials",1,10)
 return "试车合格 · 奖金已送到农庄"

static func panel(a,body,idx,change):
 var u=a.ui
 var d=int(a.farm.s.day)
 var tab=u.h(body)
 for n in 4:
  u.fill(u.btn(tab,ORDERS[n][0] if n<3 else "每日赛题",change.bind(a,n),"check" if claimed(a.farm.s,n) else "","green" if idx==n else "plain",0,46))
 var spec=brief(d,idx)
 var p=u.panel(body,u.frame("193e42","c08443",13,2,3,15))
 var col=u.v(p,5)
 u.label(col,spec[2],21,"ffdd89",true)
 u.label(col,"只测一台目标机。每组从静止起步，发条未蓄能，试车不会消耗背包物品。",17,"fff0c9",true)
 var verdict=evaluate(a.farm,idx)
 var main=u.card(body)
 for row in verdict.rows:
  var line=u.h(main)
  u.sprite(line,"check" if row[3] else "gear",24)
  u.label(line,row[0],18,"24564b").custom_minimum_size.x=212
  u.label(line,"目标   "+row[1],18,"725338").custom_minimum_size.x=174
  u.label(line,"实测   %.2f 转 / 分"%row[2],18,"24564b")
  u.space(line)
  u.label(line,"合格" if row[3] else "需调整",18,"227359" if row[3] else "ac432d")
 u.label(main,"桥叔的提示　"+spec[3],17,"795237",true)
 var bar=u.h(body)
 u.label(bar,verdict.message,19,"24564b")
 u.space(bar)
 var got=claimed(a.farm.s,idx)
 var args=[idx,int(a.farm.clockwork.state(a.farm.s).rev),d%MOD]
 u.btn(bar,"已通过" if got else ("领取 180 星币" if idx==3 else "领取 300 星币"),a.do.bind("automata",args),"coin","gold",190,51).disabled=got or not verdict.ok
