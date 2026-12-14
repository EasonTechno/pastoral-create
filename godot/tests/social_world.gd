extends SceneTree
## Real drawer, controls, actor routes, taps, save and reload. Set
## SOCIAL_PREVIEW to an image path prefix on a graphical display.
const S=preload("res://src/social.gd")
var dest=OS.get_environment("SOCIAL_PREVIEW")
var a
var book
var n=0
var failed=0

func _initialize():run.call_deferred()

func check(ok,why):
 n+=1
 if not ok:
  failed+=1
  printerr("FAILED ",why)

func frame(label=""):
 for k in 4:await process_frame
 if is_instance_valid(a.body) and a.page=="social":
  check(a.body.get_combined_minimum_size().x<=a.scroll.size.x,label+" overflow")
 if dest and label:
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(dest+label+".png")

func press(node,caption):
 if node is Button and node.text==caption and not node.disabled:
  node.pressed.emit()
  return true
 for child in node.get_children():
  if press(child,caption):return true
 return false

func settle():
 var v=a.world
 for j in 190:v.mechanics._motion(v,.125)
 var found=[]
 for key in v.people:
  var p=v.people[key].position
  var tile=Vector2i(roundi(p.x),roundi(p.z))
  check(v.mechanics._free(v.s,tile),"blocked "+key+" "+str(tile))
  check(not tile in found,"overlap "+key+" "+str(tile))
  found.append(tile)

func run():
 root.size=Vector2i(1440,810)
 a=preload("res://main.tscn").instantiate()
 a.storage._root="user://social-tests-%d/"%Time.get_ticks_usec()
 DirAccess.make_dir_recursive_absolute(a.storage._root)
 root.add_child(a)
 a.new_survey=true
 a.ui.reduced=true
 a.ui.defer_buttons=false
 a.settings.reduced=true
 a.new_farm({"text":"百家灯会"})
 a.timer=-1000.
 a.farm.stat("harvest",3,0)
 a.update_journey()
 a.arrival.age=10.
 a.toast_box.hide()
 a.open("social")
 check(a.page=="social","drawer open")
 if a.page!="social":
  quit(1)
  return
 book=a.panels.social
 var s=a.farm.s
 var v=a.world
 await frame("social")
 for k in range(1,4):
  book._goto(a,0,k*8)
  await frame("roster"+str(k))
 book._goto(a,1,0)
 await frame("letter")
 for j in 4:check(press(a.body,S.STORIES[0][j][1]),"read page "+str(j))
 check(S.stage(s,0)==4,"four choices")
 s.inv.wheat=1
 a.refresh()
 await frame("wait")
 check(press(a.body,"续约 · "+a.farm.items.wheat.name+" ×1"),"gift")
 check(press(a.body,S.STORIES[0][4][1]),"continue")
 check(S.stage(s,0)==5 and not s.inv.wheat,"next chapter")
 book._goto(a,2,0)
 await frame("calendar")
 book.requested_festival=0
 a.open("social")
 check(book.event==0 and book.tab==3,"registry festival")
 await frame("festival")
 for step in 3:check(press(a.body,S.FIRES[0][3][step][1]),"challenge "+str(step))
 check(press(a.body,"盖章领取纪念礼"),"collect")
 check(S.state(s).stamps.get("0")==1,"stamp")
 await frame("stamp")
 a.close()
 settle()
 check(v.people.size()==14,"first shift")
 var actor=v.people.get("fair_0")
 if actor:
  a.survey_to(actor.position.x,actor.position.z)
  v.survey_size=7.8
  v.survey_pitch=.63
  v.survey_yaw=.14
  await frame("shift")
  var t=v.pick(v.camera.unproject_position(actor.position+Vector3.UP*1.2))
  check(t.get("who")=="fair_0","tap")
  if t:
   a.act_on(t)
   check(a.page=="social" and book.tab==1 and book.selected==0,"roster focus")
   a.close()
 for day in range(2,9):
  s.day=day
  for hour in [6.,10.,14.,17.,21.]:
   s.hour=hour
   settle()
  check(v.people.size()==15,"guest and four visitors")
 check(a.valid(s) and a.save_now(),"save")
 a.load_local(a.slot)
 settle()
 check(a.farm.s.stats.get("fair_event")==5 and v.people.size()==15,"reload")
 a.playing=false
 print("Social drawer and valley: ",n," checks, ",failed," failures")
 quit(failed)
