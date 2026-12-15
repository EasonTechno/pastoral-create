extends RefCounted
## 发条谱. A small deterministic, integer-only event language. Source compiles
## to a closed list of operations. No method lookup, file access or eval.
const LIMIT=1000000
const QUOTA=2048
const BINARY=["+","-","*","/","%","min","max","==","!=",">","<",">=","<=","and","or"]
const EVENTS=["pulse","day","harvest","plant","sell","build","produce","trade","friend","order","launch"]
const READ=["day","hour","season","weather","coins","energy","planet","era","amount","index","mature","dry","turn","tech"]
const VERBS=["set","give","coins","energy","water","grow","if","repeat","clutch","relay"]
const EXAMPLES=[
 ["河岸烘焙师","存够六份麦子时，每隔十秒磨一次粉。手动点按可将面粉烤成面包。",
"""# 留四份小麦给下个季节
on pulse
  if @wheat 6 >=
    give wheat -2
    give flour 1
    set milled $milled 1 +
  end
end
on bake
  if @flour 2 >=
    repeat 2
      give flour -1
    end
    give bread 1
    message 烤箱响了一声，取出一只面包。
  else
    message 还需要两袋面粉。
  end
end""",{"bake":"开炉烤面包"}],
 ["露水收集器","收获三次就凝结一滴露水。夜里可以为田地送水，也能手动放水。",
"""proc shower
  if $dew 0 > dry 0 > and
    water 5
    set dew $dew 1 -
    message 露水顺着玻璃管流进田里。
  end
end
on harvest
  set grain $grain amount +
  if $grain 3 >=
    set dew $dew $grain 3 / +
    set grain $grain 3 %
  end
end
on pulse
  if hour 6 < hour 18 >= or
    call shower
  end
end
on pour
  call shower
end""",{"pour":"打开水闸"}],
 ["寄往星海的信","把工厂产量写进一张邮票。每十次生产可以寄出一封信，文明进度会影响回礼。",
"""on produce
  set post $post amount +
end
on letter
  if $post 10 >=
    set post $post 10 -
    set sent $sent 1 +
    coins 20 era 15 * +
    message 星港收到来信，寄回了一枚纪念币。
  else
    message 请先在野外工厂累计十次生产。
  end
end""",{"letter":"寄信"}],
 ["日照离合器","每十秒读取山谷时间。白天接通工坊首只离合器与大地频道 0，入夜断开。",
"""on pulse
  set light hour 6 >= hour 18 < and
  clutch 0 $light
  relay 0 $light
end
on invert
  clutch 0 $light not
  relay 0 $light not
end""",{"invert":"临时反向"}]
]
var cache={}
var _id=RegEx.create_from_string("^[a-z][a-z0-9_]{0,31}\\z")
func good_id(key):
 return key is String and _id.search(key)!=null

func compile(src,buttons,items):
 if not src is String or src.length()>8192 or not buttons is Dictionary or buttons.size()>6:return {"error":"脚本限 8192 字，最多 6 个按钮"}
 for name_ in buttons:
  var caption=buttons[name_]
  if not good_id(name_) or name_ in EVENTS or not caption is String or not caption.strip_edges() or caption.length()>14 or "\n" in caption:return {"error":"按钮标识或标题有误"}
 var text=src+"\n"+JSON.stringify(buttons)
 if cache.has(text):return cache[text]
 var program={"error":"","events":{},"procs":{},"lines":[]}
 var scope=""
 var stack=[]
 var refs=[]
 var variables={}
 var line=0
 for raw in src.split("\n"):
  line+=1
  var trimmed=raw.strip_edges().replace("\t"," ")
  if not trimmed or trimmed.begins_with("#"):continue
  var words=Array(trimmed.split(" ",false))
  var op=words.pop_front()
  var pos=program.lines.size()
  var mark="第 %d 行 · "%line
  if pos>400 or words.size()>48:return {"error":mark+"指令过长"}
  var ins={"op":op,"id":"","exp":[],"next":pos+1,"line":line}
  if op in ["on","proc"]:
   if scope or words.size()!=1 or not good_id(words[0]):return {"error":mark+"段落格式有误"}
   scope=op
   var table=program.events if op=="on" else program.procs
   if table.has(words[0]) or (op=="on" and not words[0] in EVENTS and not buttons.has(words[0])):return {"error":mark+"重复或未知事件"}
   table[words[0]]=pos
   continue
  if not scope:return {"error":mark+"请先声明 on 或 proc"}
  if op=="end":
   if words:return {"error":mark+"end 后不能有参数"}
   if not stack:scope="";ins.op="return"
   else:
    var start=stack.pop_back()
    var owner=program.lines[start]
    owner.next=pos+1
    if owner.op=="repeat":ins.op="loop";ins.next=start+1
  elif op=="else":
   if words or not stack or program.lines[stack.back()].op!="if":return {"error":mark+"else 缺少匹配的 if"}
   program.lines[stack.pop_back()].next=pos+1
   stack.append(pos)
  elif op=="call":
   if words.size()!=1 or not good_id(words[0]):return {"error":mark+"请指定过程"}
   ins.id=words[0]
   refs.append(ins.id)
  elif op=="message":
   var msg=" ".join(words)
   if not msg or msg.length()>72 or msg.contains("[") or msg.contains("]"):return {"error":mark+"请填写 1 至 72 字正文"}
   ins.id=msg
  elif op in VERBS:
   if op in ["if","repeat"]:
    if stack.size()>=8:return {"error":mark+"嵌套超过八层"}
    stack.append(pos)
   if op in ["give","set","clutch","relay"]:
    if not words:return {"error":mark+"缺少参数"}
    ins.id=words.pop_front()
    if op=="set":
     if not good_id(ins.id):return {"error":mark+"变量名有误"}
     variables[ins.id]=true
     if variables.size()>48:return {"error":mark+"变量超过 48 个"}
    elif op=="give":
     if not items.has(ins.id) or items[ins.id].price<=0:return {"error":mark+"物品不存在"}
    elif not ins.id.is_valid_int() or ins.id.length()>3 or int(ins.id)<0 or int(ins.id)>(119 if op=="relay" else 95):return {"error":mark+"请输入离合器序号"}
   var depth=0
   for token in words:
    if token in BINARY or token=="not":
     if token!="not":depth-=1
     if depth<1:return {"error":mark+"运算符之前缺少数值"}
    else:
     depth+=1
     if token.is_valid_int() and token.length()<=8 and abs(int(token))<=LIMIT:token=int(token)
     elif token.begins_with("@") and items.has(token.substr(1)):pass
     elif token.left(1) in ["$","!"] and good_id(token.substr(1)):pass
     elif not token in READ:return {"error":mark+"未知值 "+token.left(22)}
    ins.exp.append(token)
   if depth!=1:return {"error":mark+"每个表达式必须得到一个结果"}
  else:return {"error":mark+"未知指令 "+op.left(16)}
  program.lines.append(ins)
 if scope:return {"error":"请用 end 结束每个段落"}
 if not program.events:return {"error":"缺少 on 事件"}
 for fn in refs:
  if not program.procs.has(fn):return {"error":"没有这个过程 "+fn}
 for b in buttons:
  if not program.events.has(b):return {"error":"缺少按钮事件 "+b}
 if cache.size()>=32:cache.clear()
 cache[text]=program
 return program

func _calc(op,a,b):
 match op:
  "+":return a+b
  "-":return a-b
  "*":return a*b
  "/":return int(float(a)/b)
  "%":return a%b
  "min":return mini(a,b)
  "max":return maxi(a,b)
  "==":return int(a==b)
  "!=":return int(a!=b)
  "<":return int(a<b)
  ">":return int(a>b)
  "<=":return int(a<=b)
  ">=":return int(a>=b)
  "and":return int(a!=0 and b!=0)
  "or":return int(a!=0 or b!=0)
 return 0

func _read(f,t,x):
 if t is int:return t
 if t.begins_with("@"):return int(x.inv.get(t.substr(1),0))
 if t.begins_with("$"):return int(x.vars.get(t.substr(1),0))
 if t.begins_with("!"):return int(f.s.stats.get(t.substr(1),0))
 match t:
  "index":return x.loops.back().at if x.loops else 0
  "day":return int(f.s.day)
  "hour":return int(f.s.hour)
  "season":return f.season()
  "weather":return ["sun","cloud","rain","snow"].find(f.weather())
  "tech":return int(f.s.tech)
  "coins":return x.money
  "energy":return x.energy
  "planet":return int(f.s.planet)
  "era":return int(f.s.get("cosmos",{}).get("era",0))
  "amount":return x.amount
  "turn":return int(f.s.get("clock",{}).get("traction",0))
  "dry","mature":
   if not x.has(t):
    x[t]=0
    for p in f.s.plots.values():
     if p.id and (p.growth>=1. if t=="mature" else (p.growth<1. and p.wet<=0.)):x[t]+=1
   return x[t]
 return 0

# Roll back the entire handler if it runs out of instructions or resources.
func run(f,p,event,vars,amount=1,preview=false):
 if p.error:return {"error":p.error}
 if not p.events.has(event):return {"error":"","noop":true}
 var x={"error":"","vars":vars.duplicate(),"money":int(f.s.money),"energy":int(f.s.energy),"inv":f.s.inv.duplicate(),"amount":amount,"loops":[],"note":"","water":0,"grow":0,"clutch":{},"relay":{}}
 var pc=p.events[event]
 var calls=[]
 var budget=QUOTA
 while true:
  var i=p.lines[pc]
  budget-=1+i.exp.size()
  if budget<0:return {"error":"超出单次运算额度"}
  pc+=1
  match i.op:
   "return":
    if not calls:break
    pc=calls.pop_back()
   "call":
    if calls.size()>=8:return {"error":"过程调用超过八层"}
    calls.append(pc)
    pc=p.procs[i.id]
   "message":x.note=i.id
   "else":pc=i.next
   "end":pass
   "loop":
    var loop=x.loops.back()
    loop.at+=1
    if loop.at<loop.total:pc=i.next
    else:x.loops.pop_back()
   _:
    var nums=[]
    for t in i.exp:
     if t is String and t=="not":nums.append(int(not nums.pop_back()))
     elif t is String and t in BINARY:
      var b=nums.pop_back()
      var a=nums.pop_back()
      if b==0 and t in ["/","%"]:return {"error":"第 %d 行 · 除数为零"%i.line}
      nums.append(clampi(_calc(t,a,b),-LIMIT,LIMIT))
     else:nums.append(clampi(_read(f,t,x),-LIMIT,LIMIT))
    var n=nums.back()
    match i.op:
     "if":
      if not n:pc=i.next
     "repeat":
      if n<=0:pc=i.next
      elif n>32:return {"error":"循环超过 32 次"}
      else:x.loops.append({"at":0,"total":n})
     "set":x.vars[i.id]=n
     "give":
      var count=int(x.inv.get(i.id,0))+n
      if count<0 or count>9007199254740991:return {"error":"库存不足或已满 · "+f.items[i.id].name}
      x.inv[i.id]=count
     "coins":
      x.money+=n
      if x.money<0 or x.money>9007199254740991:return {"error":"星币不足或已满"}
     "energy":x.energy=clampi(x.energy+n,0,100)
     "water","grow":x[i.op]=clampi(x[i.op]+n,0,128)
     "relay":x.relay[int(i.id)]=n!=0
     "clutch":x.clutch[int(i.id)]=n!=0
 if preview:return x
 f.s.money=x.money
 f.s.energy=x.energy
 f.s.inv=x.inv
 if x.water or x.grow:
  var keys=f.s.plots.keys()
  keys.sort()
  for k in keys:
   var v=f.s.plots[k]
   if not v.id or v.growth>=1.:continue
   if x.water and v.wet<=0:
    x.water-=1
    v.wet=80.
    f.dirty.emit(k)
   if x.grow:
    x.grow-=1
    v.growth=minf(1.,v.growth+.1)
    f.dirty.emit(k)
   if not x.grow and not x.water:break
 for channel in x.relay:f.Works.remote(f,channel,x.relay[channel])
 if x.clutch and f.s.has("clock"):
  var cells=f.s.clock.cells
  var slot=0
  for y in 8:
   for col in 12:
    var k="%d,%d"%[col,y]
    if cells.has(k) and cells[k].id=="clutch":
     if x.clutch.has(slot) and x.clutch[slot]!=cells[k].engaged:f.clockwork.execute(f,["toggle","",col,y,0,int(f.s.clock.rev)])
     slot+=1
 return x

const WATCH={"harvest":"harvest","plant":"plant","sell":"sell","build":"works_build","produce":"works_produce","trade":"star_trade","friend":"neighbor_talk","order":"eco_order","launch":"colony"}
const INITIAL={"vars":{},"paused":false,"runs":0,"log":[]}
const BLANK={"by":{},"rev":0,"steps":0,"seen":{}}
func documents(s):
 var docs={}
 for m in s.get("mods",[]):
  if m is Dictionary and m.has("script") and m.get("id") is String:docs[m.id]=m
 if s.has("notebook"):docs["_desk"]=s.notebook
 return docs

func _int(v,lo,hi):
 return (v is int or v is float) and v>=lo and v<=hi and v==int(v)
func valid(s,items):
 if s.has("notebook"):
  var m=s.notebook
  if not m is Dictionary or m.size()!=3 or m.get("name")!="工作台手稿":return false
  if compile(m.get("script"),m.get("buttons"),items).error:return false
 if not s.has("program"):return true
 var d=s.program
 if not s.get("mods",[]) is Array or not d is Dictionary or d.size()!=4 or not d.get("by") is Dictionary:return false
 if not _int(d.get("steps"),0,49) or not _int(d.get("rev"),0,999999) or not d.get("seen") is Dictionary:return false
 for k in d.seen:
  if (k!="day" and not k in WATCH) or not _int(d.seen[k],0,9007199254740991):return false
 var docs=documents(s)
 for id in d.by:
  var b=d.by[id]
  if not docs.has(id) or not b is Dictionary or b.size()!=4:return false
  if not b.get("paused") is bool or not _int(b.get("runs"),0,9007199254740991):return false
  if not b.get("log") is Array or b.log.size()>6 or not b.get("vars") is Dictionary or b.vars.size()>48:return false
  for msg in b.log:
   if not msg is String or msg.length()>120:return false
  for name_ in b.vars:
   if not good_id(name_) or not _int(b.vars[name_],-LIMIT,LIMIT):return false
 return true

func _ledger(s):
 if not s.has("program"):
  var initial=BLANK.duplicate(true)
  initial.seen.day=s.day
  for ev in WATCH:initial.seen[ev]=s.stats.get(WATCH[ev],0)
  s.program=initial
 return s.program

func _dispatch(f,id,m,event,amount=1):
 var d=_ledger(f.s)
 var b=d.by.get(id,INITIAL.duplicate(true))
 if b.paused:return "这份脚本已暂停"
 var p=compile(m.script,m.get("buttons",{}),f.items)
 var r=run(f,p,event,b.vars,amount)
 if r.get("noop",false):return ""
 d.by[id]=b
 var note=""
 if r.error:
  note="已回滚 · "+r.error
  b.paused=true
 else:
  b.vars=r.vars
  b.runs=mini(int(b.runs)+1,9007199254740991)
  note=r.note
  f.stat("program_runs",1,0)
 if note:
  b.log.push_front(("第 %d 天 · "%f.s.day+note).left(120))
  if b.log.size()>6:b.log.pop_back()
  f.notice.emit(note)
 return note if note else "脚本已运行"

func tick(f):
 var s=f.s
 if not s.has("notebook") and not s.get("mods",[]):return
 var docs=documents(s)
 if not docs:return
 var d=_ledger(s)
 d.steps=(int(d.steps)+1)%50
 if int(d.steps)%5!=0:return
 var pending={}
 if d.steps==0:pending.pulse=1
 if s.day!=d.seen.get("day",s.day):pending.day=1
 d.seen.day=s.day
 for event in WATCH:
  var total=s.stats.get(WATCH[event],0)
  var delta=int(total)-int(d.seen.get(event,0))
  if delta>0:pending[event]=delta
  d.seen[event]=total
 for id in docs:
  for event in pending:_dispatch(f,id,docs[id],event,pending[event])

func install(f,src,buttons):
 var p=compile(src,buttons,f.items)
 if p.error:return p.error
 var d=_ledger(f.s)
 f.s.notebook={"name":"工作台手稿","script":src,"buttons":buttons.duplicate()}
 d.by.erase("_desk")
 d.rev=(int(d.rev)+1)%1000000
 return "已装入工作台手稿，进度独立于其他模组"

func execute(f,args):
 var docs=documents(f.s)
 var id=args[1]
 if not docs.has(id):return "这份脚本不在当前存档"
 var d=_ledger(f.s)
 if d.rev!=args[3]:return "脚本状态已变化"
 var b=d.by.get(id,INITIAL.duplicate(true))
 var result=""
 match args[0]:
  "toggle":
   b.paused=not b.paused
   d.by[id]=b
   result="已暂停" if b.paused else "已恢复"
  "run":
   if not docs[id].get("buttons",{}).has(args[2]):return "未知的按钮"
   result=_dispatch(f,id,docs[id],args[2])
  "remove":
   if id!="_desk":return "存档模组只能暂停"
   f.s.erase("notebook")
   d.by.erase(id)
   result="已收起工作台手稿"
  _:return "未知操作"
 d.rev=(int(d.rev)+1)%1000000
 return result
