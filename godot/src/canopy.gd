extends RefCounted
## The theatre works in world units. Foliage is cut into physically
## articulated planes. A whole tree or crop still takes one draw call.
const Theatre=preload("res://assets/canopy_theatre.gdshader")
const Trees=preload("res://src/world.gd").TREES
const Herbarium=preload("res://src/garden_art.gd")
const Library=Herbarium.Catalog
const Grain=["wheat","rice","pumpkin","potato","carrot","beet","berry","tomato","grape","corn","melon","cotton"]
const WIDTH=[0.,3.94,3.86,3.76,3.64]
const HEIGHT=[0.,4.43,4.18,4.74,4.21]
const LEAN=[0.,.086,-.048,.153,0.]
const SPACING=[0.,.121,.166,.129,.201]
const Ink=preload("res://assets/canopy_cast.gdshader")
const Woodcut=preload("res://src/woodcut.gd")
const INKS=["","35446a","1c3156","1c2368","462441"]
var paper=PlaneMesh.new()
var wash=ShaderMaterial.new()
var meshes={}
var materials={}
var last=-1
var sun=1.
var haze=0.
var seconds=0.
var season=0
var direction=Vector2.ZERO

func _setup(v):
 if last==v.style:return
 # Only today's pair of atlases stays resident on a phone.
 last=v.style
 materials.clear()
 meshes.clear()
 season=v.old_season

func light(v,day,clouds,clock):
 _setup(v)
 sun=day
 haze=clouds
 seconds=clock
 season=v.old_season
 var pos=v.sun.position
 direction=Vector2(pos.x,pos.z).normalized()
 if paper.material:_shadow_key(v)
 for m in materials.values():_update(m)

func _update(m):
 m.set_shader_parameter("daylight",sun)
 m.set_shader_parameter("cloud",haze)
 m.set_shader_parameter("clock",seconds)
 m.set_shader_parameter("season",season)
 m.set_shader_parameter("key",direction)

func _paint(kind,atlas=null):
 if not materials.has(kind):
  var mat=ShaderMaterial.new()
  mat.shader=Theatre
  if not atlas:
   var path="res://assets/canopy%d.png" if kind=="tree" else "res://assets/canopy_field%d.png"
   atlas=load(path%last)
  mat.set_shader_parameter("drawings",atlas)
  mat.set_shader_parameter("bough",kind=="tree")
  mat.set_shader_parameter("plate",last)
  _update(mat)
  materials[kind]=mat
 return materials[kind]

func _depth(s,band,y,tree):
 # A house fold ridge, a Japanese ripple, a curled brush or a
 # yielding broad arc. Respect the lower layer's edge at every point.
 var bend=0.
 var t=absf(s)
 if last==4:bend=.99-1.8*t
 elif last==2:bend=.71*(1.-t*t)+.17*s
 elif last==3:bend=.56*cos(s*2.71-.73*y)+.31*sin(y*7.+band*.61)
 else:bend=.61*(1.-s*s)+.27*s
 var start=smoothstep(.0,.38,y)
 return (band*SPACING[last]+.114*bend)*start*(1. if tree else .36)

func _leaves(material,index:int,tree:bool,study=false,post=-1):
 var verts=PackedVector3Array()
 var uv=PackedVector2Array()
 var joints=PackedVector2Array()
 var normals=PackedColorArray()
 var order=PackedInt32Array()
 var layers=3 if tree else 2
 if study and material.get_shader_parameter("drawings").get_height()==128:layers=1
 var count=6 if tree else 4
 var rows=5 if tree else 3
 var width=WIDTH[last] if tree else 1.142
 var height=HEIGHT[last] if tree else (1.24 if index in [0,1] else 1.063)
 var species=1. if index in [2,3] else index*.105
 for band in layers:
  var strength=float(band)/maxi(1,layers-1)
  var bottom=0. if band==0 else (.10 if not tree else .113)
  var top=1.
  var offset=Vector2(index%8,band if tree else band+floori(index/8.)*2)
  var scale=Vector2(8,3 if tree else 8)
  for j in range(count):
   var a=float(j)/count
   var b=float(j+1)/count
   var angle=clampf((_depth(a*2.-1.,band,.8,tree)-_depth(b*2.-1.,band,.8,tree))*count*1.69,-1.,1.)
   var face=Color(.5+.5*angle,0.,0.)
   for r in range(rows+1):
    var y=lerpf(bottom,top,float(r)/rows)
    var start=verts.size()
    for x in [a,b]:
     var dx=x*2.-1.
     var crease=_depth(dx,band,y,tree)
     var drift=LEAN[last]*y*(.36 if not tree else 1.)
     var w=width
     if last==2:w*=1.+.073*y
     elif last==1:w*=1.-.048*y
     elif last==3:drift+=sin(5.*y)*.073*(1. if tree else .37)
     if tree and index in [2,3] and last==3:w*=.86
     var g=y-(.07 if tree else .166)
     verts.append(Vector3(dx*w*.5+drift,g*height,crease))
     var st=Vector2(x,1.-y)
     uv.append((offset+st)/scale if not study else Vector2(x,(st.y+band)/layers))
     joints.append(Vector2(strength,species))
     normals.append(face)
    if r:order.append_array([start-2,start,start+1,start-2,start+1,start-1])
 if post>=0:_chimes([verts,normals,uv,joints,order],post)
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=verts
 data[Mesh.ARRAY_COLOR]=normals
 data[Mesh.ARRAY_TEX_UV]=uv
 data[Mesh.ARRAY_TEX_UV2]=joints
 data[Mesh.ARRAY_INDEX]=order
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 mesh.surface_set_material(0,material)
 return mesh

func _stand(g,sheet,p,size,t,tree):
 var o=MeshInstance3D.new()
 o.mesh=sheet
 o.position=p
 o.scale=Vector3.ONE*size
 o.rotation.y=t*TAU
 o.extra_cull_margin=3.6 if tree else .85
 o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if tree:o.set_meta("tree",true)
 g.add_child(o)
 return o

func tree(v,g,f,x,h,z,t)->bool:
 if not v.style:return false
 var index=Trees.find(f)
 if index<0:return false
 _setup(v)
 var cut=2*index+int(fposmod(t*43.79,1.)>.5)
 var post=int(t*3.)%3 if v.s.planet==1 and f=="pink" else -1
 var key="t%d/%d"%[cut,post]
 if not meshes.has(key):meshes[key]=_leaves(_paint("tree"),cut,true,false,post)
 var size=.73+.369*t if v.survey else .906+.188*t
 if v.survey and v.s.planet==0:
  if abs(x)<10 and z>=0 and z<=5:size*=.614
  elif abs(x)<10 and abs(z)<10:size*=.795
 var shape=_stand(g,meshes[key],Vector3(x,h,z),size,t,true)
 _cast(v,g,shape,cut,x,h,z,size)
 return true

func plant(v,g,bed,p,t)->bool:
 if not v.style:return false
 _setup(v)
 var index=Grain.find(bed.id)
 var line=int(bed.get("cultivar",-1))
 var stage=clampi(floori(bed.growth*3.),0,3)
 # Keep seed strain markings and each rare species' original botanical
 # reference. Their silhouettes still get this edition's folded profile.
 var kind=index if index>=0 else _family(bed.id)
 var bespoke=kind<0 or ((index<0 or line>=0) and stage==3)
 if stage<3 and not bespoke:
  # Cotyledons, full leaves and species-specific flowers. Keep cultivar
  # flags while the seedlings are too young to bear their own markings.
  var family=[0,0,2,1,1,1,3,3,3,0,2,3][kind]
  if stage==2:index=20+kind
  else:index=12+4*stage+family
  if line>=0:v.sheaves.crest(v,g,p,line)
 var key=("v"+bed.id+"/"+str(line)) if bespoke else ("c%d"%index)
 if not meshes.has(key):
  if bespoke:
   var sprite=_study(v,bed.id,line)
   if not sprite:return false
   meshes[key]=_leaves(_paint(key,sprite),index,false,true)
  else:meshes[key]=_leaves(_paint("field"),index,false)
 var size=.952+.108*t
 if stage==0:size*=.676
 elif stage==1:size*=.809
 elif stage==2 and kind<0:size*=.879
 _stand(g,meshes[key],p,size,t,false)
 return true


# A single draw per chunk for the ink impressions of all its trees.
func _shadow_key(v):
 var key=Vector2(v.sun.position.x,v.sun.position.z)
 var hour=clampf((v.s.hour-12.)/7.,-1.,1.)
 var length=[0.,2.14,2.31,2.18,1.88][last]+hour*hour*.18*sun
 var tone=Color(INKS[last]).lerp(Color("14244b"),.62*(1.-sun))
 tone.a=[0.,.451,.539,.568,.557][last]*(.51+.49*sun)*(1.-.51*haze)
 wash.set_shader_parameter("axis",-key.normalized())
 wash.set_shader_parameter("reach",length)
 wash.set_shader_parameter("span",[0.,2.93,2.81,2.63,2.91][last])
 wash.set_shader_parameter("pigment",tone)
 wash.set_shader_parameter("clock",seconds)
 wash.set_shader_parameter("row",float(last-1))

func _cast(v,g,shape,cut,x,y,z,size):
 if not g.has_node("Ground"):return
 if not paper.material:
  var image=load("res://assets/canopy_cast.png")
  if not image:return
  wash.shader=Ink
  wash.set_shader_parameter("silhouettes",image)
  paper.size=Vector2(5.,5.)
  paper.center_offset=Vector3(0.,.012,0.)
  paper.material=wash
  _shadow_key(v)
  v.game.farm.dirty.connect(_terrain_edit.bind(v))
 if not g.has_meta("canopy_shadows"):
  g.set_meta("canopy_shadows",Woodcut.ShadeBatch.new(g,v.fields.side,paper))
 var mask=0
 for i in 24:
  var cell=i if i<12 else i+1
  if v.fields.elevation(v.s,x+cell%5-2,z+cell/5-2)==y:mask|=1<<i
 var tag=cut*32+clampi(roundi((size-.41)/.73*31.),0,31)
 var bits=Color((mask&255)/255.,((mask>>8)&255)/255.,(mask>>16)/255.,tag/255.)
 g.get_meta("canopy_shadows").add(shape,bits)

# Recompute just the affected support bit even across chunk borders.
func _terrain_edit(k,v):
 if not v.style or k=="*":return
 var pair=k.split(",")
 var x=int(pair[0])
 var z=int(pair[1])
 var side=float(v.fields.side)
 var h=v.fields.elevation(v.s,x,z)
 for i in range(floori((x-2)/side),floori((x+2)/side)+1):
  for j in range(floori((z-2)/side),floori((z+2)/side)+1):
   var g=v.chunks.get(Vector2i(i,j))
   if not g or not g.has_meta("canopy_shadows"):continue
   var mm=g.get_meta("canopy_shadows").mesh
   for slot in mm.visible_instance_count:
    var origin=mm.get_instance_transform(slot).origin
    var dx=x-roundi(origin.x)
    var dz=z-roundi(origin.z)
    if abs(dx)>2 or abs(dz)>2 or (dx==0 and dz==0):continue
    var tag=mm.get_instance_custom_data(slot)
    var address=12+dx+5*dz
    if address>12:address-=1
    var channel=address/8
    var value=roundi(tag[channel]*255.)
    var bit=1<<(address%8)
    if bool(value&bit)==(origin.y==h):continue
    tag[channel]=float(value^bit)/255.
    mm.set_instance_custom_data(slot,tag)

# The airmail island keeps its signature glass lanterns, post boxes and
# bells. Inlays are actual suspended polygons in the same draw call.
func _chimes(arrays,shape):
 var verts=arrays[0]
 var color=arrays[1]
 var uv=arrays[2]
 var joints=arrays[3]
 var indices=arrays[4]
 var outline=["","483551","112139","2b2159","602740"][last]
 for side in [-1,1]:
  var kind=[0,1,0][shape] if side<0 else [1,2,0][shape]
  var center=Vector2(side*(.832+.049*shape),.704+side*.131-.056*shape)
  var size=[0.,.207,.219,.229,.242][last]
  var shapes=[
   [outline,[-.101,4.62,.101,4.62,.077,.68,-.077,.68]],
   ["fcaf37",[-.036,4.45,.036,4.45,.036,.77,-.036,.77]]]
  if kind==2:
   shapes+=[
    [outline,[-1.22,.25,0,1.36,1.22,.25,1.22,-.91,-1.22,-.91]],
    ["da493c",[-1.,.112,0,1.08,1.,.112,1.,-.76,-1.,-.76]],
    ["fff1b4",[-.77,.15,.77,.15,.77,-.62,-.77,-.62]],
    ["cd672c",[-.77,.15,.77,.15,0,-.493]],
    ["fff8cb",[-.63,.15,.63,.15,0,-.301]]]
  elif kind==1:
   shapes+=[
    [outline,[-1.12,-.74,-.63,.66,0,1.,.63,.66,1.12,-.74,.32,-.74,0,-1.11,-.32,-.74]],
    ["df7734",[-.88,-.6,-.54,.52,0,.82,.54,.52,.88,-.6]],
    ["ffe579",[-.77,-.49,-.48,.48,0,.76,.26,.45,.086,-.44]],
    ["fff4bd",[-1.,-.5,1.,-.5,1.,-.64,-1.,-.64]]]
  else:
   shapes+=[
    ["d62943",[-.23,-.61,.21,-.61,.48,-1.68,-.1,-1.49]],
    [outline,[-1.,.45,-.5,1.,.5,1.,1.,.45,.84,-.85,-.84,-.85]],
    ["fa712b",[-.79,.39,-.39,.82,.39,.82,.79,.39,.69,-.68,-.69,-.68]],
    ["ffc333",[-.67,.36,.67,.36,.52,-.48,-.52,-.48]],
    ["fffba3",[-.61,-.02,0,.65,.61,-.02,0,-.64]]]
  for i in shapes.size():
   var points=shapes[i][1]
   var pigment=Color(shapes[i][0]).srgb_to_linear()
   var k=verts.size()
   for j in points.size()/2:
    var p=center+size*Vector2(points[j*2],points[j*2+1])
    verts.append(Vector3(p.x,p.y,.18+i*.013-abs(p.x-center.x)*.122))
    uv.append(Vector2.ZERO)
    joints.append(Vector2(.82,-2.))
    color.append(pigment)
    if j>1:indices.append_array([k,k+j-1,k+j])

# Use the botanical family in the seed library for the outline of
# uncommon young crops. Fungal caps grow from small fruiting bodies.
func _family(id):
 var kind=Library.ART.get(id,[""])[0]
 if kind in ["awn","panicle","foxtail","reed"] or id=="buckwheat":return 0
 if kind in ["cap","enoki","fan"]:return -1
 if kind in ["bulb","tuber","ginger","garlic","root","lotus"] or id=="radish":return 3
 if kind in ["long","gourd","lash"] or id in ["bittermelon","cucumber","loofah"]:return 10
 if kind in ["leaf","salad","rosette","floret","stalk","spear"] or id=="kale":return 5
 if kind in ["bean","nut","pod","thorn","globe"] or id in ["soy","pea"]:return 11
 return 6

func _study(v,id,line):
 if not Library.ART.has(id):return v.sheaves.icon(id,line)
 # Separate foliage from the catalogue's fruit. Leave cultivar insignia
 # with the fruit so even a tiny rear fold cannot cover it.
 var spec=Library.ART[id]
 var rear=Herbarium._green(spec[0],spec[1])
 var fruit=Herbarium.art(id).trim_prefix(rear)
 if not fruit:return v.sheaves.icon(id,line)
 if line>=0:fruit=Herbarium.cultivar(fruit,id,line)
 var head='<svg xmlns="http://www.w3.org/2000/svg" width="128" height="256" viewBox="0 0 128 256"><g stroke-linecap="round" stroke-linejoin="round">'
 var group='<g transform="translate(0 128)">'
 var image=Image.new()
 if image.load_svg_from_string(head+rear+group+fruit+"</g></g></svg>")!=OK:return null
 image.fix_alpha_edges()
 image.generate_mipmaps()
 return ImageTexture.create_from_image(image)
