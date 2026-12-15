extends RefCounted
## The route is cumulative. Reading a card never writes progress, local
## actions and guest commands use the same checks on the authoritative farm.
const STEPS=[
 ["麦香集市","harvest",3,2,"wheat","收获","轻点任意金色麦穗，或长按后沿着一行划过。","集市、邻里、灯会与牧场","seed_carrot",5,"market"],
 ["风车开工","plant",2,2,"hammer","播种","选种子，点收获后的空田。再点种子格可以换种。","工坊、苗圃、营造与钓鱼","bread",2,"craft"],
 ["河畔工匠","water",2,3,"can","浇水","选水壶浇灌新苗。雨天土地湿润，可以先去做别的事。","小镇、轨道与商会","plank",3,"guild"],
 ["一桌好菜","harvest",8,3,"stew","收获","田地东边还有南瓜。试试在成熟作物上拖一个框。","食谱、餐厅与科技研究","egg",4,"kitchen"],
 ["越过木桥","plant",6,4,"map","播种","开垦更多耕地，种下不同作物，预留一些亲本。","奇境、船坞、聚落与育种","seed_berry",6,"expedition"],
 ["花间来信","harvest",12,4,"leaf","收获","再多收几垄。花房已准备好第一对盛开的亲本。","花房与蜂场","wood",6,"apiary"],
 ["好戏开场","plant",10,5,"heart","播种","给村民留下一块菜地，听听钟楼下的旧故事。","山谷剧场","cotton",4,"theatre"],
 ["迎风远航","harvest",24,6,"rocket","收获","收齐这一季的粮食，带上面包，扬帆寻找远方的岛屿。","星海航运","bread",4,"voyage"]
]
const PAGE={"fauna":1,"social":1,"garden":2,"decor":2,"galley":4,"routes":5,"neighbors":1,"cosmos":5,"airship":5,"district":3,"rail":3,"market":1,"friends":1,"animal":1,"craft":2,"renovate":2,"fish":2,
 "machine":3,"guild":3,"tech":4,"kitchen":4,"expedition":5,"breed":5,
 "apiary":6,"theatre":7,"voyage":8}
const ACTION={"fauna":"fauna","social":"social","garden":"garden","decor":"decor","galley":"galley","routes":"routes","neighbors":"neighbors","cosmos":"cosmos","airship":"airship","district":"district","tram":"rail","trade":"market","talk":"friends","gift":"friends","pet":"animal","fish":"fish","cast":"fish",
 "upgrade":"renovate","take":"machine","turn":"machine","feed":"machine","dismantle":"machine",
 "recipe":"machine","research":"tech","craft":"craft","guild":"guild","kitchen":"kitchen","expedition":"expedition",
 "breed":"breed","apiary":"apiary","theatre":"theatre","voyage":"voyage"}
var selected=-1
var requested=-1
var previous=-1

static func valid(s):
 if s.has("grove") and (not (s.grove is int or s.grove is float) or s.grove!=1):return false
 if s.has("path_version") and (not (s.path_version is int or s.path_version is float) or s.path_version!=1):return false
 for i in STEPS.size():
  if s.stats.get("parcel_%d"%i,0)>1:return false
 return true

static func stage(s)->int:
 var n=0 if s.has("path_version") else 5
 while n<STEPS.size():
  var r=STEPS[n]
  if s.day<r[3] and s.stats.get(r[1],0)<r[2]:break
  n+=1
 return n

static func available(s,id):
 return not PAGE.has(id) or stage(s)>=PAGE[id]

static func summary(s):
 var i=stage(s)
 if i>=STEPS.size():return "全境开放"
 var r=STEPS[i]
 return "%s %d/%d"%[r[5],mini(s.stats.get(r[1],0),r[2]),r[2]]

static func blocked(s,id):
 if available(s,id):return ""
 return "尚未开放 · "+summary(s)+"，或等到第 %d 日"%STEPS[stage(s)][3]

static func key_for(farm,op,args):
 if op in ["place","act"] and args.size()==6:
  if args[2] in farm.factory.machines or args[2]=="fence" or farm.s.machines.has(farm._key(int(args[0]),int(args[1]))):return "machine"
 return ACTION.get(op,"")

static func claimed(s,idx):return s.stats.get("parcel_%d"%idx,0)==1

static func collect(farm,idx):
 var s=farm.s
 if idx<0 or idx>=stage(s):return "这份礼物还在路上"
 if claimed(s,idx):return "这份礼物已领取"
 var r=STEPS[idx]
 if int(s.inv.get(r[8],0))>9007199254740991-r[9]:return "背包已满"
 s.stats["parcel_%d"%idx]=1
 farm._gain(r[8],r[9])
 return "收到了%s × %d"%[farm.items[r[8]].name,r[9]]

static func first_parcel(s):
 for i in stage(s):
  if not claimed(s,i):return i
 return -1

func begin(s):
 previous=stage(s)
 requested=-1

func reset():
 selected=requested
 requested=-1

func choose(a,i):
 selected=i
 a.refresh(false)

func render(a,_page,body):
 var ui=a.ui
 var s=a.farm.s
 var lv=stage(s)
 if selected<0:
  var parcel=first_parcel(s)
  selected=parcel if parcel>=0 else mini(lv,STEPS.size()-1)
 var idx=clampi(selected,0,STEPS.size()-1)
 var r=STEPS[idx]
 var open=idx<lv
 var ready=open and not claimed(s,idx)
 var header=ui.h(body)
 ui.label(header,"启程  ·  %d / %d"%[lv,STEPS.size()],24,"28584e")
 ui.space(header)
 ui.label(header,"新功能随农事自动开放  ·  轻点站牌查看",18,"7c503a")
 var map=ui.panel(body,ui.frame("215959","143840",18,3,4,12))
 var strip=ui.h(map,8)
 for i in STEPS.size():
  var entry=STEPS[i]
  var hold=i>=lv
  var plate=ui.fill(ui.btn(strip,"",choose.bind(a,i),"","gold" if idx==i else ("cream" if not hold else "dark"),0,84))
  var icon=ui.sprite(plate,entry[4],41)
  ui.anchor(icon,.5,0,.5,0,-20,8,21,49)
  if hold and i!=idx:icon.modulate=Color("adbfba")
  var note=ui.center(ui.label(plate,"第%d站"%(i+1) if hold else ("领礼物" if not claimed(s,i) else "已抵达"),16,"f1e6c6" if hold and i!=idx else "5c3c29"))
  ui.anchor(note,0,0,1,1,0,49,0,-8)
  if i==lv and not a.settings.reduced:
   var pulse=icon.create_tween().set_loops()
   pulse.tween_property(icon,"position:y",4.,.73).set_trans(Tween.TRANS_SINE)
   pulse.tween_property(icon,"position:y",8.,.73).set_trans(Tween.TRANS_SINE)
 var card=ui.v(ui.card(body),8)
 var line=ui.h(card,14)
 ui.sprite(line,r[4],48)
 ui.label(line,r[0],26,"214f47")
 ui.space(line)
 ui.label(line,"已开放" if open else ("下一站" if lv==idx else "先完成前面的站点"),20,"207357" if open else "985733")
 var needed=mini(int(s.stats.get(r[1],0)),r[2])
 var row=ui.h(card,12)
 ui.label(row,"累计%s  %d / %d"%[r[5],needed,r[2]],21)
 var meter=ui.fill(ProgressBar.new())
 row.add_child(meter)
 meter.show_percentage=false
 meter.custom_minimum_size.y=17
 meter.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 meter.add_theme_stylebox_override("background",ui.frame("deb677","aa7450",8,1,0,0))
 meter.add_theme_stylebox_override("fill",ui.frame("439d73","246755",8,1,0,0))
 var to=100. if open else 100.*needed/r[2]
 if a.settings.reduced:meter.value=to
 else:meter.create_tween().tween_property(meter,"value",to,.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
 ui.label(row,"已抵达" if open else "或第 %d 日"%r[3],19,"854828")
 ui.label(card,("已开放  " if open else "将开放  ")+r[7],21,"225e56",true)
 ui.label(card,r[6],19,"825039",true)
 var gift=ui.h(ui.card(body),11)
 ui.sprite(gift,r[8],46)
 ui.label(gift,"到站礼  ·  %s × %d"%[a.farm.items[r[8]].name,r[9]],21)
 ui.space(gift)
 var btn=ui.btn(gift,"领到站礼" if ready else ("已领取" if open else "未达成"),a.do.bind("parcel",[idx]),"chest","gold" if ready else "plain",174,57)
 btn.disabled=not ready
 if open:ui.btn(gift,"去看看",a.open.bind(r[10]),"map","green",164,57)
 else:ui.btn(gift,"去耕作",a.close,"hoe","green",164,57)
