extends RefCounted
## The ports and driven parts stay on the mechanical grid. Each static
## component is re-cut with the sector's die. All parts of a machine
## share one MultiMesh, including extra rims, seams and punched tabs.
const MACHINES=["miner","furnace","solar","generator","assembler","smelter","sprinkler","harvester",
 "deepMiner","foundry","compressor","battery","reactor","refinery","belt","cable","fastBelt",
 "chest","ironBox","boiler"]
const UTILITY=["lamp","sign","fence"]
var dies={}
var copies={}
var posts=[]
var vertices=PackedVector3Array()
var normals=PackedVector3Array()

func applies(id):
 return id in MACHINES or id in UTILITY or id.begins_with("hand_")

func select(v):
 for node in posts:
  node.multimesh=press(v,"lamp") if v.style else v.shared.lamp

func _triangle(a:Vector3,b:Vector3,c:Vector3):
 var n=(c-a).cross(b-a).normalized()
 for k in [a,b,c]:
  vertices.append(k)
  normals.append(n)

func _die(i):
 if dies.has(i):return dies[i]
 # A cross section across the tool. Watercolour is a rounded nib, the
 # block print has an asymmetric shoulder, the oil cut an impasto ridge.
 var rim=[]
 var crown=Vector3(.012,.5,-.023)
 match i:
  1:
   for k in 12:
    var p=Vector2.from_angle((k+.5)*TAU/12.)
    rim.append(Vector2(signf(p.x)*sqrt(absf(p.x)),signf(p.y)*sqrt(absf(p.y)))*.509)
   crown.y=.556
  2:
   rim=[Vector2(-.5,-.5),Vector2(.35,-.5),Vector2(.5,-.31),Vector2(.5,.5),Vector2(-.46,.5),Vector2(-.5,.43)]
  3:
   rim=[Vector2(-.42,-.44),Vector2(-.16,-.54),Vector2(.47,-.45),Vector2(.49,.18),Vector2(.36,.48),Vector2(-.31,.53),Vector2(-.52,.36)]
   crown=Vector3(.21,.624,-.125)
  4:
   rim=[Vector2(-.5,-.42),Vector2(-.42,-.5),Vector2(.42,-.5),Vector2(.5,-.42),Vector2(.5,.42),Vector2(.42,.5),Vector2(-.42,.5),Vector2(-.5,.42)]
   crown=Vector3(-.18,.555,0.)
 var band=[0.,.092,.01,.162,.072][i]
 var base=Vector3(0,-.5,0)
 for k in rim.size():
  var a=Vector3(rim[k].x,-.5,rim[k].y)
  var b=Vector3(rim[(k+1)%rim.size()].x,-.5,rim[(k+1)%rim.size()].y)
  var x=a+Vector3.UP*(1.-band)
  var y=b+Vector3.UP*(1.-band)
  var u=x*(1.-band)+Vector3.UP*(.5-x.y*(1.-band))
  var t=y*(1.-band)+Vector3.UP*(.5-y.y*(1.-band))
  _triangle(base,b,a)
  _triangle(a,b,x)
  _triangle(x,b,y)
  _triangle(x,y,u)
  _triangle(u,y,t)
  _triangle(crown,u,t)
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertices
 arrays[Mesh.ARRAY_NORMAL]=normals
 var shape=ArrayMesh.new()
 shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 vertices.clear()
 normals.clear()
 dies[i]=shape
 return shape

func press(v,id):
 var i=v.style
 var key=str(i)+"/"+id
 if copies.has(key):return copies[key]
 var parts=[]
 var linked=id in ["cable","belt","fastBelt","fence","lamp"]
 # A shear in local object space keeps the industrial direction visible
 # through rotation, while flattening the back of each cabinet.
 var cut=Basis(Vector3.RIGHT,Vector3([0.,-.055,.057,.102,-.062][i],1.,0.),Vector3(0.,0.,[1.,.83,.68,.92,.78][i]))
 if linked:cut=Basis.IDENTITY
 for item in v.shapes[id]:
  var t=Transform3D(cut*item[0].basis,cut*item[0].origin)
  var size=t.basis.get_scale().abs()
  var dye=item[1]
  parts.append([t,dye])
  if minf(size.x,size.z)<.29 or size.y<.19 or linked:continue
  # Emboss a foil lip on substantial cases only. Fine rods, working
  # tools and ports are left free to line up with their moving mates.
  var gold=Color(["ffffff","f8ce84","ffd386","ffba41","f7d6a5"][i])
  var edge=t.translated_local(Vector3(0,.364,0.)).scaled_local(Vector3(1.052,.074,1.052))
  parts.append([edge,gold])
  match i:
   2:
    for j in 3:
     var rib=t.translated_local(Vector3(-.27+j*.15,-.152,.507)).scaled_local(Vector3(.071,.4,.04))
     parts.append([rib,Color("153641")])
   4:
    var lip=t.translated_local(Vector3(0,-.34,0.)).scaled_local(Vector3(1.018,.067,1.018))
    parts.append([lip,dye.darkened(.37)])
    var seal=t.translated_local(Vector3(0.,.046,.51)).rotated_local(Vector3.BACK,PI*.25)
    parts.append([seal.scaled_local(Vector3(.19,.19,.065)),gold])
 var mesh=MultiMesh.new()
 mesh.transform_format=MultiMesh.TRANSFORM_3D
 mesh.use_colors=true
 mesh.mesh=_die(i)
 mesh.instance_count=parts.size()
 for j in parts.size():
  mesh.set_instance_transform(j,parts[j][0])
  mesh.set_instance_color(j,parts[j][1])
 copies[key]=mesh
 return mesh
