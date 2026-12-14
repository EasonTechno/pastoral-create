extends SceneTree
const Farm=preload("res://src/farm.gd")
const A=preload("res://src/automata.gd")
var errors=0
var checks=0
func ok(value,label):
 checks+=1
 if not value:
  push_error(label)
  errors+=1

func put(f,x,y,part,orientation=0,pins=0):
 var cw=f.clockwork
 cw.execute(f,["put",part,x,y,orientation,cw.state(f.s).rev])
 if pins: cw.execute(f,["sense","",x,y,pins,cw.state(f.s).rev])

func _initialize():
 for i in 4:
  var f=Farm.new()
  f.start()
  put(f,0,0,"water")
  ok(not A.evaluate(f,i).ok,"insufficient assembly")
  if i==2:
   put(f,1,0,"junction")
   put(f,2,0,"sensor",0,1)
   put(f,3,0,"junction")
   put(f,1,1,"elbow",3)
   put(f,2,1,"sensor",0,85)
   put(f,3,1,"elbow",2)
   put(f,4,0,"bell")
  else:
   put(f,1,0,"sensor",0,8 if i==1 else 0)
   put(f,2,0,"sensor",0,[9,20,0,133][i])
   if i==3:
    put(f,3,0,"brake")
    put(f,4,0,A.brief(1,i)[1])
   else:put(f,3,0,A.ORDERS[i][1])
  var snapshot=JSON.stringify(f.s)
  var report=A.evaluate(f,i)
  ok(report.ok and report.rows.size()==4,"trial "+str(i)+" "+str(report))
  ok(JSON.stringify(f.s)==snapshot,"dry run has no side effects")
  var money=f.s.money
  A.claim(f,i,f.s.clock.rev,1)
  A.claim(f,i,f.s.clock.rev,1)
  ok(f.s.money==money+(300 if i<3 else 180),"settle once")
  f.s.day=2
  ok(A.claimed(f.s,i)==(i!=3),"daily reset")
  ok(f.validate(f.s),"persist")
  if i==2:
   f.clockwork.execute(f,["sense","",2,0,0,int(f.s.clock.rev)])
   ok(not A.evaluate(f,2).ok,"sun cannot stand in for rain")
 print("Automata: %d checks, %d failures"%[checks,errors])
 quit(errors)
