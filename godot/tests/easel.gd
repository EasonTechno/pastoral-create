extends SceneTree
var a
var fails=0
var prints=OS.get_environment("PRINTS")
var profile="user://prints-%d/"%Time.get_ticks_usec()
func _initialize():run.call_deferred()

func check(good,what):
 if not good:
  print("FAILED: ",what)
  fails+=1

func shot(name):
 for i in 3:await process_frame
 if a.page=="media":
  var minimum=a.body.get_combined_minimum_size()
  check(minimum.x<=a.scroll.size.x+1 and minimum.y<=a.scroll.size.y+1,"preview fits "+name)
 if not prints:return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(prints+name+".png")

func touch(control,swipe=false):
 var rect=control.get_global_rect()
 var p=rect.get_center()
 for pressed in [true,false]:
  var e
  if control is Button:
   # A primary touch reaches Godot's stock Buttons as a mouse button.
   e=InputEventMouseButton.new()
   e.button_index=MOUSE_BUTTON_LEFT
   e.global_position=p
  else:
   e=InputEventScreenTouch.new()
   e.index=1
  e.position=p
  e.pressed=pressed
  root.push_input(e,true)
  await process_frame
  if pressed and swipe:
   var motion=InputEventScreenDrag.new()
   motion.index=1
   motion.relative=Vector2(rect.size.x*.22,0)
   p+=motion.relative
   motion.position=p
   root.push_input(motion,true)
   await process_frame
 for i in 2:await process_frame

func run():
 root.size=Vector2i(1630,750)
 DirAccess.make_dir_recursive_absolute(profile)
 a=preload("res://main.tscn").instantiate()
 a.storage._root=profile
 root.add_child(a)
 a.settings.reduced=true
 a.settings.touch=true
 a.ui.reduced=true
 a.settings.lessons=false
 a.new_farm({"text":"白露镇"})
 a.world.detail=0
 a.world.survey=true
 a.world.survey_size=16.
 a.world.survey_center=Vector2(0,-1.8)
 a.fit_interfaces(Rect2(67,16,1414,651))
 var marks=[]
 for i in range(1,7):
  var paper=Image.create(140,140,false,Image.FORMAT_RGB8)
  paper.fill(Color.WHITE)
  preload("res://src/maker_seal.gd").sign_image(paper,i)
  var checksum=hash(paper.get_data())
  check(not checksum in marks and paper.get_pixel(0,0)==Color.WHITE,"distinct stamp %d"%i)
  marks.append(checksum)
 var d=a.dial
 a.open("settings")
 a.setting("paint",1)
 await shot("palette")
 a.open("media")
 a.setting("strokes",2)
 await shot("tints")
 check(int(a.storage.settings().paint)==1 and int(a.storage.settings().strokes)==2,"preferences survive")
 check(d.thumbnail(a,"../../../other")==null,"reject path")
 var choices=a.body.get_child(0).get_child(1)
 check(choices.get_child_count()==5 and d.SWATCHES.size()==5,"five swatches")
 await touch(choices.get_child(4))
 check(a.settings.paint==4 and a.world.style==4 and d.proof.first==1,"mount paper scene")
 await touch(d.proof,true)
 check(d.proof.split and absf(d.proof.seam-.72)<.02,"swipe two real scenes")
 await shot("swipe")
 await touch(a.body.get_child(0).get_child(1).get_child(2))
 check(d.proof.split and d.proof.first==4 and d.proof.last==2 and absf(d.proof.seam-.72)<.02,"compare the next scene along the same seam")
 await touch(d.proof)
 check(not d.proof.split,"close comparison")
 a.coach.begin(a,"life_print",1)
 a.open("media")
 await shot("paint_class")
 a.coach.pause(a)
 a.take_picture()
 await shot("lens")
 check(a.page=="lens" and not a.base.visible,"hidden HUD")
 d.grid()
 check(d.pickers.size()==5,"five viewfinder palettes")
 for i in [0,1,2,3,4]:
  await touch(d.pickers[i])
  check(a.settings.paint==i and a.world.style==i and a.safe_area.encloses(d.pickers[i].get_global_rect()),"reachable style %d"%i)
 check(a.safe_area.encloses(d.value_key.get_global_rect()),"study control safe")
 await touch(d.value_key)
 check(a.medium.values and a.medium.plate.material.shader==a.medium.VALUE_STUDY,"ink-free view")
 await touch(d.pickers[2])
 check(a.medium.values and a.world.style==2,"ink-free switch")
 await shot("study")
 await touch(d.pickers[4])
 await touch(d.value_key)
 check(not a.medium.values and a.medium.plate.material.shader==a.medium.PLATES[4],"return colour")
 d.move(a,Vector2(-55,12))
 d.rotate(a,1)
 await shot("lines")
 var yaw=a.world.view_yaw()
 var elevation=a.world.view_pitch()
 var time=a.farm.s.hour
 var id="1717171717171717"
 if DisplayServer.get_name()=="headless":
  var pic=Image.create(980,480,false,Image.FORMAT_RGB8)
  pic.fill(Color.TEAL)
  check(d._commit(a,pic,id),"encode")
 else:
  await d.capture(a)
  check(d.lattice.visible and d.rails.visible,"restore comp. overlay")
  if d.stock:
   id=d.stock[0].id
   var im=Image.load_from_file(d._file(id))
   check(im.get_size()==root.size,"full resolution")
   if prints:im.save_png(prints+"proof.png")
 check(d.stock.size()==1,"contact sheet grows")
 check(a.farm.s.hour==time,"clock paused")
 a.open("album")
 d.directory=""
 a.refresh(false)
 await shot("album")
 check(d.stock.size()==1 and int(d.stock[0].paint)==4 and int(d.stock[0].strokes)==2,"manifest survives")
 check(a.album_texture(id) and a.album_texture(id).get_width()<=512,"thumbnail")
 var centre=a.world.survey_center
 a.world.pan_to(Vector2(-7,5))
 a.world.survey_yaw+=.8
 a.world.survey_pitch=.83
 a.setting("paint",2)
 a.setting("strokes",0)
 d.view(a,id)
 await shot("proof_view")
 d.compare(a,d.stock[0],d._read_photo(id,false))
 check(d.split and centre.is_equal_approx(a.world.survey_center),"exact camera recovery")
 check(a.settings.paint==4 and a.settings.strokes==2,"restore photographed medium and brush")
 check(is_equal_approx(a.world.view_yaw(),yaw) and is_equal_approx(a.world.view_pitch(),elevation),"saved physical angles")
 d.change(a,1)
 check(is_equal_approx(a.world.view_yaw(),yaw) and is_equal_approx(a.world.view_pitch(),elevation),"hold projected angle across media")
 d.split.slide(d.frame.size.x*.46)
 await shot("then_now")
 d.rotate(a,1)
 check(not d.split and d.left_turn.visible and not a.world.vantage.locked,"close split")
 var old={"lens":[0.,2.,-5.,15.,.43,.77],"paint":1,"day":1}
 a.open("album")
 d.view(a,id)
 d.compare(a,old,d._read_photo(id,false))
 check(d.split and is_equal_approx(a.world.view_yaw(),.43) and is_equal_approx(a.world.view_pitch(),.77),"6.2 photograph")
 a.open("album")
 check(not a.world.vantage.locked,"leaving through another menu releases angles")
 a.close()
 a.open("album")
 d.discard(a,id)
 check(not d.stock and not a.album_texture(id) and not FileAccess.file_exists(d._file(id)),"purge photo")
 a.open("studio")
 await shot("exhibit")
 a.open("carillon")
 await shot("music")
 a.close()
 check(a.page=="" and a.base.visible,"HUD restored")
 a.queue_free()
 await process_frame
 print("Gallery: ",fails," failures")
 quit(int(fails!=0))
