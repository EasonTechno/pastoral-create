extends SceneTree
## Independent farm and presentation checks; never touch player saves.
const Theatre=preload("res://src/theatre.gd")
const Farm=preload("res://src/farm.gd")
class Mock:
 extends RefCounted
 var farm=Farm.new()
 var ui=preload("res://src/ui.gd").new()
 func refresh(_keep=true):pass
 func do(_op,_args):pass
 func ask(_msg,_fn):pass

var a=Mock.new()
var play=Theatre.new()
var f=a.farm
var issues=0
var checks=0
var dest=OS.get_environment("SCREEN")
var page

func _initialize():go.call_deferred()

func test(x,why):
 checks+=1
 if not x:
  printerr("FAILED ",why)
  issues+=1

func request(op,id,n):
 return [op,id,n,Theatre._number(Theatre._ledger(f.s),f.s.day)]

func act(op,id,n):
 var data=request(op,id,n)
 var msg=play.execute(f,data)
 var g=Theatre._ledger(f.s)
 test(data[3]!=Theatre._number(g,f.s.day),"command not applied "+str(data)+" "+msg)
 test(Theatre.valid(f.s),"ledger invalid after "+msg)
 test(f.validate(f.s),"inventory invalid after "+msg)
 return msg

func blocked(args):
 var s=f.s.duplicate(true)
 play.execute(f,args)
 test(s==f.s,"should reject "+str(args))

func fresh():
 f.start()
 for id in f.items:f.s.inv[id]=200
 f.s.money=5000

func prepare():
 fresh()
 var old=f.s.duplicate(true)
 test(Theatre.valid(f.s) and Theatre._ledger(f.s).cast.is_empty() and old==f.s,"legacy")
 blocked(request("choose","qiao",0))
 f.sleep()
 blocked(request("choose","qiao",0))
 f.sleep()
 for bad in [null,3,[],[1,3,0,0],["choose",{},0,0],["choose","su",0.5,0],["choose","su",0,INF],request("choose","lu",2),request("choose","unknown",1),request("build","yu",1),request("show","yu",1),request("cancel","yu",1),request("reserve","su",10)]:
  blocked(bad)
 var stale=request("choose","lu",0)
 act("choose","su",1)
 blocked(stale)
 blocked(request("choose","su",0))
 var tomorrow=request("choose","yu",0)
 f.sleep()
 blocked(tomorrow)
 for i in range(1,4):
  if i>1:f.sleep()
  act("choose","su",i%2)
 test(f.s.day==6 and f.s.theatre.cast.su.path=="1101","one encounter per day")
 blocked(request("rewind","su",0))
 blocked(request("reserve","su",12))
 blocked(request("reserve","su",27))
 var inv=f.s.inv.duplicate()
 f.s.inv.egg=0
 blocked(request("reserve","su",5))
 f.s.inv=inv.duplicate()
 act("reserve","su",5)
 test(f.s.inv.egg==inv.egg-1 and f.s.inv.juice==inv.juice-2,"meal held")
 blocked(request("reserve","su",0))
 blocked(request("cancel","su",0))
 blocked(request("show","yu",5))
 var loaded=JSON.parse_string(JSON.stringify(f.s))
 test(Theatre.valid(loaded) and f.validate(loaded),"reload with held meal")
 f.s=loaded
 act("cancel","su",5)
 for id in inv:test(f.s.inv[id]==inv[id],"return stock "+id)
 blocked(request("cancel","su",5))
 var cash=f.s.money
 act("reserve","su",5)
 var cached=request("show","su",5)
 act("show","su",5)
 var g=f.s.theatre
 test(g.cast.su.posters==4 and g.cast.su.runs==1 and g.last.ending==2,"ending poster")
 test(f.s.money==cash+g.last.money and g.fans==g.last.gain,"receipt")
 blocked(cached)
 act("reserve","su",0)
 blocked(request("rewind","su",1))
 f.sleep()
 blocked(request("show","su",0))
 f.sleep()
 blocked(request("show","su",0))
 for i in 5:f.sleep()
 act("show","su",0)
 test(g.cast.su.runs==2 and g.cast.su.posters==4,"repeat w/o duplicating poster")
 act("rewind","su",3)
 act("choose","su",0)
 test(g.cast.su.path=="1100" and Theatre._end(g.cast.su.path)==1,"branch change")
 test(Theatre._total(g.cast.su.mail)==5,"letters retained")
 for key in g:
  var bad=f.s.duplicate(true)
  bad.theatre[key]="bad"
  test(not Theatre.valid(bad),"corrupt ledger "+key)
 for value in ["2","12","00000",[],NAN,null,""]:
  var bad=f.s.duplicate(true)
  bad.theatre.cast.su.path=value
  if str(value)!="":test(not Theatre.valid(bad),"bad path")
 for key in g.cast.su:
  var bad=f.s.duplicate(true)
  bad.theatre.cast.su[key]=null
  test(not Theatre.valid(bad),"corrupt actor "+key)
 for key in g.last:
  var bad=f.s.duplicate(true)
  bad.theatre.last[key]=null
  test(not Theatre.valid(bad),"corrupt receipt "+key)

func season():
 fresh()
 f.sleep()
 f.sleep()
 for id in Theatre.CAST:
  for ending in 3:
   if ending:act("rewind",id,0)
   for step in 4:
    if f.s.day==Theatre._part(Theatre._ledger(f.s),id).day:f.sleep()
    act("choose",id,[0,step%2,1][ending])
   var g=f.s.theatre
   var path=g.cast[id].path
   test(Theatre._end(path)==ending,"reached ending "+id)
   if g.sets<2 and g.fans>=Theatre.SETS[g.sets+1][3]:
    act("build",id,g.sets+1)
   var code=mini(g.sets,ending)*9+ending*3+ending
   act("reserve",id,code)
   var until=Theatre._next(g,f.s.day)
   for i in until:
    blocked(request("show",id,code))
    f.sleep()
   act("show",id,code)
   test(Theatre.valid(JSON.parse_string(JSON.stringify(f.s))),"complete show round trip")
   for i in 27:
    var r=Theatre._quote(g,id,i,f.s.day)
    test(r.money==r.seats*Theatre.FARES[int(i/3)%3] and r.gain>0 and r.stars>=1 and r.stars<=5,"balanced seat quote")
   f.sleep()
 test(f.s.theatre.sets==2,"all permanent venues")
 test(Theatre._collection(f.s.theatre,"posters")==12,"all endings")
 test(Theatre._collection(f.s.theatre,"mail")==32,"all private letters")

func shot(label):
 a.ui.clear(page)
 play.render(a,"theatre",page)
 page.size=Vector2(956,510)
 for i in 4:await process_frame
 var need=page.get_combined_minimum_size()
 test(need.x<=956,"panel width "+label+" "+str(need))
 test(need.y<=510,"panel height "+label+" "+str(need))
 if dest:
  if play._tab==0:await create_timer(1.0).timeout
  print(label," ",need)
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(dest+label+".png")

func views():
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(964,520)
 var bg=ColorRect.new()
 bg.color=Color("f9d691")
 bg.size=root.size
 root.add_child(bg)
 page=a.ui.v(bg,10)
 page.position=Vector2(4,3)
 page.size=Vector2(956,510)
 var snapshot=JSON.stringify(f.s)
 for i in 4:
  play._open(a,i,i)
  await shot("tab"+str(i))
 play._review(a)
 await shot("review")
 play._open(a,0,1)
 play._rewind=1
 await shot("rewind")
 test(JSON.stringify(f.s)==snapshot,"reading never modifies farm")
 play._open(a,1,2)
 act("reserve","lu",26)
 await shot("ready")
 play._review(a)
 await shot("encore")
 test(play._receipt==Theatre.Receipt.REVIEW,"review while next production is booked")
 f.start()
 play.reset()
 await shot("locked")
 f.sleep()
 f.sleep()
 for i in 4:
  play._open(a,0,i)
  await shot("actor"+str(i))
  act("choose",Theatre.CAST[i],i%2)
 await shot("reply")
 f.sleep()
 await shot("next")
 bg.queue_free()
 await process_frame

func go():
 prepare()
 season()
 await views()
 print("Theatre: %d checks, %d failures"%[checks,issues])
 quit(issues)
