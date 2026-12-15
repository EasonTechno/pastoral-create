extends SceneTree
## Cross-feature 6.0 playthrough. Set PRINTS to capture cover, live game,
## mechanical landscape and panels on the 163:75 mobile canvas.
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
 if a.page and a.page not in ["bench","works"]:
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
 test(a.hud_targets.has("works"),"touch build")
 a.set_process(false)
 a.arrival.age=10.
 var f=a.farm
 var s=f.s
 a.open("cosmos")
 test(a.page=="journey","later eras are gated")
 a.close()
 for z in [-1,0,1]:
  for x in range(-6,-2):f.act(x,z,"hand","wheat",0,true)
 test(s.stats.get("harvest",0)>=3,"manually harvest first field")
 a.do("chronicle",["fund",0,0,1])
 test(f.Chronicle.active(s,0),"light the first lamp")
 s.day=6
 a.update_journey()
 a.do("works",["stamp","2",-3,0,0,0,0,0])
 test(s.has("works"),"install bakery on farmland")
 var bread=s.inv.bread
 for i in 126:f.tick(.2)
 test(s.inv.bread>bread,"real production")
 a.do("chronicle",["fund",2,1,6])
 test(f.Chronicle.active(s,2),"link industrial progress")
 a.world.advance(.08)
 a.toast_box.hide()
 a.open("works")
 await view("works")
 a.back()
 test(not a.page,"leave field construction")
 a.do("cosmos",["found",0,0,0])
 test(s.stats.get("colony",0)==1,"open first colony")
 a.open("program")
 a.panels.program._example(a,0)
 a.panels.program._try(a)
 await view("editor")
 var sample=f.program.EXAMPLES[0]
 f.program.install(f,sample[2],sample[3])
 a.close()
 for i in 51:f.tick(.2)
 test(s.has("program") and s.program.by.has("_desk"),"installed and running")
 for page in ["more","chronicle","seasons","neighbors","cosmos","program"]:
  a.open(page)
  test(a.page==page,"open "+page)
  await view(page)
  a.close()
 s.hour=16.7
 a.world.pan_to(Vector2(-3.,1.))
 a.world.stream(false,true)
 for i in 10:a.world.advance(.08)
 a.toast_box.hide()
 await view("fields")
 test(a.valid(s) and a.save_now(),"save unified state")
 var copy=a.storage.read(a.slot)
 test(a.valid(copy),"load combined save")
 for field in ["works","chronicle","cosmos","notebook","program"]:
  test(copy.has(field),"persist "+field)
 a.load_local(a.slot)
 test(a.farm.s.stats.get("town_lights",0)==2,"two lights on scene reload")
 a.playing=false
 print("6.0 cross-system playthrough: %d checks, %d failures"%[checks,errors])
 quit(errors)
