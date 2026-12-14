extends RefCounted
## Revolved profiles and curved patches are built once per outfit. Every
## articulated part uses a single indexed surface (plus its silhouette).
var verts=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var indices=PackedInt32Array()
var wardrobe={}
var pivot=Vector3.ZERO
var material
var cloth
var accent
var hat
var hair
var skin="ffcb99"

func assemble(parent,style,tones,paint):
 if not wardrobe.has(style):
  material=paint
  cloth=tones[1]
  accent=tones[0]
  hat=tones[2]
  hair=["562a24","542332","884131","362747","673328"][style]
  var parts=[]
  pivot=Vector3.ZERO
  _body()
  parts.append(_finish())
  for sign_ in [1,-1]:
   pivot=Vector3(.329*sign_,.735,0)
   _arm(sign_)
   parts.append(_finish())
  for sign_ in [1,-1]:
   pivot=Vector3(.129*sign_,.352,0)
   _boot(sign_)
   parts.append(_finish())
  wardrobe[style]=parts
 var actor=Node3D.new()
 parent.add_child(actor)
 for piece in wardrobe[style]:
  var part=MeshInstance3D.new()
  actor.add_child(part)
  part.position=piece[0]
  part.mesh=piece[1]
 return actor

func _finish():
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=verts
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_COLOR]=colors
 arrays[Mesh.ARRAY_INDEX]=indices
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 mesh.surface_set_material(0,material)
 verts.clear()
 normals.clear()
 colors.clear()
 indices.clear()
 return [pivot,mesh]

func _profile(pos,scale,rot,rows,tint,n=10):
 var basis=Basis.from_euler(rot)
 var start=verts.size()
 var pigment=Color(tint)
 for k in rows.size():
  var a=rows[maxi(0,k-1)]
  var b=rows[mini(rows.size()-1,k+1)]
  var point=rows[k]
  for j in n:
   var angle=j*TAU/n
   var radius=Vector3(sin(angle),0,cos(angle))
   var q=radius*point.y+Vector3.UP*point.x
   var norm=radius*(b.x-a.x)-Vector3.UP*(b.y-a.y)
   if point.y<=.0021:
    q=Vector3.UP*point.x
    norm=Vector3.UP*signf(point.x)
   verts.append(pos-pivot+basis*(q*scale))
   normals.append(basis*(norm/scale).normalized())
   colors.append(pigment)
   if k>0:
    var idx=start+k*n+j
    var next=start+k*n+(j+1)%n
    if a.y>.0021:indices.append_array(PackedInt32Array([idx-n,idx,next-n]))
    if point.y>.0021:indices.append_array(PackedInt32Array([next-n,idx,next]))

const OVAL=[Vector2(-1.,.001),Vector2(-.76,.65),Vector2(-.29,.958),Vector2(.29,.958),Vector2(.76,.65),Vector2(1.,.001)]
const ROUND=[Vector2(-1.,.001),Vector2(-.89,.76),Vector2(-.56,.97),Vector2(.56,.97),Vector2(.89,.76),Vector2(1.,.001)]
const LENS=[Vector2(-1.,.002),Vector2(-.55,.84),Vector2(.23,.993),Vector2(.75,.67),Vector2(1.,.002)]
const TUFT=[Vector2(-1.,.001),Vector2(-.45,.72),Vector2(.29,1.),Vector2(.83,.69),Vector2(1.,.001)]
func oval(x,y,z,w,h,d,tone,n=9,tilt=0.,shape=OVAL):
 _profile(Vector3(x,y,z),Vector3(w,h,d),Vector3(0,0,tilt),shape,tone,n)
func _body():
 # Work shirt, bib, knot and satchel.
 oval(0,.575,0,.266,.253,.198,"ffebb9",14,0,ROUND)
 oval(0,.451,.017,.267,.139,.205,cloth,14,0,ROUND)
 oval(0,.57,.185,.169,.126,.045,cloth,10,0,ROUND)
 oval(0,.53,.224,.104,.061,.017,"4978a2",9,0,ROUND)
 oval(0,.666,-.19,.208,.186,.104,"88432b",12,0,ROUND)
 oval(0,.715,-.208,.221,.137,.105,"c47135",12,0,ROUND)
 oval(0,.629,-.302,.042,.045,.014,"ffd766",8)
 for side in [-1,1]:
  oval(.13*side,.688,.162,.037,.138,.05,cloth,8,-side*.12,ROUND)
  oval(.13*side,.643,.22,.022,.022,.014,"ffe374",8)
  oval(.144*side,.777,-.153,.039,.093,.046,"ab562c",8,side*.19)
 oval(0,.798,.01,.296,.086,.237,accent,18)
 oval(.056,.766,.213,.094,.109,.052,accent,10,.6,TUFT)
 oval(.232,.73,-.198,.061,.176,.036,accent,8,.73,TUFT)
 # Hair, cheeks and face.
 oval(0,1.166,-.052,.47,.25,.405,hair,24)
 _profile(Vector3(0,1.139,.04),Vector3(.432,.357,.383),Vector3.ZERO,[
  Vector2(-1.,.001),Vector2(-.974,.28),Vector2(-.88,.589),Vector2(-.696,.817),
  Vector2(-.46,.945),Vector2(-.16,.992),Vector2(.35,.98),Vector2(.87,.72),Vector2(1.,.002)],skin,28)
 for i in [-1,1]:
  oval(.42*i,1.058,.058,.072,.087,.053,skin)
  oval(.425*i,1.052,.105,.041,.05,.017,"ef936b",7)
  oval(.361*i,1.219,.211,.078,.176,.095,hair,10,-.15*i,TUFT)
  oval(.395*i,1.19,-.163,.085,.235,.191,hair,10,-.15*i,TUFT)
  # Stylized iris silhouette, amber iris, white catchlight.
  var r=Vector3(0,i*.335,0)
  _profile(Vector3(.161*i,1.087,.396),Vector3(.054,.089,.028),r,ROUND,"321b27",12)
  _profile(Vector3(.163*i,1.061,.411),Vector3(.04,.049,.019),r,OVAL,"793b2d",10)
  oval(.161*i-.013,1.122,.424,.018,.022,.012,"fffdec",8)
  oval(.168*i,1.047,.43,.014,.009,.004,"ffc756",6)
  _profile(Vector3(.249*i,1.001,.342),Vector3(.071,.03,.017),Vector3(.22,i*.62,i*.061),OVAL,"fd8b77",10)
  oval(.161*i,1.204,.4,.064,.013,.017,hair,8,-i*.12)
 for n in range(-2,3):
  oval(n*.021,.959+.004*n*n,.395+.001*n*n,.016,.009,.009,"77373c",6,.37*n)
 for i in range(-2,3):
  var h=[.105,.11,.123,.151,.12][i+2]
  oval(i*.13,1.329,.367-abs(i)*.047,.126,h,.084,hair,11,-.41 if i<2 else .39,TUFT)
 # Wide straw brim, ribbon, raised rim and pin.
 oval(0,1.409,0,.609,.049,.564,"b5602b",30)
 oval(0,1.435,0,.633,.045,.59,hat,32)
 oval(0,1.453,0,.57,.043,.535,hat,28)
 _profile(Vector3(0,1.541,0),Vector3(.418,.151,.393),Vector3.ZERO,[Vector2(-.78,1.),Vector2(.16,.944),Vector2(.65,.84),Vector2(.946,.61),Vector2(1.,.01)],hat,24)
 oval(0,1.512,0,.425,.042,.402,accent,26,0,ROUND)
 oval(.314,1.516,.274,.055,.055,.054,"ffd34a",8)
 oval(-.004,1.731,.058,.016,.098,.016,"55753b",6,.12)
 oval(.084,1.822,.061,.124,.046,.054,"79bb43",10,.48,TUFT)
 oval(-.074,1.786,.066,.093,.038,.048,"afd948",9,-.41)

func _arm(side):
 oval(.322*side,.686,0,.116,.145,.145,"fff1c8",10,side*.109,ROUND)
 oval(.339*side,.552,0,.078,.141,.087,skin,9,0.,ROUND)
 oval(.347*side,.461,.011,.093,.036,.094,"894024",10,0.,ROUND)
 oval(.347*side,.388,.017,.092,.093,.106,"df893a",10)
 oval(.308*side,.404,.091,.049,.054,.038,"feb24c",8)
func _boot(side):
 oval(.13*side,.297,0,.12,.143,.142,cloth,10,0.,ROUND)
 oval(.13*side,.197,.004,.122,.039,.149,"608bb1",10,0.,ROUND)
 oval(.13*side,.115,.04,.119,.09,.167,"994826",12,0.,ROUND)
 oval(.13*side,.033,.043,.124,.031,.175,"452733",12,0.,ROUND)
 oval(.13*side,.14,.169,.078,.022,.017,"ffc050",7)
