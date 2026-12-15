extends Node

const W=preload("res://src/world.gd")
const Farm=preload("res://src/farm.gd")
const Story=preload("res://src/story.gd")
const Valley=preload("res://src/valley.gd")
const ANIMAL_NAMES={"chick":"奶糖","chick2":"布丁","sheep":"毛球","cow":"杏仁","cat":"柚子"}
const ITEM_COST={"chick":"wheat","chick2":"wheat","cow":"corn","sheep":"wheat","cat":"fish"}
const PRODUCT={"chick":"egg","chick2":"egg","cow":"milk","sheep":"wool","cat":"berry"}
var farm=Farm.new()
var neighbors=Farm.Neighbors.new()
var cosmos=Farm.Cosmos.new()
var agronomy=Farm.Seasons.new()
var decor=Farm.Decor.new()
var works=preload("res://src/works.gd").new()
var renovate=preload("res://src/renovate.gd").new()
var airship=preload("res://src/airship.gd").new()
var district=preload("res://src/district.gd").new()
var guild=preload("res://src/guild.gd").new()
var kitchen=preload("res://src/kitchen.gd").new()
var expedition=preload("res://src/expedition.gd").new()
var journey=preload("res://src/journey.gd").new()
var apiary=preload("res://src/apiary.gd").new()
var theatre=preload("res://src/theatre.gd").new()
var voyage=preload("res://src/voyage.gd").new()
var living
var arrival
var story=Story.new()
var packs=preload("res://src/packs.gd").new()
var storage=preload("res://src/storage.gd").new()
var audio=preload("res://src/audio.gd").new()
var net=preload("res://src/network.gd").new()
var world=Valley.new()
var ui=preload("res://src/ui.gd").new()
var playing=false
var guest=false
var slot=1
var new_slot=1
var look=0
var settings={"paint":0,"strokes":1,"lessons":true,"margin":0,"reduced":false,"survey":true,"volume":.54,"music":true,"detail":1,"look":0,"touch":false,"floating":true,"brush":true,"haptic":false,"sensitivity":1.,"last":1}
var messages=[]
var feedback=""
var npc=""
var machine_key=""
var page=""
var tool="hoe"
var hotbar=["hoe","can","seed","pick","axe","grass","belt","chest"]
var selected=0
var timer=0.
var net_timer=0.
var ui_timer=0.
var status_text=""
var animal=""
var fish_tile=Vector2i.ZERO
var cast_started=0
var fish_time={}
var current_code=""
var guest_nonce=0
var last_replica={}
var initialized=false
var new_look=0
var new_survey=true

func begin():
 var preferences=storage.settings()
 for id in settings:
  if preferences.has(id) and typeof(preferences[id]) in [TYPE_INT,TYPE_FLOAT,TYPE_BOOL]:
   settings[id]=preferences[id]
 settings.paint=clampi(int(settings.paint),0,4)
 settings.strokes=clampi(int(settings.strokes),0,2)
 settings.margin=clampi(int(settings.margin),0,2)
 look=clampi(int(settings.look),0,4)
 slot=clampi(int(settings.last),1,3)
 world.detail=clampi(int(settings.detail),0,2)
 add_child(audio)
 audio.configure(settings.volume,settings.music)
 add_child(net)
 net.changed.connect(network_changed)
 net.notice.connect(toast)
 net.chat.connect(receive_chat)
 net.loaded.connect(receive_cloud)
 net.saved.connect(func(i,_rev):toast("已同步到云端 %d 号档"%i))
 net.left.connect(disconnected)
 net.snapshot.connect(replica)
 net.action.connect(from_peer)
 farm.dirty.connect(world.dirty)
 farm.notice.connect(toast)
 seed_farm("星穗谷")
 add_child(world)
 title_lens()
 world.setup(self)
 initialized=true
 get_tree().auto_accept_quit=false
 get_tree().quit_on_go_back=false

func seed_farm(farm_name):
 packs.apply(farm,story,packs.active())
 farm.start()
 farm.expand_farm()
 story.initialize(farm.s)
 farm.s["farm_name"]=farm_name
 farm.s["mods"]=packs.active()
 farm.s["animals"]={}
 farm.s["catches"]={}
 farm.s["look"]=look

func valid(data):
 if not farm.validate(data) or not story.valid(data):return false
 if not data.get("farm_name") is String or data.farm_name.length()>24:return false
 if not data.get("mods") is Array or not data.get("animals") is Dictionary or not data.get("catches") is Dictionary:return false
 if not airship.validate(data) or not district.validate(data) or not guild.validate(data) or not kitchen.validate(data) or not expedition.validate(data):return false
 if not journey.valid(data) or not apiary.valid(data) or not theatre.valid(data) or not voyage.valid(data):return false
 if not renovate.valid(data) or not packs.valid(data.mods):return false
 for k in data.animals:
  if not ANIMAL_NAMES.has(k) or not farm._integer(data.animals[k],0,int(data.day)):return false
 for k in data.catches:
  if k not in ["fish","trout","koi"] or not farm._integer(data.catches[k]):return false
 return farm._integer(data.get("look"),0,4)

func save_preferences():
 settings.look=look
 settings.last=slot
 if not storage.save_settings(settings):toast(storage.last_error)

func summary(d):
 return "%s  ·  %s %d 日  ·  Lv.%d  ·  %d 星币"%[d.farm_name,farm.seasons[int((d.day-1)/7)%4],int(d.day-1)%7+1,d.level,d.money]

func start_play():
 works.reset()
 decor.reset()
 journey.begin(farm.s)
 playing=true
 if "section" in self:set("section",0)
 timer=0.
 hotbar[7]="chest"
 tool="hoe"
 selected=0
 feedback=""
 messages.clear()
 world.title=false
 reset_camera()
 world.reset()
 close()
 build_screen()
 if not guest:save_preferences()

func reset_camera():
 world.vantage.locked=false
 world.view_fov=72.
 world.survey=bool(settings.survey)
 world.survey_planet=int(farm.s.planet)
 world.survey_yaw=.64
 world.survey_pitch=.77
 world.survey_size=20.
 world.survey_center=Vector2(0,-1) if farm.s.planet==0 else Vector2.ZERO
 var lens=farm.s.get("view",[])
 if not guest and lens is Array and lens.size()==6:
  var good=true
  for value in lens:
   if not (value is int or value is float) or not is_finite(value):good=false
  if good and lens[0]==farm.s.planet:
   world.survey_center=Vector2(lens[1],lens[2]).clamp(Vector2.ONE*-999940.,Vector2.ONE*999940.)
   world.survey_size=clampf(lens[3],5.5,23.)
   world.survey_yaw=wrapf(lens[4],-PI,PI)
   world.survey_pitch=clampf(lens[5],.67,1.5)
 world.bird_pitch=1.04
 world.yaw=.215
 world.pitch=.166
 world.zoom=12.15
 world.mode=0

func new_farm(name_field):
 var farm_name=name_field.text.strip_edges().left(16)
 if not farm_name:farm_name="星穗谷"
 if net.room or guest:return
 if playing and not save_now():return
 slot=new_slot
 look=new_look
 settings.survey=new_survey
 seed_farm(farm_name)
 farm.s["path_version"]=1
 start_play()
 if save_now():toast("欢迎来到 "+farm_name+"。点成熟的作物，开始第一次收获。")

func title_screen():
 if guest:
  net.leave_room()
  return
 if playing and not save_now():return
 if net.room:net.leave_room()
 playing=false
 guest=false
 page=""
 world.title=true
 reset_camera()
 seed_farm("星穗谷")
 title_lens()
 world.reset()
 close()
 build_screen()

func title_lens():
 world.survey=true
 world.survey_planet=0
 world.survey_yaw=.59
 world.survey_pitch=.73
 world.survey_center=Vector2(-6.2,-1.7)
 world.survey_size=21.8

func remember_view():
 if page in ["works","decor"]:return
 if world.survey and not guest:
  farm.s["view"]=[int(farm.s.planet),world.survey_center.x,world.survey_center.y,world.survey_size,world.survey_yaw,world.survey_pitch]

func survey_to(x,z):
 if not playing:return
 # Close the old controls before changing the camera and its HUD.
 close()
 clear_pointers()
 var from_walk=not world.survey
 if from_walk:
  settings.survey=true
  world.survey=true
  world.mode=0
  world.apply_detail()
  world.survey_planet=int(farm.s.planet)
  save_preferences()
 world.pan_to(Vector2(x,z))
 if from_walk:world.reset()
 else:world.stream(false,true)
 build_screen()

func save_now()->bool:
 if not playing or guest:return false
 remember_view()
 if not storage.write(slot,farm.s):
  toast(storage.last_error)
  return false
 return true

func save_local(index):
 if not playing or guest or (net.room and index!=slot):return
 remember_view()
 if not storage.write(index,farm.s):
  toast(storage.last_error)
  return
 slot=index
 save_preferences()
 toast("已保存到本机 %d 号档"%slot)
 refresh()

func load_local(index,backup=false):
 if net.room or guest:return
 var data=storage.read(index,backup)
 if not valid(data):
  toast("存档内容不完整，请检查备份")
  return
 if playing and index!=slot and not save_now():return
 if not packs.apply(farm,story,data.mods):
  toast(packs.last_error)
  return
 slot=index
 # Discard any transient network replies left by earlier saves.
 data.erase("reply")
 farm.s=data
 look=clampi(int(data.look),0,4)
 start_play()
 if backup:save_now()
 toast("已返回 "+data.farm_name)

func save_cloud(index):
 if playing and not guest and save_now():net.save_cloud(index,farm.s,summary(farm.s))

func load_cloud(index):
 if not net.room:net.load_cloud(index)

func receive_cloud(index,data):
 if not valid(data) or net.room:
  toast("云端存档版本不兼容")
  return
 if playing and not save_now():return
 data.erase("reply")
 ask("将「%s」写入本机 %d 号档？原有进度会转入该槽的备份。"%[data.farm_name,index],func():
  if storage.write(index,data):load_local(index)
  else:toast(storage.last_error))

func host():
 if playing and save_now():net.create_room(farm.s)

func join(code):
 if playing and not save_now():return
 net.join_room(code)

func leave():
 if net.is_host and not save_now():return
 net.leave_room()

func disconnected(reason):
 current_code=""
 guest_nonce=0
 messages.clear()
 fish_time.clear()
 if guest:
  guest=false
  playing=false
  title_screen()
 else:
  if playing:save_now()
  if page in ["room","online","cloud"]:open("online")
  elif playing:build_screen()
 toast(reason)

func network_changed():
 if net.room!=current_code:
  current_code=net.room
  guest_nonce=0
  if current_code:
   build_screen()
   open("room")
   return
 if page in ["online","room","cloud"]:refresh()

func receive_chat(who,text):
 var line=who+"  ·  "+text
 messages.append(line)
 if messages.size()>40:messages.pop_front()
 if page=="room":refresh()
 else:toast(line)

func replica(data):
 if net.is_host or not net.room:return
 if not valid(data):
  net.leave_room()
  toast("房间状态校验未通过")
  return
 var replies=data.get("reply",{})
 data.erase("reply")
 if not guest:
  if not packs.apply(farm,story,data.mods):
   net.leave_room()
   toast(packs.last_error)
   return
  guest=true
  farm.s=data
  farm.s.player={"x":0.,"z":1.,"face":.17}
  start_play()
  return
 var old=farm.s
 var planet_changed=int(old.planet)!=int(data.planet)
 if not planet_changed:
  data.player=old.player
 data.seed=old.seed
 data.dir=old.dir
 farm.s=data
 world.s=data
 if planet_changed:
  reset_camera()
  close()
  world.reset()
 else:
  for collection in ["edits","plots","props","machines"]:
   for k in old[collection]:
    if not data[collection].has(k):world.dirty(k)
   for k in data[collection]:
    if not old[collection].has(k) or visual_key(collection,old[collection][k])!=visual_key(collection,data[collection][k]):world.dirty(k)
 var changed=false
 if page in ["fauna","garden","social","galley","routes","neighbors","cosmos","seasons","chronicle","program"]:
  changed=old.get(page,{}).get("rev",0)!=data.get(page,{}).get("rev",0) or old.day!=data.day
  if page=="program" and panels_for_edit():changed=false
 elif page=="rail":
  changed=old.get("tram",{}).get("rev",0)!=data.get("tram",{}).get("rev",0)
 elif page=="inventions":
  changed=old.get("clock",{}).get("rev",0)!=data.get("clock",{}).get("rev",0)
  for key in data.stats:
   if (key.begins_with("invention_") or key.begins_with("automaton_")) and old.stats.get(key)!=data.stats[key]:
    changed=true
    break
 elif page in ["airship","district","guild","expedition","kitchen","journey","theatre","apiary","voyage"]:
  changed=old.get(page,{})!=data.get(page,{}) or (page=="journey" and old.stats!=data.stats)
 if (changed or (old.day!=data.day and page in ["airship","inventions","rail","district","guild","expedition","kitchen","journey","theatre","apiary","voyage"])) and not has_prompt():
  refresh()
 var removed=page=="machine" and not data.machines.has(machine_key)
 if removed:close()
 if replies is Dictionary:
  var reply=replies.get(net.username,{})
  var serial=reply.get("n",0) if reply is Dictionary else 0
  if (serial is int or serial is float) and serial>guest_nonce and serial<=9007199254740991 and int(serial)==serial:
   guest_nonce=int(serial)
   feedback=str(reply.get("text","")).left(180)
   toast(feedback)
   if not removed and page in ["fauna","garden","social","galley","routes","neighbors","cosmos","seasons","chronicle","program","airship","inventions","rail","district","guild","kitchen","expedition","apiary","theatre","voyage","journey","friends","book","craft","bag","market","tech","machine","breed","seeds","animal","renovate","almanac"]:refresh()

func visual_key(kind,obj):
 if kind=="plots":return [obj.id,int(obj.growth*3),obj.wet>0]
 if kind=="machines":return [obj.id,int(obj.dir)]
 return obj

func from_peer(who,command):
 if not net.is_host or not playing:return
 var op=command.get("op","")
 var args=command.get("args",[])
 if not args is Array or args.size()>8:return
 # Guest planting changes the shared tile but not the host's selected seed.
 var host_seed=farm.s.seed
 var answer=execute(op,args,who)
 farm.s.seed=host_seed
 if not has_prompt() and (page in ["fauna","garden","social","galley","routes","neighbors","cosmos","seasons","chronicle","airship","district","guild","kitchen","expedition"] or (page=="rail" and op=="tram") or (page=="inventions" and op in ["clock","exhibit","automata","tram"])):refresh()
 if page=="machine" and not farm.s.machines.has(machine_key):close()
 guest_nonce+=1
 net.publish(farm.s,{who:{"text":answer,"n":guest_nonce}})

func do(op,args=[]):
 if world.survey and op=="fish":op="cast"
 if guest:
  net.send_action({"op":op,"args":args})
  return
 feedback=execute(op,args,"")
 if feedback:toast(feedback)
 if net.is_host:net.publish(farm.s)
 if page=="machine" and not farm.s.machines.has(machine_key):close()
 elif page and page not in ["fish","bench","works","decor"]:refresh()
 hud_update()

func panels_for_edit():return false

func command_ok(args,signature,allow_code=false):
 if args.size()!=signature.length():return false
 for i in args.size():
  var v=args[i]
  if signature[i]=="s":
   if not v is String or v.length()>(400 if allow_code and i==1 else 128):return false
  elif not (v is int or v is float) or not is_finite(v) or abs(v)>1100000 or int(v)!=v:return false
 return true

func tile_signature(k):
 var s=farm.s
 if s.plots.has(k):
  var p=s.plots[k]
  return "p"+p.id+str(int(p.growth*3))+str(int(p.wet>0))
 if s.machines.has(k):return "m"+s.machines[k].id
 if s.props.has(k):return "prop"
 return "b"+str(int(s.edits.get(k,{}).get("h",0)))+str(s.edits.has(k))

func execute(op,args,who):
 var s=farm.s
 var pattern={"routes":"siiii","galley":"siiii","social":"siiii","fauna":"siiiii","garden":"ssiiiiii","decor":"siiiiiii","works":"ssiiiiii","cosmos":"siii","neighbors":"sssii","seasons":"sssiii","chronicle":"siii","program":"sssi","automata":"iii","airship":"ssii","exhibit":"i","clock":"ssiiii","district":"ssii","tram":"ssiii","apiary":"ssii","theatre":"ssii","voyage":"ssii","parcel":"i","kitchen":"ssii","guild":"ssii","expedition":"siii","field":"iiiisssi","place":"iissis","cast":"iii","act":"iissis","trade":"sii","craft":"s","eat":"s","research":"","breed":"sii","claim":"s","track":"s","talk":"s","gift":"ss","feed":"ssi","take":"si","recipe":"ss","turn":"s","dismantle":"s","sleep":"","travel":"i","pet":"s","fish":"iii","upgrade":"s"}
 var importing=op=="clock" and args.size()>0 and args[0]=="import"
 if op=="program" and who:return "请房主运行脚本"
 if importing and who:return "请让房主导入图纸"
 if not pattern.has(op) or not command_ok(args,pattern[op],importing):return "操作无效"
 var source=net.peers.get(who,{}) if who else s.player
 if who and (source.is_empty() or int(source.get("planet",0))!=s.planet):return "请等队伍到达"
 var a=args[0] if args else ""
 var b=args[1] if args.size()>1 else ""
 var c=args[2] if args.size()>2 else ""
 var requirement=journey.key_for(farm,op,args)
 if requirement and not journey.available(s,requirement):return journey.blocked(s,requirement)
 var remote=op in ["place","cast"]
 if op in ["act","fish","place","cast"]:
  var x=int(a)
  var z=int(b)
  if absi(x)>Farm.LIMIT or absi(z)>Farm.LIMIT:return "超出地图范围"
  if not remote and Vector2(source.x-x,source.z-z).length()>16.2:return "请走近一些"
  var k=W.key(x,z)
  if op in ["fish","cast"]:
   if not W.water(s,x,z) or c<0 or c>2:return "请在水面垂钓"
   var now=Time.get_ticks_msec()
   if now-fish_time.get(who,-4500)<1350:return "鱼群还没游回来"
   if s.energy<2:return "体力不足，吃点东西吧"
   fish_time[who]=now
   var id=["fish","trout","koi"][int(c)]
   s.energy-=2
   var qty=renovate.catch_qty(s)
   s.catches[id]=int(s.catches.get(id,0))+qty
   s.inv[id]=int(s.inv.get(id,0))+qty
   farm.stat("fish",1,8)
   audio.sound("fish")
   if living:living.action(x,z,"fish",id)
   return "钓到"+farm.items[id].name+" ×%d！已收入背包"%qty
  if args[5]!=tile_signature(k):return "地块已变化，已同步最新状态"
  if not farm.crops.has(args[3]) or (not farm.items.has(c) and c!="seed") or args[4]<0 or args[4]>3:return "工具无效"
  if not remote and (c in farm.factory.machines or c=="fence"):
   for peer in net.peers.values()+[s.player]:
    if roundi(peer.x)==x and roundi(peer.z)==z:return "这里有人，请换一块地"
  var effect="harvest" if s.plots.get(k,{}).get("growth",0)>=1 else "plant" if s.plots.has(k) and not s.plots[k].id else "water" if s.plots.has(k) else "build" if c in farm.factory.machines else "mine" if c=="pick" else "chop" if W.feature(s,x,z) in W.TREES else "hoe"
  var item=s.plots.get(k,{}).get("id",c) if effect=="harvest" else (args[3] if effect=="plant" else c)
  var energy=s.energy
  var answer=farm.act(x,z,c,args[3],int(args[4]),remote)
  if energy!=s.energy or tile_signature(k)!=args[5]:
   if living:
    living.action(x,z,effect,item)
    world.swing=.37
   else:world.burst(x,z)
   audio.sound(effect)
  return answer
 if op in ["take","feed","turn","recipe","dismantle"]:
  if not s.machines.has(a):return "设备已被收起"
  var m=s.machines[a]
  if op=="turn":
   m.dir=(int(m.dir)+1)%4
   world.dirty(a)
   return "朝向已调整"
  if op=="take":return "已取出 %d 件物品"%farm.factory.take(m,s.inv,bool(b))
  if op=="feed":return "已放入 %d 件物品"%farm.factory.feed(m,s.inv,b,clampi(int(c),1,16))
  if op=="dismantle":return farm.act(int(m.x),int(m.z),"pick")
  if not farm.factory.recipes.has(m.id):return "此设备没有配方"
  for r in farm.factory.recipes[m.id]:
   if r.out==b or b=="auto":
    m.recipe=b
    m.progress=0.
    m.erase("current")
    return "已调整配方"
  return "没有该配方"
 if op in ["sleep","travel"] and who:return "请让房主安排全队的行程"
 match op:
  "airship":return airship.perform(self,args)
  "automata":return preload("res://src/automata.gd").claim(farm,int(a),int(b),int(c))
  "decor":return Farm.Decor.execute(farm,args)
  "garden":return Farm.Garden.execute(farm,args)
  "fauna":return Farm.Fauna.execute(farm,args)
  "social":return Farm.Social.execute(farm,args)
  "galley":return Farm.Galley.execute(farm,args)
  "routes":return Farm.Routes.execute(farm,args)
  "works":return Farm.Works.execute(farm,args)
  "neighbors":return Farm.Neighbors.execute(farm,args)
  "seasons":return Farm.Seasons.execute(farm,args)
  "cosmos":return Farm.Cosmos.execute(farm,args)
  "chronicle":return Farm.Chronicle.execute(farm,args)
  "program":return farm.program.execute(farm,args)
  "exhibit":return preload("res://src/inventions.gd").claim(farm,int(a))
  "clock":return farm.clockwork.execute(farm,args)
  "tram":return farm.tram.execute(farm,args)
  "district":return district.perform(self,args)
  "apiary":return apiary.execute(farm,args)
  "theatre":return theatre.execute(farm,args)
  "voyage":return voyage.execute(farm,args)
  "parcel":
   var reward=journey.collect(farm,int(a))
   if reward.begins_with("收到了"):audio.sound("reward")
   return reward
  "guild":return guild.perform(self,args)
  "kitchen":return kitchen.perform(self,args)
  "expedition":return expedition.perform(self,args)
  "field":return work_zone(args)
  "upgrade":return renovate.upgrade(farm,a)
  "pet":
   if not ITEM_COST.has(a) or s.planet!=0:return "动物不在这里"
   var food=ITEM_COST[a]
   if s.animals.get(a,0)==s.day:return "今天已经喂过啦"
   if s.inv.get(food,0)<1:return "缺少"+farm.items[food].name
   s.animals[a]=s.day
   s.inv[food]-=1
   var qty=renovate.gift_qty(s,a)
   s.inv[PRODUCT[a]]=s.inv.get(PRODUCT[a],0)+qty
   farm.stat("pet",1,7)
   audio.sound("reward")
   return ANIMAL_NAMES[a]+"送来了"+farm.items[PRODUCT[a]].name+" ×%d"%qty
  "trade":
   if b<=0 or b>99999:return "数量有误"
   audio.sound("sell")
   return farm.trade(a,int(b),bool(c))
  "craft":return farm.craft(a)
  "research":return farm.research()
  "eat":return farm.eat(a)
  "breed":return farm.breed(a,int(b),int(c))
  "talk":return story.talk(s,a)
  "gift":return story.gift(s,a,b)
  "claim":
   audio.sound("reward")
   return story.claim(s,a)
  "track":return story.track(s,a)
  "sleep":
   audio.sound("day")
   return farm.sleep()
  "travel":
   var answer=farm.travel(int(a))
   if int(a)==int(s.planet):
    s.erase("view")
    reset_camera()
   return answer
 return ""

func _notification(what):
 if not initialized:return
 if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
  clear_pointers()
 if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  if playing and not guest:save_now()
 elif what==NOTIFICATION_WM_CLOSE_REQUEST:
  if playing and not guest:save_now()
  get_tree().quit()
 elif what==NOTIFICATION_WM_GO_BACK_REQUEST:back()

# The scene implements these hooks, allowing the session to run in headless tests too.
func toast(_message):pass
func back():pass
func clear_pointers():pass
func ask(_message,_action):pass
func open(_page):pass
func refresh(_keep=true):pass
func close():pass
func build_screen():pass
func hud_update():pass

# Re-evaluate each bed at commit time. A missed harvest cannot turn into
# sowing on a shared field when a second farmer confirms the same area.
func zone_tiles(start:Vector2i,end:Vector2i,job,held):
 var list=[]
 var s=farm.s
 if job not in ["开垦","播种","浇水","收获"] or held not in ["hoe","seed","can","pick","axe"] and job!="收获":return list
 if (absi(end.x-start.x)>7 or absi(end.y-start.y)>7):return list
 for z in range(mini(start.y,end.y),maxi(start.y,end.y)+1):
  for x in range(mini(start.x,end.x),maxi(start.x,end.x)+1):
   if absi(x)>Farm.LIMIT or absi(z)>Farm.LIMIT:continue
   var k=W.key(x,z)
   if s.props.has(k) or s.machines.has(k) or W.protected_tile(s,x,z):continue
   var p=s.plots.get(k,{})
   if not p and job!="开垦":continue
   if job=="开垦" and (p or held!="hoe" or W.feature(s,x,z) or W.water(s,x,z) or W.terrain(s,x,z) not in ["grass","sand","path"]):continue
   if job=="收获" and (p.growth<1. or not p.id):continue
   if job=="播种" and (p.id or held in ["pick","can"]):continue
   if job=="浇水" and (not farm._needs_water(p) or p.growth>=1. or held=="pick" or (not p.id and held!="can")):continue
   list.append(Vector2i(x,z))
 return list

func work_zone(args):
 var s=farm.s
 var job=args[4]
 var held=args[5]
 var seed=args[6]
 if int(args[7])!=s.planet or not farm.crops.has(seed) or not (farm.items.has(held) or held=="seed"):return "工具或地图已变化"
 var work=zone_tiles(Vector2i(args[0],args[1]),Vector2i(args[2],args[3]),job,held)
 if not work:return "没有符合条件的地块"
 var count=0
 for cell in work:
  if s.energy<1:break
  if job=="播种" and s.inv.get("seed_"+seed,0)<1 and s.strains[seed].is_empty() and Farm.Garden.chosen(s,seed)<0:break
  var before=s.energy
  var item=s.plots.get(W.key(cell.x,cell.y),{}).get("id",held) if job=="收获" else seed
  farm.act(cell.x,cell.y,held,seed)
  if before>s.energy:
   count+=1
   if count<=12:
    if living:living.action(cell.x,cell.y,{"开垦":"hoe","收获":"harvest","播种":"plant","浇水":"water"}[job],item)
    else:world.burst(cell.x,cell.y)
 if count==0:return "体力不足，请先休息" if s.energy<1 else "请先补充种子"
 audio.sound({"开垦":"hoe","收获":"harvest","播种":"plant","浇水":"water"}[job])
 return "%s完成  ·  %d 格"%[job,count]+("  ·  余下 %d 格"%(work.size()-count) if work.size()>count else "")
func has_prompt():return false
