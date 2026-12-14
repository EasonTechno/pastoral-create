extends SceneTree
## Real mobile layout, direct search, UI actions, world models, and persistence.
var a
var checks=0
var errors=0
var dest=OS.get_environment("PRINTS")
var slot="user://atlas-%d/"%Time.get_ticks_usec()
func _initialize():begin.call_deferred()
func test(ok,why):
 checks+=1
 if not ok:
  print("FAILED ",why)
  errors+=1
func view(tag):
 for i in 5:await process_frame
 if a.page and a.body:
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
 a.new_farm({"text":"蓝晶村"})
 a.timer=-10000.
 a.toast_box.hide()
 a.set_process(false)
 a.arrival.age=20.
 a.arrival.hide()
 var f=a.farm
 var s=f.s
 a.open("more")
 await view("first")
 a.close()
 a.open("routes")
 test(a.page=="journey","gated route")
 a.close()
 s.day=8
 s.inv.rocket=1
 s.money=30000
 a.update_journey()
 for page in ["more","registry","galley","routes"]:
  a.open(page)
  test(a.page==page,"open "+page)
  await view(page)
  if page=="more":
   for tab in range(1,6):
    a.tab_overview(tab)
    await view("tab%d"%tab)
   a.tab_overview(0)
  if page=="registry":
   a.panels.registry.turn(a,-2,0,"麦")
   await view("search")
  if page=="galley":
   a.do("galley",["supply",0,1,0,8])
   a.do("galley",["cook",0,1,1,8])
   test(f.Galley.record(s,0)[1]==1,"shelf in game")
   await view("kitchen")
  a.close()
 var book=a.panels.registry
 for j in book.catalog.size():
  if not book.catalog[j]:continue
  var item=book.catalog[j].back()
  book.visit(a,j,item[1])
  test(a.page==book.LINKS[j],"open exact record "+item[0])
  await view("lookup%02d"%j)
  a.close()
 for i in 12:
  var p=f.Routes.PLACES[i]
  a.panels.routes.fly(a,i,-1)
  for n in 4:a.world.advance(.06)
  a.toast_box.hide()
  a.board.ink.refresh()
  await view("land%02d"%i)
  test(s.planet==p[1] and a.world.survey_center.distance_to(Vector2(p[2],p[3]))<1.,"flight "+p[0])
  var point=f.Routes.I.marker(i,0)+Vector2i(p[2],p[3])
  s.inv[p[6]]=p[7]
  var pin_at=Vector2.ZERO
  for pin in a.board.ink.pins:
   if pin.id==-2:pin_at=pin.at
  test(pin_at!=Vector2.ZERO,"find first marker "+p[0])
  if pin_at:
   a.board._down(a,12,pin_at)
   a.board._up(a,12,pin_at,false)
  test(a.has_prompt(),"responsive land flag "+p[0])
  a.cancel_ask()
  a.do("routes",["light",i,0,i,8])
  test(f.Routes.mask(s,i)==1,"paid for first flag "+p[0])
 test(a.valid(s) and a.save_now(),"save at site")
 var copy=a.storage.read(a.slot)
 test(a.valid(copy) and copy.has("galley") and copy.has("routes"),"restore atlas")
 a.playing=false
 print("Atlas play: %d checks, %d failures"%[checks,errors])
 quit(int(errors>0))
