extends SceneTree
## Geometry, pose and restoration checks. Run headlessly from the project
## with --script res://tests/poppets.gd. No save file or window required.
const Poppets=preload("res://src/poppets.gd")
const Atelier=preload("res://src/atelier.gd")
const Cast=preload("res://src/neighbors_cast.gd")
const Portrait=preload("res://src/social_portrait.gd")
const Valley=preload("res://src/valley.gd")
class Farm:
 func daylight():return .75
 func weather():return "rain"

var stage=Poppets.new()
var craft=Atelier.new()
var cast=Cast.new()
var camera=Camera3D.new()
var v={"home":Node3D.new(),"palette":preload("res://src/pigments.gd").new(),"camera":camera,
 "people":{},"hero":null,"hand":null,"animals":{},"peers":{},"game":{"farm":Farm.new()}}
var failures=0

func check(valid,reason):
 if not valid:
  push_error(reason)
  failures+=1

func _initialize():run.call_deferred()

func avatar(i):
 return craft.assemble(v.home,i,Valley.STYLES[i],v.palette.figure)

func run():
 root.add_child(v.home)
 root.add_child(camera)
 v.hero=avatar(0)
 v.hand=MeshInstance3D.new()
 v.hero.arm_l.add_child(v.hand)
 for i in Valley.STYLES.size():v.peers[i]=avatar(i)
 for id in Valley.NPC:v.people[id]=cast.dress(v,id)
 for i in Portrait.STYLE.size():
  var look=Portrait.STYLE[i]
  v.people[i]=cast.dress(v,Portrait.CUT[look[0]],Portrait.dyes(i),Portrait.CUT[look[1]],"fair_"+str(i),look[7])
 for id in Valley.ANIMALS:
  var animal=MeshInstance3D.new()
  animal.mesh=BoxMesh.new()
  animal.layers=5
  v.home.add_child(animal)
  v.animals[id]=animal
 var original=v.hero.torso.mesh
 var shapes={}
 var count=v.people.size()+v.peers.size()
 for n in range(1,5):
  camera.rotation=Vector3.ZERO
  v.hero.rotation=Vector3.ZERO
  v.hero.pose(0.,0.,0.,true)
  stage.select(v,n)
  var page=v.hero.get_node("Puppet")
  var profile=page.face.mesh
  var geometry=profile.surface_get_arrays(0)
  var closed=page.parts[0][3]
  check(v.hand.get_parent()==page.arms[1],"Tool lost its glove")
  check(not v.hero.torso.visible and page.visible,"Double costume")
  check(not page.was_back and page.eyes.visible,"No front portrait")
  check(page.face.mesh==v.peers[0].get_node("Puppet").face.mesh,"Duplicate outfit allocation")
  shapes[hash(geometry[Mesh.ARRAY_VERTEX])]=true
  check(profile.get_aabb().size.z>.12,"Missing shallow relief")
  if n==4:
   var creased=false
   for normal in geometry[Mesh.ARRAY_NORMAL]:
    if normal.z>.2 and normal.z<.998:creased=true
   check(creased,"Folded card has no bevelled surfaces")
  check(stage.dies.wardrobe.size()==count,"Missing outfit in the procession")
  for body in v.people.values():
   var costume=body.get_node("Puppet")
   check(costume.face.mesh.get_aabb().size.y>.65,"Incomplete resident portrait")
   check(costume.parts[1][1]!=costume.parts[0][1],"Missing reverse cut")
  for animal in v.animals.values():
   check(animal.layers==0 and animal.get_node("Puppet/Coat").mesh!=null,"Livestock missing")
  check(v.animals.chick.get_node("Puppet/Coat").mesh==v.animals.chick2.get_node("Puppet/Coat").mesh,"Duplicated chick")
  v.hero.eyes.mesh=v.hero.lids
  var old_foot=page.feet[0].transform
  v.hero.foot_r.rotation.x=.48
  stage.tick(v,.016)
  check(page.eyes.mesh==closed and old_foot!=page.feet[0].transform,"Blink or walk cycle lost")
  camera.rotation=Vector3(-1.13,PI*.5,0)
  stage.tick(v,.016)
  check(absf(page.global_basis.z.normalized().dot(camera.global_basis.z))>.61,"Edge-on puppet on the map")
  v.hero.rotation.y=-PI*.5
  stage.tick(v,.016)
  check(page.was_back and not page.eyes.visible and page.face.mesh!=profile,"Missing backpack or face on the back")
  var glove=page.arms[1].transform
  for i in 3:stage.tick(v,.016)
  check(glove.is_equal_approx(page.arms[1].transform),"Reflected glove drifts while stationary")
  v.hand.queue_free()
  v.hand=MultiMeshInstance3D.new()
  v.hero.get_child(2).add_child(v.hand)
  stage.tick(v,.016)
  check(v.hand.get_parent()==page.arms[1],"Replacement tool did not follow the animated hand")
  await process_frame
 check(shapes.size()==4,"Four treatments must have four distinct meshes")
 stage.select(v,0)
 check(not v.hero.has_node("Puppet") and v.hero.torso.visible and v.hero.torso.mesh==original,"Restoration changed original actor")
 check(v.hand.get_parent()==v.hero.arm_l,"Tool did not return to the classic socket")
 for animal in v.animals.values():check(animal.layers==5,"Restoration damaged original render layers")
 await process_frame
 print("Poppets: ",count," costumes, ",v.animals.size()," livestock, ",shapes.size()," cuts, ",failures," failures")
 quit(int(failures>0))
