extends RefCounted
## Illustrated diorama. The simulation and pick volumes always belong to the
## original house anchors. Only their visible scenery changes.
const HOUSES=["cottage","market","mill","tower"]
var edition=0
var classic=[]
var stock={}
var material=ShaderMaterial.new()
var mill_ink=ShaderMaterial.new()
var key_light=Vector3.ZERO
var last_light=Vector3(-1.,-1.,-1.)
var plates={}
var last_angle=Vector2(-10.,0.)
var upgrades=[-1,-1,-1,-1]

func mount(v):
 for id in HOUSES:_classic(v.houses[id])
 _classic(v.rotor)
 _classic(v.bridge)
 for hand in v.clock_hands:_classic(hand)

func _classic(node):
 if node is GeometryInstance3D:
  classic.append([node,node.layers,node.cast_shadow])
  if edition:
   node.layers=0
   node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _collect(node):
 _classic(node)
 for child in node.get_children():_collect(child)

func decorate(v,levels,dt):
 # The fair attaches working scenery on its very first appearance in the
 # valley. Preserve its own visibility, including drive wheels and birds.
 if not v.home.visible:return
 if not is_instance_valid(v.fair._smoke):
  var starts={}
  for obj in [v.home,v.rotor]+v.houses.values():starts[obj]=obj.get_child_count()
  v.fair.update(v,levels,dt)
  for obj in starts:
   for i in range(starts[obj],obj.get_child_count()):
    var child=obj.get_child(i)
    if child not in [v.fair._birds,v.fair._smoke,v.fair._astrarium.egret,v.fair._astrarium.ferry]:_collect(child)
 else:
  var beacon=is_instance_valid(v.fair._beacon)
  v.fair.update(v,levels,dt)
  if not beacon and is_instance_valid(v.fair._beacon):_classic(v.fair._beacon)
 if not edition:return
 if upgrades!=levels:
  upgrades=levels.duplicate()
  _ranks()

func _ranks():
 for id in HOUSES:
  if id in plates:
   var part=plates[id].get_node_or_null("Merit")
   if part:
    var rank=upgrades[HOUSES.find(id)]
    part.visible=rank>0
    if rank>0:part.mesh=levelplates[mini(2,rank-1)]

func select(v,style:int):
 if style==edition:return
 edition=style
 for entry in classic:
  if not is_instance_valid(entry[0]):continue
  entry[0].layers=0 if style else entry[1]
  entry[0].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if style else entry[2]
 for x in plates.values():
  x.hide()
  x.queue_free()
 plates.clear()
 chimes.clear()
 sail=null
 wheel=null
 if is_instance_valid(v.fair._smoke):v.fair._smoke.position=Vector3.ZERO
 last_angle=Vector2(-10.,0.)
 if edition:_install(v)

func _install(v):
 if not material.shader:material.shader=preload("res://assets/toyhouse.gdshader")
 if not mill_ink.shader:mill_ink.shader=material.shader
 mill_ink.set_shader_parameter("under_sails",true)
 for ink in [material,mill_ink]:ink.set_shader_parameter("plate",edition)
 _build(v)
 _ranks()
 _position(v)

const Folios=preload("res://src/toyhouse_folios.gd")
var season=-1
var levelplates=[]
var chimes={}
var flue=Vector3.ZERO
var sail
var wheel

func _part(parent,mesh,at=Vector3.ZERO):
 var node=MeshInstance3D.new()
 node.mesh=mesh
 node.position=at
 node.name="Folio"
 parent.add_child(node)
 return node

func _build(v):
 var snow=v.old_season==3
 var key=edition+int(snow)*8
 if not stock.has(key):
  var builder=Folios.new()
  builder.setup(edition,snow)
  var lib={}
  for id in HOUSES+["sails","wheelwork","bridge"]:
   builder.call(id)
   lib[id]=builder.finish(material)
   if id in ["tower","mill"]:lib[id+"_pivot"]=builder.socket
   if id=="mill":lib.water=builder.wheel
   if id=="cottage":lib.flue=builder.flue
  for i in [true,false]:
   builder.hand(i)
   lib[i]=builder.finish(material)
  lib.ranks=[]
  for i in range(1,4):
   builder.merit(i)
   lib.ranks.append(builder.finish(material))
  stock[key]=lib
 var library=stock[key]
 flue=library.flue
 season=v.old_season
 if plates:
  for id in plates:plates[id].mesh=library[id]
  return
 for id in HOUSES:
  plates[id]=_part(v.houses[id],library[id])
 plates.bridge=_part(v.bridge,library.bridge)
 var c=library.tower_pivot
 chimes.clear()
 for hour in [true,false]:
  chimes[hour]=_part(plates.tower,library[hour],Vector3(c.x,c.y,1.002 if hour else 1.056))
 c=library.mill_pivot
 plates.mill.material_override=mill_ink
 mill_ink.set_shader_parameter("axle",c)
 sail=_part(plates.mill,library.sails,Vector3(c.x,c.y,1.196))
 c=library.water
 wheel=_part(plates.mill,library.wheelwork,Vector3(c.x,c.y,1.157))
 var seats=[Vector3(0,1.889,1.196),Vector3(0,.424,1.253),Vector3(0,2.044,1.043),Vector3(0,2.331,1.087)]
 levelplates=library.ranks
 for i in 4:
  var node=_part(plates[HOUSES[i]],library.ranks[0],seats[i])
  node.name="Merit"

# The back of the carved theatre is never the front: a viewer turning the
# map gets a different glimpse of the sidewalls, not a reversed facade.
const YAW=[0.,-.235,.073,.289,.195]
const TILT=[0.,.382,.452,.291,.442]
const SHEAR=[0.,.161,.071,.263,.203]
const DIRECTION=[-1.,1.,-.722,.517]
func _position(v):
 var eye=v.camera.basis.z
 var azimuth=atan2(eye.x,eye.z)
 var elevation=asin(clampf(eye.y,-1.,1.))
 if last_angle.is_equal_approx(Vector2(azimuth,elevation)):return
 last_angle=Vector2(azimuth,elevation)
 for i in 4:
  var lean=YAW[edition]*DIRECTION[i]+SHEAR[edition]*sin(azimuth+float(i)*.83)
  var pitch=clampf(elevation*TILT[edition],.0,.507)
  var obj=plates[HOUSES[i]]
  obj.basis=Basis(Vector3.UP,azimuth+lean)*Basis(Vector3.RIGHT,-pitch)
  obj.position.y=-[.59,.86,.57,.58][i]*sin(pitch)

func tick(v,_dt):
 if not edition or not v.home.visible:return
 if season!=v.old_season:_build(v)
 _position(v)
 # The smoke was emitted in the original cottage's coordinate system.
 if is_instance_valid(v.fair._smoke):
  var old_flue=Vector3(-1.86,5.217+(.574 if v.fair._levels[0]>=2 else 0.),-.7)
  v.fair._smoke.position=plates.cottage.transform*flue-old_flue
 chimes[true].rotation.z=v.clock_hands[0].rotation.z
 chimes[false].rotation.z=v.clock_hands[1].rotation.z
 sail.rotation.z=v.rotor.rotation.z
 wheel.rotation.z=-.64*v.rotor.rotation.z
 var day=v.game.farm.daylight()
 var cloud={"rain":1.,"snow":.75,"cloud":.4}.get(v.game.farm.weather(),0.)
 var shade=Vector3(day,4.*day*(1.-day)*(1.-cloud),cloud)
 var direction=v.sun.position.normalized()
 if key_light.distance_squared_to(direction)>.000002:
  key_light=direction
  for ink in [material,mill_ink]:ink.set_shader_parameter("key_light",direction)
 var local=plates.mill.basis.inverse()*direction
 var slope=Vector2(local.x,local.y)/maxf(.65,local.z)
 mill_ink.set_shader_parameter("rotation_angle",Vector2.from_angle(v.rotor.rotation.z))
 mill_ink.set_shader_parameter("projection_slope",slope.limit_length(1.26))
 if shade.distance_squared_to(last_light)>.000002:
  last_light=shade
  for ink in [material,mill_ink]:ink.set_shader_parameter("weather",shade)
 var t=0. if "settings" in v.game and v.game.settings.get("reduced",false) else v.time
 for ink in [material,mill_ink]:ink.set_shader_parameter("clock",t)

# Movable silhouettes no longer fit the original rectangular roof hit boxes.
# Reject rays outside each local bounding box, then test actual front faces.
# The immutable vertex arrays are also used while the sails are spinning.
var touch_faces={}
func pick_surface(v,origin:Vector3,ray:Vector3):
 var nearest=INF
 var target=""
 if not edition or not v.home.visible:return {}
 for id in HOUSES:
  if not v.houses[id].visible:continue
  var house=v.houses[id]
  if not v.survey and Vector2(v.s.player.x-house.position.x,v.s.player.z-house.position.z).length()>16.:continue
  for part in ([plates[id],sail,wheel] if id=="mill" else [plates[id]]):
   var tr=part.global_transform.affine_inverse()
   var o=tr*origin
   var d=tr.basis*ray
   var mesh=part.mesh
   var entered=mesh.get_aabb().intersects_ray(o,d)
   if entered==null or (entered-o).dot(d)>nearest:continue
   if not touch_faces.has(mesh):touch_faces[mesh]=mesh.get_faces()
   var vertices:PackedVector3Array=touch_faces[mesh]
   for k in range(0,vertices.size(),3):
    var hit=Geometry3D.ray_intersects_triangle(o,d,vertices[k],vertices[k+1],vertices[k+2])
    if hit==null:continue
    var dist=(hit-o).dot(d)
    if dist<nearest:
     nearest=dist
     target=id
 if not target:return {}
 return {"depth":nearest,"id":target}
