extends "res://src/frontend.gd"

const KEYS=["1","2","3","4","5","6","7","8"]
const DIRECTION=["南","东","北","西"]
const SHORTCUT={"bag":"I","market":"M","craft":"T","map":"G","help":"H","book":"J","settings":"Esc","breed":"B"}

var focus_delay=0.

func build_hud():
 var clock=ui.panel(base,ui.frame("ffe6aafc","663e27",14,3,5,11))
 ui.anchor(clock,0,0,0,0,22,18,290,124)
 clock.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 clock.gui_input.connect(func(e):
  if pressed(e):open("home"))
 var col=ui.v(clock,3)
 var top=ui.h(col,8)
 hud.sky=ui.sprite(top,"sun",40)
 hud.day=ui.label(top,"",21)
 ui.space(top)
 hud.time=ui.label(top,"",23,"365c50")
 var lower=ui.h(col,4)
 ui.sprite(lower,"energy",27)
 var meter=ProgressBar.new()
 meter.show_percentage=false
 lower.add_child(meter)
 meter.custom_minimum_size=Vector2(92,19)
 meter.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 meter.add_theme_stylebox_override("background",ui.frame("6b4636","6b4636",6,0,0,0))
 meter.add_theme_stylebox_override("fill",ui.frame("76c853","387545",6,2,0,0))
 hud.power=meter
 hud.num=ui.label(lower,"",16,"477144")
 ui.space(lower)
 ui.sprite(lower,"coin",27)
 hud.money=ui.label(lower,"",19)
 var list=ui.h(base,6)
 list.alignment=BoxContainer.ALIGNMENT_END
 ui.anchor(list,1,0,1,0,-938,17,-22,97)
 for id in ["bag","craft","market","book","friends","map","room" if net.room else "online","settings"]:
  var ico=PAGES[id][0] if id!="online" else "cloud"
  var name_hint={"bag":"背包","craft":"制作","market":"集市","friends":"伙伴","book":"手记","map":"地图","online":"联机","settings":"设置","room":"房间"}[id]
  var b=ui.btn(list,"",open.bind(id),"","cream" if id not in ["online","room","settings"] else "green",76 if touch else 70,80)
  var icon=ui.sprite(b,ico,40)
  ui.anchor(icon,.5,0,.5,0,-21,6,21,48)
  var l=ui.center(ui.label(b,name_hint,17,"59351f" if id not in ["online","room","settings"] else "fff9d2"))
  ui.anchor(l,0,0,1,0,0,46,0,73)
  if not touch:b.set_meta("tip", PAGES[id][1]+"   "+SHORTCUT.get(id,""))
 var quest=ui.btn(base,"",open.bind("book"),"","glass",299,80)
 ui.anchor(quest,0,0,0,0,22,133,321,213)
 hud.badge=ui.sprite(quest,"book",32)
 ui.anchor(hud.badge,0,0,0,0,11,8,43,40)
 hud.task=ui.label(quest,"",19,"ffdb80")
 ui.anchor(hud.task,0,0,1,0,51,8,-12,37)
 hud.progress=ui.label(quest,"",16,"fdf0d6")
 ui.anchor(hud.progress,0,0,1,0,14,40,-12,68)
 for item in [hud.task,hud.progress]:
  item.clip_text=true
  item.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 var panel=ui.panel(base,ui.frame("5a372bf6","382723",15,3,5,9))
 ui.anchor(panel,.5,1,.5,1,-335,-119,335,-20)
 var keys=ui.h(panel,5)
 for i in hotbar.size():
  var b=ui.fill(ui.btn(keys,"",switch_slot.bind(i),"","plain",75,79))
  var picture=ui.sprite(b,hotbar[i],51)
  ui.anchor(picture,.5,.5,.5,.5,-25,-27,26,24)
  if not touch:
   var key=ui.label(b,KEYS[i],15,"815334")
   ui.anchor(key,0,0,0,0,6,0,23,21)
  var count=outline(ui.label(b,"",16,"fff7d9"),5)
  count.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
  ui.anchor(count,0,1,1,1,0,-32,-7,-5)
  key_buttons.append([b,picture,count])
 var badge=ui.panel(base,ui.frame("253638ec","172929",10,2,1,12))
 ui.anchor(badge,.5,1,.5,1,-137,-165,137,-122)
 hud.tool=ui.center(ui.label(badge,"",17,"fff0bf"))
 badge.gui_input.connect(func(e):
  if pressed(e):
   if tool in farm.factory.machines:rotate_machine()
   else:open("seeds" if tool=="seed" else "bag"))
 var control=ui.h(base,7)
 control.alignment=BoxContainer.ALIGNMENT_END
 ui.anchor(control,1,1,1,1,-294,-82,-24,-22)
 ui.btn(control,"视角" if touch else "视角 V",cycle_view,"map","glass",115,60)
 hud.side=ui.btn(control,"指南",side_action,"book","glass",133,60)
 if touch:
  hud.jump=ui.btn(base,"跳跃",jump,"","green",90,78)
  ui.anchor(hud.jump,1,1,1,1,-245,-179,-155,-101)
  hud.action=ui.btn(base,"行动",interact,"hand","gold",125,100)
  ui.anchor(hud.action,1,1,1,1,-145,-213,-20,-113)
  stick_base=Panel.new()
  stick_base.add_theme_stylebox_override("panel",ui.frame("18333280","fff4c5c9",90,4,0,0))
  stick_base.mouse_filter=Control.MOUSE_FILTER_STOP
  base.add_child(stick_base)
  ui.anchor(stick_base,0,1,0,1,55,-235,235,-55)
  stick_tip=Panel.new()
  stick_tip.mouse_filter=Control.MOUSE_FILTER_IGNORE
  stick_tip.add_theme_stylebox_override("panel",ui.frame("ffecadcf","61412ac7",44,3,3,0))
  stick_base.add_child(stick_tip)
  ui.anchor(stick_tip,0,0,0,0,46,46,134,134)
  stick_base.gui_input.connect(joystick)
 else:
  var hints=ui.panel(base,ui.frame("213536df","192a2b",10,2,1,13))
  ui.anchor(hints,0,1,0,1,22,-94,290,-22)
  var lines=ui.v(hints,0)
  hud.hint=ui.label(lines,"",17,"ffdf92")
  hud.sub=ui.label(lines,"",16,"fff3cf")
 hud_update()

func pressed(e):
 return e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed

func hud_update():
 if not playing or hud.is_empty():return
 var s=farm.s
 var sky=farm.weather()
 hud.sky.texture=ui.texture("moon" if farm.daylight()<.12 else ("cloud" if sky=="snow" else sky))
 hud.day.text="%s  %d 日"%[farm.seasons[farm.season()],int(s.day-1)%7+1]
 hud.time.text="%02d:%02d"%[int(s.hour),int(s.hour*60)%60]
 hud.money.text=str(int(s.money)) if s.money<100000 else "%.1f万"%(s.money/10000.)
 hud.power.value=s.energy
 hud.num.text=str(int(s.energy))
 var task=story.focus(s)
 hud.task.text=("可领取  ·  " if task.get("ready",false) else "")+task.get("title","山谷漫游")
 hud.progress.text=task.get("progress","今日的风吹向何处？")
 hud.badge.texture=ui.texture("trophy" if task.get("ready",false) else "book")
 hud.side.text=("转向" if touch else "转向 R") if tool in farm.factory.machines else ("指南" if touch else "指南 H")
 hud.side.icon=ui.texture("gear" if tool in farm.factory.machines else "book")
 var held="seed_"+s.seed if tool=="seed" else tool
 var caption=farm.items[held].name
 if tool in farm.factory.machines:caption+="  ·  朝"+DIRECTION[int(s.dir)]
 elif tool=="seed":caption+="  ·  再点换种"
 else:caption+="   ·   Lv.%d"%s.level
 hud.tool.text=caption
 for i in hotbar.size():
  var b=key_buttons[i][0]
  var id=hotbar[i] if i!=2 else "seed_"+s.seed
  var is_on=selected==i
  b.add_theme_stylebox_override("normal",ui.frame("ffbe43" if is_on else "ffecbd","fff8cf" if is_on else "aa6639",9,4 if is_on else 2,4,6))
  key_buttons[i][1].texture=ui.texture(id)
  key_buttons[i][2].text=str(int(s.inv.get(id,0))) if i in [2,5,6,7] else ""
  b.set_meta("tip", farm.items[id].name if not touch else "")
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
   elif t.who:hud.hint.text="点击互动  ·  "+ANIMAL_NAMES.get(t.who,Story.PEOPLE.get(t.who,{}).get("name","伙伴"))
 if is_instance_valid(wallet) and page:wallet.text=str(int(s.money))

func equip(id):
 if id.begins_with("seed_"):
  farm.s.seed=id.substr(5)
  id="seed"
 if id not in hotbar:hotbar[7]=id
 selected=hotbar.find(id)
 tool=id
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
 world.mode=(world.mode+1)%3
 world.pitch=.32 if world.mode==1 else .166
 world.focus={}
 toast(["跟随视角","第一人称","俯瞰视角"][world.mode])

func jump():jump_request=true
func interact():pass
func joystick(_e):pass
