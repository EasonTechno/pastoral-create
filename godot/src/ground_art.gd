extends RefCounted
## One persistent terrain batch per chunk. Texture coordinates and neighbour
## masks travel with each cell, so changing one bed is a single instance edit.
const W=preload("res://src/world.gd")
const GROUND=preload("res://assets/ground_art.gdshader")
const KINDS={"grass":0,"path":1,"sand":2,"stone":3,"brick":4,"plank":5,"glass":6}
const WATER=7
const DRY=8
const WET=9
const DIR=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
const CACHE_WIDTH=128

var material=ShaderMaterial.new()
var box=BoxMesh.new()
var side=8
var coords=PackedVector3Array()
var elevations=PackedInt32Array()

func _init():
 material.shader=GROUND
 box.material=material
 coords.resize(CACHE_WIDTH*CACHE_WIDTH)
 elevations.resize(CACHE_WIDTH*CACHE_WIDTH)

# Only the procedural heights are immutable. Always read edits directly so
# cutting through a riverbank updates foam on either side of a chunk seam.
# The ring is deliberately bounded at 256 KiB, even on a million-tile map.
func elevation(s:Dictionary,x:int,z:int)->int:
 if not s.edits.is_empty():
  var edit=s.edits.get(W.key(x,z))
  if edit:return int(edit.h)
 var slot=(x & (CACHE_WIDTH-1))*CACHE_WIDTH+(z & (CACHE_WIDTH-1))
 var tag=Vector3(x,z,1+int(s.planet))
 if coords[slot]!=tag:
  coords[slot]=tag
  elevations[slot]=W.base(s,x,z)
 return elevations[slot]

func prepare(g,width,near):
 side=width
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_colors=true
 mm.use_custom_data=true
 mm.mesh=box
 mm.instance_count=width*width
 var sheet=MultiMeshInstance3D.new()
 sheet.name="Ground"
 sheet.multimesh=mm
 if not near:sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 g.add_child(sheet)
 g.set_meta("ground",mm)

func paint(v,g,x:int,z:int,h:int,type:String,col:Color,water:bool,near:bool,feature:=""):
 var s=v.s
 var mode=int(KINDS.get(type,3))
 var key=W.key(x,z)
 var plant=s.plots.get(key)
 var shade=0.
 if water:
  mode=WATER
  col=v.pond
  shade=float(W.bridge(s,x,z))
 elif plant:
  mode=WET if plant.wet>0 else DRY
  shade=0. if not plant.id else .28+plant.growth*.57
 elif feature!="":
  if feature in W.TREES:shade=1.
  elif feature=="rail" or feature=="post":shade=.39
  else:shade=.69
 elif s.machines.has(key):shade=1.
 var top=-.295 if water else float(h)
 # The wooden deck and the trail both end at world height zero. Recess
 # the bank beneath the deck so their pixels never fight at either end.
 if not water and W.bridge(s,x,z):top=minf(top,-.155)
 var low=h-1 if near else h-3
 var mask=0
 if near or water or mode==1:
  for i in 4:
   var xx=x+DIR[i].x
   var zz=z+DIR[i].y
   var level=elevation(s,xx,zz)
   low=mini(low,level)
   if water:
    if level>=0 or s.edits.has(W.key(xx,zz)):mask|=1<<i
   elif level<h or (mode==1 and not W.path(s,xx,zz)):mask|=1<<i
 var depth=top-low
 var mm=g.get_meta("ground")
 var id=posmod(x,side)*side+posmod(z,side)
 mm.set_instance_transform(id,Transform3D(Basis.from_scale(Vector3(1.,depth,1.)),Vector3(x,top-depth*.5,z)))
 mm.set_instance_color(id,col)
 mm.set_instance_custom_data(id,Color(mode/255.,mask/255.,W.rand_at(x,z,42),shade))

func light(day,cloud,clock,s):
 material.set_shader_parameter("village",1. if s.planet==0 else 0.)
 material.set_shader_parameter("evening",smoothstep(14.3,17.5,s.hour)*(1.-smoothstep(18.,19.4,s.hour))*(1.-cloud*.65))
 material.set_shader_parameter("daylight",day)
 material.set_shader_parameter("overcast",cloud)
 material.set_shader_parameter("clock",clock)
