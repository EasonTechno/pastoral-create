extends RefCounted
## Workbench scratchpad is local. Only validated source installed into a
## local owner's farm travels inside the save and subsequent snapshots.
const VM=preload("res://src/rivet.gd")
const F=preload("res://assets/Valley.otf")
const HELP=[
 ["给事件装上发条","用 on 加事件名开头，用 end 结束。pulse 每十秒一次。day 在换日时触发。其余事件每秒合并一次，amount 是新增次数。"],
 ["读懂山谷","harvest 收获，plant 播种，sell 卖出，build 野外建造，produce 野外生产，trade 星际贸易，friend 邻里交谈，order 农事交单，launch 建立聚落。"],
 ["计算与记忆","数字和符号用空格隔开，先写数再写运算。set total $total 3 + 把 total 加三。每份脚本有 48 个独立整数变量，未赋值时为零。"],
 ["条件和循环","if @wheat 6 >= 之后另起一行写动作，else 可选，用 end 收尾。repeat 3 执行三次，index 从零开始。用 proc 名称定义过程，用 call 名称调用。"],
 ["变量表","@物品 读背包，!统计名 读累计次数，$变量 读脚本记忆。day hour season weather coins energy planet era tech mature dry turn。季节从春天 0 算起，晴云雨雪分别为 0 至 3。"],
 ["动作","give wheat -2 消耗两份小麦。coins 3 增加三枚星币。energy 恢复体力。water 3 浇三块干田。grow 2 加速两株作物。clutch 0 1 接合图板第一只离合器。relay 0 1 接通当前星球的 0 号频道。message 后接一行文字。"],
 ["运算符与限制","+  -  *  /  %  min  max  ==  !=  <  >  <=  >=  and  or  not。整数计算，每个循环最多 32 次，每段可用 2048 步。指令失败会撤销该次改动并暂停脚本。"],
 ["分享完整模组","在手稿中写 on run 可加入手动按钮，也可以自定事件名。导出后可在主页的模组编辑器修改 JSON 中的 id、buttons、作物与配方。联机运行权归房主。"]
]
var tab=0
var src=""
var labels={}
var choice=0
var preview=""
var sample=-1
var title=""
var note=""

func reset():
 tab=0
 preview=""

func _tab(a,n):
 tab=n
 a.refresh(false)

func _example(a,i):
 var e=VM.EXAMPLES[i]
 src=e[2]
 title=e[0]
 sample=i
 note=e[1]
 labels=e[3].duplicate()
 preview=""
 choice=0
 _tab(a,1)

func _load(a,m):
 src=m.script
 labels=m.get("buttons",{}).duplicate()
 title=m.name
 note="这份副本可直接修改，原始模组仍保留。"
 choice=0
 preview=""
 sample=-1
 _tab(a,1)

func _buttons():
 var b={}
 for line in src.split("\n"):
  var raw=Array(line.strip_edges().replace("\t"," ").split(" ",false))
  if raw.size()==2 and raw[0]=="on" and raw[1] not in VM.EVENTS:
   b[raw[1]]=labels.get(raw[1],"手动运行" if raw[1]=="run" else raw[1].left(14))
 return b

func _compile(a):
 return a.farm.program.compile(src,_buttons(),a.farm.items)

func _try(a,flip=false):
 var p=_compile(a)
 if p.error:preview=p.error
 else:
  var events=p.events.keys()
  choice=(choice+int(flip))%events.size()
  var name_=events[choice]
  var r=a.farm.program.run(a.farm,p,name_,{},1,true)
  if r.error:preview=r.error
  else:
   var changes=[]
   for id in r.inv:
    var v=r.inv[id]-a.farm.s.inv.get(id,0)
    if v:changes.append(a.farm.items[id].name+" %+d"%v)
   if r.money!=a.farm.s.money:changes.append("星币 %+d"%(r.money-a.farm.s.money))
   if r.energy!=a.farm.s.energy:changes.append("体力 %+d"%(r.energy-a.farm.s.energy))
   if r.water:changes.append("浇水 × %d"%r.water)
   if r.grow:changes.append("催熟 × %d"%r.grow)
   if r.clutch:changes.append("离合器 × %d"%r.clutch.size())
   for channel in r.relay:changes.append("频道 %d · %s"%[channel,"接通" if r.relay[channel] else "断开"])
   for k in r.vars:changes.append(k+" = "+str(r.vars[k]))
   if r.note:changes.append(r.note)
   preview="%s   ·   %d / %d\n%s"%[name_,choice+1,events.size(),"，".join(changes).left(190) if changes else "本次未触发动作"]
 a.refresh()

func _install(a):
 if a.guest:return
 var p=_compile(a)
 if p.error:
  preview=p.error
  a.refresh()
  return
 a.ask("新手稿会重置工作台变量，并可自动改动本机背包、田地和星币。只运行你信任的手稿。确认装入吗？",_finish.bind(a,src,_buttons()))

func _finish(a,source,buttons):
 if a.guest or not a.playing:return
 a.toast(a.farm.program.install(a.farm,source,buttons))
 if a.net.is_host:a.net.publish(a.farm.s)
 _tab(a,0)

func _export(a):
 var p=_compile(a)
 if p.error:
  preview=p.error
  a.refresh()
  return
 var bundle={"id":"song_"+src.sha256_text().left(10),"name":title if title else "工作台手稿","script":src,"buttons":_buttons()}
 DisplayServer.clipboard_set(JSON.stringify(bundle,"  ",false))
 a.toast("完整模组已复制，可在主页「模组」导入")

func render(a,_page,body):
 var u=a.ui
 var header=u.h(body)
 for i in 3:
  u.fill(u.btn(header,["运行记录","脚本工作台","指令手册"][i],_tab.bind(a,i),["clock","hammer","book"][i],"green" if tab==i else "plain",0,50))
 u.btn(header,"模组库",a.open.bind("mods"),"flask","gold",144,50)
 if tab==2:
  for item in HELP:
   var panel=u.card(body)
   u.label(panel,item[0],21,"215148")
   u.label(panel,item[1],18,"694731",true)
 elif tab==1:
  if not src and sample==-1:
   src="on run\n  message 齿轮转动了。\nend"
   title="自由手稿"
   note="先试运行，确认结果再装入农庄。"
  var row=u.h(body,12)
  var paper=u.panel(row,u.frame("10363d","996136",12,3,3,12))
  u.fill(paper)
  var col=u.v(paper)
  var h=u.h(col)
  u.label(h,title,21,"ffe19c")
  u.space(h)
  u.label(h,"按行编辑  /  # 注释",16,"8fd6be")
  var edit=CodeEdit.new()
  edit.custom_minimum_size=Vector2(480,326)
  edit.add_theme_font_override("font",F)
  edit.add_theme_font_size_override("font_size",18)
  edit.add_theme_color_override("font_color",Color("f9ecca"))
  edit.add_theme_color_override("background_color",Color("102e36"))
  edit.gutters_draw_line_numbers=true
  edit.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
  edit.text=src
  col.add_child(edit)
  var side=u.panel(row,u.frame("fff1cf","c89457",12,2,3,14))
  side.custom_minimum_size.x=340
  var ss=u.v(side,8)
  u.label(ss,"试车台",22,"305850")
  u.label(ss,note,17,"865433",true)
  var line=u.h(ss)
  u.fill(u.btn(line,"试运行",_try.bind(a),"gear","green",0,46))
  u.fill(u.btn(line,"下个事件",_try.bind(a,true),"","cream",0,46))
  var report=u.label(ss,preview if preview else "用当前库存和空变量模拟一次。测试不会修改存档。",17,"205451",true)
  edit.text_changed.connect(func():
   src=edit.text
   choice=0
   preview=""
   report.text="手稿已编辑，请重新试运行。"
  )
  u.space(ss)
  u.btn(ss,"复制为模组",_export.bind(a),"book","cream",0,46)
  u.btn(ss,"装入当前农庄" if not a.guest else "联机访客仅可试车",_install.bind(a),"hammer","gold",0,50).disabled=a.guest
  _samples(a,body)
 else:
  _running(a,body)
  _samples(a,body)

func _samples(a,body):
 var row=a.ui.grid(body,2)
 for i in VM.EXAMPLES.size():
  var callback=_example.bind(a,i)
  if src!="" and (sample<0 or src!=VM.EXAMPLES[sample][2]):callback=a.ask.bind("用示例替换编辑区的文字？已装入农庄的脚本会保留。",callback)
  a.ui.fill(a.ui.btn(row,VM.EXAMPLES[i][0],callback,["bread","can","rocket","gear"][i],"green" if sample==i else "cream",0,48))

func _running(a,body):
 var u=a.ui
 var s=a.farm.s
 var docs=a.farm.program.documents(s)
 var d=s.get("program",VM.BLANK)
 if not docs:
  var col=u.v(u.panel(body,u.frame("194044","ba8142",14,3,3,22)),12)
  u.label(col,"给农庄写一段发条谱",26,"ffda85")
  u.label(col,"夜里用收集的露水浇田，或者把工厂的产量写进一封星际来信。选下方手稿进入工作台，试运行后装入农庄。",20,"ffefd0",true)
  u.label(col,"手稿随存档保留。退出工作台后，机械依然听从指令。",17,"b0dfcd",true)
  return
 for id in docs:
  var v=docs[id]
  var b=d.by.get(id,VM.INITIAL)
  var card=u.card(body)
  var top=u.h(card)
  u.sprite(top,"gear",33)
  u.label(top,v.name,21,"164f49")
  u.label(top,"已暂停" if b.paused else "已执行 %d 次"%b.runs,17,"876043")
  u.space(top)
  u.btn(top,"读入副本",_load.bind(a,v),"","plain",110,46)
  if id=="_desk":
   u.btn(top,"收起",a.ask.bind("收起手稿会清空它的变量和记录。继续吗？",a.do.bind("program",["remove",id,"",d.rev])),"","red",90,46).disabled=a.guest
  var admin=not a.guest or a.net.get("is_owner")==true
  u.btn(top,"恢复" if b.paused else "暂停",a.do.bind("program",["toggle",id,"",d.rev]),"","green",86,46).disabled=not admin
  if b.vars:
   var names=[]
   for name_ in b.vars:names.append("%s  %d"%[name_,b.vars[name_]])
   u.label(card,"     ".join(names),18,"176058",true)
  if v.get("buttons",{}):
   var buttons=u.grid(card,3)
   for name_ in v.buttons:
    u.fill(u.btn(buttons,v.buttons[name_],a.do.bind("program",["run",id,name_,d.rev]),"","gold",0,49)).disabled=b.paused or not admin
  for i in mini(3,b.log.size()):u.label(card,b.log[i],17,"77472d",true)
