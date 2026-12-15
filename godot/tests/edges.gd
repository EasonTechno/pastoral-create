extends SceneTree
## Run with EDGES=/absolute/path/prefix- under a renderer to audit every
## outer pixel. The headless variant checks layouts and transformed hit boxes.
const Fit=preload("res://src/screen_fit.gd")
var app
var fails=0
var checks=0
var samples=0
var out=OS.get_environment("EDGES")
var temp="user://test-edges-%d/"%Time.get_ticks_usec()
var screens=[
 [Vector2i(2608,1200),Vector4(72,0,0,24)],
 [Vector2i(978,450),Vector4(0,0,60,14)],
 [Vector2i(1280,720),Vector4(44,0,0,28)],
 [Vector2i(1560,720),Vector4(0,6,84,26)],
 [Vector2i(1600,720),Vector4(71,0,0,16)],
 [Vector2i(1680,720),Vector4(42,0,48,22)],
 [Vector2i(1024,768),Vector4(16,46,16,32)],
 [Vector2i(1307,589),Vector4(0,0,98,20)],
 [Vector2i(1764,720),Vector4(0,0,0,0)]]

func _initialize():go.call_deferred()

func check(ok,note):
 checks+=1
 if not ok:
  print("FAILED ",root.size," ",note)
  fails+=1

func settle(frames=3):
 for i in frames:await process_frame

func shot(tag):
 if out:
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(out+str(root.size.x)+"-"+tag+".png")

func frame_test(layer,area):
 var cover=layer.get_child(0)
 check(cover.get_global_rect().encloses(root.get_visible_rect()),"full-screen shade")
 check(cover.mouse_filter==Control.MOUSE_FILTER_STOP,"capture touches in gutter")
 var card=layer.get_child(-1).get_child(0)
 check(area.grow(1.5).encloses(card.get_global_rect()),"panel bounds "+str(card.get_global_rect()))
 check(card.get_global_rect().get_center().distance_to(area.get_center())<2.,"center on safe area")

func inspect():
 # The white control isolates the shade from changing daylight and foliage.
 var white=ColorRect.new()
 app.layer.add_child(white)
 app.layer.move_child(white,app.modal.get_index())
 Fit.cover(white)
 await settle(2)
 await RenderingServer.frame_post_draw
 var img=root.get_texture().get_image()
 var ref=img.get_pixel(0,0)
 check(ref.r<.8 and ref.b>ref.r,"shade opacity on white")
 var leaks=0
 for y in img.get_height():
  for x in [0,1,img.get_width()-2,img.get_width()-1]:
   samples+=1
   if not img.get_pixel(x,y).is_equal_approx(ref):leaks+=1
 for x in img.get_width():
  for y in [0,1,img.get_height()-2,img.get_height()-1]:
   samples+=1
   if not img.get_pixel(x,y).is_equal_approx(ref):leaks+=1
 check(leaks==0,"edge discontinuity count "+str(leaks))
 white.queue_free()

func go():
 check(DisplayServer.SCREEN_SENSOR_LANDSCAPE==ProjectSettings.get_setting("display/window/handheld/orientation"),"both landscape orientations")
 var v=Vector2(1600,720)
 var tr=Transform2D.IDENTITY.scaled(Vector2.ONE*1.5)
 var l=Fit.resolve(v,tr,Rect2(0,0,2400,1032),[Rect2i(0,480,108,120)])
 var r=Fit.resolve(v,tr,Rect2(0,0,2400,1032),[Rect2i(2292,480,108,120)])
 check(l==Rect2(72,0,1528,688) and r==Rect2(0,0,1528,688),"rotate cutout and preserve gesture bar")
 check(Fit.resolve(v,tr,Rect2(0,0,1080,2400),[])==Rect2(Vector2.ZERO,v),"stale portrait metrics")
 check(Fit.resolve(v,tr,Rect2(),[])==Rect2(Vector2.ZERO,v),"missing insets")
 app=preload("res://main.tscn").instantiate()
 DirAccess.make_dir_recursive_absolute(temp)
 app.storage._root=temp
 root.add_child(app)
 app.settings.touch=true
 app.settings.reduced=true
 app.ui.reduced=true
 app.world.detail=0
 app.build_screen()
 app.set_process(false)
 for sample in screens:
  root.size=sample[0]
  await settle()
  var full=root.get_visible_rect()
  var inset=sample[1]
  var rect=full.grow_individual(-inset.x,-inset.y,-inset.z,-inset.w)
  # Swap the inset side without changing resolution.
  for side in [false,true]:
   var safe=Rect2(rect)
   if side:safe.position.x=inset.z
   app.fit_interfaces(safe)
   await settle(2)
   check(app.title_shade.get_global_rect().encloses(full),"title fills canvas")
   check(safe.grow(1.).encloses(app.base.get_global_rect()),"title safe")
   for b in app.base.find_children("*","Button",true,false):
    check(safe.grow(1.).encloses(b.get_global_rect()),"menu button "+b.text)
  if out:await shot("menu")
  app.open("settings")
  await settle()
  frame_test(app.modal,app.safe_area)
  if out:
   await shot("modal")
   await inspect()
  app.ask("返回农庄？",Callable())
  app.fit_interfaces(rect)
  await settle()
  frame_test(app.confirm,rect)
  frame_test(app.modal,rect)
  if out:await inspect()
  app.close()
  app.start_play()
  app.fit_interfaces(rect)
  await settle()
  check(not app.title_shade.visible,"title shade retired")
  for id in app.hud_targets:
   var b=app.hud_targets[id]
   if not b.is_visible_in_tree():continue
   var bounds=b.get_global_rect()
   check(rect.grow(1.5).encloses(bounds) and app.hud_touch_at(bounds.get_center())==id,"touch "+id)
  if out:await shot("field")
  app.playing=false
  app.build_screen()
 app.open("settings")
 app.setting("margin",2)
 await settle()
 check(app.safe_area.position.x>=56 and int(app.storage.settings().margin)==2,"persist user reserve")
 app.setting("margin",0)
 await settle()
 check(app.safe_area.position==Vector2.ZERO,"back to automatic")
 app.close()
 for file in DirAccess.get_files_at(temp):DirAccess.remove_absolute(temp+file)
 DirAccess.remove_absolute(temp)
 print("Screen edges: ",checks," checks, ",samples," edge pixels sampled, ",fails," failures")
 quit(fails)
