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
 if not prints:return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(prints+name+".png")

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
 a.take_picture()
 await shot("lens")
 check(a.page=="lens" and not a.base.visible,"hidden HUD")
 d.grid()
 d.change(a,2)
 d.move(a,Vector2(-55,12))
 d.rotate(a,1)
 await shot("lines")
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
 check(d.stock.size()==1 and int(d.stock[0].paint)==2,"manifest survives")
 check(a.album_texture(id) and a.album_texture(id).get_width()<=512,"thumbnail")
 var centre=a.world.survey_center
 a.world.pan_to(Vector2(-7,5))
 d.view(a,id)
 await shot("proof_view")
 d.compare(a,d.stock[0],d._read_photo(id,false))
 check(d.split and centre.is_equal_approx(a.world.survey_center),"exact camera recovery")
 d.change(a,1)
 d.split.slide(d.frame.size.x*.46)
 await shot("then_now")
 d.rotate(a,1)
 check(not d.split and d.left_turn.visible,"close split")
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
