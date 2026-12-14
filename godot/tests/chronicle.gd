extends SceneTree
const F=preload("res://src/farm.gd")
const C=F.Chronicle
var errors=0
var checks=0
func expect(ok,msg):
 checks+=1
 if not ok:
  errors+=1
  push_error(msg)

func _initialize():
 var f=F.new()
 f.start()
 var s=f.s
 expect(C.valid(s) and not C.active(s,0),"compatible with a v5 save")
 C.execute(f,["fund",1,0,1])
 expect(not s.has("chronicle"),"prerequisites")
 for i in 9:
  var q=C.PROJECTS[i]
  s.stats[q[2]]=q[3]
  for item in q[6]:
   expect(f.items.has(item),"obtainable "+item)
   s.inv[item]=q[6][item]
  var a=["fund",i,i,1]
  C.execute(f,a)
  expect(C.active(s,i) and C.valid(s),"project "+str(i))
  expect(C.valid(JSON.parse_string(JSON.stringify(s))),"reload "+str(i))
  for item in q[6]:expect(s.inv[item]==0,"deduct "+item)
  var before=JSON.stringify(s)
  C.execute(f,a)
  expect(before==JSON.stringify(s),"replayed pledge")
  if i==2:
   s.stats.works_produce=9
   C.settle(f)
   expect(s.inv.copper==0,"pending ore")
   s.stats.works_produce=10
   C.settle(f)
   expect(s.inv.copper==1,"salvage")
 var start=s.money
 s.stats.works_move+=30
 s.stats.star_trade=1
 var old=s.inv.ore
 C.settle(f)
 C.settle(f)
 expect(s.money==start+12 and s.inv.ore==old+1,"one payout per milestone")
 for i in 9:expect(C.active(s,i),"stack all effects")
 var fake=s.duplicate(true)
 fake.chronicle.done.reverse()
 expect(not C.valid(fake),"forged order")
 f.start()
 var w=F.Works
 w.execute(f,["put","clutch",-3,0,0,0,0,0])
 var script=f.program.compile("on pulse\n relay 0 0\nend",{},f.items)
 expect(not script.error,"compile radio script")
 var c=w.land(f.s).cells["-3,0"]
 f.program.run(f,script,"pulse",{},1,true)
 expect(c.on,"preview does not stop machinery")
 f.program.run(f,script,"pulse",{},1,false)
 expect(not c.on and f.validate(f.s),"remote actuator")
 print("Chronicle and world link ",checks," checks, failures ",errors)
 quit(errors)
