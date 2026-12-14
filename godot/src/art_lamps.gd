extends RefCounted
## A single local additive pass for glass lamps on the village streets.
## It shares the existing light positions and never requests a scene copy.
const GLOW=preload("res://assets/art_lamps.gdshader")
var plate:MultiMeshInstance3D
var paint=ShaderMaterial.new()

func prepare(parent,lights):
 paint.shader=GLOW
 var quad=QuadMesh.new()
 quad.material=paint
 var mesh=MultiMesh.new()
 mesh.transform_format=MultiMesh.TRANSFORM_3D
 mesh.use_custom_data=true
 mesh.mesh=quad
 mesh.instance_count=lights.size()
 for i in lights.size():
  var pos:Vector3=lights[i].position
  var post=pos.y==2.
  var gate=post and pos.x==-2. and pos.z==5.
  if post:pos.y-=.784
  mesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,pos))
  mesh.set_instance_custom_data(i,Color(fposmod(i*.618,1.),float(post),float(gate),1.))
 plate=MultiMeshInstance3D.new()
 plate.multimesh=mesh
 plate.extra_cull_margin=1.8
 plate.name="LampGlass"
 plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 plate.visible=false
 parent.add_child(plate)

func light(night,clock,gate,centre):
 plate.visible=night>.045 and absf(centre.x)<41. and absf(centre.z)<50.
 if not plate.visible:return
 paint.set_shader_parameter("clock",clock)
 paint.set_shader_parameter("gate",gate)
 paint.set_shader_parameter("night",smoothstep(.045,.974,night))
