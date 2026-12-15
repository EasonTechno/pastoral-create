extends SceneTree
## Cross-feature 5.0 playthrough. Set PRINTS to capture cover, live game,
## workbench and panels on the 163:75 mobile canvas.
var a
var checks=0
var errors=0
var dest=OS.get_environment("PRINTS")
var slot="user://press-%d/"%Time.get_ticks_usec()
func _initialize(): begin.call_deferred()
func test(ok,why):
 checks+=1
 if not ok:
  print("FAILED ",why)
  errors+=1
func view(tag):
 for i in 4:await process_frame
 if a.page and a.page!="bench":
  var w=a.body.get_combined_minimum_size().x
  print(tag," width ",w," of ",a.scroll.size.x)
  test(w<=a.scroll.size.x+1.,tag+" fits width")
  test(a.body.get_child_count()>0,tag+" not empty")
 if dest:
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(dest+tag+".png")
func begin():
 root.size=Vector2i(1630,750)
 a=preload("res://main.tscn").instantiate()
 a.storage._root=slot
 DirAccess.make_dir_recursive_absolute(slot)
 root.add_child(a)
 a.settings.touch=true
 a.ui.reduced=true
 a.settings.reduced=true
 a.build_screen()
 await view("cover")
 a.new_farm({"text":"青铃谷"})
 a.timer=-10000.
 a.toast_box.hide()
 await view("garden")
 test(a.hud_targets.has("bench"),"day 1 free invention")
 var old=JSON.parse_string(JSON.stringify(a.farm.s))
 test(a.valid(old) and not old.has("clock"),"untouched 3.x save")
 a.open("rail")
 test(a.page=="journey","progressive rail")
 a.close()
 var s=a.farm.s
 s.day=6
 a.update_journey()
 a.arrival.age=10.
 a.farm.s.inv.wheat=24
 a.do("clock",["demo","",0,0,0,0])
 for i in 84:a.farm.tick(.2)
 test(a.valid(s) and s.stats.get("clock_bread",0)>0,"bakery works")
 var code=a.farm.clockwork.encode(s.clock.cells)
 test(code.begins_with("PC5-"),"PC5 code")
 a.open("bench")
 a.toast_box.hide()
 await view("mill")
 a.back()
 test(a.page=="","leave workbench")
 a.open("inventions")
 a.panels.inventions._read(a,code)
 await view("blueprint")
 a.panels.inventions._store(a,1)
 test(not s.clock.books[1].is_empty(),"import to spare slot")
 a.panels.inventions.text=code+"x"
 a.panels.inventions._store(a,2)
 test(s.clock.books[2].is_empty(),"edited blueprint cannot bypass preview")
 a.panels.inventions._go(a,2)
 await view("logic")
 a.panels.inventions._go(a,1)
 await view("awards")
 var before=s.money
 a.do("exhibit",[0])
 a.do("exhibit",[0])
 test(s.money==before+125,"single award")
 a.close()
 a.do("clock",["put","water",0,0,0,int(s.clock.rev)])
 a.do("clock",["put","traction",1,0,0,int(s.clock.rev)])
 a.do("tram",["demo","",0,0,0])
 a.do("tram",["job","music",0,0,1])
 a.do("district",["build","station",0,6])
 a.do("airship",["fit","0d",0,6])
 for i in 25:
  a.farm.tick(.2)
  a.world.advance(.08)
 test(s.tram.index>0 and a.world.mechanics.cab!=null,"locomotive moves")
 var path_pos=a.world.people.qiao.position
 s.hour=15.
 for i in 120:a.world.advance(.10)
 test(a.world.people.qiao.position.distance_to(path_pos)>2.,"timetable is visible")
 a.toast_box.hide()
 s.hour=17.1
 a.world.pan_to(Vector2(-1,-2))
 a.world.stream(false,true)
 await view("evening")
 for page in ["more","rail","district","airship","friends","map"]:
  a.open(page)
  await view(page)
  a.close()
 test(a.valid(s) and a.save_now(),"save combined state")
 var copy=a.storage.read(a.slot)
 test(a.valid(copy) and copy.has("clock") and copy.has("tram") and copy.has("district") and copy.has("airship"),"full reload")
 a.load_local(a.slot)
 test(a.farm.s.clock.cells.size()==s.clock.cells.size(),"save scene handoff")
 a.playing=false
 print("5.0 cross-system playthrough: %d checks, %d failures"%[checks,errors])
 quit(errors)
