extends SceneTree
## Drive the public entry points used by the client and the room host.
var app
var failures=0
var checks=0
var temp="user://test-journey-%d/"%Time.get_ticks_usec()

func _initialize():go.call_deferred()

func check(ok,hint):
 checks+=1
 if not ok:
  failures+=1
  print("FAILED: ",hint)

func go():
 root.size=Vector2i(1280,720)
 app=preload("res://main.tscn").instantiate()
 app.storage._root=temp
 DirAccess.make_dir_recursive_absolute(temp)
 root.add_child(app)
 app.settings.touch=true
 app.new_farm({"text":"长风果园"})
 app.set_process(false)
 for i in 4:await process_frame
 var s=app.farm.s
 var j=app.journey
 check(s.plots.size()==86 and app.valid(s),"expanded farm")
 for z in range(1,5):
  for x in range(-13,-9):
   var p=s.plots[app.W.key(x,z)]
   check(p.id==("berry" if z<=2 else "grape") and (p.growth==1.)==(z%2==1),"orchard")
 for z in range(8,12):
  for x in range(-4,0):
   check(s.plots[app.W.key(x,z)].id.is_empty(),"open tilled beds")
 check(j.stage(s)==0 and not app.key_buttons[7][0].visible,"novice tools")
 app.open("market")
 check(app.page=="journey","show next milestone")
 app.close()
 var before=s.duplicate(true)
 app.net.peers["guest"]={"planet":0}
 for who in ["","guest"]:
  check(app.execute("trade",["wheat",1,1],who).begins_with("尚未开放"),"gate trading")
  check(app.execute("place",[0,0,"chest","wheat",0,""],who).begins_with("尚未开放"),"gate construction")
  for op in ["apiary","theatre","voyage"]:
   check(app.execute(op,["","",0,0],who).begins_with("尚未开放"),"gate "+op)
  check(app.execute("parcel",[0],who).contains("路上"),"future parcel")
 check(before==s,"locked commands never mutate")
 app.do("field",[-6,0,-4,0,"收获","hoe","wheat",0])
 app.update_journey()
 check(j.stage(s)==1 and j.available(s,"market"),"harvest stage")
 var count=s.inv.get("seed_carrot",0)
 app.do("parcel",[0])
 app.execute("parcel",[0],"guest")
 check(s.inv.get("seed_carrot",0)==count+5 and j.claimed(s,0),"shared parcel only once")
 app.do("field",[-6,0,-4,0,"播种","seed","wheat",0])
 app.update_journey()
 check(j.stage(s)==2 and j.available(s,"craft"),"sowing stage")
 app.do("field",[-6,0,-4,0,"浇水","can","wheat",0])
 app.update_journey()
 check(j.stage(s)==3 and app.key_buttons[7][0].visible,"watering and toolbar expansion")
 for day in range(2,7):
  s.day=day
  app.update_journey()
  check(j.stage(s)==[0,0,3,4,6,7,8][day],"day fallback "+str(day))
 for page in ["apiary","theatre","voyage"]:
  app.open(page)
  check(app.page==page,"can enter "+page)
  app.close()
 var snap=JSON.parse_string(JSON.stringify(s))
 check(app.valid(snap) and j.claimed(snap,0) and j.stage(snap)==8,"round trip")
 snap.stats.parcel_0=2
 check(not app.valid(snap),"invalid parcel state")
 before.erase("path_version")
 before.erase("grove")
 check(j.stage(before)==5 and app.valid(before),"legacy progression")
 for key in j.PAGE:
  check(j.available(before,key)==(j.PAGE[key]<=5),"legacy "+key)
 app.playing=false
 print("Journey: ",checks," checks, ",failures," failures")
 quit(failures)
