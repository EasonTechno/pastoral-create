extends RefCounted
## One persistent terrain batch per chunk. Texture coordinates and neighbour
## masks travel with each cell, so changing one bed is a single instance edit.
const W=preload("res://src/world.gd")
const RELIEF=preload("res://assets/ground_relief.gdshader")
const GROUND=preload("res://assets/ground_art.gdshader")
const KINDS={"grass":0,"path":1,"sand":2,"stone":3,"brick":4,"plank":5,"glass":6}
const Signet=preload("res://src/art_signet.gd")
const WATER=7
const DRY=8
const WET=9
const DIR=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
const CACHE_WIDTH=128

var material=ShaderMaterial.new()
var box=BoxMesh.new()
var classic=material
var relief=ShaderMaterial.new()
var craft=preload("res://src/earthworks.gd").new()
var style=0
var side=8
var plates={}
var region=-1
var season=-1
var snow_region=-1
var margins=preload("res://src/art_margin.gd").new()
var coords=PackedVector3Array()
var elevations=PackedInt32Array()

func _init():
 material.shader=GROUND
 relief.shader=RELIEF
 relief.set_shader_parameter("fibre",preload("res://assets/rag.png"))
 relief.set_shader_parameter("oil",preload("res://assets/filbert.png"))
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
 if style!=v.style:
  style=v.style
  material=classic if not style else relief
  box.material=material
  region=-1
  season=-1
 if season!=v.old_season or snow_region!=s.planet:
  season=v.old_season
  snow_region=s.planet
  material.set_shader_parameter("snowpack",float(season==3 and s.planet==0))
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
 # For untouched landing cells only. The main regions lie inside
 # a radius where there are no natural rocks or slopes.
 if not plant and not water and not s.machines.has(key) and not s.props.has(key) and not s.edits.has(key):
  if (s.planet==0 and mode==1 and abs(x)<=1 and z>=-3 and z<=0) or (s.planet!=0 and abs(x)<=3 and abs(z)<=3):
   mode+=10
 var top=-.295 if water else float(h)
 # The wooden deck and the trail both end at world height zero. Recess
 # the bank beneath the deck so their pixels never fight at either end.
 if not water and W.bridge(s,x,z):top=minf(top,-.155)
 var low=h-1 if near else h-3
 var mask=0
 if near or water or mode%10==1:
  for i in 4:
   var xx=x+DIR[i].x
   var zz=z+DIR[i].y
   var level=elevation(s,xx,zz)
   low=mini(low,level)
   if water:
    if level>=0 or s.edits.has(W.key(xx,zz)):mask|=1<<i
   elif level<h or (mode%10==1 and not W.path(s,xx,zz)):mask|=1<<i
 var depth=top-low
 var mm=g.get_meta("ground")
 var id=posmod(x,side)*side+posmod(z,side)
 mm.set_instance_transform(id,Transform3D(Basis.from_scale(Vector3(1.,depth,1.)),Vector3(x,top-depth*.5,z)))
 mm.set_instance_color(id,col)
 var seed=W.rand_at(x,z,42)
 mm.set_instance_custom_data(id,Color(mode/255.,mask/255.,seed,shade))
 if style:
  craft.impress(g,side,id,Vector3(x,top,z),style,mode,mask,seed,shade,near,season==3 and s.planet==0)
 if not v.survey:return
 if g.has_meta("fringe"):g.get_meta("fringe").erase(id)
 if mode==WATER and shade<.5:
  if mask and seed<.57:
   var axis=DIR[0 if mask&1 else 1 if mask&2 else 2 if mask&4 else 3]
   margins.place(g,side,id,x+axis.x*.326,top,z+axis.y*.326,0 if seed<.32 else 1,fposmod(seed*47.,1.),.92+seed*.94)
  elif not mask and seed<.077:
   margins.place(g,side,id,x,top,z,7,seed*12.8,.849+seed*3.74)
  elif s.planet!=2 and seed>.89:
   margins.place(g,side,id,x-.09,top,z,3,seed,.614+seed*.27)
 elif mode in [0,2] and not feature and not shade and not s.edits.has(key) and not s.props.has(key):
  if mode==2 and s.planet==2 and seed<.113:
   var plant_kind=4 if seed<.054 else 5 if seed<.089 else 6
   margins.place(g,side,id,x,top,z,plant_kind,seed*8.78,.83+fposmod(seed*27.41,1.)*.719)
  elif mode==0 and v.old_season!=3 and seed<.052:
   margins.place(g,side,id,x,top,z,2,seed*19.2,.65+seed*6.36)

func light(day,cloud,clock,s):
 margins.light(day,cloud,clock)
 if style:craft.light(day,cloud,clock)
 if region!=int(s.planet):
  region=int(s.planet)
  if not plates.has(region):plates[region]=Signet.engrave(region)
  material.set_shader_parameter("seal",plates[region])
  material.set_shader_parameter("region",float(region))
  material.set_shader_parameter("village",1. if region==0 else 0.)
 var bearing=TAU*(s.hour/24.-.5)
 material.set_shader_parameter("jewel",Vector2(sin(bearing),-cos(bearing)))
 material.set_shader_parameter("evening",smoothstep(14.3,17.5,s.hour)*(1.-smoothstep(18.,19.4,s.hour))*(1.-cloud*.65))
 material.set_shader_parameter("daylight",day)
 material.set_shader_parameter("overcast",cloud)
 material.set_shader_parameter("clock",clock)
