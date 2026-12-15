extends SceneTree
## Exercise the full valley with no file storage or cloud. The order includes
## repeated visits, winter mesh swaps, and a tower upgraded after first use.
var farm=preload("res://src/farm.gd").new()
var v=preload("res://src/valley.gd").new()
var look=0
var tool="hoe"
var packs=null
var settings={"reduced":false}
var net={"peers":{}}
var checks=0
var failures=0
var state=Vector4i.ZERO
var shapes={}
var outlines={}

func _initialize():run.call_deferred()

func check(ok,note):
 checks+=1
 if ok:return
 failures+=1
 if failures<=12:printerr("FAILED ",state," ",note)

func run():
 var finished=exercise()
 check(finished==true,"suite did not reach the restoration checks")
 shapes.clear()
 v.queue_free()
 await process_frame
 print("Folio architecture checks ",checks," failures ",failures)
 quit(0 if failures==0 else 1)

func record(h,i,snow):
 for part in h.plates:
  var mesh=h.plates[part].mesh
  check(mesh.get_surface_count()==1,"unbatched "+part)
  check(mesh.get_aabb().size.z>.39,"lost relief on "+part)
  var key=[i,snow,part]
  if shapes.has(key):
   check(shapes[key]==mesh,"rebuilt cached "+part)
  else:
   shapes[key]=mesh
   if not snow:
    # Ignore vertex colours. Distinct geometry is required in every edition.
    var signature=hash(mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
    if not outlines.has(part):outlines[part]=[]
    check(not signature in outlines[part],"reused the outline of "+part)
    outlines[part].append(signature)
 return true

func exercise():
 farm.start()
 root.add_child(v)
 v.detail=0
 v.title=false
 v.survey=true
 v.survey_planet=0
 v.survey_center=Vector2(-2.,-10.)
 v.setup(self)
 var h=v.toyhouses
 h.decorate(v,[0,0,0,0],0.)
 h.decorate(v,[0,0,0,3],0.)
 var roof=v.houses.cottage
 var pos=roof.global_position
 var season=v.old_season
 for i in [1,4,3,2,4,2,3,1,0]:
  state.x=i
  h.select(v,i)
  if not i:break
  check(is_instance_valid(h.sail),"missing rotor")
  check(h.plates.size()==5,"incomplete scenery")
  check(v.rotor.layers==0 and v.bridge.layers==0,"classic models showing")
  check(v.fair._beacon.layers==0,"classic beacon showing")
  check(v.fair._birds.layers!=0,"missing swallows")
  for season_id in [0,3,2]:
   v.old_season=season_id
   for level in [3,2,1,0]:
    for step in 8:
     state=Vector4i(i,season_id,level,step)
     v.camera.rotation=Vector3(-.47-.067*step,step*PI*.25,0.)
     v.rotor.rotation.z=step*.743
     v.sun.position=Vector3(-17.+4.*step,25.,12.)
     h.decorate(v,[level,level,level,level],.016)
     h.tick(v,.016)
     check(h.plates.cottage.basis.z.dot(v.camera.basis.z)>.5,"reversed facade")
     check(is_equal_approx(h.sail.rotation.z,v.rotor.rotation.z),"detached sails")
     check(h.plates.tower.get_node("Merit").visible==(level>0),"wrong rank badge")
     check(h.plates.bridge.position==Vector3.ZERO,"bridge moved")
     check(roof.layers==0 and roof.global_position==pos,"pick anchor changed")
     check(h.material.get_shader_parameter("plate")==i,"incorrect stock")
     check(h.key_light.is_equal_approx(v.sun.position.normalized()),"sun not tracked")
   check(record(h,i,season_id==3)==true,"mesh checks interrupted")
  v.houses.mill.visible=false
  check(not h.sail.is_visible_in_tree(),"sails remained in the way")
  v.houses.mill.visible=true
  check(h.sail.is_visible_in_tree(),"sails failed to return")
 v.old_season=season
 check(shapes.size()==40,"incorrect number of seasonal plates")
 check(h.stock.size()==8,"unexpected number of mesh banks")
 check(h.plates.is_empty() and h.sail==null,"illustrated parts left behind")
 check(roof.layers==1 and v.rotor.layers==1 and v.bridge.layers==1,"classic geometry not restored")
 check(v.fair._beacon.layers==1,"beacon remained hidden")
 check(v.fair._smoke.position==Vector3.ZERO,"smoke not restored")
 return true
