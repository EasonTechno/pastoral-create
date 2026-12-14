extends SceneTree
## Explore every lead and pact, including a JSON boundary after every write.
## Run with SCREEN=/absolute/prefix- and a display for illustrated previews.
const Farm = preload("res://src/farm.gd")
const N = preload("res://src/neighbors.gd")
const Cast=preload("res://src/neighbors_cast.gd")
class Stage:
 extends RefCounted
 var home=Node3D.new()
 var palette=preload("res://src/pigments.gd").new()

class Preview:
 extends RefCounted
 var farm=Farm.new()
 var ui=preload("res://src/ui.gd").new()
 var command=[]
 func refresh(_keep=true):pass
 func do(op,args):command=[op,args]
 func ask(_msg,fn):fn.call()

var a=Preview.new()
var f=a.farm
var book=N.new()
var journal=N.Journal.new()
var checks=0
var errors=0
var dest=OS.get_environment("SCREEN")
var body
var screen

func _initialize():
 run.call_deferred()

func check(ok,why):
 checks+=1
 if not ok:
  errors+=1
  printerr("FAILED ",why)

func act(op,id="",choice=""):
 var sent=N.args(f.s,op,id,choice)
 var result=N.execute(f,sent)
 check(f.s.has("neighbors") and f.s.neighbors.rev==(sent[3]+1)%N.MOD,"expected change for %s  %s"%[sent,result])
 var clone=JSON.parse_string(JSON.stringify(f.s))
 check(N.valid(clone) and f.validate(clone) and journal.valid(clone),"invalid save after %s  %s"%[sent,result])
 f.s=clone
 unchanged(sent)
 return result

func unchanged(cmd):
 var before=f.s.duplicate(true)
 var why=N.execute(f,cmd)
 check(before==f.s,"unexpected change %s  %s"%[cmd,why])

func start():
 f.start()
 journal.initialize(f.s)
 for item in f.items:f.s.inv[item]=40
 for key in ["water","harvest","craft","fish","build"]:f.s.stats[key]=7

func _preview():
 root.size=Vector2i(990,570)
 screen=a.ui.panel(root,a.ui.frame("f9d691","593220",20,4,7,18))
 screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var scroll=ScrollContainer.new()
 screen.add_child(scroll)
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 body=a.ui.fill(a.ui.v(scroll,10))
 a.ui.reduced=true

func view(id,i,tag=""):
 a.ui.clear(body)
 book.requested=id
 book.reset()
 book.tab=i
 var before=f.s.duplicate(true)
 book.render(a,"neighbors",body)
 check(f.s==before,"preview must be read-only")
 check(body.get_combined_minimum_size().x<942,"wide panel %s %d width=%s"%[id,i,body.get_combined_minimum_size().x])
 if dest and tag:
  for j in 4:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(dest+tag+".png")

func _campaign(index,mode):
 start()
 for key in N.TALES:
  var t=N.TALES[key]
  var lead=t.pair[index]
  var op=t[lead]
  unchanged(N.args(f.s,"chapter",key,"begin"))
  for id in t.pair:
   unchanged(N.args(f.s,"gift",id,"wood"))
   act("talk",id)
   unchanged(N.args(f.s,"talk",id))
   unchanged(N.args(f.s,"reply",id,"a"))
   unchanged(N.args(f.s,"gift",id,"rocket"))
   var like=N.PEOPLE[id].likes[0]
   var count=f.s.inv[like]
   act("gift",id,like)
   check(f.s.inv[like]==count-1,"gift consumed")
   unchanged(N.args(f.s,"gift",id,like))
  act("chapter",key,"begin")
  unchanged(N.args(f.s,"chapter",key,"begin"))
  act("chapter",key,lead)
  unchanged(N.args(f.s,"chapter",key,"work"))
  var stale=N.args(f.s,"chapter",key,"work")
  f.sleep()
  unchanged(stale)
  var item=op.cost.keys()[0]
  f.s.inv[item]=0
  unchanged(N.args(f.s,"chapter",key,"work"))
  f.s.inv[item]=23
  var stat=op.stat
  f.s.stats[stat]=0
  unchanged(N.args(f.s,"chapter",key,"work"))
  if index: f.s.stats[op.alternate]=1
  else: f.s.stats[stat]=op.target
  act("chapter",key,"work")
  check(f.s.inv[item]==23-op.cost[item],"cost paid once")
  unchanged(N.args(f.s,"chapter",key,"both"))
  for id in t.pair:
   act("reply",id,"b" if index else "a")
   unchanged(N.args(f.s,"reply",id,"b"))
   act("talk",id)
   act("gift",id,N.PEOPLE[id].likes[1])
  act("chapter",key,mode)
  unchanged(N.args(f.s,"chapter",key,"finish"))
  unchanged(N.args(f.s,"invite",lead))
  f.sleep()
  act("chapter",key,"finish")
  check(f.s.stats[t.stat]==1,"production link "+t.stat)
  unchanged(N.args(f.s,"chapter",key,"finish"))
  var goods=N._supplies(f.s.neighbors)
  check(goods[op.parcel.keys()[0]]>=op.parcel.values()[0]*(2 if mode=="both" else 1),"pact cargo")
  view(lead,4)
  var guests=N.SUPPER[key].keys()
  guests.erase("intro")
  var guest=guests[index]
  if not f.s.story.people[guest].visits:
   unchanged(N.args(f.s,"supper",key,guest))
   journal.talk(f.s,guest)
  view(lead,4)
  var prev=f.s.story.people[guest].points
  act("supper",key,guest)
  check(f.s.story.people[guest].points==prev+2,"journal dinner bonus")
  unchanged(N.args(f.s,"supper",key,guest))
  var money=f.s.money
  f.s.money=N.LIMIT
  unchanged(N.args(f.s,"claim"))
  f.s.money=money
  var basket=goods.keys()[0]
  var stored=f.s.inv[basket]
  f.s.inv[basket]=N.LIMIT
  unchanged(N.args(f.s,"claim"))
  f.s.inv[basket]=stored
  act("claim")
  check(f.s.money==money+8*f.s.stats.neighbor_supper,"cash dividend")
  unchanged(N.args(f.s,"claim"))
  for id in t.pair:
   act("invite",id)
   view(id,3)
   unchanged(N.args(f.s,"invite",lead))
   check(N.schedule(f.s,id,"rain",4)[0]=="cottage","nightly home")
   f.sleep()
   for plot in f.s.plots.values():
    plot.growth=0.15
    plot.wet=0.
   N.tick(f)
   var wet=0
   for plot in f.s.plots.values():wet+=int(plot.wet>0)
   check(wet==8,"watered eight beds")
   var before=f.s.duplicate(true)
   N.tick(f)
   check(before==f.s,"at most once per day")
   act("leave",id)
 check(f.s.stats.neighbor_chapter==15 and f.s.stats.neighbor_project==3 and f.s.stats.neighbor_home==6,"campaign totals")
 for id in N.PEOPLE:
  var stop=N.schedule(f.s,id,"sun",2)[0]
  check(stop==(N.PEOPLE[N.PEOPLE[id].friend].home if index else "market"),"linked group schedule")
 for mutator in [
  func(d):d.people.mo.visits="1",
  func(d):d.projects.mill.guest="yu",
  func(d):d.projects.marsh.dates[1]=-5,
  func(d):d.projects.mill.dates[2]=d.projects.mill.dates[1],
  func(d):d.projects.beacon.lead="mo",
  func(d):d.people.he.reply=4,
  func(d):d.resident="yu",
  func(d):d.lived.clear(),
  func(d):d.claim=INF,
  func(d):d.claim=1,
  func(d):d.rev=N.MOD,
  func(d):d.lived["other"]=2]:
  var copy=f.s.duplicate(true)
  mutator.call(copy.neighbors)
  check(not N.valid(copy),"corrupted household accepted")

func run():
 start()
 _preview()
 var before=f.s.duplicate(true)
 check(N.valid(f.s),"old save")
 var cast=Cast.new()
 var valley=Stage.new()
 for id in N.PEOPLE:
  var actor=cast.dress(valley,id)
  check(actor.get_child_count()==5 and actor.get_child(0).mesh.get_surface_count()==1,"articulated body")
  check(id in preload("res://src/valley.gd").NPC,"actor hit testing")
  check(N.schedule(f.s,id,"sun",4)[0]==N.PEOPLE[id].home,"home stop")
  check(N.schedule(f.s,id,"rain",0)==N.PEOPLE[id].rain,"rain stop")
  await view(id,0,id)
  for i in [1,2,3,4]:await view(id,i)
 valley.home.free()
 check(before==f.s,"no write on read")
 for cmd in [[],["talk","he","",0,INF],["talk","he","",0,0.1],["talk","he","",false,1],["talk","he",{},0,1],["talk","bear","",0,1],["chapter","mill","",0,1],["claim","","",0,1]]:
  unchanged(cmd)
 for i in [0,1]:
  for pact in ["both","solo"]:_campaign(i,pact)
 for id in N.PEOPLE:
  for i in 5:await view(id,i,"final-"+id+"-"+str(i) if id=="mo" else "")
 start()
 for id in ["ting","cen"]:
  act("talk",id)
  act("gift",id,N.PEOPLE[id].likes[0])
 act("chapter","marsh","begin")
 await view("ting",2,"choice")
 act("chapter","marsh","ting")
 await view("ting",2,"materials")
 f.sleep()
 act("chapter","marsh","work")
 await view("ting",2,"pact")
 print("Neighbor checks: ",checks,", failures: ",errors)
 screen.queue_free()
 quit(1 if errors else 0)
