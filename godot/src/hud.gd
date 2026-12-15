extends "res://src/frontend.gd"
## The HUD owns visuals and hit targets. Pointer capture and gesture arbitration
## live in the input controller, so every thumb follows the same path.
const Ornament=preload("res://src/hud_art.gd")
const KEYS=["1","2","3","4","5","6","7","8"]
const DIRECTION=["南","东","北","西"]
const SHORTCUT={"works":"X","bench":"K","district":"N","rail":"Y","inventions":"P","bag":"I","market":"M","craft":"T","map":"G","help":"H","book":"J","settings":"Esc","breed":"B"}
const NAV_TITLE={"works":"建造","bench":"机械","more":"总览","guild":"商会","kitchen":"餐厅","expedition":"考察","bag":"背包","craft":"制作","market":"集市","friends":"伙伴","book":"手记","map":"地图","online":"联机","settings":"设置","room":"房间"}
const INK="203f43"
const PAPER="fff5d9"
const PALE="fffbe9"
const GLASS="153638e8"
const STICK_AT=Vector2(60,-253)
const STICK_SIZE=188.
const KNOB_SIZE=84.
const KNOB_TRAVEL=58.
const ACTION_ICON={
 "收获":"wheat","播种":"seed","浇水":"can","开垦":"hoe","砍伐":"axe","挖掘":"pick","采矿":"pick",
 "回收":"pick","钓鱼":"fish","放置":"craft","交谈":"friends","喂食":"friends","集市":"market",
 "手记":"book","制作":"craft","农舍":"home","管理":"settings","查看":"hand","指南":"book"}

var board=preload("res://src/survey.gd").new()
var focus_delay=0.
var _icons={}
var _springs={}
var _pressed={}
var hud_targets={}
var _hud_callbacks={}
var _plates={}
var _label_side
var _icon_side

func _art(parent,id):
 var node=Ornament.new(id)
 parent.add_child(node)
 ui.anchor(node,0,0,1,1)
 return node

func _button(parent,id:String,callback:Callable):
 var b=Button.new()
 b.focus_mode=Control.FOCUS_NONE
 b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 var empty=StyleBoxEmpty.new()
 for k in ["normal","hover","pressed","focus","disabled"]:
  b.add_theme_stylebox_override(k,empty)
 if not touch and id in PAGES:b.set_meta("tip",PAGES[id][1]+"   "+SHORTCUT.get(id,""))
 hud_targets[id]=b
 _hud_callbacks[id]=callback
 b.pressed.connect(callback,CONNECT_DEFERRED if ui.defer_buttons else 0)
 b.button_down.connect(hud_press.bind(id,true))
 b.button_up.connect(hud_press.bind(id,false))
 parent.add_child(b)
 return b

func _framed(button,normal,down):
 button.add_theme_stylebox_override("normal",normal)
 button.add_theme_stylebox_override("hover",normal)
 button.add_theme_stylebox_override("pressed",down)

func _icon(parent,id,size,x,y):
 var node=ui.sprite(parent,id,size)
 ui.anchor(node,.5,.5,.5,.5,x-size*.5,y-size*.5,x+size*.5,y+size*.5)
 return node

func _badge(parent,id,size,x,y):
 var node=_icon(parent,id,size,x,y)
 node.texture=_badges.get_badge(id,ui)
 node.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 return node

func _center(parent,text,size,col,y,height):
 var l=ui.center(ui.label(parent,text,size,col))
 l.clip_text=true
 ui.anchor(l,0,.5,1,.5,0,y-height*.5,0,y+height*.5)
 return l

func _clock():
 var clock=_button(base,"home",open.bind("home"))
 ui.anchor(clock,0,0,0,0,20,18,334,109)
 var paper=Panel.new()
 paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
 clock.add_child(paper)
 paper.add_theme_stylebox_override("panel",ui.frame(PAPER,INK,23,2,3,0))
 ui.anchor(paper,0,0,1,1,26,2,0,-1)
 hud.dial=_art(clock,"clock")
 hud.sky=_badge(clock,"sun",47,0,0)
 ui.anchor(hud.sky,0,0,0,0,22,22,69,69)
 hud.day=ui.label(clock,"",22,INK)
 ui.anchor(hud.day,0,0,0,0,105,6,203,42)
 hud.time=ui.label(clock,"",24,"1d6e65")
 hud.time.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 ui.anchor(hud.time,0,0,0,0,202,6,295,42)
 _badge(clock,"energy",26,-47,16)
 var meter=ProgressBar.new()
 meter.show_percentage=false
 meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
 clock.add_child(meter)
 ui.anchor(meter,0,0,0,0,120,54,173,70)
 meter.add_theme_stylebox_override("background",ui.frame("345357",INK,8,0,0,0))
 meter.add_theme_stylebox_override("fill",ui.frame("63c896","21625b",8,2,0,0))
 hud.power=meter
 hud.num=ui.label(clock,"",16,INK)
 ui.anchor(hud.num,0,0,0,0,178,45,213,76)
 _badge(clock,"coin",26,69,16)
 hud.money=ui.label(clock,"",18,"894724")
 ui.anchor(hud.money,0,0,0,0,242,43,309,78)

func _quest():
 var next=_button(base,"journey",open.bind("journey"))
 ui.anchor(next,0,0,0,0,24,208,334,271)
 _framed(next,ui.frame("fff3ddeb",INK,18,2,3,0),ui.frame("ffdfa4",INK,18,2,1,0))
 hud.road_icon=_badge(next,"map",33,0,0)
 ui.anchor(hud.road_icon,0,.5,0,.5,13,-17,47,17)
 hud.road=ui.label(next,"",18,"2c4c45")
 ui.anchor(hud.road,0,0,1,0,57,0,-7,48)
 hud.road.clip_text=true
 var track=ProgressBar.new()
 track.show_percentage=false
 track.add_theme_stylebox_override("background",ui.frame("cfb793","bd9661",4,0,0,0))
 track.add_theme_stylebox_override("fill",ui.frame("359779","1e826b",4,0,0,0))
 next.add_child(track)
 track.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ui.anchor(track,0,0,1,0,60,44,-21,51)
 hud.road_track=track
 var q=_button(base,"quest",open.bind("book"))
 ui.anchor(q,0,0,0,0,24,122,334,196)
 _framed(q,ui.frame(GLASS,INK,18,1,2,0),ui.frame("356f62",INK,18,1,1,0))
 _art(q,"quest")
 hud.badge=_badge(q,"book",32,0,0)
 ui.anchor(hud.badge,0,.5,0,.5,16,-16,48,16)
 hud.task=ui.label(q,"",20,"ffdb80")
 ui.anchor(hud.task,0,0,1,0,63,4,-28,37)
 hud.progress=ui.label(q,"",17,PALE)
 ui.anchor(hud.progress,0,0,1,0,63,34,-28,64)
 for l in [hud.task,hud.progress]:
  l.clip_text=true
  l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS

func _navigation():
 var order=["bag","works","bench","more","book","friends","map","room" if net.room else "online","settings"]
 if world.survey:order=["bag","works","bench","craft","market","book","map","more"]
 for id in order.duplicate():
  if not journey.available(farm.s,id):order.erase(id)
 for i in order.size():
  var id=order[i]
  var spacing=mini(82,int((base.size.x-365.)/order.size()))
  var left=-102-(order.size()-1-i)*spacing
  var b=_button(base,id,open.bind(id))
  ui.anchor(b,1,0,1,0,left,12,left+spacing-1,104)
  _plates[id]=_art(b,"nav")
  ui.anchor(_plates[id],.5,0,.5,0,-31,1,31,63)
  _icons[id]=_badge(b,id,36,0,-14)
  outline(_center(b,NAV_TITLE[id],18,PALE,29,33),6,INK)

func _slot_lane():
 # Width follows the safe area, without pushing the outermost slots into
 # either thumb cluster. A fixed upper bound keeps the tools close on tablets.
 var bar=Panel.new()
 bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
 base.add_child(bar)
 bar.add_theme_stylebox_override("panel",ui.frame("173d41e8",INK,23,2,3,7))
 var fit=func():
  var slots=8 if journey.available(farm.s,"machine") else 6
  var w=clampf(base.size.x-594,464,slots*88)
  ui.anchor(bar,.5,1,.5,1,-w/2,-116,w/2,-18)
 base.resized.connect(fit)
 bar.tree_exiting.connect(func():base.resized.disconnect(fit),CONNECT_ONE_SHOT)
 fit.call()
 var keys=ui.h(bar,5)
 keys.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ui.anchor(keys,0,0,1,1,8,7,-8,-9)
 for i in hotbar.size():
  var b=ui.fill(_button(keys,"slot"+str(i),switch_slot.bind(i)))
  if i>=6 and not journey.available(farm.s,"machine"):b.hide()
  var active=_art(b,"active")
  var picture=_icon(b,hotbar[i],50,0,-1)
  _icons["slot"+str(i)]=picture
  if not touch:
   var key=ui.label(b,KEYS[i],15,"785134")
   ui.anchor(key,0,0,0,0,6,0,23,21)
  var count=outline(ui.label(b,"",18,PALE),5,INK)
  count.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
  ui.anchor(count,0,1,1,1,0,-31,-6,-4)
  key_buttons.append([b,picture,count,active])
 var tag=_button(base,"tool",_tool_action)
 ui.anchor(tag,.5,1,.5,1,-122,-171,122,-118)
 _framed(tag,ui.frame(GLASS,INK,20,1,2,0),ui.frame("286862",INK,19,1,1,0))
 hud.tool=_center(tag,"",18,PALE,-1,34)

func _tool_action():
 if tool in farm.factory.machines:rotate_machine()
 else:open("seeds" if tool=="seed" else "bag")

func _round_button(id,center:Vector2,width:float,callback):
 var b=_button(base,id,callback)
 var r=width*.5
 ui.anchor(b,1,1,1,1,center.x-r,center.y-r,center.x+r,center.y+r)
 _plates[id]=_art(b,id)
 return b

func _touch_controls():
 hud.action=_round_button("action",Vector2(-103,-131),138,interact)
 hud.action_icon=_badge(hud.action,"hand",44,0,-16)
 _icons.action=hud.action_icon
 hud.action_label=_center(hud.action,"行动",22,"593622",21,36)
 hud.jump=_round_button("jump",Vector2(-238,-86),102,jump)
 _center(hud.jump,"跳跃",18,PALE,12,31)
 var eye=_round_button("view",Vector2(-75,-266),82,cycle_view)
 _center(eye,"视角",16,PALE,13,26)
 hud.side=_round_button("side",Vector2(-220,-205),82,side_action)
 _icon_side=_badge(hud.side,"book",25,0,-10)
 _label_side=_center(hud.side,"指南",16,PALE,13,26)
 stick_base=_art(base,"stick")
 ui.anchor(stick_base,0,1,0,1,STICK_AT.x,STICK_AT.y,STICK_AT.x+STICK_SIZE,STICK_AT.y+STICK_SIZE)
 stick_tip=_art(stick_base,"knob")
 ui.anchor(stick_tip,0,0,0,0,52,52,136,136)

func _desk_controls():
 var control=ui.h(base,7)
 control.alignment=BoxContainer.ALIGNMENT_END
 ui.anchor(control,1,1,1,1,-294,-82,-24,-22)
 ui.btn(control,"视角 V",cycle_view,"map","glass",115,60)
 hud.side=ui.btn(control,"指南",side_action,"book","glass",133,60)
 var hints=ui.panel(base,ui.frame(GLASS,INK,14,1,2,13))
 ui.anchor(hints,0,1,0,1,22,-94,290,-22)
 var lines=ui.v(hints,0)
 hud.hint=ui.label(lines,"",17,"ffdf92")
 hud.sub=ui.label(lines,"",16,"fff3cf")

func build_hud():
 hud_targets.clear()
 _hud_callbacks.clear()
 _plates.clear()
 _icons.clear()
 _springs.clear()
 _pressed.clear()
 _clock()
 _quest()
 _navigation()
 _slot_lane()
 if world.survey:_survey_controls()
 elif touch:_touch_controls()
 else:_desk_controls()
 coach.build(self)
 hud_update()

func hud_touch_at(pos:Vector2)->String:
 if not playing or not base.visible or page:return ""
 for id in hud_targets:
  var b=hud_targets[id]
  if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled:continue
  var rect=b.get_global_rect()
  # Do not let any point between two tools fall through to the world.
  if id.begins_with("slot"):
   rect=rect.grow_individual(8. if id=="slot0" else 2.,7.,8. if id=="slot7" else 3.,9.)
  elif id in NAV_TITLE:rect=rect.grow_side(SIDE_RIGHT,1.)
  if rect.has_point(pos):return id
 return ""

func hud_press(id:String,down:bool):
 var b=hud_targets.get(id)
 if not is_instance_valid(b) or _pressed.get(id,false)==down:return
 _pressed[id]=down
 if _plates.has(id):_plates[id].press(down)
 b.modulate=Color("ffefcc") if down else Color.WHITE
 if _icons.has(id):
  var icon=_icons[id]
  if _springs.has(id):_springs[id].kill()
  icon.pivot_offset=icon.size*.5
  if down:
   icon.scale=Vector2.ONE*.86
  else:
   var spring=icon.create_tween()
   spring.tween_property(icon,"scale",Vector2.ONE,.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
   _springs[id]=spring

func hud_trigger(id:String):
 if not playing or page or not base.visible or confirm.get_child_count():return
 var b=hud_targets.get(id)
 if is_instance_valid(b) and not b.disabled:_hud_callbacks[id].call()

func hud_action_hint(text:String):
 var l=hud.get("action_label")
 if not is_instance_valid(l):return
 if text.is_empty():text="行动"
 if l.text!=text:
  l.text=text
  var image_id=ACTION_ICON.get(text,"hand")
  hud.action_icon.texture=_badges.get_badge(image_id,ui)
  hud.action_icon.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if _badges.ART.has(image_id) else CanvasItem.TEXTURE_FILTER_NEAREST

func stick_draw(center_global:Vector2,axis:Vector2,active:bool):
 if not is_instance_valid(stick_tip):return
 var dir=axis.limit_length() if active else Vector2.ZERO
 if active:stick_base.position=base.get_global_transform().affine_inverse()*center_global-Vector2.ONE*STICK_SIZE*.5
 else:stick_base.position=STICK_AT+Vector2(0,base.size.y)
 stick_base.steer(dir,active)
 stick_tip.steer(dir,active)
 stick_tip.position=Vector2.ONE*(STICK_SIZE-KNOB_SIZE)*.5+dir*KNOB_TRAVEL

func _coins(n:float)->String:
 if n<100000:return str(int(n))
 if n<1000000:return "%.1f万"%(n/10000.)
 if n<100000000:return "%d万"%int(n/10000.)
 return "%.1f亿"%(n/100000000.)

func hud_update():
 if not playing or hud.is_empty():return
 # A new farm can switch mode while the previous HUD is being torn down.
 if world.survey!=hud.has("area_label"):return
 var s=farm.s
 var sky=farm.weather()
 hud.sky.texture=_badges.get_badge("moon" if farm.daylight()<.12 else ("cloud" if sky=="snow" else sky),ui)
 hud.day.text="%s  %d 日"%[farm.seasons[farm.season()],int(s.day-1)%7+1]
 hud.time.text="%02d:%02d"%[int(s.hour),int(s.hour*60)%60]
 hud.money.text=_coins(s.money)
 hud.dial.dial(fposmod(s.hour,24.)/24.)
 hud.power.value=s.energy
 hud.num.text=str(int(s.energy))
 var lv=journey.stage(s)
 var parcel=journey.first_parcel(s)
 var full=lv==journey.STEPS.size()
 if full:
  hud.road.text="田园旅程  ·  全境开放" if parcel<0 else "田园旅程  ·  有礼物可领"
  hud.road_track.value=100
 else:
  var row=journey.STEPS[lv]
  hud.road.text="%s  ·  %s"%[row[0],journey.summary(s)]
  hud.road_track.value=100.*mini(int(s.stats.get(row[1],0)),row[2])/row[2]
 hud.road_icon.texture=ui.texture("chest" if parcel>=0 else ("trophy" if full else "map"))
 var task=story.focus(s)
 hud.task.text=("可领取  ·  " if task.get("ready",false) else "")+task.get("title","山谷漫游")
 hud.progress.text=task.get("progress","今日的风吹向何处？")
 hud.badge.texture=_badges.get_badge("trophy" if task.get("ready",false) else "book",ui)
 var turn=tool in farm.factory.machines
 if world.survey:
  hud.area_label.text="退出" if board.boxing else "框选"
  hud.tilt_label.text="斜视" if world.survey_pitch>1. else "俯视"
  hud.rotate_label.text="转向" if turn else "旋转"
 elif hud.has("action"):
  _label_side.text="转向" if turn else "指南"
  _icon_side.texture=_badges.get_badge("settings" if turn else "book",ui)
 else:
  hud.side.text="转向 R" if turn else "指南 H"
  hud.side.icon=ui.texture("gear" if turn else "book")
 var held="seed_"+s.seed if tool=="seed" else tool
 var line=Farm.Garden.chosen(s,s.seed)
 var caption=farm.items[held].name
 if tool=="seed" and line>=0:caption=Farm.Garden.Catalog.NAMES[s.seed][line]
 if tool in farm.factory.machines:caption+="  ·  朝"+DIRECTION[int(s.dir)]
 elif tool=="seed":caption+="  ·  再点换种"
 else:caption+="   ·   Lv.%d"%s.level
 hud.tool.text=caption
 for i in hotbar.size():
  var b=key_buttons[i][0]
  var id=hotbar[i] if i!=2 else "seed_"+s.seed
  var is_on=selected==i
  if not b.has_meta("active") or b.get_meta("active")!=is_on:
   b.set_meta("active",is_on)
   _framed(b,ui.frame("ffc255" if is_on else "fff3d4f5",PALE if is_on else "c79558",16,3 if is_on else 1,3,0),ui.frame("ffce64",PALE,16,2,1,0))
   key_buttons[i][3].state(is_on)
  key_buttons[i][1].texture=ui.texture(id)
  key_buttons[i][2].text=str(int(s.inv.get(id,0))) if i in [2,5,6,7] else ""
  if i==2 and line>=0:key_buttons[i][2].text=str(int(Farm.Garden.entry(s,s.seed,line).get("seeds",0)))
  b.set_meta("tip", farm.items[id].name if not touch else "")
 if world.survey:
  hud.tool.text=("划出矩形  ·  最多 8 × 8" if board.boxing else (caption if tool=="seed" or turn else farm.items[held].name+"  ·  "+["耕作","浇水","","挖掘","伐木","铺地","运输","建造"][selected]))
 if hud.has("hint"):
  hud.hint.text="WASD 移动   ·   拖动转视角"
  hud.sub.text="点击地块  /  F 行动  ·  空格跳跃"
  var t=world.focus
  if t:
   var plot=s.plots.get(t.k,{})
   if plot:
    hud.hint.text=farm.crops[plot.id].name+"   ·   "+("已成熟" if plot.growth>=1 else "%d%%"%int(plot.growth*100)) if plot.id else "已开垦  ·  点击播种"
    hud.sub.text="点击收获" if plot.growth>=1 else ("土壤湿润" if plot.wet>0 else "浇水可以加速生长")
   elif s.machines.has(t.k):
    var m=s.machines[t.k]
    hud.hint.text=farm.items[m.id].name+"  ·  "+m.status
    hud.sub.text="矿镐回收  /  其他工具管理"
   elif W.water(s,t.x,t.z):hud.hint.text="河湾  ·  点击垂钓"
   elif str(t.who).begins_with("fair_"):hud.hint.text="交谈  ·  "+Farm.Social.CAST[int(str(t.who).trim_prefix("fair_"))].name
   elif t.who:hud.hint.text="点击互动  ·  "+ANIMAL_NAMES.get(t.who,Story.PEOPLE.get(t.who,{}).get("name","伙伴"))
 if is_instance_valid(wallet) and page:wallet.text=str(int(s.money))

func equip(id):
 if (id in farm.factory.machines or id=="fence") and not journey.available(farm.s,"machine"):
  open("machine")
  return
 if id.begins_with("seed_"):
  farm.s.seed=id.substr(5)
  id="seed"
 if id not in hotbar:hotbar[7]=id
 selected=hotbar.find(id)
 tool=id
 if coach.active:coach.check(self)
 audio.sound("click")
 if page:close()
 hud_update()

func switch_slot(i):
 if i==selected and i==2:open("seeds")
 else:equip(hotbar[i])

func side_action():
 if tool in farm.factory.machines:rotate_machine()
 else:open("help")

func rotate_machine():
 farm.s.dir=(int(farm.s.dir)+1)%4
 hud_update()
 toast("放置朝向   ·   "+DIRECTION[farm.s.dir])

func cycle_view():
 if world.survey:
  world.survey_pitch=.77 if world.survey_pitch>1. else 1.38
  world.camera_move()
  hud_update()
  return
 world.mode=(world.mode+1)%3
 world.pitch=.32 if world.mode==1 else .166
 world.focus={}
 toast(["跟随视角","第一人称","俯瞰视角"][world.mode])

func jump():jump_request=true
func interact():pass

func _survey_controls():
 for i in 3:
  var id=["guild","kitchen","expedition"][i]
  if not journey.available(farm.s,id):continue
  var b=_button(base,id,open.bind(id))
  var y=(i-1)*89
  ui.anchor(b,1,.5,1,.5,-146,y-35,-15,y+35)
  var tint=["ffdb83","fff3d4","b8ecd1"][i]
  _framed(b,ui.frame(tint,INK,28,3,4,0),ui.frame("ffc061",INK,28,3,1,0))
  _icons[id]=_badge(b,id,45,-34,-1)
  var label=_center(b,NAV_TITLE[id],22,INK,-1,34)
  ui.anchor(label,0,0,1,1,42,0,0,0)
 for i in 3:
  var id=["locate","rotate","tilt"][i]
  var b=_button(base,id,[home_view,rotate_view,cycle_view][i])
  var left=15+i*82
  ui.anchor(b,0,1,0,1,left,-118,left+82,-16)
  _plates[id]=_art(b,"nav")
  ui.anchor(_plates[id],.5,0,.5,0,-33,0,33,66)
  _icons[id]=_badge(b,id,39,0,-18)
  var l=outline(_center(b,["归位","旋转","俯视"][i],18,PALE,31,34),6,INK)
  if i==1:hud.rotate_label=l
  if i==2:hud.tilt_label=l
 var area=_button(base,"area",switch_area)
 ui.anchor(area,1,1,1,1,-137,-142,-18,-23)
 _plates.area=_art(area,"action")
 _icons.area=_badge(area,"area",53,0,-16)
 hud.area_label=_center(area,"框选",21,"603713",22,33)
 var opt=_button(base,"settings",open.bind("settings"))
 ui.anchor(opt,1,1,1,1,-242,-111,-155,-24)
 _plates.settings=_art(opt,"nav")
 _icons.settings=_badge(opt,"settings",43,0,0)

func home_view():
 clear_pointers()
 world.survey_yaw=.64
 world.survey_pitch=.77
 world.survey_size=20.
 world.pan_to(Vector2(0,-1) if farm.s.planet==0 else Vector2.ZERO)
 world.stream(false,true)
 hud_update()
 audio.sound("click")

func rotate_view():
 if tool in farm.factory.machines:
  rotate_machine()
  return
 world.survey_yaw=wrapf(world.survey_yaw+PI*.5,-PI,PI)
 world.camera_move()
 audio.sound("click")

func switch_area():
 board.boxing=not board.boxing
 board.selection={}
 board.cells.clear()
 if board.boxing and tool not in ["hoe","seed","can"]:equip("hoe")
 hud_update()
 audio.sound("click")
