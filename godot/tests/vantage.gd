extends SceneTree
## Check real camera rays and screen-space dragging, not just a setting
## value. Running under the dummy renderer also exercises CPU-side meshes.
var a
var assertions=0
var failures=0
func _initialize():run.call_deferred()
func check(ok,why):
 assertions+=1
 if not ok:
  failures+=1
  print("FAILED ",why)
func run():
 root.size=Vector2i(1630,750)
 a=preload("res://main.tscn").instantiate()
 a.storage._root="user://theatre-%d/"%Time.get_ticks_usec()
 DirAccess.make_dir_recursive_absolute(a.storage._root)
 root.add_child(a)
 a.settings.reduced=true
 a.settings.touch=true
 a.settings.survey=true
 a.settings.lessons=false
 a.ui.reduced=true
 a.new_farm({"text":"检验插画"})
 a.set_process(false)
 var w=a.world
 w.detail=0
 w.apply_detail()
 w.survey_size=16.
 var lens=w.camera
 var origin=w.survey_center
 var styles=[]
 var lamps=[]
 for i in [0,1,2,3,4,0]:
  var begin=Time.get_ticks_usec()
  a.medium.apply(i,1,a.farm.daylight())
  w.advance(.016)
  print("Style ",i," in ",roundi((Time.get_ticks_usec()-begin)*.001)," ms, ", w.chunks.size()," chunks.")
  for frame in 2:await process_frame
  check(w.style==i,"sync")
  check(w.survey_center==origin,"map centre")
  check(lens.projection==Camera3D.PROJECTION_ORTHOGONAL,"orthographic")
  check(w.hero.visible==false,"no extra player")
  check(w.toyhouses.edition==i,"theatre")
  if i:
   check(not lens.basis in styles,"different projection")
   check(not w.sun.position in lamps,"different key")
   check(w.vantage.stage_shadow.root.visible,"shadows on battery saver")
   check(w.vantage.stage_shadow.houses.size()==4,"four projected receivers")
   check(w.rotor.layers==0,"legacy vanes hidden")
   for id in ["mill","market","cottage","tower"]:
    var centre=w.toyhouses.plates[id].to_global(Vector3(0.,1.34,.86))
    var point=lens.unproject_position(centre)
    check(w.pick(point).get("building")==id,"open "+id+" "+str(i))
   var joint=w.toyhouses.sail.global_position
   check(w.pick(lens.unproject_position(joint)).get("building")=="mill","tap rotating hub")
   check(w.vantage.stage_shadow.blade.mesh!=null,"blade silhouette")
   for receiver in w.vantage.stage_shadow.houses.values():
    check(receiver.mesh.get_aabb().size.length()>1.,"nonempty silhouette")
   for name in w.blockwork.MACHINES+w.blockwork.UTILITY+["hand_can","hand_hoe"]:
    var shape=w.blockwork.press(w,name)
    check(shape.mesh is ArrayMesh and shape.instance_count>=w.shapes[name].size(),"new cut for "+name)
    check(w.blockwork.press(w,name)==shape,"shared model "+name)
   check(w.gate.multimesh==w.blockwork.press(w,"lamp"),"new post")
  else:
   check(w.rotor.layers!=0,"legacy vanes restored")
   check(w.gate.multimesh==w.shared.lamp,"restore stock post")
  styles.append(lens.basis)
  lamps.append(w.sun.position)
  var original=w.survey_yaw
  for k in 5:
   # The cottage and hedge can physically obscure the western field
   # from the rear. Check all four headings from the overhead plan,
   # plus the natural oblique view players use to start the game.
   w.survey_pitch=.77 if k==0 else 1.38
   w.survey_yaw=original+PI*.5*k
   w.fit_survey()
   for key in ["-5,0","-4,0","-3,0","-4,1","-5,1"]:
    var where=key.split(",")
    var x=int(where[0])
    var z=int(where[1])
    var pt=lens.unproject_position(Vector3(x,.422,z))
    check(w.pick(pt).get("k")==key,"crop aim %s %d %d"%[key,i,k])
   var src=Vector3(-2.,0.,-3.)
   var drag=Vector2(-72,48)
   var d=w.screen_delta(drag)
   var on_screen=lens.unproject_position(src+Vector3(d.x,0,d.y))-lens.unproject_position(src)
   check(drag.distance_to(on_screen)<.01,"drag "+str(i))
   var ground=lens.unproject_position(Vector3(1.,0.,1.))
   var size=w.survey_size
   a.board.zoom(a,size*.84,ground,ground)
   check(lens.unproject_position(Vector3(1.,0.,1.)).distance_to(ground)<.01,"anchor "+str(i))
   w.survey_size=size
   w.pan_to(origin)
  w.survey_yaw=original
  w.survey_pitch=.77
  w.fit_survey()
  w.align_view(.2,.62)
  check(absf(lens.rotation.x+.62)<.0001 and absf(lens.rotation.y-.2)<.0001,"reframe")
  w.release_view()
  check(absf(lens.rotation.x+w.view_pitch())<.0001,"free camera")
  a.page="works"
  w.fit_survey()
  check(is_equal_approx(w.view_pitch(),w.survey_pitch) and is_equal_approx(w.view_yaw(),w.survey_yaw),"precision drafting")
  a.page=""
  w.fit_survey()
  if i:
   var chunk=w.chunks.values().front()
   a.medium.apply(i,2,a.farm.daylight())
   check(chunk in w.chunks.values(),"nib doesn't rebuild scenery")
 check(styles[0].is_equal_approx(styles[-1]),"classic camera round trip")
 w.survey=false
 w.reset()
 for i in [4,3,2,1,0]:
  a.medium.apply(i,1,a.farm.daylight())
  w.advance(.016)
  check(lens.projection==Camera3D.PROJECTION_PERSPECTIVE,"perspective")
  check(is_equal_approx(lens.fov,w.vantage.FIELD[i]),"lens length")
  check(w.hero.visible,"hero")
  w.mode=1
  w.camera_move()
  check(is_equal_approx(lens.fov,w.view_fov) and not w.hero.visible,"eyes")
  w.mode=0
  for frame in 2:await process_frame
 a.queue_free()
 await process_frame
 print("Staging: ",assertions," checks, ",failures," failures")
 quit(int(failures!=0))
