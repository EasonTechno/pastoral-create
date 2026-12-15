extends SceneTree
## Headless logic checks and optional screenshots. No player saves or settings.
const Guild=preload("res://src/guild.gd")
const Farm=preload("res://src/farm.gd")
class Preview:
 extends RefCounted
 var farm=Farm.new()
 var ui=preload("res://src/ui.gd").new()
 var body
 func refresh(_keep=true):pass
 func do(_op,_args):pass
 func ask(_msg,_fn):pass

var page=Guild.new()
var a=Preview.new()
var checks=0
var errors=0
var dest=OS.get_environment("SCREEN")

func _initialize():
 go.call_deferred()

func check(ok,reason):
 checks+=1
 if not ok:
  errors+=1
  printerr("FAILED: ",reason)

func act(op,id):
 var f=a.farm
 var answer=page.perform(a,Guild._args(f.s,op,id))
 check(page.validate(f.s),"invalid ledger after %s: %s"%[op,answer])
 return answer

func stock():
 for id in a.farm.items:
  a.farm.s.inv[id]=250000
 a.farm.s.money=10000000
 a.farm.s.tech=3

func unchanged(args,hint):
 var before=a.farm.s.duplicate(true)
 page.perform(a,args)
 check(before==a.farm.s,hint)

func orders():
 var f=a.farm
 f.start()
 var old=f.s.duplicate(true)
 check(page.validate(f.s) and Guild.rank(f.s,"tower")==0,"legacy")
 check(Guild._line(f,Guild._record(f.s),"field").cargo.wheat==4,"first order")
 check(f.s==old,"inquiry does not migrate an old save")
 for bad in [[],[{},1,1,0],["order","field",0,"day"],["order","field",0,1.1],["order","maker",0,1],["repair","unknown",0,1],["send","river",0,1],["collect","river",0,1],["path1","tower",0,1],["buy","tools",0,1],["seeds","wheat",0,1]]:
  unchanged(bad,"bad offer "+str(bad))
 unchanged(Guild._args(f.s,"order","field"),"can't pay partial order")
 var money=f.s.money
 f.s.inv.wheat=5
 var stale=Guild._args(f.s,"order","field")
 check(act("order","field").begins_with("交付") and f.s.inv.wheat==1 and f.s.money>money,"payment and award")
 check(f.s.guild.tickets==2 and f.s.guild.renown==2,"tickets and renown")
 f.s.inv.wheat=12
 unchanged(stale,"double tap")
 unchanged(Guild._args(f.s,"order","field"),"one per calendar date")
 check(act("repair","market").begins_with("已修好") and Guild.rank(f.s,"market")==1,"first site")
 f.s.inv.carrot=4
 var unquoted=Guild._args(f.s,"order","kitchen")
 check(act("send","river").begins_with("白帆") and f.s.inv.wheat==6,"outbound cargo")
 unchanged(Guild._args(f.s,"collect","river"),"can't collect early")
 unchanged(Guild._args(f.s,"send","river"),"only one vessel per scheduled route")
 var shipping=f.s.guild.trips.river
 var earned=shipping.money
 var duplicate=Guild._args(f.s,"collect","river")
 var next_day=Guild._args(f.s,"order","field")
 f.sleep()
 unchanged(unquoted,"no stale order payment")
 unchanged(next_day,"expired offer")
 unchanged(duplicate,"old date collection")
 var restored=JSON.parse_string(JSON.stringify(f.s))
 check(page.validate(restored) and f.validate(restored),"loaded in transit")
 f.s=restored
 var cash=f.s.money
 var glass=f.s.inv.get("glass",0)
 check(act("collect","river").begins_with("已回港"),"return day")
 check(f.s.money==cash+earned and f.s.inv.glass==glass+2 and f.s.guild.rounds.river==1,"correct receipts")
 unchanged(Guild._args(f.s,"collect","river"),"collect once only")
 var fame=f.s.guild.renown
 check(act("buy","tools").begins_with("已兑换") and f.s.guild.renown==fame and f.s.guild.tickets==fame-4,"spending keeps renown")

func long_term():
 var f=a.farm
 f.start()
 stock()
 for day in 32:
  for key in Guild.LINES:
   if Guild._record(f.s).renown>=Guild.LINES[key][2]:
    check(act("order",key).begins_with("交付"),"catalog %d %s"%[day,key])
  for id in Guild.SITES:
   var n=Guild.rank(f.s,id)
   if n<3 and f.s.guild.renown>=Guild.SITES[id].steps[n][1]:
    check(act("repair",id).begins_with("已修好"),"stage "+id)
    if n==1:
     var balance=f.s.guild.tickets
     check(act("path1",id).begins_with("开始") and f.s.guild.tickets==balance,"free path")
     unchanged(Guild._args(f.s,"path1",id),"selecting same path is free")
  for id in Guild.ROUTES:
   if f.s.guild.trips.has(id):
    var t=f.s.guild.trips[id]
    if f.s.day-t.start<t.days:continue
    check(act("collect",id).begins_with("已回港"),"receipt "+id)
   if Guild.rank(f.s,Guild.ROUTES[id].site):
    act("send",id)
    check(f.s.guild.trips.has(id),"load "+id)
  check(f.validate(f.s),"farm state at day %d"%day)
  check(page.validate(JSON.parse_string(JSON.stringify(f.s))),"round trip day %d"%day)
  f.sleep()
 for id in Guild.SITES:
  check(Guild.rank(f.s,id)==3,"completed restoration "+id)
  unchanged(Guild._args(f.s,"repair",id),"only three stages")
  var count=f.s.guild.tickets
  check(act("path2",id).begins_with("开始") and f.s.guild.tickets==count-4,"change policy for 4")
 var s=f.s
 var last=s.guild.trips.sky
 check(last.days==2 and not last.gem and not last.gears,"locked at dispatch")
 check(s.guild.rounds.sky>=8,"repeated sky crossings")
 f.sleep()
 act("collect","sky")
 act("send","sky")
 var trip=s.guild.trips.sky
 check(trip.days==3 and trip.gears and trip.gem,"new bonuses apply to new travel")
 var future_goods=Guild._returns(s.guild,"sky",trip)
 check(future_goods.gear==2 and future_goods.crystal==1,"specialty cargo")
 f.s.energy=1
 var initial_milk=f.s.inv.milk
 var before=f.s.guild.tickets
 act("order","field")
 check(s.energy==13 and s.inv.milk==initial_milk+1 and s.guild.tickets==before+3,"rest stop and voucher bonuses")
 for id in Guild.GOODS:
  check(act("buy",id).begins_with("已兑换"),"exchange "+id)
 for id in f.crops:
  check(act("seeds",id).begins_with("优质") and s.strains[id]==[[2,2,0],[2,2,0],[2,2,0]],"preferred seed "+id)
 check(f.validate(f.s),"reward inventory remains valid")
 for key in f.s.guild:
  var copy=f.s.duplicate(true)
  copy.guild[key]="bad"
  check(not page.validate(copy),"wrong type for "+key)
 for value in [1.2,"3",-1,8,null,INF,NAN,{},false]:
  var copy=f.s.duplicate(true)
  copy.guild.sites.market=value
  check(not page.validate(copy),"invalid building rank")
 for bad in [null,[],{"rev":1},1]:
  check(not page.validate({"guild":bad}),"malformed record")
 var copy=f.s.duplicate(true)
 copy.guild.tickets+=copy.guild.renown+1
 check(not page.validate(copy),"unearned tickets")
 copy=f.s.duplicate(true)
 copy.guild.trips.sky.days=4
 check(not page.validate(copy),"invalid journey duration")

func views():
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(964,520)
 var bg=ColorRect.new()
 bg.color=Color("f9d691")
 bg.size=root.size
 root.add_child(bg)
 a.body=a.ui.v(bg,10)
 a.body.position=Vector2(4,3)
 a.body.size=Vector2(956,510)
 for state in ["veteran","start"]:
  if state=="start":a.farm.start()
  for tab in 4:
   page._page=tab
   a.ui.clear(a.body)
   page.build(a)
   a.body.size=Vector2(956,510)
   for i in 4:await process_frame
   var need=a.body.get_combined_minimum_size()
   check(need.x<=956,"layout %s %d %s"%[state,tab,need])
   if dest:
    print("panel ",state,tab," size ",need)
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(dest+state+str(tab)+".png")
 bg.queue_free()
 await process_frame

func go():
 orders()
 long_term()
 await views()
 print("Guild: %d checks, %d failures"%[checks,errors])
 quit(errors)
