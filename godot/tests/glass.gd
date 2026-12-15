extends SceneTree
## Simulate camera islands and rounded screens in display pixels. Save raw
## game renders plus separately labelled hardware-mask previews if requested.
const Fit=preload("res://src/screen_fit.gd")
const Binding=preload("res://src/binding.gd")
var out=OS.get_environment("GLASS")
var checks=0
var errors=0
var app
var mask
var cutout=Rect2()
var radius=0.
var root_dir="user://glass-%d/"%Time.get_ticks_usec()

func _initialize():go.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  print("FAILED: ",label)
  errors+=1

func settle():
 for frame in 5:await process_frame

func capture(label):
 if not out:return
 await RenderingServer.frame_post_draw
 var raw=root.get_texture().get_image()
 if app.page in ["new","more","bag","settings","media","album"]:
  # A fully covered layer can still hide a blank strip behind the camera.
  # The paper itself must reach past both rails into the old empty space.
  for x in [raw.get_width()/80,raw.get_width()*79/80]:
   var page_color=raw.get_pixel(x,raw.get_height()/3)
   check(page_color.r>.8 and page_color.g>.68,label+" binding at "+str(x))
 raw.save_png(out+label+".png")
 mask.show()
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(out+label+"-mask.png")
 mask.hide()

func draw_glass():
 if cutout.has_area():mask.draw_circle(cutout.get_center(),cutout.size.x*.5,Color.BLACK,true,-1.,true)
 var half=mask.size*.5
 for i in 4:
  var diag=Vector2(1. if i%2 else -1.,1. if i>1 else -1.)
  var corner=half+diag*half
  var contour=PackedVector2Array([corner])
  for j in 31:
   contour.append(corner+diag*radius*(Vector2.from_angle(j*PI/60.)-Vector2.ONE))
  mask.draw_colored_polygon(contour,Color.BLACK)

func test_controls(tag):
 var bounds=Rect2(Vector2.ZERO,mask.size)
 var controls=app.base if not app.page else app.modal
 if app.page=="lens":controls=app.dial.rails
 for b in controls.find_children("*","Button",true,false):
  if not b.is_visible_in_tree():continue
  var r=b.get_global_rect().intersection(bounds)
  if not r.has_area():continue
  if app.page and is_instance_valid(app.scroll) and app.scroll.is_inside_tree() and app.scroll.is_ancestor_of(b):
   r=r.intersection(app.scroll.get_global_rect())
   if not r.has_area():continue
  check(not r.intersects(cutout),tag+" cutout touch "+b.text)
  for i in 4:
   var pt=Vector2(r.position.x if i%2 else r.end.x,r.position.y if i>1 else r.end.y)
   var inner=pt.clamp(Vector2.ONE*radius,bounds.size-Vector2.ONE*radius)
   check(pt.distance_to(inner)<=radius+.5,tag+" rounded corner "+b.text)

func go():
 var pixels=Vector2(2608,1200)
 var size=Vector2(1564.8,720.)
 var tx=Transform2D.IDENTITY.scaled(pixels/size)
 var sensor=Rect2i(33,558,84,84)
 var opposite=Rect2i(2491,558,84,84)
 var l=Fit.phone(size,tx,Rect2(117,0,2491,1176),[sensor])
 var r=Fit.phone(size,tx,Rect2(0,0,2491,1176),[opposite])
 check(l.is_equal_approx(r),"reserve identical on rotation")
 check(l.position.x>=70. and l.position.x<=72. and l.end.y<=706.,"single camera reserve plus navigation bar")
 check(is_equal_approx(l.get_center().x,size.x*.5),"true optical centre")
 var full=Rect2(Vector2.ZERO,pixels)
 var none=Fit.phone(size,tx,full,[])
 check(none.position.x>0 and none.position.y>0,"rounded screens without insets")
 check(Fit.phone(size,tx,Rect2(117,0,2608,1200),[sensor]).is_equal_approx(none),"system already excluded short edge")
 check(Fit.phone(size,tx,Rect2(0,0,1200,2608),[]).is_equal_approx(none),"stale portrait metrics")
 check(Fit.phone(size,tx,full,[sensor],2).position.x>=126.,"manual spacing additive")
 var partial=Fit.phone(size,tx,Rect2(275,0,2333,1200),[])
 check(partial.position.x>=165. and partial.size.x>size.x*.78,"small dock reserve")
 var floating=Fit.phone(size,tx,Rect2(620,0,1988,1200),[])
 check(floating.position.x>=372. and floating.size.x>size.x*.63,"wide dock does not double")
 var multi=Fit.phone(size,tx,full,[sensor,opposite])
 check(multi.position.x<72. and multi.end.x<=size.x-70.,"two cutouts do not add twice")
 root.size=Vector2i(pixels)
 app=preload("res://main.tscn").instantiate()
 DirAccess.make_dir_recursive_absolute(root_dir)
 app.storage._root=root_dir
 root.add_child(app)
 app.settings.touch=true
 app.settings.reduced=true
 app.world.detail=0
 app.ui.reduced=true
 app.build_screen()
 app.set_process(false)
 mask=Control.new()
 mask.mouse_filter=Control.MOUSE_FILTER_IGNORE
 app.layer.add_child(mask)
 mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mask.draw.connect(draw_glass)
 mask.hide()
 await settle()
 cutout=tx.affine_inverse()*Rect2(sensor)
 radius=72.
 app.fit_interfaces(l)
 await settle()
 test_controls("title")
 await capture("title")
 app.quick_start()
 await settle()
 test_controls("new")
 await capture("new")
 app.new_farm({"text":"琉璃湾"})
 app.toast_box.hide()
 app.fit_interfaces(l)
 await settle()
 test_controls("farm")
 await capture("farm")
 app.take_picture()
 await settle()
 test_controls("lens")
 await capture("lens")
 app.close()
 for page in ["more","bag","settings","media","album","bench"]:
  app.open(page)
  await settle()
  var paper=app.modal.get_child(0)
  check(paper is Binding and paper.get_global_rect().encloses(root.get_visible_rect()),page+" painted backdrop")
  check(paper.safe.is_equal_approx(l),page+" inset geometry")
  test_controls(page)
  await capture(page)
  cutout=tx.affine_inverse()*Rect2(opposite)
  app.fit_interfaces(r)
  await settle()
  test_controls(page+" flipped")
  if page=="more":await capture("reverse")
  cutout=tx.affine_inverse()*Rect2(sensor)
  app.close()
 cutout=Rect2()
 app.fit_interfaces(none)
 await settle()
 test_controls("bare farm")
 app.open("more")
 await settle()
 test_controls("bare page")
 app.close()
 app.queue_free()
 await process_frame
 for file in DirAccess.get_files_at(root_dir):DirAccess.remove_absolute(root_dir+file)
 DirAccess.remove_absolute(root_dir)
 print("Rounded glass: ",checks," checks, ",errors," failures")
 quit(int(errors>0))
