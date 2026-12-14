extends SceneTree
## Play the full nine-lamp story through game actions, never edit money,
## counters, inventory, day, or progress. The simulation clock runs in steps.
const F=preload("res://src/farm.gd")
const C=F.Chronicle
const N=F.Neighbors
const S=F.Seasons
const A=F.Cosmos
const J=preload("res://src/journey.gd")
var f
var a
var s
var errors=0
var actions=0

func check(ok,txt):
 if not ok:
  errors+=1
  push_error(txt)
func advance(n):
 f.tick(n)
 check(a.valid(s),"integrity after tick")
func have(id,n):
 var qty=n-int(s.inv.get(id,0))
 if qty>0:
  check(f.price(id,true)>0,"not buyable "+id)
  var msg=a.execute("trade",[id,qty,1],"")
  check(s.inv.get(id,0)>=n,msg+" "+id)
func supply(dic):
 for k in dic:have(k,dic[k])
func project(n):
 var p=C.PROJECTS[n]
 supply(p[6])
 print("project ",n+1," ",p[2],"=",s.stats.get(p[2],0),"/",p[3]," ",a.execute("chronicle",["fund",n,C.state(s).rev,s.day],""))
 check(C.active(s,n),"project blocked "+str(n))
 check(a.valid(s) and a.valid(JSON.parse_string(JSON.stringify(s))),"validation error "+str(n))
func neigh(op,id,pick=""):
 var rev=N.state(s).rev
 var msg=a.execute("neighbors",[op,id,pick,rev,s.day],"")
 check(N.state(s).rev!=rev,"neighbors "+msg)
func star(op,z,n=0):
 var rev=A.state(s).rev
 var msg=a.execute("cosmos",[op,z,n,rev],"")
 check(A.state(s).rev!=rev,"cosmos "+op+" "+msg)
func settle(z):
 supply(A.PLANET[z][3])
 star("found",z)
 for j in [0,1,1,2,4,4]:
  supply(A._cost(s.cosmos.towns[z],j))
  star("build",z,j)
 if z%2:
  supply(A._cost(s.cosmos.towns[z],3))
  star("build",z,3)
 star("route",z,24)
func act(k,tool):
 actions+=1
 return a.execute("place",[int(k.get_slice(",",0)),int(k.get_slice(",",1)),tool,tool.trim_prefix("seed_") if tool.begins_with("seed_") else "wheat",0,a.tile_signature(k)],"")
func harvest():
 for k in s.plots.keys():
  if s.plots[k].id!="" and s.plots[k].growth>=1:act(k,"hand")
func _initialize():begin.call_deferred()
func begin():
 root.size=Vector2i(1304,600)
 a=preload("res://main.tscn").instantiate()
 a.storage._root="user://campaign-%d/"%Time.get_ticks_usec()
 DirAccess.make_dir_recursive_absolute(a.storage._root)
 root.add_child(a)
 a.new_farm({"text":"灯谷"})
 a.timer=-100000
 f=a.farm
 s=f.s
 print("Starting pea seeds ",s.inv.seed_pea)
 for item in ["pollinate","mulch"]:
  var amount=S.patch(s,"-5,0",item).size()
  print(a.execute("seasons",S.args_for(s,"tend",item,"0/-5,0",amount),""))
 harvest()
 print("pollination ",s.stats.get("eco_pollinate",0)," wheat ",s.inv.wheat)
 project(0)
 project(1)
 for person in ["he","mo","ting","cen"]:neigh("talk",person)
 project(3)
 neigh("chapter","mill","begin")
 neigh("chapter","mill","he")
 for i in 6:
  var k=s.plots.keys()[i]
  act(k,"seed_"+["flax","sunflower","kale"][i%3])
  act(k,"can")
 a.execute("sleep",[],"")
 harvest()
 print("Flax ",s.inv.flax," sunflower ",s.inv.sunflower," kale ",s.inv.kale)
 neigh("chapter","mill","work")
 neigh("chapter","mill","solo")
 a.execute("sleep",[],"")
 neigh("chapter","mill","finish")
 print("journey stage ",J.stage(s))
 print(a.execute("works",["stamp","2",-3,0,0,0,0,0],""))
 advance(48.)
 project(2)
 project(4)
 project(5)
 print("Machine moves ",s.stats.works_move," bread ",s.inv.bread)
 a.execute("trade",["pumpkin",s.inv.pumpkin,0],"")
 for i in 7:
  have("seed_melon",45)
  for k in s.plots.keys().slice(0,45):act(k,"seed_melon")
  a.execute("sleep",[],"")
  harvest()
  a.execute("trade",["melon",s.inv.melon,0],"")
 print("cash ",s.money)
 settle(0)
 project(6)
 project(7)
 settle(1)
 settle(2)
 for i in 3:
  supply(A._refit(s,s.cosmos,i))
  star("mod",0,i)
 advance(108.)
 for i in 3:star("charter",i,i%2)
 supply(A.ERAS[0][7])
 star("era",0,0)
 settle(3)
 settle(4)
 advance(156.)
 for i in [3,4]:star("charter",i,i%2)
 supply(A.ERAS[1][7])
 star("era",0,1)
 settle(5)
 advance(288.)
 star("charter",5,1)
 for i in 3:print(a.execute("research",[],""))
 supply(f.crafts.rocket.cost)
 print(a.execute("craft",["rocket"],""))
 supply(A.ERAS[2][7])
 star("era",0,2)
 project(8)
 print("day ",s.day," balance ",s.money," done ",s.chronicle.done," actions ",actions," failures ",errors)
 check(a.save_now(),"write failure")
 var reload=a.storage.read(a.slot)
 check(a.valid(reload) and reload.chronicle.done.size()==9,"failed reload")
 a.load_local(a.slot)
 check(C.active(a.farm.s,8),"lost permanent lights on reload")
 check(a.valid(a.farm.s) and a.farm.s.cosmos.era==3,"lost era on reload")
 a.playing=false
 print("saved/reloaded ",reload.chronicle.done, " active ",reload.chronicle.lens, " errors ",errors)
 quit(errors)
