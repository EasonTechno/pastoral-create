extends SceneTree
## Headless regression for stale atlases, a flattened fold, or a missing
## imprint. Run with --headless --script res://tests/canopy63.gd.
const Grove=preload("res://src/canopy.gd")
var failures=0

func check(ok,note):
 if not ok:
  failures+=1
  push_error(note)

func inspect(mesh,count):
 var data=mesh.surface_get_arrays(0)
 var bands={}
 for joint in data[Mesh.ARRAY_TEX_UV2]:bands[joint.x]=true
 check(bands.size()==count,"Lost a physical layer")
 check(mesh.get_aabb().size.z>.035,"Crease collapsed")
 var rect=Rect2(Vector2.ZERO,Vector2.ONE)
 for st in data[Mesh.ARRAY_TEX_UV]:
  if not rect.encloses(Rect2(st,Vector2.ZERO)):
   check(false,"Atlas address out of range")
   break

func _initialize():
 var grove=Grove.new()
 var stamp=load("res://assets/canopy_cast.png")
 check(stamp and stamp.get_size()==Vector2(768,480),"Missing silhouette atlas")
 var old=[]
 for style in range(1,5):
  grove._setup({"style":style,"old_season":0})
  check(grove.materials.is_empty(),"A previous paint set leaked")
  var trees=grove._paint("tree")
  var field=grove._paint("field")
  check(trees.get_shader_parameter("drawings").get_size()==Vector2(1920,900),"Incorrect orchard atlas")
  check(field.get_shader_parameter("drawings").get_size()==Vector2(1536,1536),"Stale crop atlas")
  var outline=[]
  for i in 8:
   var tree=grove._leaves(trees,i,true)
   inspect(tree,3)
   outline.append(tree.get_aabb())
  check(not old.has(outline),"Identical geometry across two editions")
  old.append(outline)
  for i in 32:inspect(grove._leaves(field,i,false),2)
  var plain=grove._leaves(trees,6,true).surface_get_array_len(0)
  for post in 3:
   check(grove._leaves(trees,6,true,false,post).surface_get_array_len(0)>plain,"Missing suspended parcel")
 print("Canopy 32 trees / 128 crops / 12 post arrangements. Failures ",failures)
 quit(1 if failures else 0)
