extends RefCounted
## A local contact sheet, separate from saves and server commands.
const Book=preload("res://src/studio_catalog.gd")
const SWATCHES=[preload("res://assets/swatch0.webp"),preload("res://assets/swatch1.webp"),preload("res://assets/swatch2.webp"),preload("res://assets/swatch3.webp")]
const CAP=360
const SHEET=4
var offset=0
var stock=[]
var directory=""
var cache={}
var frame
var rails
var cue
var pickers=[]
var fingers={}
var busy=false
var pointer=false
var wait=0.
var reading=false
const Glass=preload("res://src/season_glass.gd")
var split
var left_turn
var right_turn
var result=""
var linger=0.
var lattice

func reset():offset=0

func ribbon(a,parent):
 var u=a.ui
 var row=u.h(u.card(parent),9)
 u.label(row,"材质",22,"194843")
 for i in 4:
  var on=i==a.settings.paint
  u.fill(u.btn(row,a.medium.NAMES[i],a.setting.bind("paint",i),"check" if on else "","green" if on else "cream",0,56))
 u.btn(row,"试色册",a.open.bind("media"),"leaf","gold",150,56)

func _picture(parent,tex,height,act):
 var photo=TextureRect.new()
 photo.texture=tex
 photo.custom_minimum_size.y=height
 photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 photo.mouse_filter=Control.MOUSE_FILTER_IGNORE
 parent.add_child(photo)
 var hit=Button.new()
 photo.add_child(hit)
 hit.flat=true
 hit.focus_mode=Control.FOCUS_NONE
 hit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 hit.pressed.connect(act,CONNECT_DEFERRED)
 return photo

func render(a,id,body):
 if id=="album":
  _album(a,body)
  return
 var u=a.ui
 var m=a.medium
 var top=u.h(body)
 u.label(top,"同一片麦田，四种画法",23,"22514a")
 u.space(top)
 u.btn(top,"游戏设置",a.open.bind("settings"),"gear","cream",154,55)
 if a.playing:u.btn(top,"实景试画",a.take_picture,"sun","green",155,55)
 var row=u.h(body,12)
 var height=clampf(a.mobile_height()*.43,128.,254.) if a.touch else 139.
 for i in 4:
  var on=i==a.settings.paint
  var box=u.fill(u.panel(row,u.frame("1c514c" if on else "fff1cb","ad6631" if on else "c49257",13,2,3,10)))
  var col=u.v(box)
  var act=a.setting.bind("paint",i)
  _picture(col,SWATCHES[i],height,act)
  u.center(u.label(col,m.TITLES[i],20,"fce5ae" if on else "733f23"))
  u.btn(col,m.NAMES[i],act,"check" if on else "","gold" if on else "cream",0,54)
 var tools=u.h(u.card(body),9)
 u.fill(u.label(tools,m.NOTES[a.settings.paint] if a.settings.paint else "经典墨线 · 选择实验材质可调节笔触",18,"21544b",true))
 for i in 3:
  var on=a.settings.strokes==i
  var b=u.btn(tools,["细笔","标准","阔笔"][i],a.setting.bind("strokes",i),"","green" if on else "cream",112,54)
  b.disabled=a.settings.paint==0
 u.label(body,"实验材质会改变世界的用色和光影。文字与按钮保持原样。",17,"774830",true)

func _load(a):
 var path=a.storage._root.path_join("prints")
 if directory==path:return
 directory=path
 cache.clear()
 stock=[]
 var raw=a.storage._load_or_recover(directory.path_join("manifest.json"),a.storage.SETTINGS_LIMIT)
 if raw.get("photos") is Array:
  for p in raw.photos:
   if not p is Dictionary or not valid(p.get("id")):continue
   stock.append({"id":p.id,"lens":p.get("lens",[]),"place":str(p.get("place","")).left(46),"day":int(str(p.get("day",1))),
    "paint":clampi(int(str(p.get("paint",0))),0,3),"seal":clampi(int(str(p.get("seal",0))),0,6)})
   if stock.size()>=CAP:break

func valid(id):
 return id is String and id.length() in range(12,23) and id.is_valid_int() and id[0] not in ["-","+"]

func _record(a):
 return a.storage._save(directory.path_join("manifest.json"),{"photos":stock},a.storage.SETTINGS_LIMIT)

func _file(id,small=false):return directory.path_join(id+("-s" if small else "")+".jpg")

func _read_photo(id,small):
 var file=_file(id,small)
 if not valid(id) or not FileAccess.file_exists(file):return null
 var pic=Image.load_from_file(file)
 return null if not pic or pic.is_empty() else ImageTexture.create_from_image(pic)

func thumbnail(a,id):
 if not valid(id):return null
 _load(a)
 if not cache.has(id):
  if cache.size()>=16:cache.erase(cache.keys().front())
  var thumb=_read_photo(id,true)
  if not thumb:return null
  cache[id]=thumb
 return cache[id]

func _album(a,body):
 _load(a)
 var u=a.ui
 var top=u.h(body)
 u.label(top,"本机  %d / %d"%[stock.size(),CAP],21,"205245")
 u.space(top)
 u.btn(top,"四季画会",a.open.bind("studio"),"map","cream",158,56)
 u.btn(top,"取景",a.take_picture,"sun","green",126,56)
 if not stock:
  var card=u.card(body)
  _picture(card,SWATCHES[a.settings.paint],202.,a.take_picture)
  u.center(u.label(card,"在取景框里按「留影」，为农庄收下第一张画。",20,"64412b",true))
  return
 var row=u.h(body)
 var height=clampf(a.mobile_height()*.32,123.,225.) if a.touch else 123.
 for i in range(offset,offset+SHEET):
  if i>=stock.size():
   u.space(row)
   continue
  var p=stock[i]
  var col=u.card(row)
  u.fill(col.get_parent())
  var texture=thumbnail(a,p.id)
  var act=view.bind(a,p.id)
  if texture:_picture(col,texture,height,act)
  else:u.label(col,"原片缺失",18).custom_minimum_size.y=height
  var cap=u.h(col,4)
  var title=u.fill(u.label(cap,p.place,18,"2e4b45"))
  title.clip_text=true
  if p.seal:
   u.sprite(cap,Book.GLYPHS[p.seal],28)
   u.label(cap,Book.SEALS[p.seal],16,"a04126")
  u.btn(col,"第 %d 天 · %s"%[p.day,Book.MEDIUM[p.paint]],act,"","cream",0,54)
 var pager=u.h(body)
 u.btn(pager,"上一页",turn.bind(a,-SHEET),"","plain",126,54).disabled=offset==0
 u.fill(u.center(u.label(pager,"%d / %d     ·     本机照片不会随农庄同步"%[1+floori(float(offset)/SHEET),ceili(float(stock.size())/SHEET)],18,"745132")))
 u.btn(pager,"下一页",turn.bind(a,SHEET),"","plain",126,54).disabled=offset+SHEET>=stock.size()

func turn(a,d):
 offset=clampi(offset+d,0,maxi(0,stock.size()-1))
 a.refresh(false)

func _remove_files(id):
 cache.erase(id)
 for f in [_file(id),_file(id,true)]:
  if FileAccess.file_exists(f):DirAccess.remove_absolute(f)

func discard(a,id):
 for i in stock.size():
  if stock[i].id!=id:continue
  var previous=stock.pop_at(i)
  if _record(a):_remove_files(id)
  else:
   stock.insert(i,previous)
   a.toast("没有写入画册，原片保留")
  break
 a.open("album")

func view(a,id):
 if a.page!="album":return
 var tex=_read_photo(id,false)
 if not tex:
  a.ask("找不到这张原片。移除记录吗？",discard.bind(a,id))
  return
 a.close()
 a.page="lens"
 a.base.hide()
 reading=true
 _mount(a)
 var bg=ColorRect.new()
 bg.color=Color("0b1a1c")
 bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
 frame.add_child(bg)
 frame.move_child(bg,0)
 a.Fit.cover(bg)
 var scene=TextureRect.new()
 bg.add_child(scene)
 scene.texture=tex
 scene.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 scene.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 scene.mouse_filter=Control.MOUSE_FILTER_IGNORE
 scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var row=a.ui.h(rails)
 a.ui.anchor(row,0,0,1,0,10,12,-10,72)
 a.ui.btn(row,"画册",a.open.bind("album"),"book","cream",130,60)
 a.ui.space(row)
 for entry in stock:
  if entry.id==id and Glass.possible(a,entry.lens):
   a.ui.btn(row,"今昔复拍",compare.bind(a,entry,tex),"sun","gold",162,60)
   break
 a.ui.btn(row,"导出" if OS.has_feature("mobile") else "打开目录",export_one.bind(a,id),"chest","green",160,60)
 a.ui.btn(row,"删除",a.ask.bind("删除本机原片？已获得的画会成绩会保留。",discard.bind(a,id)),"","red",110,60)
 frame.gui_input.connect(_toggle)

func compare(a,entry,tex):
 if busy or not reading or not Glass.possible(a,entry.lens):return
 a.close()
 a.take_picture()
 split=Glass.new()
 frame.add_child(split)
 frame.move_child(split,0)
 split.resume_scene(a,entry,tex)
 left_turn.hide()
 right_turn.text="结束对照"
 right_turn.custom_minimum_size.x=161
 result="左右滑动看今昔  ·  留影只拍今天"
 linger=3.3
 wait=0.

func _toggle(e):
 if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:rails.visible=not rails.visible

func export_one(a,id):
 a.toast(preload("res://src/print_export.gd").export_photo(_file(id),id))

func _mount(a):
 frame=Control.new()
 a.layer.add_child(frame)
 a.layer.move_child(frame,a.confirm.get_index())
 frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 rails=Control.new()
 rails.mouse_filter=Control.MOUSE_FILTER_IGNORE
 frame.add_child(rails)
 fit(a)

func fit(a):
 fingers.clear()
 pointer=false
 if is_instance_valid(rails):a.Fit.place(rails,a.safe_area,Vector2(1032,594))

func enter(a):
 _load(a)
 reading=false
 _mount(a)
 frame.gui_input.connect(_gesture.bind(a))
 var u=a.ui
 lattice=Control.new()
 frame.add_child(lattice)
 frame.move_child(lattice,0)
 lattice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 lattice.mouse_filter=Control.MOUSE_FILTER_IGNORE
 lattice.draw.connect(_lines.bind(lattice))
 lattice.hide()
 var top=u.h(rails)
 u.anchor(top,0,0,1,0,14,12,-14,72)
 u.btn(top,"画会",a.open.bind("studio"),"map","glass",122,60)
 u.btn(top,"画册",a.open.bind("album"),"book","glass",122,60)
 var strip=u.fill(u.panel(top,u.frame("102c31db","d7bb75",11,1,0,12)))
 cue=u.center(u.label(strip,"",19,"fff3ce"))
 cue.clip_text=true
 u.btn(top,"井字格",grid,"","glass",110,60)
 u.btn(top,"收起",a.close,"","cream",92,60)
 var bot=u.h(rails,8)
 u.anchor(bot,0,1,1,1,14,-84,-14,-15)
 left_turn=u.btn(bot,"左转",rotate.bind(a,1),"","glass",87,65)
 right_turn=u.btn(bot,"右转",rotate.bind(a,-1),"","glass",87,65)
 u.space(bot)
 for i in 4:
  var b=u.btn(bot,Book.MEDIUM[i],change.bind(a,i),"","glass",103,65)
  pickers.append(b)
 u.space(bot)
 u.btn(bot,"留影",capture.bind(a),"sun","gold",166,67)
 _mark(a)
 linger=0.
 wait=0.
 tick(a,0.)

func _lines(node):
 for i in [1,2]:
  var pt=node.size*float(i)/3.
  for shift in [0.,1.]:
   var ink=Color("32201660" if shift else "fff6d789")
   node.draw_line(Vector2(pt.x+shift,0),Vector2(pt.x+shift,node.size.y),ink,1.)
   node.draw_line(Vector2(0,pt.y+shift),Vector2(node.size.x,pt.y+shift),ink,1.)

func grid():lattice.visible=not lattice.visible

func rotate(a,n):
 if split:
  split.hide()
  split.queue_free()
  split=null
  left_turn.show()
  right_turn.text="右转"
  right_turn.custom_minimum_size.x=87
  return
 if a.world.survey:a.world.survey_yaw=wrapf(a.world.survey_yaw+n*PI/8.,-PI,PI)
 else:a.world.yaw+=n*PI/8.

func _mark(a):
 for i in pickers.size():
  pickers[i].icon=a.ui.texture("check") if i==int(a.settings.paint) else null
  pickers[i].add_theme_constant_override("icon_max_width",24)

func change(a,i):
 if busy or a.page!="lens" or reading:return
 a.settings.paint=i
 a.medium.apply(i,a.settings.strokes,a.farm.daylight())
 a.save_preferences()
 _mark(a)
 wait=0.
 linger=0.

func _gesture(e,a):
 if busy:return
 var v=a.world
 if split:
  if e is InputEventMouseButton:pointer=e.pressed
  if e is InputEventScreenDrag or (e is InputEventMouseMotion and pointer):split.slide(e.position.x)
  return
 if e is InputEventScreenTouch:
  if e.pressed:
   if fingers.size()<2:fingers[e.index]=e.position
  else:fingers.erase(e.index)
 elif e is InputEventScreenDrag and fingers.has(e.index):
  var was=fingers[e.index]
  fingers[e.index]=e.position
  if fingers.size()==1:move(a,e.position-was)
  else:
   var pair=fingers.values()
   var other=pair[1] if pair[0]==e.position else pair[0]
   var ratio=maxf(12.,was.distance_to(other))/maxf(12.,e.position.distance_to(other))
   if v.survey:a.board.zoom(a,v.survey_size*ratio,(other+e.position)*.5,(other+was)*.5)
   else:a.zoom_by((ratio-1.)*v.zoom)
 elif e is InputEventMouse and e.device!=InputEvent.DEVICE_ID_EMULATION:
  if e is InputEventMouseButton:
   if e.button_index==MOUSE_BUTTON_LEFT:pointer=e.pressed
   if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
    var z=-1. if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.
    if v.survey:a.board.zoom(a,v.survey_size*pow(1.15,z),e.position,e.position)
    else:a.zoom_by(z)
  elif e is InputEventMouseMotion and pointer:move(a,e.relative)

func move(a,delta):
 if a.world.survey:a.world.pan_to(a.world.survey_center-a.world.screen_delta(delta))
 else:a.orbit(delta)

func leave(a):
 if is_instance_valid(frame):
  frame.hide()
  frame.queue_free()
 frame=null
 split=null
 rails=null
 fingers.clear()
 pickers.clear()
 reading=false
 pointer=false
 a.notices.show()

func tick(a,dt):
 if reading or busy:return
 wait-=dt
 linger-=dt
 if wait<=0:
  wait=.25
  cue.text=result if linger>0 else a.panels.studio.cue(a,int(a.settings.paint))

func capture(a):
 if busy or reading or a.page!="lens":return
 if stock.size()>=CAP:
  a.toast("画册已满。请先导出并删除几张原片。")
  return
 if DisplayServer.get_name()=="headless":return
 busy=true
 var mount=frame
 rails.hide()
 if split:split.hide()
 var draw_grid=lattice.visible
 lattice.hide()
 a.notices.hide()
 await RenderingServer.frame_post_draw
 busy=false
 if mount!=frame or a.page!="lens":return
 var pic=a.get_viewport().get_texture().get_image()
 a.notices.show()
 rails.show()
 if split:split.show()
 lattice.visible=draw_grid
 if not pic or pic.is_empty():
  a.toast("没有取得画面，请重试")
  return
 var id=str(int(Time.get_unix_time_from_system()*1000000.))
 if not _commit(a,pic,id):
  a.toast("未能保存，请检查剩余空间")
  return
 result=a.panels.studio.expose(a,int(a.settings.paint),id)
 if not result:result="已收进本机画册"
 linger=3.3
 wait=0.
 a.audio.sound("click")
 tick(a,0.)

func _commit(a,pic,id):
 if not valid(id) or DirAccess.make_dir_recursive_absolute(directory)!=OK or FileAccess.file_exists(_file(id)):return false
 var stamp=a.panels.studio.seal(a)
 preload("res://src/maker_seal.gd").sign_image(pic,stamp)
 if pic.save_jpg(_file(id),.96)!=OK:return false
 var width=mini(pic.get_width(),512)
 pic.resize(width,roundi(pic.get_height()*float(width)/pic.get_width()),Image.INTERPOLATE_LANCZOS)
 if pic.save_jpg(_file(id,true),.87)!=OK:
  _remove_files(id)
  return false
 var s=a.farm.s
 stock.push_front({"id":id,"lens":Glass.record(a),"place":str(s.farm_name).left(30)+" · "+a.farm.regions[int(s.planet)],"day":s.day,
  "paint":int(a.settings.paint),"seal":stamp})
 if _record(a):return true
 stock.pop_front()
 _remove_files(id)
 return false
