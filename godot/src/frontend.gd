extends "res://src/session.gd"
## Screen stack. Main menus never own simulation state.
var medium=preload("res://src/medium.gd").new()
var dial=preload("res://src/easel.gd").new()
const PAGES={
 "studio":["map","四季画会"],"album":["book","本机画册"],"media":["leaf","画风试色册"],"carillon":["gear","风车乐坊"],
 "school":["book","星穗学堂"],
 "registry":["book","万象图鉴"],
 "routes":["map","十二奇境"],
 "galley":["stew","百味食谱"],
 "social":["heart","百家灯会"],
 "garden":["seed","万种苗圃"],
 "fauna":["koi","万灵牧场"],
 "decor":["leaf","花园营造"],
 "works":["hammer","大地机械"],"neighbors":["heart","河谷邻里"],"seasons":["wheat","四季农事"],
 "cosmos":["rocket","星际聚落"],"program":["flask","发条谱"],"chronicle":["trophy","山谷共建"],
 "airship":["rocket","云梭船坞"],
 "bench":["gear","机械工坊"],"district":["map","河畔小镇"],"inventions":["book","发明图鉴"],"rail":["iron","田间轨道"],
 "journey":["map","田园旅程"],"apiary":["leaf","花房与蜂场"],"voyage":["rocket","星海航运"],"theatre":["heart","山谷剧场"],
 "guild":["coin","星穗商会"],"kitchen":["stew","风车餐厅"],"expedition":["map","野外考察"],"more":["home","农庄总览"],
 "renovate":["hammer","农庄升级"],"almanac":["leaf","农事年鉴"],
 "new":["home","新的农庄"],"saves":["chest","存档管理"],"online":["map","联机大厅"],
 "cloud":["cloud","云存档"],"room":["leaf","共建房间"],"mods":["flask","模组工坊"],
 "settings":["gear","游戏设置"],"bag":["bag","随身背包"],"craft":["hammer","制作工坊"],
 "market":["cart","河畔集市"],"tech":["flask","科技研究"],"machine":["factory","设备管理"],
 "seeds":["seed","种子袋"],"breed":["leaf","育种温室"],"friends":["heart","谷中伙伴"],
 "book":["book","农庄手记"],"home":["home","农舍"],"animal":["milk","牧场伙伴"],
 "fish":["fish","河湾垂钓"],"map":["map","探索星图"],"help":["book","谷中指南"]}
const LOOK_NAMES=["麦穗金","松针绿","莓果红","鸢尾紫","海盐蓝"]
const Fit=preload("res://src/screen_fit.gd")
const Binding=preload("res://src/binding.gd")
var safe_area=Rect2()
var coach=preload("res://src/coach.gd").new()
var cover=preload("res://src/frontispiece.gd").new()
var title_shade=TextureRect.new()
var layer=CanvasLayer.new()
var base=Control.new()
var modal=Control.new()
var confirm=Control.new()
var notices=Control.new()
var panels={}
var scroll
var body
var wallet
var result
var toast_t=0.
var hint_box
var hint_label
var tip_target=0
var tip_wait=0.
var toast_box
var toast_label
var toast_icon
var choice=Callable()
var draft=""
var hud={}
var key_buttons=[]
var _badges=preload("res://src/hud_icons.gd").new()
var touch=false
var stick_axis=Vector2.ZERO
var stick_id=-1
var stick_base
var stick_tip
var jump_request=false
var drag=false
var moved=false
var hit_point=Vector2.ZERO

func interface():
 add_child(layer)
 layer.add_child(cover)
 Fit.cover(cover)
 layer.add_child(title_shade)
 title_shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
 title_shade.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 Fit.cover(title_shade)
 for node in [base,modal,confirm,notices]:
  layer.add_child(node)
  node.mouse_filter=Control.MOUSE_FILTER_IGNORE
  ui.anchor(node,0,0,1,1)
 for names in [["workshop","bag","craft","market","tech","machine","seeds","breed"],["journal","book","friends"],["lobby","online","room","cloud"],["saves","saves"],["mod_menu","mods"],["outdoors","fish","home","animal","map"],["guide","help"],["almanac","almanac"]]:
  var module=names[0]
  for id in names.slice(1):panels[id]=module
 panels.registry=preload("res://src/registry.gd").new()
 panels.studio=preload("res://src/studio.gd").new()
 panels.carillon="carillon"
 panels.media=dial
 panels.album=dial
 panels.school=coach
 panels.journey=journey
 panels.apiary=apiary
 panels.theatre=theatre
 panels.voyage=voyage
 ui.reduced=settings.reduced
 panels.renovate=renovate
 panels.airship=airship
 panels.district=district
 panels.chronicle=Farm.Chronicle.new()
 panels.cosmos=cosmos
 panels.neighbors=neighbors
 panels.seasons=agronomy
 panels.program=preload("res://src/program_desk.gd").new()
 panels.inventions=preload("res://src/inventions.gd").new()
 panels.fauna=Farm.Fauna.new()
 panels.garden=Farm.Garden.new()
 panels.social=Farm.Social.new()
 panels.galley=Farm.Galley.new()
 panels.routes=Farm.Routes.new()
 panels.rail=preload("res://src/rail_desk.gd").new()
 panels.guild=guild
 panels.kitchen=kitchen
 panels.expedition=expedition
 hint_box=ui.panel(notices,ui.frame("162f37f2","ffde97",9,2,2,12))
 hint_box.mouse_filter=Control.MOUSE_FILTER_IGNORE
 hint_label=ui.label(hint_box,"",17,"fff0ca")
 hint_box.hide()
 toast_box=ui.panel(notices,ui.frame("193337f5","ffdd86",13,2,2,17))
 var row=ui.h(toast_box)
 toast_icon=ui.sprite(row,"star",30)
 toast_label=ui.label(row,"",19,"fff5d1")
 toast_box.mouse_filter=Control.MOUSE_FILTER_IGNORE
 toast_box.hide()
 fit_interfaces(Fit.display(get_viewport(),settings.margin))
 base.resized.connect(func():
  if toast_box.visible:place_toast.call_deferred())
 build_screen()

func fit_interfaces(area):
 if not area.has_area():return
 var old_width=mobile_width()
 safe_area=area
 if page=="lens":dial.fit(self)
 if touch and absf(mobile_width()-old_width)>1. and is_instance_valid(body) and body.is_inside_tree():
  reflow.call_deferred(body)
 for node in [base,notices,arrival]:
  if is_instance_valid(node):Fit.place(node,area)
 if is_instance_valid(coach.editor) and page in coach.EDITORS:coach.draw_editor(self)
 for holder in [modal,confirm]:
  if holder.get_child_count():
   var backdrop=holder.get_child(0)
   if backdrop is Binding:backdrop.configure(area,page=="bench")
   var host=holder.get_child(-1)
   if host.has_meta("paper"):place_paper(host)
   else:Fit.place(host,area,Vector2(1032,666))
 if toast_box and toast_box.visible:place_toast.call_deferred()

func reflow(prior):
 if not is_instance_valid(prior) or body!=prior:return
 # Preserve typed credentials and the soft keyboard on rotation.
 if page in ["album","media","carillon","studio","bag","market","craft","seeds","machine","more","breed","routes","galley","settings","tech","school","new","saves"] and not (get_viewport().gui_get_focus_owner() is LineEdit):
  refresh()

func toast(message):
 if not is_instance_valid(toast_box) or not message:return
 toast_label.text=str(message).replace("\n"," ").left(45)
 toast_t=3.1
 toast_box.show()
 toast_box.reset_size()
 place_toast.call_deferred()

func panels_for_edit():return panels.has("program") and panels.program.tab==1

func place_toast():
 var size=toast_box.get_combined_minimum_size()
 var area=notices.size
 var y=area.y-size.y-100. if page in ["bench","works","decor","lens"] else area.y-size.y-10. if page else (area.y-226. if playing else 32.)
 toast_box.size=size
 toast_box.position=Vector2((area.x-size.x)*.5,y)
 toast_box.modulate.a=1.

# A phone sheet is pinned to all four safe edges. Scale relative to
# height on phones and limit density on tablets. Insets stay outside.
func paper_scale():
 return minf(1.32,minf(safe_area.size.x/1080.,safe_area.size.y/720.))

func mobile_width():
 return floorf(safe_area.size.x/paper_scale())-54. if touch and safe_area.has_area() else 944.

func mobile_height():
 return floorf(safe_area.size.y/paper_scale())-127. if touch and safe_area.has_area() else 502.

func place_paper(host):
 var factor=paper_scale()
 host.position=safe_area.position
 host.scale=Vector2.ONE*factor
 host.size=safe_area.size/factor

func shade(node):
 var bg=Binding.new() if touch and node==modal else ColorRect.new()
 bg.color=Color("0819239f")
 node.add_child(bg)
 Fit.cover(bg)
 bg.mouse_filter=Control.MOUSE_FILTER_STOP
 if touch and node==modal:
  bg.configure(safe_area)
  var host=Control.new()
  host.set_meta("paper",true)
  node.add_child(host)
  place_paper(host)
  return host
 var c=CenterContainer.new()
 node.add_child(c)
 Fit.place(c,safe_area,Vector2(1032,666))
 return c

func ask(message,action):
 clear_pointers()
 cancel_ask()
 choice=action
 var box=ui.panel(shade(confirm),ui.frame("ffdf98","5e382c",18,4,6,26))
 box.custom_minimum_size.x=580
 var content=ui.v(box,18)
 var line=ui.h(content)
 ui.sprite(line,"star")
 ui.label(line,"请确认",25)
 ui.label(content,message,22,"553421",true)
 var buttons=ui.h(content)
 ui.fill(ui.btn(buttons,"取消",cancel_ask,"","cream",0,60))
 ui.fill(ui.btn(buttons,"确定",accept_ask,"check","green",0,60))
 ui.fade(box)

func cancel_ask():
 choice=Callable()
 ui.clear(confirm)

func accept_ask():
 var fn=choice
 cancel_ask()
 if fn.is_valid():fn.call()

func back():
 if confirm.get_child_count():cancel_ask()
 elif page in ["bench","works","decor"] and modal.get_child_count() and modal.get_child(-1).has_method("back_step") and modal.get_child(-1).back_step():return
 elif page:close()
 elif playing:open("settings")
 else:ask("要离开星穗谷吗？",get_tree().quit)

func clear_pointers():
 drag=false
 moved=false
 stick_id=-1
 stick_axis=Vector2.ZERO
 jump_request=false
 world.focus={}
 world.moving=false

func open(id):
 if not PAGES.has(id):return
 if page=="lens":dial.leave(self)
 if playing and not journey.available(farm.s,id):
  journey.requested=journey.PAGE[id]-1
  id="journey"
 if not playing and id not in ["new","saves","online","cloud","media","settings","mods","help","school"]:return
 clear_pointers()
 cancel_ask()
 ui.clear(modal)
 toast_box.hide()
 base.visible=false
 title_shade.hide()
 page=id
 feedback=""
 coach.draw_editor(self)
 if id=="decor":
  body=null
  decor.mount(self)
  audio.sound("open")
  return
 if id=="works" and works:
  body=null
  works.mount(self)
  audio.sound("open")
  return
 if id=="bench":
  body=null
  preload("res://src/bench.gd").new().mount(self)
  audio.sound("open")
  return
 if id=="new":
  teach_start=not coach.declined(self)
  new_look=look
  new_survey=settings.survey
  draft=""
 if panels.has(id):
  if panels[id] is String:
   var name_ref=panels[id]
   var loaded=load("res://src/"+name_ref+".gd").new()
   for entry in panels:
    if panels[entry] is String and panels[entry]==name_ref:panels[entry]=loaded
  panels[id].reset()
 # Paint the binding across the entire surface; only interactive children
 # fit the controls rectangle. A cutout no longer crops the page border.
 var box=ui.panel(shade(modal),ui.frame("00000000","00000000",0,0,0,14) if touch else ui.frame("f3d299","422a25",19,4,6,18))
 if not touch:ui.engrave(box,false)
 if touch:box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 else:box.custom_minimum_size=Vector2(1000,638)
 var col=ui.v(box,11)
 var crest=ui.panel(col,ui.frame("153f42","172e34",11,2,3,12))
 ui.engrave(crest,true)
 var top=ui.h(crest,12)
 ui.sprite(top,PAGES[id][0],42)
 ui.label(top,PAGES[id][1],26,"fff1ca")
 if id=="school":coach.search_box(self,top)
 ui.space(top)
 if playing:
  result=ui.label(top,"",17,"aee7d1")
  ui.fill(result)
  result.clip_text=true
  result.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
  ui.sprite(top,"coin",29)
  wallet=ui.label(top,"",22,"ffd777")
 if id not in ["school","new"]:
  coach.header(self,top,id)
 if playing and id not in ["more","school","new"]:
  ui.btn(top,"总览",open.bind("more"),"home","plain",115,52)
 ui.btn(top,"×",close,"","red",58,52).add_theme_font_size_override("font_size",30)
 coach.dock(self,col,id)
 scroll=ScrollContainer.new()
 col.add_child(scroll)
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
 scroll.scroll_deadzone=7 if touch else 12
 scroll.follow_focus=true
 body=ui.fill(ui.v(scroll,10))
 refresh(false)
 ui.fade(box)
 audio.sound("click")

func refresh(keep=true):
 if page=="" or not is_instance_valid(body):return
 var at=scroll.scroll_vertical if keep else 0
 ui.clear(body)
 if playing:
  result.text=feedback
  wallet.text=str(int(farm.s.money))
 match page:
  "new":creation()
  "more":manage()
  "settings":options()
  _:panels[page].render(self,page,body)
 if touch:preload("res://src/phone_keyboard.gd").attach(body)
 if playing and coach.active:coach.remark(self)
 scroll.set_deferred("scroll_vertical",at)

func take_picture():
 if playing and page!="lens":
  close()
  page="lens"
  toast_box.hide()
  base.hide()
  coach.draw_editor(self)
  dial.enter(self)

func album_texture(id:String):return dial.thumbnail(self,id)

func close():
 if page=="lens":dial.leave(self)
 clear_pointers()
 cancel_ask()
 var rebuild=page in ["saves","mods","settings"] or not playing
 page=""
 coach.draw_editor(self)
 feedback=""
 ui.clear(modal)
 body=null
 base.visible=true
 if rebuild:build_screen()
 elif playing:hud_update()
 if is_instance_valid(toast_box) and toast_box.visible:place_toast.call_deferred()

func build_screen():
 clear_pointers()
 ui.clear(base)
 hud.clear()
 key_buttons.clear()
 stick_tip=null
 touch=OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or settings.touch
 Input.use_accumulated_input=not (touch and playing)
 if playing:build_hud()
 else:welcome()
 base.visible=page==""
 cover.visible=not playing
 cover.reduced=settings.reduced
 world.visible=playing
 title_shade.visible=not playing and not page
 ui.fade(base)

func build_hud():pass

func outline(l,size=6,color="45291e",offset=0):
 l.add_theme_constant_override("outline_size",size)
 l.add_theme_color_override("font_outline_color",Color(color))
 if offset:
  l.add_theme_constant_override("shadow_offset_y",offset)
  l.add_theme_constant_override("shadow_offset_x",1)
  l.add_theme_constant_override("shadow_outline_size",size+1)
  l.add_theme_color_override("font_shadow_color",Color("321d1bf2"))
 return l

func welcome():
 var strip=GradientTexture1D.new()
 strip.gradient=Gradient.new()
 strip.gradient.offsets=PackedFloat32Array([0.,.24,.46,.78,.92,1.])
 strip.gradient.colors=PackedColorArray([Color("0e2a3ad0"),Color("13334e90"),Color("12394a00"),Color("142e3b00"),Color("1037491e"),Color("10374961")])
 title_shade.texture=strip
 var column=ui.v(base,11)
 ui.anchor(column,.066,.5,.066,.5,0,-310,352,310)
 var logo=TextureRect.new()
 logo.texture=preload("res://assets/valley_mark.png")
 logo.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 logo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 logo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 logo.custom_minimum_size.y=196
 column.add_child(logo)
 logo.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var spacer=ui.space(column)
 spacer.custom_minimum_size.y=5
 var active=slot
 var resume=storage.read(active)
 if not valid(resume):
  active=0
  for i in range(1,4):
   if valid(storage.read(i)) and (not active or storage.modified(i)>storage.modified(active)):active=i
 var first=ui.btn(column,"继续游戏" if active else "开启新农庄",load_local.bind(active) if active else quick_start,"leaf" if active else "home","gold",338,73)
 first.add_theme_font_size_override("font_size",25)
 ui.btn(column,"存档管理   /   新建" if active else "存档管理",open.bind("saves"),"chest","cream",0,60)
 ui.btn(column,"联机大厅",open.bind("online"),"map","cream",0,60)
 var small=ui.h(column,10)
 ui.fill(ui.btn(small,"模组",open.bind("mods"),"flask","green",0,58))
 ui.fill(ui.btn(small,"设置",open.bind("settings"),"gear","green",0,58))
 var extra=ui.h(column,10)
 ui.fill(ui.btn(extra,"玩法指南",open.bind("help"),"book","glass",0,52))
 ui.fill(ui.btn(extra,"离开",back,"","glass",0,52))
 var badge_ids=["wheat","bag","map","mods","settings","book","exit"]
 for button in [first,column.get_child(3),column.get_child(4),small.get_child(0),small.get_child(1),extra.get_child(0),extra.get_child(1)]:
  var symbol=badge_ids.pop_front()
  button.icon=_badges.get_badge(symbol,ui)
  button.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  button.add_theme_constant_override("icon_max_width",40 if button==first else 30)
  var front=button.get_theme_stylebox("normal").duplicate()
  front.set_corner_radius_all(23 if button==first else 17)
  front.border_color=Color("3e2c2b" if button==first else "25353c")
  button.add_theme_stylebox_override("normal",front)
  for state in ["hover","pressed"]:
   var hover=front.duplicate()
   hover.bg_color=front.bg_color.lightened(.09) if state=="hover" else front.bg_color.darkened(.09)
   button.add_theme_stylebox_override(state,hover)
 var ver=outline(ui.label(base,"万象奇境   ·   v"+ProjectSettings.get_setting("application/config/version",""),16,"fff1ca"),5,"293637")
 ui.anchor(ver,1,1,1,1,-242,-44,-20,-14)
 ver.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT

func quick_start():
 for i in range(1,4):
  if storage.modified(i)==0:
   new_slot=i
   open("new")
   return
 open("saves")

var teach_start=true

func toggle_teach():
 teach_start=not teach_start
 refresh()

func creation():
 if touch:
  create_touch()
  return
 var pane=ui.card(body)
 var r=ui.h(pane)
 ui.sprite(r,"home")
 ui.label(r,"本机存档  %02d"%new_slot,22)
 ui.space(r)
 ui.btn(r,"切换位置",open.bind("saves"),"chest","plain",150,46)
 var field=ui.field(pane,"为你的农庄取个名字，默认「星穗谷」",draft)
 field.max_length=16
 field.text_changed.connect(func(value):draft=value)
 var styles=ui.card(body)
 var bar=ui.h(styles)
 ui.sprite(bar,"map" if new_survey else "leaf",35)
 ui.label(bar,"正交经营" if new_survey else "角色漫游 · 选择装束",22,"225948")
 ui.space(bar)
 ui.btn(bar,"切换为角色漫游" if new_survey else "切换为正交经营",choose_start_mode,"","plain",206,46)
 if new_survey:
  var guide=ui.h(styles,7)
  var captions=["单指拖动地图","双指缩放","按住划过一垄"] if touch else ["拖动地图","滚轮缩放","按住划过一垄"]
  for i in 3:
   var card=ui.fill(ui.h(guide,6))
   ui.space(card)
   var icon=ui.sprite(card,"wheat",40)
   if i<2:
    icon.texture=_badges.get_badge(["pan","zoom"][i],ui)
    icon.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
   ui.label(card,captions[i],19,"614326")
   ui.space(card)
  ui.center(ui.label(styles,"轻点目标直接操作，点右下角「框选」可一次处理整片农田。",19,"805434",true))
 else:
  var row=ui.h(styles)
  for i in 5:
   var option=ui.fill(ui.btn(row,"",change_look.bind(i),"","green" if i==new_look else "cream",0,106))
   var atlas=AtlasTexture.new()
   atlas.atlas=preload("res://assets/portraits.png")
   atlas.region=Rect2(256*i,0,256,256)
   var portrait=TextureRect.new()
   portrait.texture=atlas
   portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
   portrait.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
   option.add_child(portrait)
   portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE
   ui.anchor(portrait,.5,0,.5,0,-29,1,29,59)
   if i==new_look:ui.anchor(ui.sprite(option,"check",29),1,0,1,0,-39,9,-10,38)
   var label=ui.center(ui.label(option,LOOK_NAMES[i],18,"fff5c9" if i==new_look else "5a3522"))
   ui.anchor(label,0,0,1,0,0,57,0,85)
   var band=ui.h(option,0)
   band.mouse_filter=Control.MOUSE_FILTER_IGNORE
   ui.anchor(band,0,1,1,1,12,-17,-12,-9)
   for color in Valley.STYLES[i]:
    var swatch=ColorRect.new()
    swatch.color=Color(color)
    swatch.mouse_filter=Control.MOUSE_FILTER_IGNORE
    band.add_child(swatch)
    ui.fill(swatch)
 var info=ui.card(body)
 var mods=[]
 for item in packs.active():mods.append(item.name)
 ui.label(info,"已启用模组   ·   "+("、".join(mods) if mods else "原版世界"),18,"396856",true)
 var start=ui.h(info,14)
 ui.btn(start,"首日跟学" + ("   开" if teach_start else "   关"),toggle_teach,"check" if teach_start else "book","green" if teach_start else "plain",190,56)
 ui.label(start,"跟着金色标记收麦、播种、浇水。可随时收起或暂停，其他课程由你选。",19,"66432e",true)
 ui.btn(body,"定居星穗谷",confirm_start.bind(field),"leaf","green",0,64)

func confirm_start(field):
 if storage.modified(new_slot)>0:
  ask("要在 %d 号档创建新农庄吗？现有进度会转入备份。"%new_slot,settle.bind(field))
 else:settle(field)

func settle(field):
 new_farm(field)
 if playing and not page and slot==new_slot:
  coach.enroll(self,teach_start)

func choose_start_mode():
 new_survey=not new_survey
 refresh()

func change_look(i):
 new_look=i
 refresh()

func options():
 dial.ribbon(self,body)
 if touch:
  touch_options()
  return
 var group=ui.card(body)
 var row=ui.h(group)
 ui.label(row,"画面",22)
 for i in 3:
  ui.fill(ui.btn(row,["省电","均衡","精细"][i],setting.bind("detail",i),"check" if world.detail==i else "","green" if world.detail==i else "plain",0,54))
 if not OS.has_feature("mobile"):
  ui.btn(row,"全屏切换",fullscreen,"","sky",130,54)
 row=ui.h(group)
 ui.label(row,"声音",22)
 ui.btn(row,"−",setting.bind("volume",maxf(0.,settings.volume-.1)),"","plain",55,50)
 ui.center(ui.label(row,"%d%%"%roundi(settings.volume*100),20)).custom_minimum_size.x=66
 ui.btn(row,"+",setting.bind("volume",minf(1.,settings.volume+.1)),"","plain",55,50)
 ui.fill(ui.btn(row,"音乐  "+("开" if settings.music else "关"),setting.bind("music",not settings.music),"leaf","green" if settings.music else "plain"))
 ui.fill(ui.btn(row,"触控布局  "+("开" if touch else "关"),setting.bind("touch",not settings.touch),"hand","green" if touch else "plain")).disabled=OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
 row=ui.h(group)
 ui.btn(row,"正交经营" if settings.survey else "角色漫游",setting.bind("survey",not settings.survey),"map","green" if settings.survey else "plain",176,52)
 ui.label(row,"点击切换视角模式",18)
 ui.space(row)
 ui.btn(row,"操作指南",open.bind("help"),"book","cream",164,52)
 row=ui.h(group)
 ui.label(row,"镜头灵敏度",21)
 for value in [.6,1.,1.5,2.]:
  ui.fill(ui.btn(row,"%d%%"%int(value*100),setting.bind("sensitivity",value),"","green" if is_equal_approx(value,settings.sensitivity) else "cream",0,50))
 row=ui.h(group)
 ui.label(row,"动态效果",21)
 ui.space(row)
 for option in [false,true]:
  ui.btn(row,"精简" if option else "完整",setting.bind("reduced",option),"","green" if option==settings.reduced else "cream",160,50)
 if playing:
  var links=ui.grid(body,4)
  for id in ["saves","room" if net.room else "online","home","map","help","tech","breed","friends","almanac","renovate","book","bag"]:
   ui.fill(ui.btn(links,PAGES[id][1],open.bind(id),PAGES[id][0],"cream",216,52))
  var footer=ui.h(body)
  ui.fill(ui.btn(footer,"返回农庄",close,"leaf","green",0,62))
  ui.fill(ui.btn(footer,"离开房间" if guest else "保存并回主页",title_screen,"home","gold",0,62))
  ui.center(ui.label(body,"房间时间照常流动" if net.room else "已暂停  ·  每 12 秒自动存档",17,"7f5437"))
 else:
  ui.btn(body,"玩法指南",open.bind("help"),"book","green",0,55)
  ui.center(ui.label(body,"发条农庄   ·   星穗谷    /    Godot 4.4.1",18,"805634"))

func setting(id,value):
 settings[id]=value
 if id in ["paint","strokes"]:medium.apply(settings.paint,settings.strokes,farm.daylight())
 if id=="reduced":ui.reduced=value
 if id=="margin":fit_interfaces(Fit.display(get_viewport(),value))
 if id=="survey" and playing:
  remember_view()
  reset_camera()
  if not world.survey and W.solid(farm.s,roundi(farm.s.player.x),roundi(farm.s.player.z)):
   farm.s.player=farm._spawn()
  world.reset()
  build_screen()
 if id=="detail":
  world.detail=int(value)
  world.reset()
 touch=OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or settings.touch
 audio.configure(settings.volume,settings.music)
 audio.sound("click")
 save_preferences()
 if id=="touch":open("settings")
 else:refresh()

func fullscreen():
 var active=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
 DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if active else DisplayServer.WINDOW_MODE_FULLSCREEN)

# Show hints in the game's canvas so hovering never opens a secondary window.
func hover_hint(dt):
 var hovered=get_viewport().gui_get_hovered_control()
 if touch or not hovered or not hovered.has_meta("tip") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
  tip_target=0
  hint_box.hide()
  return
 if hovered.get_instance_id()!=tip_target:
  tip_target=hovered.get_instance_id()
  tip_wait=.44
  hint_box.hide()
 tip_wait-=dt
 if tip_wait>0.:return
 hint_label.text=str(hovered.get_meta("tip")).left(54)
 hint_box.show()
 var bounds=hovered.get_global_rect()
 var size=hint_box.get_combined_minimum_size()
 hint_box.size=size
 var y=bounds.end.y+7
 if y+size.y>base.size.y-8:y=bounds.position.y-size.y-7
 hint_box.position=Vector2(clampf(bounds.get_center().x-size.x/2.,8.,base.size.x-size.x-8.),y)

var section=0
const CHAPTERS=["常用","农庄","工坊","小镇","远行","系统"]
const LINKS=[
 [["garden","decor","fauna","routes"],["registry","works","galley","social"],["journey","market","bag","settings"]],
 [["seasons","garden","decor","fauna"],["market","almanac","breed","apiary"],["galley","home","renovate","seeds"]],
 [["works","program","inventions","bench"],["rail","craft","tech","mods"],["district","cosmos","airship","registry"]],
 [["social","chronicle","guild","kitchen"],["neighbors","theatre","friends","district"],["journey","home","book","market"]],
 [["routes","expedition","voyage","airship"],["map","cosmos","tech","inventions"],["almanac","fauna","journey","registry"]],
 [["saves","online","mods","settings"],["help","book","journey","registry"],["media","album","friends","home"]]]
const PLATES=[[0,2,4,11],[0,5,2,4],[3,6,9,1],[4,1,6,5],[7,8,10,11],[0,1,3,7]]

func tab_overview(n):
 section=n
 refresh(false)

func manage():
 var deck=body
 if touch:
  var split=ui.h(body,16)
  var nav=ui.v(split,10)
  var width=clampf(mobile_width()*.135,158.,222.)
  for i in CHAPTERS.size():
   var link=ui.btn(nav,CHAPTERS[i],tab_overview.bind(i),["star","wheat","gear","heart","map","chest"][i],"green" if section==i else "cream",width,64)
   link.size_flags_vertical=Control.SIZE_EXPAND_FILL
  deck=ui.fill(ui.v(split,14))
 var info=ui.h(deck)
 ui.sprite(info,"leaf",36)
 var name_label=ui.fill(ui.label(info,farm.s.farm_name+"  ·  "+farm.regions[int(farm.s.planet)],23,"214f47"))
 name_label.clip_text=true
 ui.btn(info,"取景",take_picture,"sun","gold",112,54)
 ui.btn(info,"四季画会",open.bind("studio"),"leaf","cream",145,54)
 ui.btn(info,"风车乐坊",open.bind("carillon"),"gear","cream",145,54)
 ui.btn(info,"切换模式",change_mode,"map","green",146,48)
 if not touch:
  var tabs=ui.h(body,7)
  for i in CHAPTERS.size():
   ui.fill(ui.btn(tabs,CHAPTERS[i],tab_overview.bind(i),"","green" if section==i else "cream",0,49))
 for j in 3:
  var line=ui.h(deck,10)
  for k in 4:
   var id=LINKS[section][j][k]
   if id=="online" and net.room:id="room"
   var unlocked=journey.available(farm.s,id)
   var caption=PAGES[id][1] if unlocked else "%d站 · %s"%[journey.PAGE[id],PAGES[id][1]]
   if j==0:
    Farm.Routes.print_tile(ui,line,PLATES[section][k],caption,open.bind(id),188 if touch else 196,clampi(int(mobile_height()*.41),155,267) if touch else 142,false,not unlocked)
    continue
   var accent="green" if id in ["works","seasons","journey","airship"] else ("gold" if id in ["registry","galley","social","chronicle","rail","program"] else "cream")
   var b=ui.fill(ui.btn(line,caption,open.bind(id),PAGES[id][0] if unlocked else "clock",accent if unlocked else "plain",0,83 if touch else 55))
   if not unlocked:b.modulate=Color("dfd6c8")
   b.add_theme_font_size_override("font_size",20 if unlocked else 18)
 var bar=ui.h(deck,12)
 ui.fill(ui.btn(bar,"星穗学堂",coach.browse.bind(self),"book","gold",0,60))
 ui.fill(ui.btn(bar,"返回农庄",close,"leaf","green",0,56))
 ui.fill(ui.btn(bar,"离开房间" if guest else "保存并回主页",title_screen,"home","plain",0,56))

func change_mode():
 setting("survey",not settings.survey)
 close()
 toast("正交经营  ·  拖动地图，轻点作业" if world.survey else "角色漫游  ·  在设置中切回正交经营")
func has_prompt():return confirm.get_child_count()>0

func start_play():
 coach.restore(self)
 super.start_play()

func save_local(index):
 super.save_local(index)
 if playing and slot==index:coach.persist(self)

func do(op,args=[]):
 var observe=not guest and coach.matches(op,args)
 var before=hash(farm.s) if observe else 0
 super.do(op,args)
 if observe and before!=hash(farm.s) and coach.matches(op,args):coach.advance(self)
 if playing and coach.active:coach.check(self)

func create_touch():
 var pair=ui.h(body,15)
 var pane=ui.card(pair)
 ui.fill(pane.get_parent())
 var art=TextureRect.new()
 art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 art.texture=preload("res://assets/clockwork_evening.png")
 art.custom_minimum_size.y=231
 pane.add_child(art)
 var stamp=ui.label(art,"   春 1 日     ·     星穗谷",22,"ffebb0")
 stamp.add_theme_stylebox_override("normal",ui.frame("113738df","113738",1,0,0,5))
 ui.anchor(stamp,0,1,1,1,0,-45,0,0)
 var head=ui.h(pane)
 ui.sprite(head,"home",35)
 ui.label(head,"本机存档  %02d"%new_slot,22)
 ui.space(head)
 ui.btn(head,"切换位置",open.bind("saves"),"chest","plain",148,52)
 var field=ui.field(pane,"农庄名字，默认「星穗谷」",draft)
 field.max_length=16
 field.text_changed.connect(func(value):draft=value)
 var mods=[]
 for item in packs.active():mods.append(item.name)
 ui.label(pane,"已启用模组   ·   "+("、".join(mods) if mods else "原版世界"),18,"396856",true)
 var right=ui.card(pair)
 ui.fill(right.get_parent()).size_flags_stretch_ratio=1.47
 var views=ui.h(right)
 for i in 2:
  var chosen=(i==0)==new_survey
  var option=ui.fill(ui.btn(views,["正交经营","角色漫游"][i],select_lens.bind(i==0),["map","leaf"][i],"green" if chosen else "cream",0,63))
  if chosen:ui.anchor(ui.sprite(option,"check",25),1,.5,1,.5,-38,-12,-13,13)
 ui.label(right,"直接点地块干活，拖动地图，双指缩放。长按后划过一垄可连续收获。" if new_survey else "用左下摇杆行走，右手滑动看四周。靠近作物，点右下角的行动键。",20,"225948",true)
 var cap=ui.h(right)
 ui.label(cap,"漫游装束",21,"684023")
 ui.space(cap)
 ui.label(cap,"随时可以切换视角",18,"885834")
 var band=ui.h(right,7)
 for i in 5:
  var select=ui.fill(ui.btn(band,"",change_look.bind(i),"","green" if i==new_look else "cream",0,159))
  var atlas=AtlasTexture.new()
  atlas.atlas=preload("res://assets/portraits.png")
  atlas.region=Rect2(i*256,0,256,256)
  var face=TextureRect.new()
  face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  face.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  face.texture=atlas
  face.mouse_filter=Control.MOUSE_FILTER_IGNORE
  select.add_child(face)
  ui.anchor(face,0,0,1,1,4,4,-4,-39)
  var nameplate=ui.center(ui.label(select,LOOK_NAMES[i],19,"fff8cf" if i==new_look else "583625"))
  ui.anchor(nameplate,0,1,1,1,0,-47,0,-9)
  if new_look==i:ui.anchor(ui.sprite(select,"check",27),1,0,1,0,-36,6,-9,33)
 ui.label(right,"装束会在漫游时显示，正交经营时不需要移动人物。",18,"835332",true)
 var row=ui.h(ui.card(body),17)
 ui.btn(row,"首日跟学"+("   开" if teach_start else "   关"),toggle_teach,"check" if teach_start else "book","green" if teach_start else "plain",173,60)
 ui.label(row,"跟着金圈收麦、播种、浇水。可随时收起，其他课程由你选。" if teach_start else "自己探索。想学时，在农庄总览中打开「星穗学堂」。",19,"593820",true)
 ui.btn(row,"定居星穗谷",confirm_start.bind(field),"leaf","green",maxf(215.,mobile_width()*.225),75)

func select_lens(orthographic):
 new_survey=orthographic
 refresh()

func option_switch(row,k,title):
 var on=settings[k]
 return ui.fill(ui.btn(row,title+("   开" if on else "   关"),setting.bind(k,not on),"","green" if on else "cream",0,54))

func touch_options():
 var split=ui.h(body,14)
 var sound=ui.card(split)
 var hand=ui.card(split)
 for pane in [sound,hand]:
  ui.fill(pane.get_parent())
  pane.add_theme_constant_override("separation",12)
 var row=ui.h(sound)
 ui.sprite(row,"sun",37)
 ui.label(row,"画面与声音",23,"1e5651")
 ui.space(row)
 if not OS.has_feature("mobile"):ui.btn(row,"全屏切换",fullscreen,"","plain",130,51)
 row=ui.h(sound)
 ui.label(row,"画质",19)
 for i in 3:
  ui.fill(ui.btn(row,["省电","均衡","精细"][i],setting.bind("detail",i),"","green" if world.detail==i else "cream",0,54))
 row=ui.h(sound)
 ui.label(row,"动态效果",19)
 for i in [false,true]:
  ui.fill(ui.btn(row,"精简" if i else "完整",setting.bind("reduced",i),"","green" if i==settings.reduced else "cream",0,54))
 row=ui.h(sound)
 ui.label(row,"音量",19)
 ui.btn(row,"−",setting.bind("volume",maxf(0.,settings.volume-.1)),"","plain",59,54)
 ui.center(ui.label(row,"%d%%"%roundi(settings.volume*100),20)).custom_minimum_size.x=58
 ui.btn(row,"+",setting.bind("volume",minf(1.,settings.volume+.1)),"","plain",59,54)
 option_switch(row,"music","音乐")
 row=ui.h(sound)
 ui.fill(ui.btn(row,"操作指南",open.bind("help"),"book","plain",0,55))
 ui.fill(ui.btn(row,"星穗学堂",coach.browse.bind(self),"wheat","gold",0,55))
 row=ui.h(hand)
 ui.sprite(row,"hand",37)
 ui.label(row,"触控与视角",23,"1e5651")
 ui.space(row)
 if not OS.has_feature("mobile") and not DisplayServer.is_touchscreen_available():
  ui.btn(row,"关闭触控布局",setting.bind("touch",false),"","plain",165,51)
 row=ui.h(hand)
 for mode in [true,false]:
  ui.fill(ui.btn(row,"正交经营" if mode else "角色漫游",setting.bind("survey",mode),"map" if mode else "leaf","green" if settings.survey==mode else "cream",0,54))
 row=ui.h(hand,6)
 ui.label(row,"镜头灵敏度",19)
 for v in [.6,1.,1.5,2.]:
  ui.fill(ui.btn(row,"%d%%"%int(v*100),setting.bind("sensitivity",v),"","green" if is_equal_approx(settings.sensitivity,v) else "cream",0,54))
 row=ui.h(hand,7)
 ui.label(row,"屏幕边距",19)
 for i in 3:
  ui.fill(ui.btn(row,["自动","稍宽","加宽"][i],setting.bind("margin",i),"","green" if settings.margin==i else "cream",0,54))
 row=ui.h(hand,6)
 if not settings.survey:option_switch(row,"floating","浮动摇杆")
 option_switch(row,"brush","连续农活")
 if OS.has_feature("android"):option_switch(row,"haptic","触感反馈")
 if playing:
  var links=ui.grid(body,6 if mobile_width()>1190 else 4)
  for id in ["saves","room" if net.room else "online","home","map","registry","journey","tech","breed","friends","almanac","renovate","bag"]:
   ui.fill(ui.btn(links,PAGES[id][1],open.bind(id),PAGES[id][0],"cream",0,55))
  var footer=ui.h(body)
  ui.fill(ui.btn(footer,"返回农庄",close,"leaf","green",0,64))
  ui.fill(ui.btn(footer,"离开房间" if guest else "保存并回主页",title_screen,"home","gold",0,64))
  ui.center(ui.label(body,"房间时间照常流动" if net.room else "已暂停  ·  每 12 秒自动存档",17,"7f5437"))
 else:
  ui.label(ui.card(body),"安卓会自动避开镜头和系统手势区。触控按钮仍然贴边时，可将「屏幕边距」调为稍宽或加宽。",20,"26534c",true)
