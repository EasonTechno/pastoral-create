extends RefCounted
## The world, moving crops and outlined figures share a three-tone palette.
## Geometry ink is reserved for silhouettes, not every tile in the world.
const PAINT=preload("res://assets/gouache.gdshader")
const INK=preload("res://assets/ink.gdshader")
var plain=ShaderMaterial.new()
var figure=ShaderMaterial.new()
var actors=ShaderMaterial.new()
var objects=ShaderMaterial.new()
var cereal=ShaderMaterial.new()

var architecture_ink

func _init():
 for m in [plain,actors,objects,cereal,figure]:m.shader=PAINT
 cereal.set_shader_parameter("breeze",.9)
 for m in [actors,objects,figure]:
  m.next_pass=ShaderMaterial.new()
  m.next_pass.shader=INK
  m.next_pass.set_shader_parameter("nib",1.36 if m==figure else (1.36 if m==actors else .92))

 figure.next_pass.set_shader_parameter("curved",true)
 figure.set_shader_parameter("porcelain",true)
 architecture_ink=objects.next_pass

func quality(level):
 # Keep character ink at every level. Skip a second geometry pass for
 # background architecture on battery saver.
 objects.next_pass=architecture_ink if level>0 else null

func paint(id):
 if id in ["cow","sheep","cat","chick"] or id.begins_with("hand_") or id.begins_with("body") or "Arm" in id or "Leg" in id:return actors
 if id.right(1).is_valid_int():return cereal
 return objects

func light(day,cloud,t):
 for m in [plain,actors,objects,cereal,figure]:
  m.set_shader_parameter("clock",t)
  m.set_shader_parameter("daylight",day)
  m.set_shader_parameter("dusk",4.*day*(1.-day)*(1.-cloud))
  m.set_shader_parameter("overcast",cloud)
