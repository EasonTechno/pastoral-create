extends RefCounted
## Local reading progress only. Lessons never run a farm command and are
## deliberately absent from the authoritative save and network snapshot.
const GROUPS=["初来乍到","田园生活","机械创造","小镇故事","山海远行","共建与管理"]
const STAMPS=["wheat","leaf","gear","heart","rocket","chest"]
const ART=[0,2,3,4,11,6]
const EDITORS=["bench","works","decor"]
const PERSONAL=["machine","animal","fish"]
var library=[]
var index={}
var chapters=[[],[],[],[],[],[]]
var bookmarks={}
var finished={}
var active=""
var folded=false
var group=0
var preview=""
var entry=0
var source=""
var peek=false
var dirty=true
var elapsed=0.
var ticks=0.
var counter=0
var last=""

func _init():
 for book in [preload("res://src/lessons_farm.gd"),preload("res://src/lessons_works.gd"),preload("res://src/lessons_valley.gd"),preload("res://src/lessons_carillon.gd"),preload("res://src/lessons_gallery.gd")]:
  for course in book.LESSONS:
   var id=course[0]
   var category=1
   if id in ["first","farm_view","farm_till","farm_batch","farm_tools","farm_market","farm_rest","farm_calendar"]:category=0
   elif id.begins_with("wrk_"):category=2
   elif id.begins_with("town_"):category=3
   elif id.begins_with("wild_") or id.begins_with("sky_"):category=4
   elif id.begins_with("life_"):category=5
   chapters[category].append(id)
   index[id]=course
   library.append(course)
 if library:preview=library[0][0]

func reset():pass

func declined(a):return not a.settings.lessons

func restore(a):
 bookmarks={}
 finished={}
 active=""
 folded=false
 peek=false
 dirty=true
 source=""
 preview="first"
 group=0
 entry=0
 if a.guest:return
 var data=a.storage.read_notes(a.slot)
 if data.get("farm")!=a.farm.s.farm_name:return
 var stored=data.get("courses")
 if not stored is Dictionary:return
 for id in stored:
  if not index.has(id):continue
  var value=stored[id]
  if not value is Dictionary or not value.get("at") is float:continue
  var n=int(value.at)
  if n<0 or n>=index[id][4].size():continue
  var base=value.get("base")
  if not base is Dictionary:continue
  var good=true
  for key in base:
   if not base[key] is float:good=false
  if good:bookmarks[id]={"at":n,"base":base}
 var completed=data.get("completed",[])
 if completed is Array:
  for id in completed:
   if id is String and index.has(id):finished[id]=true
 if bookmarks.has(data.get("following","")):active=data.following
 folded=data.get("folded")==true
 if active:clamp_baseline(a)

func persist(a):
 if a.guest or not a.playing:return
 a.storage.write_notes(a.slot,{"farm":a.farm.s.farm_name,"courses":bookmarks,"completed":finished.keys(),"following":active,"folded":folded})

func enroll(a,enabled):
 a.settings.lessons=enabled
 a.save_preferences()
 bookmarks={}
 finished={}
 active=""
 folded=false
 if enabled:begin(a,"first",0)
 else:persist(a)

func chapter(id):
 for i in chapters.size():
  if id in chapters[i]:return i
 return 0

func point(id):
 return int(bookmarks.get(id,{}).get("at",0))

func step():
 return index[active][4][point(active)] if active else []

func count_value(a,kind,key):
 return int(a.farm.s.get(kind,{}).get(key,0))

func snapshot(a,id,n):
 var base={}
 if id=="first":
  for key in ["harvest","plant","water"]:base[key]=count_value(a,"stats",key)
 else:
  var tokens=index[id][4][n][4].split(":")
  if tokens[0] in ["stat","inv"]:
   base[tokens[1]]=count_value(a,"stats" if tokens[0]=="stat" else "inv",tokens[1])
 return base

func clamp_baseline(a):
 # An older automatic save may have been restored after a crash.
 var base=bookmarks[active].base
 var fresh=snapshot(a,active,point(active))
 for key in fresh:
  if not base.has(key) or base[key]>fresh[key]:base[key]=fresh[key]

func begin(a,id,n=-1):
 if not a.playing or not index.has(id):return
 active=id
 folded=false
 if n>=0 or not bookmarks.has(id):
  var start=clampi(n,0,index[id][4].size()-1)
  bookmarks[id]={"at":start,"base":snapshot(a,id,start)}
 else:clamp_baseline(a)
 changed(a)

func changed(a):
 peek=false
 counter=0
 ticks=0.
 dirty=true
 persist(a)

func pause(a):
 active=""
 folded=false
 changed(a)

func fold(a):
 folded=not folded
 changed(a)

func hint():
 peek=not peek
 dirty=true

func advance(a,delta=1):
 if not active:return
 var n=point(active)+delta
 if n<0:return
 if n>=index[active][4].size():
  var title=index[active][1]
  finished[active]=true
  bookmarks.erase(active)
  preview=active
  active=""
  a.toast("读完「"+title+"」  ·  到学堂挑选下一课")
 else:
  var mark=bookmarks[active]
  mark.at=n
  if active!="first":mark.base=snapshot(a,active,n)
 changed(a)

func matches(op,args):
 if not active:return false
 var parts=step()[4].split(":")
 if parts[0]!="op" or parts[1]!=op or parts.size()-2>args.size():return false
 for i in range(2,parts.size()):
  if str(args[i-2])!=parts[i]:return false
 return true

func target_count():
 var condition=step()[4].split(":")
 if condition[0] not in ["stat","inv"]:return 0
 return 3 if active=="first" and point(active)==1 else int(condition[2])

func success(a):
 var parts=step()[4].split(":")
 match parts[0]:
  "page":return a.page==parts[1]
  "tool":
   if active=="first":
    var stat="plant" if point(active)==2 else "water"
    if count_value(a,"stats",stat)-bookmarks[active].base[stat]>=2:return true
   return a.tool==parts[1]
  "stat","inv":
   var kind="stats" if parts[0]=="stat" else "inv"
   var now=maxi(0,count_value(a,kind,parts[1])-int(bookmarks[active].base.get(parts[1],0)))
   if now!=counter:
    counter=now
    dirty=true
   return now>=target_count()
  "has":
   var data=a.farm.s
   for key in parts[1].split("."):
    if not data is Dictionary or not data.has(key):return false
    data=data[key]
   return bool(data)
 return false

func check(a):
 # One sweep can complete both harvest exercises. Never advance a
 # "read" step, make a purchase or change the player's current page.
 for i in 8:
  if not active or not success(a):break
  advance(a)

func dest(a):
 var id=step()[0]
 if id==a.page or not id:return ""
 if id=="@" or id in PERSONAL:return "@" if a.page else ""
 return id

func jump(a):
 if not active:return
 var id=dest(a)
 if id=="@":a.close()
 elif id:a.open(id)

func caption(a):
 var id=dest(a)
 if id=="@":return "回农庄"
 if id:
  if not a.journey.available(a.farm.s,id):return "第%d站解锁"%a.journey.PAGE[id]
  return a.PAGES[id][1]
 return ""

func action_label():
 return ("读完" if point(active)+1==index[active][4].size() else "下一步") if not step()[4] else "跳过"

func line_title():
 var goal=target_count()
 var count="   %d/%d"%[mini(goal,counter),goal] if goal>1 else ""
 return "%02d/%02d    %s%s"%[point(active)+1,index[active][4].size(),step()[1],count]
