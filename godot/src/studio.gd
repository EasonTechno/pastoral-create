extends RefCounted
## Personal exhibition and rotating prompts. A photograph can fill one
## permanent frame and one day's commission, even in a friend's world.
## No progress, score or filenames are added to the multiplayer simulation.
const Book=preload("res://src/studio_catalog.gd")
const Eye=preload("res://src/studio_eye.gd")
const Prints=preload("res://src/routes.gd")
const FILE="exhibition.json"
const SEAL_AT=3
const LIMIT_DAYS=96
var page=0
var pick=0
var tracked=""
var folder=""
var state={}
var loaded_day=0
var dailies=[]
var titles={}
var keys=[]
var previous=""
var reveal=""
var just_opened=false

func reset():
 page=0
 pick=0
 just_opened=true

func _id(room,i):
 return "d%d"%i if room==0 else "%d-%d"%[room,i]

func _read(a):
 var path=a.storage._root.path_join(FILE)
 if path!=folder:
  folder=path
  var raw=a.storage._load_or_recover(folder,a.storage.SETTINGS_LIMIT)
  state={"frames":{},"days":{},"seal":0,"tracked":""}
  loaded_day=0
  tracked=""
  previous=""
  reveal=""
  keys=[]
  titles={}
  for room in Book.ROOMS.size():
   for i in Book.ROOMS[room].size():
    var key=_id(room+1,i)
    keys.append(key)
    titles[key]=Book.ROOMS[room][i]
  if raw.get("frames") is Dictionary:
   for k in raw.frames:
    if k in titles and _valid(raw.frames[k]):state.frames[k]=raw.frames[k]
  if raw.get("days") is Dictionary:
   for day in raw.days:
    if not day.is_valid_int() or day.length()>16 or not raw.days[day] is Dictionary:continue
    var batch={}
    for k in raw.days[day]:
     if k in ["d0","d1","d2"] and _valid(raw.days[day][k]):batch[k]=raw.days[day][k]
    if batch:state.days[day]=batch
    if state.days.size()>=LIMIT_DAYS:break
  if raw.get("seal") is float or raw.get("seal") is int:
   var wear=int(raw.seal)
   if wear>0 and wear<=Book.ROOMS.size() and _total(wear)>=SEAL_AT:state.seal=wear
  if raw.get("tracked","") in titles:tracked=raw.tracked
  elif raw.get("tracked","") in ["d0","d1","d2"] and raw.get("day")==a.farm.s.day:tracked=raw.tracked
 if loaded_day!=int(a.farm.s.day):
  if loaded_day>0 and tracked.begins_with("d"):tracked=""
  if reveal.begins_with("d"):reveal=""
  loaded_day=int(a.farm.s.day)
  dailies=Book.daily(loaded_day)
  for i in dailies.size():titles[_id(0,i)]=dailies[i]

func _valid(e):
 if not e is Dictionary:return false
 if not e.get("id") is String or e.id.length() not in range(12,23) or not e.id.is_valid_int() or e.id[0] in ["-","+"]:return false
 if not (e.get("style") is int or e.get("style") is float) or e.style<0 or e.style>=Book.MEDIUM.size() or int(e.style)!=e.style:return false
 return (e.get("day") is int or e.get("day") is float) and e.day>=1 and int(e.day)==e.day

func _save(a):
 state.tracked=tracked
 state.day=loaded_day
 if a.storage._save(folder,state,a.storage.SETTINGS_LIMIT):return true
 folder=""
 return false

func _today():return state.days.get(str(loaded_day),{})

func _find(k):return _today().get(k,{}) if k.begins_with("d") else state.frames.get(k,{})

func _total(room):
 if not room:return _today().size()
 var n=0
 for i in Book.ROOMS[room-1].size():
  if state.frames.has(_id(room,i)):n+=1
 return n

func seal(a):
 _read(a)
 return state.seal

static func _missing(card,seen):
 var notes=[]
 for rule in card[3]:
  var n=seen.get(rule[0],0)
  if n<rule[1]:
   notes.append(rule[2]+(" %d/%d"%[n,rule[1]] if rule[1]>1 else ""))
 return notes

func _ready(seen,daily):
 if tracked and tracked.begins_with("d")==daily and _missing(titles[tracked],seen).is_empty():return tracked
 var catalogue=["d0","d1","d2"] if daily else keys
 for k in catalogue:
  if not _find(k) and _missing(titles[k],seen).is_empty():return k
 return ""

func cue(a,style:int)->String:
 _read(a)
 var seen=Eye.observe(a,style)
 if tracked:
  var card=titles[tracked]
  var left=_missing(card,seen)
  return card[0]+"  ·  "+("可以交画" if not left else "还差 "+"、".join(left))
 var k=_ready(seen,true)
 if not k:k=_ready(seen,false)
 if k:return "可交画  ·  "+titles[k][0]
 return "四季画会  ·  已展出 %d / %d"%[state.frames.size(),keys.size()]

func expose(a,style:int,image_id:String)->String:
 _read(a)
 return _accept(a,Eye.observe(a,style),style,image_id)

func _accept(a,seen,style,image_id):
 var plate={"id":image_id,"style":style,"day":loaded_day}
 if not seen or not _valid(plate) or previous==image_id:return ""
 # A retry after resuming the app may repeat the most recent callback.
 for sheet in [state.frames,_today()]:
  for art in sheet.values():
   if art.id==image_id:return ""
 var wall=_ready(seen,false)
 var daily=_ready(seen,true)
 if not wall and not daily:return ""
 var messages=[]
 var room=0
 if wall:
  room=int(wall.get_slice("-",0))
  var n=_total(room)
  var again=state.frames.has(wall)
  state.frames[wall]=plate
  if n<SEAL_AT and _total(room)==SEAL_AT:
   state.seal=room
   messages.append("解锁并钤上「%s」印"%Book.SEALS[room])
  elif not again and _total(room)==Book.ROOMS[room-1].size():
   messages.append("「%s」全辑入展"%Book.SEALS[room])
  else:messages.append(("换画" if again else "入展")+"《"+titles[wall][0]+"》")
 if daily:
  var day=str(loaded_day)
  if not state.days.has(day):
   if state.days.size()>=LIMIT_DAYS:state.days.erase(state.days.keys().front())
   state.days[day]={}
  state.days[day][daily]=plate
  messages.append("今日委托 %d/3"%_today().size())
 reveal=tracked if tracked else wall if wall else daily
 if tracked in [wall,daily]:tracked=""
 if not _save(a):return "照片已收下，画会记录写入失败"
 previous=image_id
 return "  ·  ".join(messages)

func _choose(a,n,i):
 page=n
 pick=i
 a.refresh(false)

func _featured(card):
 return card[3][0][0]=="p4"

func _preview(a,card):
 return a.dial.swatch(4) if _featured(card) else Prints.photo(card[2])

func _take(a,k):
 tracked=k
 var saved=_save(a)
 a.take_picture()
 if not saved:a.toast("本次画题记录写入失败")
 if k in titles and _featured(titles[k]) and a.settings.paint!=4:a.dial.change(a,4)

func _press(a,n):
 if _total(n)<SEAL_AT:return
 state.seal=n if state.seal!=n else 0
 if not _save(a):a.toast("印章未能保存")
 a.refresh()

func _edit(a):
 tracked=""
 if not _save(a):a.toast("画题未能保存")
 a.refresh()

func _image(u,parent,tex):
 var art=TextureRect.new()
 art.texture=tex
 art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 art.mouse_filter=Control.MOUSE_FILTER_IGNORE
 parent.add_child(art)
 return art

func _tile(a,grid,i,wide,height):
 var u=a.ui
 var key=_id(page,i)
 var card=titles[key]
 var saved=_find(key)
 var hot=i==pick
 var button=u.fill(u.btn(grid,"",_choose.bind(a,page,i),"","gold" if hot else "dark",wide,height))
 var tex=a.album_texture(saved.id) if saved else null
 var art=_image(u,button,tex if tex else _preview(a,card))
 u.anchor(art,0,0,1,1,4,4,-4,-5)
 art.modulate=Color.WHITE if hot or saved else Color("cfcbc1")
 var band=u.label(button,"   "+("纸雕特展  ·  " if _featured(card) else "")+card[0],18,"443020" if hot else "fff3ce")
 band.add_theme_stylebox_override("normal",u.frame("ffcf6df2" if hot else "12383bed","874828",3,0,0,2))
 u.anchor(band,0,1,1,1,4,-37,-4,-5)
 if page==0 and not saved and height>88:
  var ribbon=u.label(button,"  "+["找一找","换画材","摆构图"][i]+"  ",17,"fff5ce")
  ribbon.add_theme_stylebox_override("normal",u.frame(["1b5a51ed","8b3824ed","39335bed"][i],"ffd993",6,1,0,4))
  u.anchor(ribbon,0,0,0,0,13,11,94,44)
 if saved or key==tracked:
  var badge=u.label(button," 已展 " if saved else " 取景中 ",16,"fff5c6")
  badge.add_theme_stylebox_override("normal",u.frame("b53a2b" if saved else "165755","ffdf8b",6,1,0,3))
  u.anchor(badge,1,0,1,0,-(68 if saved else 84),9,-9,39)

func _show(a,col,key,height):
 var u=a.ui
 var record=_find(key)
 var card=titles[key]
 var tex=a.album_texture(record.id) if record else null
 var box=u.panel(col,u.frame("17383d","b76b31",8,2,1,5))
 var art=_image(u,box,tex if tex else _preview(a,card))
 art.custom_minimum_size.y=height
 var label="第 %d 天  ·  %s"%[int(record.day),Book.MEDIUM[int(record.style)]] if tex else ("原片已移出画册，可重拍" if record else "画会寄来的明信片")
 var band=u.label(art,"  "+label,16,"fff5ce")
 band.add_theme_stylebox_override("normal",u.frame("17363acc","89522f",1,0,0,4))
 u.anchor(band,0,1,1,1,0,-31,0,0)
 var row=u.h(col)
 u.sprite(row,Book.GLYPHS[page] if page else "sun",32)
 u.label(row,card[0],23,"1c574d")
 u.space(row)
 if record:u.label(row,"已入展",17,"9b422b")
 var req=[]
 for r in card[3]:req.append(r[2]+(" ×%d"%r[1] if r[1]>1 else ""))
 u.label(col,"   ·   ".join(req),19,"954125",true)
 u.label(col,card[1],18,"684629",true)
 var gap=Control.new()
 gap.size_flags_vertical=Control.SIZE_EXPAND_FILL
 col.add_child(gap)
 var bar=u.h(col)
 if page==6:
  u.btn(bar,"航图",a.open.bind("routes"),"map","cream",113,53)
 elif page==4 and pick>=5:
  u.btn(bar,"建造",a.open.bind("works"),"hammer","cream",113,53)
 elif page==1 and pick==7:
  u.btn(bar,"营造",a.open.bind("decor"),"leaf","cream",113,53)
 elif page==2 and pick>=6:
  u.btn(bar,"牧场",a.open.bind("fauna"),"milk","cream",113,53)
 elif page==3 and pick==7:
  u.btn(bar,"灯会",a.open.bind("social"),"heart","cream",113,53)
 if key==tracked:u.btn(bar,"取消追踪",_edit.bind(a),"","plain",124,53)
 var action="纸雕取景" if _featured(card) and a.settings.paint!=4 else ("重拍此画" if record else "去取景")
 u.fill(u.btn(bar,action,_take.bind(a,key),"check" if record else "leaf","green",0,55))

func render(a,_id,body):
 _read(a)
 # Returning from the camera lands on the freshly painted frame. If the
 # chosen composition still needs work, its original brief stays in view.
 if just_opened:
  just_opened=false
  var resume=tracked if tracked else reveal
  reveal=""
  if resume in titles:
   if resume.begins_with("d"):pick=int(resume.substr(1))
   else:
    page=int(resume.get_slice("-",0))
    pick=int(resume.get_slice("-",1))
 var u=a.ui
 var tabs=u.h(body,7)
 var spacious=a.touch and a.mobile_width()>1160.
 for i in Book.SEALS.size():
  var icon="check" if i and state.seal==i else ("sun" if i==0 else Book.GLYPHS[i])
  var btn=u.fill(u.btn(tabs,"今日" if i==0 else Book.SEALS[i],_choose.bind(a,i,0),icon,"green" if page==i else "cream",0,56 if a.touch else 48))
  if i and _total(i)>=SEAL_AT:btn.add_theme_color_override("font_color",Color("ffdc75" if page==i else "9a4627"))
 var both=u.h(body,12)
 var display_width=floorf(a.mobile_width()*.525)
 var list=u.v(both,9)
 list.custom_minimum_size.x=display_width
 var grid=u.grid(list,2 if page else 1)
 var tall=455 if a.touch else 360
 var rows=ceili(Book.ROOMS[page-1].size()*.5) if page else 3
 var h=int(float(tall+9)/rows)-9
 var width=int((display_width-9)*.5) if page else int(display_width)
 var count=Book.ROOMS[page-1].size() if page else 3
 for i in count:
  # An unpaired exhibition print spans the bottom of the two-column wall.
  if page and count%2 and i==count-1:_tile(a,list,i,display_width,h)
  else:_tile(a,grid,i,width,h)
 var right=u.fill(u.panel(both,u.frame("fff2d3","945831",11,2,2,12)))
 _show(a,u.v(right,7),_id(page,pick),172 if a.touch else 104)
 var bar=u.h(body,8)
 var total=_total(page)
 if page:
  u.label(bar,"本辑 %d / %d"%[total,Book.ROOMS[page-1].size()],18,"684326")
  if total>=SEAL_AT:
   u.btn(bar,"卸下印章" if state.seal==page else "钤印 · "+Book.SEALS[page],_press.bind(a,page),"","gold",150,52)
  else:u.label(bar,"再展 %d 幅解锁%s印"%( [SEAL_AT-total,Book.SEALS[page]] ),17,"82512d")
 else:u.label(bar,"第 %d 天    今日 %d / 3    ·    常设 %d / %d"%[loaded_day,total,state.frames.size(),keys.size()],19,"24554c")
 u.space(bar)
 if spacious:u.label(bar,"每次留影可完成一条委托和一幅常设画。",17,"6a4329")
 u.btn(bar,"画册",a.open.bind("album"),"book","cream",112,55)
 u.btn(bar,"自由取景",_take.bind(a,""),"map","green",149,55)
