extends "res://src/field_notes.gd"
## The reader and the in-game coach share the same text and checkpoints.
## Reading ahead never moves the checkpoint.
var group_page=0
var reading=false
var contextual=[]
var pick_count=6
var query=""
var request

func search_box(a,top):
 var u=a.ui
 request=u.field(top,"搜课程、工具、做法",query)
 request.custom_minimum_size.x=clampf(a.mobile_width()*.28,225,475)
 request.max_length=22
 request.clear_button_enabled=true
 request.text_submitted.connect(search.bind(a),CONNECT_DEFERRED)
 u.btn(top,"查课",submit.bind(a),"","cream",90,52)

func submit(a):
 if is_instance_valid(request):search(request.text,a)

func search(text,a):
 if a.page!="school":return
 if is_instance_valid(request):request.release_focus()
 var key=text.strip_edges().left(22)
 if not key:
  contextual=[]
  query=""
  section(a,chapter(preview))
  return
 var direct=[]
 var inside=[]
 for lesson in library:
  if key in lesson[1] or key in lesson[2]:
   direct.append(lesson[0])
   continue
  for item in lesson[4]:
   if key in item[1] or key in item[2] or key in item[3] or (a.PAGES.has(item[0]) and key in a.PAGES[item[0]][1]):
    inside.append(lesson[0])
    break
 if direct.is_empty() and inside.is_empty():
  a.toast("没找到「"+key+"」，试试小麦、齿轮或航线")
  return
 query=key
 contextual=direct+inside
 section(a,-1)


func browse(a,focus=""):
 query=""
 source=a.page if a.page not in ["school","new"]+EDITORS else ""
 contextual=[]
 if focus:
  for course in library:
   for task in course[4]:
    if task[0]==focus:
     contextual.append(course[0])
     break
 var id=active if active else preview
 if contextual:id=contextual[0]
 if not index.has(id):id=library[0][0]
 group=-1 if contextual else chapter(id)
 preview=id
 entry=point(id)
 group_page=int(float(courses().find(id))/pick_count)
 reading=false
 a.open("school")

func courses():
 return contextual if group<0 else chapters[group]

func section(a,n):
 group=n
 group_page=0
 reading=false
 choose(a,courses()[0])

func flip(a,n):
 group_page=n
 choose(a,courses()[n*pick_count])

func choose(a,id):
 preview=id
 entry=point(id)
 reading=false
 a.refresh(false)

func seek(a,n):
 entry=n
 reading=true
 a.refresh(false)

func start(a,n):
 var id=preview
 begin(a,id,n)
 var p=step()[0]
 if p and p!="@" and p not in PERSONAL and (p!="room" or a.net.room):
  a.open(p)
 else:a.close()
 check(a)

func resume(a):
 preview=active
 if source and source!="more":
  a.open(source)
 else:a.close()

func stop(a):
 pause(a)
 a.refresh(false)

func leave(a):
 if source:a.open(source)
 else:a.close()

func render(a,_id,body):
 var u=a.ui
 var tabs=u.h(body,7)
 if contextual:
  u.fill(u.btn(tabs,"搜索" if query else "本页",section.bind(a,-1),"","green" if group<0 else "cream",0,51))
 for i in GROUPS.size():
  if not chapters[i]:continue
  var b=u.fill(u.btn(tabs,GROUPS[i],section.bind(a,i),STAMPS[i] if a.mobile_width()>1280 or group==i else "","green" if group==i else "cream",0,52))
  b.add_theme_font_size_override("font_size",19 if a.touch else 18)
 var split=u.h(body,13)
 var col=u.v(split,8)
 col.custom_minimum_size.x=roundf(a.mobile_width()*.32)
 var catalog=courses()
 var pages=ceili(float(catalog.size())/pick_count)
 group_page=clampi(group_page,0,pages-1)
 var head=u.h(col,5)
 var sub=u.label(head,("找到%d课"%catalog.size() if group<0 and query else "选一课")+"   %d / %d"%[group_page+1,pages],18,"643c25")
 u.fill(sub)
 if pages>1:
  u.btn(head,"上页",flip.bind(a,posmod(group_page-1,pages)),"","plain",66,46)
  u.btn(head,"下页",flip.bind(a,posmod(group_page+1,pages)),"","plain",66,46)
 for id in catalog.slice(group_page*pick_count,(group_page+1)*pick_count):
  var course=index[id]
  var kind="green" if id==preview else "gold" if id==active else "cream"
  var b=u.btn(col,course[1],choose.bind(a,id),"check" if id in finished else course[3],kind,0,62 if a.touch else 51)
  b.alignment=HORIZONTAL_ALIGNMENT_LEFT
  b.clip_text=true
  b.add_theme_font_size_override("font_size",18 if course[1].length()>8 and a.mobile_width()<1100 else 19)
  var n=course[4].size()
  var progress="%d/%d"%[point(id)+1,n] if bookmarks.has(id) else "%d 步"%n
  var l=u.label(b,progress,16,"fff2c7" if id==preview else "865830")
  l.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
  u.anchor(l,1,0,1,1,-66,0,-14,0)
 var lesson=index[preview]
 var card=u.panel(split,u.frame("fff1d2","956336",13,2,3,15))
 u.fill(card)
 var right=u.v(card,10)
 var panorama=TextureRect.new()
 panorama.texture=a.Farm.Routes.photo(ART[chapter(preview)])
 panorama.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 panorama.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 panorama.custom_minimum_size.y=129 if a.touch else 84
 right.add_child(panorama)
 var nameplate=u.label(panorama,"   "+lesson[1]+"    ·    "+str(lesson[4].size())+" 步",22,"fff2cc")
 nameplate.add_theme_stylebox_override("normal",u.frame("153938e6","985029",1,0,0,5))
 u.anchor(nameplate,0,1,1,1,0,-44,0,0)
 u.label(right,lesson[2],19,"8d542d",true)
 entry=clampi(entry,0,lesson[4].size()-1)
 var task=lesson[4][entry]
 var row=u.h(right,8)
 u.sprite(row,lesson[3],35)
 u.label(row,"%02d   %s"%[entry+1,task[1]],22,"1c594c")
 u.space(row)
 u.btn(row,"上一步",seek.bind(a,entry-1),"","plain",94,47).disabled=entry==0
 u.btn(row,"下一步",seek.bind(a,entry+1),"","plain",94,47).disabled=entry+1==lesson[4].size()
 u.label(right,task[2],21,"533523",true)
 u.label(right,"小窍门   "+task[3],18,"24665d",true)
 var spare=Control.new()
 spare.size_flags_vertical=Control.SIZE_EXPAND_FILL
 right.add_child(spare)
 if a.playing:
  var actions=u.h(right)
  var rejoin=bookmarks.has(preview)
  var locked=task[0] in a.journey.PAGE and not a.journey.available(a.farm.s,task[0])
  if locked:u.label(actions,"第 %d 站开放"%a.journey.PAGE[task[0]],18)
  if rejoin:u.btn(actions,"从头练",start.bind(a,0),"","plain",114,55)
  var change=reading and entry!=point(preview)
  var title="从第 %d 步跟学"%(entry+1) if change else ("继续跟学" if rejoin else "再练一次" if preview in finished else "跟着做")
  u.fill(u.btn(actions,title,start.bind(a,entry if change else -1),"leaf","green",0,58))
 else:
  u.label(right,"这是预览。进入农庄后，点「学堂」即可跟着练习。",18,"276153",true)
 var foot=u.h(body,10)
 u.label(foot,"已读完  %d / %d  课"%[finished.size(),library.size()],18,"6a4125")
 u.space(foot)
 if a.playing and active:
  u.btn(foot,"暂停跟学",stop.bind(a),"","plain",133,52)
  u.btn(foot,"返回课堂 · "+index[active][1],resume.bind(a),"book","green",0,52)
 if source:u.btn(foot,"返回"+a.PAGES[source][1],leave.bind(a),"","cream",0,52)
