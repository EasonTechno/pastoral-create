extends RefCounted
## Flatten the actual lifted folio and sails onto the square, even on
## battery mode with shadow maps disabled. The paper silhouettes come
## from the mesh vertices, never from a house-sized rectangle.
const TONES=["000000","53668c","0c2437","413479","273755"]
const INK=[0.,.39,.74,.60,.52]
const SPAN=[1.,.89,.77,.88,.72]
var root
var houses={}
var shade
var last=Vector2(200.,200.)
var blade
var style=0
var outlines={}
var last_angle=Vector2.ZERO
var last_key=-1
var sails={}

func mount(v,i):
 if is_instance_valid(root):
  root.hide()
  root.queue_free()
 style=i
 houses.clear()
 if not i:return
 last=Vector2(200.,200.)
 last_key=-1
 root=Node3D.new()
 root.name="Projected eaves"
 v.home.add_child(root)
 shade=ShaderMaterial.new()
 shade.shader=preload("res://assets/cast.gdshader")
 shade.set_shader_parameter("dye",Color(TONES[i]))
 for key in v.houses:
  var node=_mesh()
  var p=v.houses[key].position
  node.position=Vector3(p.x,.028,p.z)
  houses[key]=node
 blade=_mesh()

func _mesh():
 var node=MeshInstance3D.new()
 node.material_override=shade
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 root.add_child(node)
 return node

func _fan(vertices,ring,vertical=false):
 var contour=Geometry2D.convex_hull(ring)
 for j in range(1,contour.size()-2):
  for k in [0,j,j+1]:
   var p=contour[k]
   vertices.append(Vector3(p.x,p.y,0.) if vertical else Vector3(p.x,0.,p.y))

func _vanes(mesh):
 var vertices=PackedVector3Array()
 var count=5 if style==3 else 4
 var sector=TAU/count
 var strips=[]
 for i in count:strips.append(PackedVector2Array())
 for p in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
  var xy=Vector2(p.x,p.y)
  strips[posmod(roundi(xy.angle()/sector),count)].append(xy)
 for ring in strips:_fan(vertices,ring,true)
 return _surface(vertices)

func _surface(vertices):
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertices
 var form=ArrayMesh.new()
 form.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 return form

func _profile(mesh):
 # Reduce the facades to a stack of thin horizontal slices, once per
 # cut. Only the outermost points in each slice can cast a shadow.
 if outlines.has(mesh):return outlines[mesh]
 var slices={}
 for p in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
  var y=roundi(p.y*6.)
  if not slices.has(y):slices[y]=PackedVector2Array()
  slices[y].append(Vector2(p.x,p.z))
 var result=PackedVector3Array()
 for h in slices:
  for a in Geometry2D.convex_hull(slices[h]):
   result.append(Vector3(a.x,h/6.,a.y))
 outlines[mesh]=result
 return result

func _roof(folio,dir):
 var ring=PackedVector2Array()
 var t=folio.transform
 for a in _profile(folio.mesh):
  var p=t*a
  ring.append(Vector2(p.x,p.z)+dir*maxf(p.y,0.))
 var out=PackedVector3Array()
 _fan(out,ring)
 return _surface(out)

func cast(v,pos,energy):
 var book=v.toyhouses
 if not style or not v.home.visible or book.edition!=style:return
 var dir=-Vector2(pos.x,pos.z)*SPAN[style]/pos.y
 var key=style+int(book.season==3)*8
 if key!=last_key or last.distance_squared_to(dir)>.000019 or last_angle.distance_squared_to(book.last_angle)>.00004:
  last=dir
  last_key=key
  last_angle=book.last_angle
  for id in houses:houses[id].mesh=_roof(book.plates[id],dir)
 for id in houses:houses[id].visible=v.houses[id].visible
 shade.set_shader_parameter("density",INK[style]*energy)
 blade.visible=v.rotor.visible
 if not blade.visible:return
 if not sails.has(key):sails[key]=_vanes(book.sail.mesh)
 blade.mesh=sails[key]
 var t=book.sail.global_transform
 var p=t.origin
 var offset=Vector3(dir.x,0.,dir.y)-Vector3.UP
 var right=t.basis.x+offset*t.basis.x.y
 var top=t.basis.y+offset*t.basis.y.y
 if absf(right.cross(top).y)<.025:
  blade.hide()
  return
 blade.transform=Transform3D(Basis(right,top,Vector3.UP),p+offset*p.y+Vector3.UP*.032)
