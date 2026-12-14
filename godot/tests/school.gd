extends SceneTree
## Exercise the real touch router, projected hints, local checkpoints and
## page routing. Use a disposable profile, even on a developer's device.
var a
var checks=0
var fails=0
var target=OS.get_environment("PRINTS")
var tmp="user://school-%d/"%Time.get_ticks_usec()

func _initialize():run.call_deferred()

func check(ok,what):
 checks+=1
 if not ok:
  print("FAILED: ",what)
  fails+=1

func settle(n=4):
 for i in n:await process_frame

func view(tag):
 await settle()
 if a.page and a.body:
  var rect=a.modal.get_child(-1).get_child(0).get_global_rect()
  check(rect.position.distance_to(a.safe_area.position)<1. and rect.size.distance_to(a.safe_area.size)<1.,tag+" full bleed")
  check(a.body.get_combined_minimum_size().x<a.scroll.size.x+1.,tag+" width")
  print(tag," measured ",a.body.get_combined_minimum_size()," available ",a.scroll.size)
 if target:
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(target+tag+".png")

func tap(pos):
 for down in [true,false]:
  var e=InputEventScreenTouch.new()
  e.index=2
  e.position=pos
  e.pressed=down
  root.push_input(e,true)
 await settle(3)

func run():
 root.size=Vector2i(1630,750)
 DirAccess.make_dir_recursive_absolute(tmp)
 a=preload("res://main.tscn").instantiate()
 a.storage._root=tmp
 root.add_child(a)
 a.settings.touch=true
 a.settings.reduced=true
 a.settings.survey=true
 a.ui.reduced=true
 a.build_screen()
 a.quick_start()
 await view("new")
 a.settle({"text":"铃兰农场"})
 a.timer=-10000.
 a.toast_box.hide()
 var c=a.coach
 check(c.active=="first","new farm consent")
 await settle(10)
 await view("grain")
 var steps=0
 for lesson in c.library:
  check(c.index.has(lesson[0]) and lesson[4].size()>=2,"course "+lesson[0])
  for step in lesson[4]:
   steps+=1
   check(step.size()==5 and step[1] and step[2] and step[3] and (step[0] in ["@",""] or step[0] in a.PAGES),str(step))
   check(step[4].split(":")[0] in ["","page","stat","inv","has","op","tool"],"condition "+step[4])
 check(c.index.size()==c.library.size(),"no duplicate IDs")
 print("Library: ",c.library.size()," lessons / ",steps," steps")
 for i in 7:
  var n=c.point("first")
  check(n==[0,1,1,2,3,3,4][i],"before action "+str(i)+" actual "+str(n))
  if n in [2,4]:
   if n==2:await view("seeds")
   await tap(a.key_buttons[2 if n==2 else 1][0].get_global_rect().get_center())
  else:
   c.find_plots(a)
   check(c.aims.size()>0,"marker "+str(n))
   if not c.aims:break
   await tap(a.world.camera.unproject_position(c.aims[0]))
  if i==1:
   await tap(a.hud_targets.learn_fold.get_global_rect().get_center())
   check(c.folded and a.hud_targets.quest.visible,"collapse and restore original HUD")
   await tap(a.hud_targets.learn_fold.get_global_rect().get_center())
   check(not c.folded and not a.hud_targets.quest.visible,"resume")
 if c.point("first")==5:
  await view("watering")
  for i in 2:
   c.find_plots(a)
   if c.aims:await tap(a.world.camera.unproject_position(c.aims[0]))
 print("Water checkpoint ",c.point("first")," counts ",a.farm.s.stats," held ",a.tool," feedback ",a.feedback)
 check(c.point("first")==6 and a.farm.s.stats.get("water",0)>=2,"two plants watered")
 check(a.save_now(),"save")
 a.title_screen()
 a.load_local(1)
 check(c.active=="first" and c.point("first")==6,"read checkpoint")
 a.toast_box.hide()
 c.jump(a)
 await view("parcel")
 check(a.page=="journey","go to live page")
 a.do("parcel",[0])
 check(not c.active,"parcel checkpoint recognized")
 check("first" in c.finished and not c.active,"finish")
 c.browse(a)
 await view("school")
 c.search("面粉",a)
 check(c.group==-1 and "wrk_mill" in c.contextual and "wrk_bread" in c.contextual,"recipe and factory in search")
 c.search("",a)
 c.section(a,2)
 await view("works_school")
 a.farm.s.day=9
 a.open("market")
 c.browse(a,"market")
 check(c.contextual.size()>0,"market relevance")
 c.start(a,-1)
 await view("market_help")
 c.pause(a)
 a.open("more")
 await view("overview")
 for id in ["bag","seeds","saves","settings","galley","routes","registry","online"]:
  if target:
   a.open(id)
   await view("phone_"+id)
 a.close()
 # Deliberately issue a stale assembly operation, then place a different
 # valid part. Neither can earn the checkpoint for installing the hopper.
 c.begin(a,"wrk_mill",2)
 a.open("works")
 await settle()
 var editor=a.modal.get_child(-1)
 var w=preload("res://src/works_core.gd")
 var before=int(w.state(a.farm.s).rev)
 a.do("works",["put","feed",0,0,0,0,0,before+1])
 check(c.point(c.active)==2,"refuse stale command")
 a.do("works",["put","wind",1,-1,0,0,0,before])
 check(c.point(c.active)==2 and w.state(a.farm.s).rev==before+1,"different part")
 a.do("works",["put","feed",0,0,0,0,0,before+1])
 check(c.point(c.active)==3,"correct part")
 await view("mill")
 check(c.editor.visible and c.editor.size.y<160.,"editor guide "+str(c.editor.size))
 var sample=InputEventScreenTouch.new()
 sample.position=c.editor.get_global_rect().get_center()
 sample.index=4
 sample.pressed=true
 check(c.guards(sample),"tap on coach")
 sample.position=Vector2(15,8)
 sample.pressed=false
 check(c.guards(sample),"released off coach")
 c.fold(a)
 await settle()
 check(c.folded and a.modal.get_child(-1)==editor,"fold without leaving editor")
 c.pause(a)
 a.close()
 a.open("more")
 c.begin(a,"wrk_mill")
 check(c.point(c.active)==3,"resume")
 a.close()
 a.farm.s.day=1
 a.open("routes")
 check(a.page=="journey","locked page keeps the journey gate")
 a.close()
 c.enroll(a,false)
 check(c.declined(a) and not c.active,"opt out")
 a.queue_free()
 await settle(2)
 print("Field school: ",checks," checks, ",fails," failures")
 quit(int(fails!=0))
