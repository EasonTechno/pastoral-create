extends RefCounted
## A local contact sheet, separate from saves and server commands.
const Book=preload("res://src/studio_catalog.gd")
# These full-width proofs belong to the album and the open comparison
# window. Keep them out of the startup scene and release on page close.
const SWATCHES=["res://assets/swatch0.webp","res://assets/swatch1.webp","res://assets/swatch2.webp",
 "res://assets/swatch3.webp","res://assets/swatch4.webp"]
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
var value_key

## Two actual in-game exposures at the same place. They keep their own
## perspective. A movable mask uncovers one exposure, never blends them.
class Proof extends Control:
 const FACE=preload("res://assets/Valley.otf")
 const HONEY=Color("ffdaa2")
 const DARK=Color("123039f5")
 var paper=[]
 var titles=[]
 var first=-1
 var last=0
 var split=false
 var seam=.43
 var held=-2
 var moved=false
 var start=Vector2.ZERO

 func configure(textures,names,selected,other):
  paper=textures
  titles=names
  first=other
  last=selected
  mouse_default_cursor_shape=Control.CURSOR_HSPLIT
  mouse_filter=Control.MOUSE_FILTER_STOP
  clip_contents=true
  focus_mode=Control.FOCUS_CLICK
  texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
  resized.connect(queue_redraw)

 func drag(x):
  split=true
  seam=clampf(x/maxf(1.,size.x),.005,.995)
  queue_redraw()

 func _notification(what):
  if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_VISIBILITY_CHANGED:held=-2

 func _gui_input(e):
  if e is InputEventKey:
   if not e.pressed:return
   match e.keycode:
    KEY_LEFT:drag(size.x*(seam-.04))
    KEY_RIGHT:drag(size.x*(seam+.04))
    KEY_ENTER,KEY_SPACE:
     split=not split
     queue_redraw()
    _:return
   accept_event()
   return
  if e is InputEventMouse:
   if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
  elif not (e is InputEventScreenTouch or e is InputEventScreenDrag):return
  var id=-1 if e is InputEventMouse else e.index
  if e is InputEventMouseButton or e is InputEventScreenTouch:
   if e.pressed and held==-2:
    held=id
    start=e.position
    moved=false
   elif not e.pressed and held==id:
    held=-2
    if not moved and not e.canceled:
     split=not split
     seam=.43
     queue_redraw()
  elif held==id:
   if absf(e.position.x-start.x)>5.:moved=true
   if moved:drag(e.position.x)
  accept_event()

 func _caption(label,at:Vector2,hot=false):
  var width=FACE.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+30
  var rect=Rect2(at.x if at.x>0 else size.x+at.x-width,at.y,width,37)
  draw_rect(rect,Color("ffce77f1") if hot else DARK)
  draw_rect(rect,HONEY,false,1.)
  draw_string(FACE,rect.position+Vector2(0,25),label,HORIZONTAL_ALIGNMENT_CENTER,width,18,DARK if hot else HONEY)

 func _print(tex,edge):
  var image=tex.get_size()
  var span=size/maxf(size.x/image.x,size.y/image.y)
  draw_texture_rect_region(tex,Rect2(Vector2.ZERO,size*Vector2(edge,1)),Rect2((image-span)*.5,span*Vector2(edge,1)))

 func _draw():
  if not size.x or not size.y or paper.is_empty():return
  _print(paper[last],1.)
  if split:
   _print(paper[first],seam)
   var center=Vector2(size.x*seam,size.y*.5)
   for n in [5,2]:
    draw_line(Vector2(center.x,0),Vector2(center.x,size.y),DARK if n==5 else HONEY,n)
   draw_circle(center,24,DARK)
   draw_arc(center,22,0,TAU,52,HONEY,2.,true)
   for d in [-1.,1.]:
    draw_polyline(PackedVector2Array([center+Vector2(5*d,-7),center+Vector2(12*d,0),center+Vector2(5*d,7)]),HONEY,2.8,true)
   if center.x>135:_caption(titles[first],Vector2(14,14))
   if size.x-center.x>135:_caption(titles[last],Vector2(-14,14),true)
  else:
   _caption(titles[last],Vector2(14,14),true)
   _caption("划动对照 · "+titles[first],Vector2(-14,size.y-51))
  draw_rect(Rect2(Vector2.ZERO,size).grow(-1),HONEY,false,1.6)

var other=-1
var proof
func reset():
 offset=0
 other=-1
 proof=null

func ribbon(a,parent):
 var u=a.ui
 var row=u.h(u.card(parent),9)
 u.label(row,"画风",22,"194843")
 for i in Book.MEDIUM.size():
  var on=i==a.settings.paint
  u.fill(u.btn(row,a.medium.NAMES[i],a.setting.bind("paint",i),"check" if on else "","green" if on else "cream",0,56))
 u.btn(row,"试色册",a.open.bind("media"),"leaf","gold",150,56)

func _select(a,i):
 if a.page!="media" or a.settings.paint==i:return
 var keep_seam=proof.seam if is_instance_valid(proof) and proof.split else -1.
 other=int(a.settings.paint)
 a.setting("paint",i)
 if keep_seam>0. and is_instance_valid(proof):
  proof.split=true
  proof.seam=keep_seam
  proof.queue_redraw()

func swatch(id:int):
 return load(SWATCHES[id])

func _folio(a,body):
 var u=a.ui
 var m=a.medium
 var selected=int(a.settings.paint)
 var prior=other if other>=0 and other!=selected else (4 if selected==0 else 0)
 var active_notes=a.playing and a.coach.active!="" and not a.coach.folded
 var available=a.mobile_height()-(100 if active_notes else 0)
 var width=a.mobile_width()
 var height=clampf(minf(available-94.,(width-244.)*.50),286.,528.)
 var row=u.h(body,12)
 var matte=u.fill(u.panel(row,u.frame("233d3f","7c4126",10,2,3,7)))
 proof=Proof.new()
 matte.add_child(proof)
 proof.custom_minimum_size.y=height
 var plates=[]
 for i in SWATCHES.size():plates.append(swatch(i))
 proof.configure(plates,m.TITLES,selected,prior)
 var choices=u.v(row,7)
 var width_list=clampf(width-height*2.17-26.,274.,451.)
 choices.custom_minimum_size.x=width_list
 for i in Book.MEDIUM.size():
  var hot=i==selected
  var button=u.btn(choices,"",_select.bind(a,i),"","green" if hot else "cream",0,53)
  button.size_flags_vertical=Control.SIZE_EXPAND_FILL
  var scene=TextureRect.new()
  button.add_child(scene)
  scene.texture=plates[i]
  scene.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  scene.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
  scene.mouse_filter=Control.MOUSE_FILTER_IGNORE
  scene.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
  var edge=clampf(width_list*.37,86.,160.)
  u.anchor(scene,0,0,0,1,7,6,edge,-9)
  var caption=u.label(button,m.NAMES[i],21,"ffefb5" if hot else "173e40")
  u.anchor(caption,0,0,0,1,edge+10,0,edge+61,-4)
  var title=u.label(button,m.TITLES[i],17,"ecdcaf" if hot else "8b5332")
  u.anchor(title,0,0,1,1,edge+66,0,-10,-4)
  if hot:
   var pin=u.sprite(button,"check",28)
   u.anchor(pin,1,.5,1,.5,-36,-16,-8,12)
 var tools=u.h(u.card(body),9)
 u.btn(tools,"设置",a.open.bind("settings"),"gear","cream",115,55)
 u.fill(u.label(tools,m.NOTES[selected],18,"21544b",true))
 if selected:
  for i in 3:
   var on=a.settings.strokes==i
   u.btn(tools,["细笔","标准","阔笔"][i],a.setting.bind("strokes",i),"","green" if on else "cream",94,54)
 if a.playing:u.btn(tools,"实景试画",a.take_picture,"sun","green",155,55)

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
 _folio(a,body)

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
    "values":p.get("values",false)==true,"paint":clampi(int(str(p.get("paint",0))),0,Book.MEDIUM.size()-1),"strokes":clampi(int(str(p.get("strokes",1))),0,2),"seal":clampi(int(str(p.get("seal",0))),0,6)})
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
  _picture(card,swatch(a.settings.paint),202.,a.take_picture)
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
  u.btn(col,"第 %d 天 · %s"%[p.day,Book.MEDIUM[p.paint]+("稿" if p.get("values",false) else "")],act,"","cream",0,54)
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
 change(a,entry.paint,entry.get("strokes",1))
 if entry.get("values",false):study(a)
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
 tick(a,0.)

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
 value_key=u.btn(top,"明暗稿",study.bind(a),"","glass",110,60)
 u.btn(top,"井字格",grid,"","glass",110,60)
 u.btn(top,"收起",a.close,"","cream",92,60)
 var bot=u.h(rails,8)
 u.anchor(bot,0,1,1,1,14,-84,-14,-15)
 left_turn=u.btn(bot,"左转",rotate.bind(a,1),"","glass",87,65)
 right_turn=u.btn(bot,"右转",rotate.bind(a,-1),"","glass",87,65)
 u.space(bot)
 for i in Book.MEDIUM.size():
  var b=u.btn(bot,Book.MEDIUM[i],change.bind(a,i),"","glass",106,65)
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

func study(a):
 if busy or reading or a.page!="lens":return
 a.medium.study(not a.medium.values,a.farm.daylight())
 value_key.text="回彩色" if a.medium.values else "明暗稿"
 result="已收起笔触，观察轮廓和光影" if a.medium.values else "已恢复彩色与笔触"
 linger=2.1
 wait=0.

func grid():lattice.visible=not lattice.visible

func rotate(a,n):
 if split:
  split.hide()
  split.release_scene(a)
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
  var active=i==int(a.settings.paint)
  pickers[i].icon=a.ui.texture("check") if active else null
  pickers[i].add_theme_stylebox_override("normal",a.ui.frame("15554df5" if active else "192d33df","ffd68c" if active else "1f3236",10,2,4,14))
  pickers[i].add_theme_constant_override("icon_max_width",24)

func change(a,i,pen=-1):
 if busy or a.page!="lens" or reading:return
 a.settings.paint=i
 if pen>=0:a.settings.strokes=pen
 a.medium.apply(i,a.settings.strokes,a.farm.daylight())
 a.save_preferences()
 _mark(a)
 wait=0.
 linger=0.
 tick(a,0.)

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
 if a.medium.values:a.medium.study(false,a.farm.daylight())
 value_key=null
 if is_instance_valid(split):split.release_scene(a)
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
  "values":a.medium.values,"paint":int(a.settings.paint),"strokes":int(a.settings.strokes),"seal":stamp})
 if _record(a):return true
 stock.pop_front()
 _remove_files(id)
 return false
