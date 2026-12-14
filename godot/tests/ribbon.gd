extends SceneTree
var a
var errors=0
var out=OS.get_environment("PRINTS")
func _initialize():go.call_deferred()
func check(ok,msg):
 if not ok:
  print("FAILED ",msg)
  errors+=1
func shot(id):
 for i in 5:await process_frame
 var bar=a.coach.editor
 print(id,"   ",bar.size)
 check(bar.visible and bar.size.y<160.,id+" height")
 check(a.safe_area.encloses(bar.get_global_rect()),id+" safe area")
 if out:
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(out+id+".png")
func go():
 root.size=Vector2i(1630,750)
 a=preload("res://main.tscn").instantiate()
 a.storage._root="user://ribbon-%d/"%Time.get_ticks_usec()
 DirAccess.make_dir_recursive_absolute(a.storage._root)
 root.add_child(a)
 a.settings.touch=true
 a.settings.reduced=true
 a.settings.survey=true
 a.ui.reduced=true
 a.world.detail=0
 a.new_farm({"text":"风铃"})
 a.farm.s.day=8
 a.timer=-1000.
 a.toast_box.hide()
 var c=a.coach
 for pair in [["works","wrk_mill"],["bench",""],["decor",""]]:
  for item in c.library:
   if pair[1]:break
   if item[4][0][0]==pair[0]:pair[1]=item[0]
  if not pair[1]:
   for item in c.library:
    for step in item[4]:
     if step[0]==pair[0]:pair[1]=item[0]
  c.begin(a,pair[1],3 if pair[0]=="works" else 0)
  a.open(pair[0])
  await shot(pair[0])
  var b=c.editor.find_children("*","Button",true,false).back()
  var pos=b.get_global_rect().get_center()
  for down in [true,false]:
   var e=InputEventMouseButton.new()
   e.position=pos
   e.button_index=MOUSE_BUTTON_LEFT
   e.pressed=down
   root.push_input(e,true)
  for i in 4:await process_frame
  check(c.folded and c.editor.size.x<200. and c.editor.size.y<86.,pair[0]+" fold")
  a.close()
 a.queue_free()
 await process_frame
 print("Editor ribbon failures ",errors)
 quit(int(errors>0))
