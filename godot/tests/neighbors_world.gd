extends SceneTree
## Integrated scene smoke test. Uses an isolated local farm only.
const Neighbor=preload("res://src/neighbors.gd")
var dest=OS.get_environment("NEIGHBOR_SCREEN")
var a
var failures=0
var checks=0

func _initialize():run.call_deferred()
func check(ok,reason):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAILED ",reason)

func frame(label0=""):
 for i in 4:await process_frame
 if not dest or not label0:return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(dest+label0+".png")

func settle():
 var v=a.world
 for i in 175:v.mechanics._motion(v,.125)
 var claimed={}
 for id in v.people:
  var actor=v.people[id]
  var cell=Vector2i(roundi(actor.position.x),roundi(actor.position.z))
  check(v.mechanics._free(v.s,cell),"blocked "+id+" at "+str(cell))
  check(not claimed.has(cell),"colliding "+id+" at "+str(cell))
  claimed[cell]=true

func run():
 root.size=Vector2i(1440,810)
 a=preload("res://main.tscn").instantiate()
 a.storage._root="user://test-neighbors-%d/"%Time.get_ticks_usec()
 DirAccess.make_dir_recursive_absolute(a.storage._root)
 root.add_child(a)
 a.new_survey=true
 a.ui.reduced=true
 a.settings.reduced=true
 a.new_farm({"text":"六月滩"})
 a.timer=-1000.
 a.farm.s.day=2
 a.update_journey()
 a.arrival.age=10.
 var v=a.world
 check(v.people.size()==10,"all ten villagers")
 a.toast_box.hide()
 settle()
 var start=v.people.ting.position
 a.survey_to(6,-5.6)
 v.survey_size=8.9
 v.survey_pitch=.68
 v.survey_yaw=.29
 await frame("quay")
 var aim=v.camera.unproject_position(v.people.ting.position+Vector3.UP*1.2)
 var target=v.pick(aim)
 check(target.get("who","")=="ting","ray picks the frog cap")
 if target:
  a.act_on(target)
  check(a.page=="neighbors" and a.neighbors.selected=="ting","world click focuses the correct page")
  await frame("neighbors")
  check(a.body.get_combined_minimum_size().x<=a.scroll.size.x,"neighbors fits drawer")
  a.do("neighbors",Neighbor.args(a.farm.s,"talk","ting"))
  check(a.farm.s.stats.get("neighbor_talk",0)==1,"one talk via Session")
  var cmd=Neighbor.args(a.farm.s,"gift","ting","carrot")
  a.farm.s.inv.carrot=1
  a.do("neighbors",cmd)
  a.do("neighbors",cmd)
  check(a.farm.s.inv.carrot==0 and a.farm.s.stats.get("neighbor_gift",0)==1,"stale pair skipped")
  a.feedback=""
  a.neighbors._choose(a,"ting",1)
  a.toast_box.hide()
  await frame("confide")
  a.neighbors._locate(a,"ting")
  check(a.page=="" and v.survey_center.distance_to(Vector2(start.x,start.z))<.1,"live location pin")
 v.s.hour=10.1
 settle()
 check(v.people.ting.position.distance_to(start)>3,"visible route")
 for day in [3,5]:
  v.s.day=day
  for hour in [6.,10.,14.,17.,21.]:
   v.s.hour=hour
   settle()
 check(a.valid(a.farm.s) and a.save_now(),"world saved")
 a.load_local(a.slot)
 check(a.farm.s.stats.get("neighbor_talk",0)==1 and v.people.size()==10,"ten actors survive reload")
 a.playing=false
 print("Neighbors in scene: ",checks," checks, ",failures," failures")
 quit(failures)
