extends RefCounted
## Physical pencil curls, gouges, paint ridges and folded cardstock.
## Each reusable die is a triangle surface. Only populated dies get a
## batch and an entire 8x8 chunk of e.g. furrows is one submission.
const DIE=preload("res://assets/earthworks.gdshader")
const SHOULDER=1
const RIDGES=2
const FOAM=3
const RIPPLE=4
const BLADES=5
const ANGLES=[-PI*.5,PI*.5,PI,0.]
# Left and right end of a +Z bevel after its four possible rotations.
# A continuous bank must not be bevelled away at every tile boundary.
const JOINS=[Vector2i(4,8),Vector2i(8,4),Vector2i(2,1),Vector2i(1,2)]
var meshes={}
var pigment=ShaderMaterial.new()
var points=PackedVector3Array()
var normals=PackedVector3Array()
var tints=PackedColorArray()
var vertex_uv=PackedVector2Array()

func _init():
 pigment.shader=DIE
 pigment.set_shader_parameter("fibre",preload("res://assets/rag.png"))
 pigment.set_shader_parameter("oil",preload("res://assets/filbert.png"))

func light(day,cloud,clock):
 pigment.set_shader_parameter("daylight",day)
 pigment.set_shader_parameter("overcast",cloud)
 pigment.set_shader_parameter("clock",clock)

class Batch:
 var mm=MultiMesh.new()
 var ids=[]
 var slots={}
 func _init(g,max_count,die):
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_custom_data=true
  # The compatibility renderer multiplies vertex colours by the instance
  # colour even when use_custom_data alone is set. Keep it explicitly white.
  mm.use_colors=true
  mm.mesh=die
  mm.instance_count=max_count
  mm.visible_instance_count=0
  var node=MultiMeshInstance3D.new()
  node.name="Emboss"
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.multimesh=mm
  node.extra_cull_margin=.34
  g.get_node("Ground").add_child(node)
 func impress(key,xform,tags):
  var slot=ids.size()
  slots[key]=slot
  ids.append(key)
  mm.set_instance_transform(slot,xform)
  mm.set_instance_color(slot,Color.WHITE)
  mm.set_instance_custom_data(slot,tags)
  mm.visible_instance_count=ids.size()
 func release(key):
  var slot=slots[key]
  var last=ids.pop_back()
  slots.erase(key)
  if key!=last:
   slots[last]=slot
   ids[slot]=last
   mm.set_instance_transform(slot,mm.get_instance_transform(ids.size()))
   mm.set_instance_custom_data(slot,mm.get_instance_custom_data(ids.size()))
  mm.visible_instance_count=ids.size()

class Plate:
 var sheets={}
 var keys={}
 func clear(id):
  if not keys.has(id):return
  for entry in keys[id]:sheets[entry.x].release(entry.y)
  keys.erase(id)

func _sheet(g,side,plate,style,kind):
 if not plate.sheets.has(kind):
  var index=style*10+kind
  if not meshes.has(index):meshes[index]=_cut(style,kind)
  var cap=side*side*(4 if kind==SHOULDER or kind==FOAM else 1)
  plate.sheets[kind]=Batch.new(g,cap,meshes[index])
 return plate.sheets[kind]

func impress(g,side,id,p,style,mode,mask,seed,shade,near,frost):
 if g.has_meta("reliefs"):g.get_meta("reliefs").clear(id)
 if not near and mode!=7:return
 var kind=0
 match mode:
  1:
   if mask and p.y>=0.:kind=SHOULDER
  8,9:kind=RIDGES
  7:
   if shade<.5:
    if mask:kind=FOAM
    elif style==4 or (seed>.17 and seed<.79):kind=RIPPLE
  0:
   if shade==0. and seed>.693 and not frost:kind=BLADES
 if not kind:return
 if not g.has_meta("reliefs"):g.set_meta("reliefs",Plate.new())
 var plate=g.get_meta("reliefs")
 var edge=kind==SHOULDER or kind==FOAM
 var sheet=_sheet(g,side,plate,style,kind)
 var tags=Color(seed,float(mode==9),kind/10.,shade)
 plate.keys[id]=[]
 if edge:
  for i in 4:
   if not (mask & (1<<i)):continue
   var key=id*4+i
   var turn=JOINS[i]
   tags.a=(float((mask&turn.x)!=0)+2.*float((mask&turn.y)!=0))/3.
   var basis=Basis(Vector3.UP,ANGLES[i])
   sheet.impress(key,Transform3D(basis,p),tags)
   plate.keys[id].append(Vector2i(kind,key))
 else:
  var basis=Basis.IDENTITY
  if kind==RIPPLE and style!=4:
   basis=Basis(Vector3.UP,.28*sin(49.*seed))*lerpf(.76,1.,seed)
   p.z+=.22*cos(58.*seed)
  elif kind==BLADES:
   basis=Basis(Vector3.UP,seed*23.)*(.74+.257*sin(57.*seed))
   p.x+=.135*cos(36.*seed)
   p.z+=.103*sin(68.*seed)
  sheet.impress(id,Transform3D(basis,p),tags)
  plate.keys[id].append(Vector2i(kind,id))
 if style==4 and kind==FOAM:
  # Carry each folded waterline to the bank. A narrower strip rises
  # inside the bank terraces, sharing its opposite edge across chunks.
  var waterline=_sheet(g,side,plate,style,RIPPLE)
  var edges=float(mask&3)/3.
  waterline.impress(id,Transform3D(Basis.IDENTITY,p),Color(seed,edges,.4,0.))
  plate.keys[id].append(Vector2i(RIPPLE,id))

func _cut(style,kind):
 points.clear()
 normals.clear()
 tints.clear()
 vertex_uv.clear()
 match kind:
  RIDGES:_plough(style)
  SHOULDER:_edge(style,false)
  FOAM:_edge(style,true)
  RIPPLE:_wave(style)
  BLADES:_frond(style)
 var mesh=ArrayMesh.new()
 var surface=[]
 surface.resize(Mesh.ARRAY_MAX)
 surface[Mesh.ARRAY_VERTEX]=points
 surface[Mesh.ARRAY_NORMAL]=normals
 surface[Mesh.ARRAY_COLOR]=tints
 surface[Mesh.ARRAY_TEX_UV]=vertex_uv
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
 mesh.surface_set_material(0,pigment)
 return mesh

func _tri(a,b,c,tone,fade):
 var n=(c-a).cross(b-a)
 if n.length_squared()<.0000000001:return
 n=n.normalized()
 if n.y<0:n=-n
 for v in [a,b,c]:
  points.append(v)
  normals.append(n)
  tints.append(tone)
  vertex_uv.append(Vector2(fade,0.))

func _strip(a,b,c,d,tone,fade=0.):
 _tri(a,b,c,tone,fade)
 _tri(c,d,a,tone,fade)

# A filbert mark with a pointed or oblique end. Raise the central spine,
# fold back both sides and pick up only one narrow edge with the light.
func _dab(at,tip,w,h,c1,c2,tilt=0.,fade=0.):
 var across=Vector3(tip.z-at.z,0.,at.x-tip.x).normalized()
 var crease=at.lerp(tip,.52)+across*tilt+Vector3.UP*h
 var a=at.lerp(tip,.38)+across*(tilt+w)
 var b=at.lerp(tip,.62)+across*(tilt-w*.91)
 _tri(at,a,crease,c1,fade)
 _tri(a,tip,crease,c1,fade)
 _tri(tip,b,crease,c2,fade)
 _tri(b,at,crease,c2,fade)

func _plough(style):
 # Width and height profiles are strictly inside the digging cursor.
 # The crest stays below a seedling, preserving its ground contact.
 var cut=[[],[-.145,-.073,.031,.128,.15],[-.142,-.089,-.012,.085,.136],[-.138,-.047,.028,.146],[-.15,-.092,-.011,.081,.143]][style]
 var rise=[[],[.003,.039,.043,.025,.006],[.004,.059,.052,.026,.009],[.004,.046,.051,.004],[.003,.034,.066,.044,.003]][style]
 var paint=[[],["9d5a44","d99563","d18655","a56c59"],["615044","b38c5a","937047","634334"],["d78828","f4b339","aa4622"],["985033","ec9f65","d77e4e","a35135"]][style]
 for row in 3:
  var center=(row-1)*.304
  var last=[]
  var sections=[0,5,4,6,4][style]
  for i in sections+1:
   var longitudinal=float(i)/sections
   var z=(longitudinal-.5)*.86
   var bow=sin(PI*longitudinal)
   var edge=.48 if i in [0,sections] else 1.
   var shift=[0.,.018,.002,.024,0.][style]*sin(row+4.*longitudinal)
   var corners=[]
   for j in cut.size():
    var bias=1.-.068*row
    var x=center+cut[j]*(.79+.21*edge)+shift
    var y=rise[j]*edge*bias+.004*bow
    var tip=.017*absf(cut[j])*z*9.
    if style==3:y+=.007*sin(i*2.6+j+row)
    corners.append(Vector3(x,y,z-tip))
    if j>0 and i>0:_strip(last[j-1],last[j],corners[j],corners[j-1],Color(paint[j-1]))
   if i==0 or i==sections:
    # Close the profiles against the soil in low perspectives.
    for j in range(1,corners.size()):
     var a=corners[j-1]
     var b=corners[j]
     _strip(a,b,Vector3(b.x,0.,b.z),Vector3(a.x,0.,a.z),Color(paint[j-1]).darkened(.2))
   last=corners
  if style==2:
   for j in 3:
    var z=-.29+j*.256
    _dab(Vector3(center+.009,.057,z),Vector3(center+.093,.043,z+.092),.014,.005,Color("ffc868"),Color("ffc868"))
  elif style==3:
   for j in 3:
    var z=-.383+j*.244
    var d=.06*cos(j+row)
    _dab(Vector3(center+d,.057,z),Vector3(center+d-.038,.053,z+.23),.044,.018,Color("e78933"),Color("ffd766"),.024)
  elif style==4:
   _dab(Vector3(center-.017,.066,-.33),Vector3(center-.017,.066,.32),.012,.003,Color("ffd689"),Color("eb9859"))
  # The little wet glints disappear completely on an unwatered ridge.
  var z=.17 if row%2==0 else -.21
  _dab(Vector3(center-.094,.064,z),Vector3(center+.031,.064,z+.059),.026,.003,Color("84cbdd"),Color("cff5f9"),0.,1.)

# Transverse strips describe real terraces. Every shoulder shares the
# same endpoints at the chunk seam, with extra folds on the paper bank.
func _edge(style,bank):
 var stops=[]
 var colors=[]
 var count=[0,7,6,9,10][style]
 if bank:
  match style:
   1:
    stops=[[.044,.013],[.132,.027],[.185,.059],[.219,.029]]
    colors=["80cfc6","e5f6dc","adede2"]
   2:
    stops=[[.053,.018],[.093,.078],[.13,.086],[.174,.05],[.203,.088],[.229,.067]]
    colors=["132736","f8dfa4","257581","122d3f","fde8ad"]
   3:
    stops=[[.044,.026],[.093,.039],[.119,.078],[.168,.079],[.19,.115],[.243,.089]]
    colors=["2f4773","1599cb","3bd6cf","fff6bc","478db5"]
   4:
    stops=[[0.,.056],[.068,.094],[.068,.067],[.124,.083],[.124,.041],[.20,.064],[.205,.022],[.293,.031]]
    colors=["77cccc","2a6978","fef4da","275e72","8de8dc","316586","34b8c9"]
 else:
  match style:
   1:
    stops=[[.013,.001],[.062,.028],[.087,.038],[.124,.006]]
    colors=["9aa75e","dcca84","d4b68c"]
   2:
    stops=[[.008,.004],[.025,.027],[.082,.041],[.118,.049],[.148,.003]]
    colors=["172c32","dd5927","ffe39d","812c22"]
   3:
    stops=[[.012,.008],[.062,.046],[.087,.041],[.145,.014]]
    colors=["b4552f","ffcd44","d37928"]
   4:
    stops=[[.004,.015],[.038,.031],[.078,.043],[.093,.022],[.135,.031],[.135,.006]]
    colors=["7e4d23","fbdd85","ae4829","ffb84c","8b4a2f"]
 var old=[]
 for i in count+1:
  var t=float(i)/count
  var x=t-.5
  var w=sin(t*TAU)
  var flicker=sin(t*TAU*2.)
  var arc=[0.,.021*w+.017*flicker,.018*w,-.024*w+.023*flicker,.039*(1.-cos(t*TAU*2.))][style]
  var ring=[]
  for j in stops.size():
   var inset=stops[j][0]+arc*minf(1.,j*.42)
   var y=stops[j][1]
   if style==1:y*=.77+.23*absf(w)
   if style==3:y*=.91+.16*flicker
   var point=Vector3(x,y,.5-inset)
   ring.append(point)
   if i and j:_strip(old[j-1],old[j],ring[j],ring[j-1],Color(colors[j-1]))
  old=ring

func _paper_tide():
 # One continuous fold of blue card stock. The tiny lip and its cast
 # have real depth even in silhouette. The shader sends the crest along
 # the stream, using the world position to match at the two ends.
 var crease=[[-.366,.004],[-.251,.017],[-.154,.085],[-.118,.088],[-.11,.037],[-.065,.013],[-.045,.003]]
 var colors=["2996aa","54d3c2","e5fce5","277ea0","156e8e","177e9e"]
 var last=[]
 for i in 11:
  var band=[]
  var x=i*.1-.5
  for j in crease.size():
   band.append(Vector3(x,crease[j][1],crease[j][0]))
   if i and j:_strip(last[j-1],last[j],band[j],band[j-1],Color(colors[j-1]))
  last=band
 _dab(Vector3(-.33,.008,.215),Vector3(.31,.018,.124),.041,.057,Color("d9f3de"),Color("479eaf"),.067,1.)

# A single brushed or creased water mark.
func _wave(style):
 if style==4:
  _paper_tide()
  return
 var old=[]
 var steps=[0,8,10,9][style]
 var tones=[[],["7fcfcb","9edccf","fffde2","70becc"],["10344e","2798a4","ffe3a5","19596c"],["233373","3caab9","99ebdd","2760a5"]][style]
 for i in steps+1:
  var t=float(i)/steps
  var wave=sin(PI*t)
  var x=t-.5
  var width=wave*[0.,.041,.074,.095][style]
  var h=[0.,.041,.113,.071][style]*wave
  var y=[0.,-.084*wave,.174*wave,.107*sin(TAU*t)][style]
  if style==2:h*=.86+.16*cos(t*TAU*3.)
  var section=[Vector3(x,.006,y-width),Vector3(x,.013+h*.67,y-width*.46),Vector3(x,.018+h,y),Vector3(x,.013+h*.92,y+width*.397),Vector3(x,.006,y+width*.69)]
  if i:
   for j in 4:_strip(old[j],old[j+1],section[j+1],section[j],Color(tones[j]))
  old=section
 if style==2:
  _dab(Vector3(-.29,.008,-.025),Vector3(.25,.009,-.021),.023,.025,Color("f6e5b6"),Color("40b0bb"),.086)
 if style==3:
  _dab(Vector3(-.344,.012,.148),Vector3(.091,.04,.236),.04,.041,Color("fff16e"),Color("ffe99a"),.041)

func _frond(style):
 var palette=[[],["538558","92b466","f7f3ac","fbe988"],["18433e","2f946f","eace75","fcdf9b"],["2c5080","399257","f0ca32","f4de62"],["3c8557","8cb447","cee467","fff8c3"]][style]
 var a=Color(palette[0])
 var b=Color(palette[1])
 var c=Color(palette[2])
 var d=Color(palette[3])
 var base=Vector3(-.037,.006,.086)
 var height=[0.,.103,.19,.152,.206][style]
 var width=[0.,.022,.056,.067,.094][style]
 _dab(base+Vector3(-.207,0.,.034),base+Vector3(.203,0.,.16),.09,.002,a,a,-.041)
 for i in 5:
  var angle=-1.34+.71*i
  var stem=Vector3(sin(angle)*.273,height*(.71+.3*cos(angle*2.)),cos(angle)*-.287)
  var swash=[0.,.046,.016,.062,.01][style]
  _dab(base,base+stem,width*(.74+.29*sin(angle)),.043,a if i%2==0 else b,c if i%2 else b,swash)
 if style==4:
  var bud=Vector3(-.055,.173,-.056)
  _dab(base,bud,.021,.02,a,b)
  for i in 5:
   var angle=i*TAU/5.
   var petal=Vector3(sin(angle)*.117,.039,cos(angle)*.117)
   _dab(bud,bud+petal,.045,.019,Color("ffe6b1"),d)
  _dab(Vector3(-.087,.186,-.089),Vector3(-.024,.186,-.025),.034,.012,Color("ffaf33"),Color("ffcd3d"))
 else:
  _dab(base,base+Vector3(-.037,height+.083,-.172),.018,.016,d,c)
