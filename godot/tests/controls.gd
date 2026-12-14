extends SceneTree
var a
var failures=0
var temp="user://test-controls-%d/"%Time.get_ticks_usec()
func _initialize():go.call_deferred()
func check(ok,hint):
 if not ok:
  print("FAILED: ",hint)
  failures+=1

func frames(n=3):
 for i in n:await process_frame

func click_at(p):
 for b in [true,false]:
  var event=InputEventMouseButton.new()
  event.position=p
  event.global_position=p
  event.button_index=MOUSE_BUTTON_LEFT
  event.pressed=b
  root.push_input(event,true)
  await process_frame
 await frames()

func find_control(parent,text):
 for child in parent.get_children():
  if child is Button and child.text==text:return child
  if child is Label and child.text==text and parent is Button:return parent
  var nested=find_control(child,text)
  if nested:return nested
 return null

func click(text):
 var b=find_control(a.layer,text)
 if b==null:
  check(false,"Missing button "+text)
  return
 await click_at(b.get_global_rect().get_center())

func tap(p,pressed,idx=0):
 var e=InputEventScreenTouch.new()
 e.index=idx
 e.position=p
 e.pressed=pressed
 root.push_input(e,true)
 await process_frame

func key(k):
 var e=InputEventKey.new()
 e.keycode=k
 e.physical_keycode=k
 e.pressed=true
 root.push_input(e,true)
 await process_frame
 e.pressed=false
 root.push_input(e,true)
 await frames()

func go():
 root.size=Vector2i(1280,720)
 a=preload("res://main.tscn").instantiate()
 DirAccess.make_dir_recursive_absolute(temp)
 a.storage._root=temp
 a.ui.defer_buttons=OS.get_environment("TEST_TOUCH")=="1"
 root.add_child(a)
 a.settings.survey=false
 await frames(5)
 await click("开启新农庄")
 check(a.page=="new","start")
 await click("鸢尾紫")
 await click("定居星穗谷")
 check(a.look==3 and a.playing and a.page=="" and a.farm.s.look==3,"enter in selected outfit")
 if not a.playing:
  quit(1)
  return
 var point=a.world.camera.unproject_position(Vector3(-3,.52,1))
 print("Harvest at ", point," ",a.world.pick(point))
 await click_at(point)
 check(a.farm.s.stats.get("harvest",0)==1,"mouse harvest")
 await key(KEY_J)
 check(a.page=="book","journal")
 await key(KEY_ESCAPE)
 check(a.page=="","return")
 await key(KEY_3)
 check(a.tool=="seed","hotbar")
 await key(KEY_3)
 check(a.page=="seeds","seed bag")
 a.close()
 await key(KEY_V)
 check(a.world.mode==1,"first person")
 await key(KEY_V)
 check(a.world.mode==2,"overhead")
 await key(KEY_V)
 check(a.world.mode==0,"follow")
 a.settings.touch=true
 a.build_screen()
 await frames()
 var j=a.stick_base.get_global_rect().get_center()+Vector2(44,8)
 await tap(j,true)
 check(a.stick_axis.x>.5,"analog stick")
 var other=a.world.camera.unproject_position(Vector3(3,.44,1))
 await tap(other,true,1)
 await tap(other,false,1)
 check(a.farm.s.stats.get("harvest",0)==2,"dual touch joystick & harvest")
 var jump_point=a.hud.jump.get_global_rect().get_center()
 await tap(jump_point,true,1)
 await tap(jump_point,false,1)
 check(a.world.speed_y>0.,"moving jump")
 await tap(j,false)
 check(a.stick_axis==Vector2.ZERO,"joystick release")
 await click_at(a.hud.action.get_global_rect().get_center())
 check(a.farm.s.stats.has("plant") or a.farm.s.stats.has("hoe") or a.farm.s.stats.harvest>2,"action button")
 a.do("sleep")
 a.title_screen()
 await frames()
 await click("继续游戏")
 check(a.playing and a.farm.s.day==2 and a.look==3 and a.valid(a.farm.s),"saved progress")
 await key(KEY_L)
 check(a.page=="almanac","calendar hotkey")
 a.close()
 var s=a.farm.s
 var savings=s.money
 a.do("upgrade",["boots"])
 check(s.money==savings and a.renovate.level(s,"boots")==0,"no materials, no charge")
 a.do("pet",["sheep"])
 a.do("upgrade",["boots"])
 check(s.money==savings-145 and is_equal_approx(a.renovate.speed(s),1.1),"permanent boots")
 check(a.save_now() and a.valid(a.storage.read(1)) and a.renovate.level(a.storage.read(1),"boots")==1,"persisted upgrades")
 var prior=JSON.stringify(s)
 for page in ["renovate","almanac"]:
  a.open(page)
  for i in (3 if page=="renovate" else 4):
   if page=="almanac":a.panels.almanac._turn(a,i)
   else:a.renovate._select(a,["boots","creel","barn"][i])
   await frames()
   check(a.body.get_combined_minimum_size().x<=a.scroll.size.x,page+" width")
  a.close()
 check(prior==JSON.stringify(s),"read-only browsing")
 a.playing=false
 for file in DirAccess.get_files_at(temp):DirAccess.remove_absolute(temp+file)
 DirAccess.remove_absolute(temp)
 print("Input failures: ",failures)
 quit(failures)
