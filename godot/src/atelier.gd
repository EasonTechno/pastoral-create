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

# One unit circle per resolution, one vertex per pole. Batch the index
# writes. Building a new procession should not allocate arrays per triangle.
var rings={}
func _circle(n:int)->PackedVector3Array:
 if not rings.has(n):
  var ring=PackedVector3Array()
  for j in n:
   var angle=j*TAU/n
   ring.append(Vector3(sin(angle),0,cos(angle)))
  rings[n]=ring
 return rings[n]

func _join(first:int,second:int,n:int,from_point=false,to_point=false):
 var k:int=indices.size()
 indices.resize(k+n*(3 if from_point or to_point else 6))
 for j in n:
  var after:int=(j+1)%n
  if not from_point:
   indices[k]=first+j
   indices[k+1]=second if to_point else second+j
   indices[k+2]=first+after
   k+=3
  if not to_point:
   indices[k]=first if from_point else first+after
   indices[k+1]=second+j
   indices[k+2]=second+after
   k+=3

func _profile(pos:Vector3,scale:Vector3,rot:Vector3,rows,tint,n:int=10):
 # Spend the larger rings on the silhouette, cheeks and eye whites.
 # Metal studs and seam stitches are smaller than a few screen pixels.
 if cut!=null:
  var extent=maxf(scale.x,maxf(scale.y,scale.z))
  if extent<=.04:n=mini(n,6)
  elif extent<=.06:n=mini(n,7)
  elif extent<=.126 and scale.z>.047:n=mini(n,9)
 var basis=Basis.from_euler(rot)
 var ring=_circle(n)
 var pigment=Color(tint)
 var base=pos-pivot
 var start=verts.size()
 for k in rows.size():
  var a:Vector2=rows[maxi(0,k-1)]
  var b:Vector2=rows[mini(rows.size()-1,k+1)]
  var point:Vector2=rows[k]
  var head=verts.size()
  var pole=point.y<=.0021
  var origin=base+basis.y*point.x*scale.y
  if pole:
   verts.append(origin)
   normals.append(basis.y*signf(point.x))
   colors.append(pigment)
  else:
   var rise=b.x-a.x
   var span=Vector3.UP*(b.y-a.y)
   for radius:Vector3 in ring:
    verts.append(origin+basis*(radius*point.y*scale))
    normals.append(basis*((radius*rise-span)/scale).normalized())
    colors.append(pigment)
  if k:_join(start,head,n,a.y<=.0021,pole)
  start=head

const OVAL=[Vector2(-1.,.001),Vector2(-.76,.65),Vector2(-.29,.958),Vector2(.29,.958),Vector2(.76,.65),Vector2(1.,.001)]
const ROUND=[Vector2(-1.,.001),Vector2(-.89,.76),Vector2(-.56,.97),Vector2(.56,.97),Vector2(.89,.76),Vector2(1.,.001)]
const LENS=[Vector2(-1.,.002),Vector2(-.55,.84),Vector2(.23,.993),Vector2(.75,.67),Vector2(1.,.002)]
const TUFT=[Vector2(-1.,.001),Vector2(-.45,.72),Vector2(.29,1.),Vector2(.83,.69),Vector2(1.,.001)]
func oval(x,y,z,w,h,d,tone,n=9,tilt=0.,shape=OVAL):
 _profile(Vector3(x,y,z),Vector3(w,h,d),Vector3(0,0,tilt),shape,tone,n)

const Rig=preload("res://src/porcelain_rig.gd")
const GILT="fdb750"
const LIGHT_GILT="ffe193"
const EDGE="7f3825"
const PAPER="ffedcb"
const PLUM="2b1c32"
const CAMEO=[Vector2(-1.,.001),Vector2(-.63,.81),Vector2(.56,1.),Vector2(1.,.001)]
const PELLET=[Vector2(-1.,.001),Vector2(0.,1.),Vector2(1.,.001)]
const FARM_HAIR=["542333","542032","8d4030","342646","663129"]
const FARM_SKIN=["ffc69a","f6b481","ffd0ad","e49b6b","f2ae74"]
const FARM_EYES=["985025","387c72","37735b","775897","97804d"]
const FARM_CUT=["sprout","autumn","spring","midnight","honey"]
var cut
var crown
var iris
var gleam
var under
var edge
var motif

func assemble(parent,style,tones,paint):
 var tint=FARM_HAIR[style]
 var dyes=[tint,FARM_SKIN[style],tones[1],tones[0],tones[2],Color(tint).lightened(.28),FARM_EYES[style]]
 return _fit(parent,paint,FARM_CUT[style],"straw",dyes,-1)

func _fit(parent,paint,face,cap,dyes,pin):
 if material!=paint:wardrobe.clear()
 material=paint
 var key=[face,cap,dyes.duplicate(),pin]
 if not wardrobe.has(key):
  cut=face
  crown=cap
  hair=dyes[0]
  skin=dyes[1]
  cloth=dyes[2]
  accent=dyes[3]
  hat=dyes[4]
  gleam=dyes[5]
  iris=dyes[6]
  under=Color(hair).darkened(.42)
  edge=Color(cloth).darkened(.32)
  motif=pin
  var parts=[]
  pivot=Vector3.ZERO
  _tailor()
  parts.append(_finish())
  for side in [1,-1]:
   pivot=Vector3(.329*side,.735,0)
   _sleeve(side)
   parts.append(_finish())
  for side in [1,-1]:
   pivot=Vector3(.129*side,.352,0)
   _shoe(side)
   parts.append(_finish())
  # Only the farmer's hat uses the shader's woven-straw band at y=1.45.
  pivot=Vector3.ZERO if crown=="straw" else Vector3.UP*.813
  _bust()
  _fringe()
  if crown not in ["he","mo"]:
   # Tuck the roots under the band without flattening the side curls.
   for i in verts.size():
    var p=verts[i]+pivot
    if p.y<1.32:continue
    var snug=1.-.223*smoothstep(1.32,1.46,p.y)
    verts[i]=Vector3(p.x*snug,p.y,p.z*snug)-pivot
  _hat()
  parts.append(_finish())
  for closed in [false,true]:
   _expression(closed)
   parts.append(_finish())
  wardrobe[key]=parts
 var actor=Rig.new()
 actor.set_meta("paper_pattern",[face,cap,dyes.slice(0,7),pin])
 actor.fit(wardrobe[key],cap!="straw")
 parent.add_child(actor)
 return actor

# Tapered, curved paint strokes with elliptical cross sections. Follow the
# planar tangent, so the width never flips over on the point of a lock.
func _stroke(a:Vector3,b:Vector3,c:Vector3,w:float,d:float,tint,steps:int=6,sides:int=6,tip:float=.12):
 if maxf(w,d)<.022:
  sides=mini(sides,5)
  steps=mini(steps,5)
 var start=verts.size()
 var circle=_circle(sides)
 var color=Color(tint)
 for k in steps+1:
  var t=float(k)/steps
  var p=a.lerp(b,t).lerp(b.lerp(c,t),t)
  var tangent=(b-a).lerp(c-b,t).normalized()
  var across=tangent.cross(Vector3.BACK).normalized()
  var front=across.cross(tangent)
  var size=lerpf(tip,1.,pow(maxf(sin(PI*t),0.),.58))
  var push=-1. if k==0 else (1. if k==steps else 0.)
  for point:Vector3 in circle:
   var radial=across*point.x
   var axial=front*point.z
   verts.append(p-pivot+(radial*w+axial*d)*size)
   normals.append((radial*d+axial*w+tangent*push*w).normalized())
   colors.append(color)
  if k:_join(start+(k-1)*sides,start+k*sides,sides)

# Filled enamel stars and gear wheels are relief cuts, not stacks of dots.
func _seal(p,r,col,points=4,depth=.42,tilt=0.):
 var start=verts.size()
 var tint=Color(col)
 var count=points*2
 for i in count:
  var angle=TAU*i/count+tilt
  var v=Vector3(sin(angle),cos(angle),0.)
  verts.append(p-pivot+v*r*(depth if i%2 else 1.))
  normals.append((v*.44+Vector3.BACK).normalized())
  colors.append(tint)
  indices.append_array(PackedInt32Array([start+count,start+i,start+(i+1)%count]))
 verts.append(p-pivot+Vector3.BACK*.012)
 normals.append(Vector3.BACK)
 colors.append(tint)

func _stud(p,r,tint):
 _profile(p,Vector3(r,r,r*.65),Vector3.ZERO,CAMEO,tint,7)

func _clasp(p,r,glass):
 _stud(p,r,EDGE)
 _seal(p+Vector3.BACK*r*.65,r*1.18,GILT,9,.74)
 _stud(p+Vector3.BACK*r*.69,r*.6,glass)
 _stud(p+Vector3(-.15,.16,1.03)*r,r*.17,PAPER)

func _blossom(p,r,tint):
 for j in 5:
  var angle=TAU*j/5.
  var a=Vector2.from_angle(angle+PI*.5)
  oval(p.x+a.x*r*.61,p.y+a.y*r*.61,p.z,r*.43,r*.64,r*.36,tint,7,angle,TUFT)
 _stud(p+Vector3.BACK*r*.39,r*.42,GILT)

func _tailor():
 var farmer=crown=="straw"
 var flare=cut in ["spring","autumn","he","xia","ma","ting","su","yu"]
 var apron=farmer or cut in ["he","mo","lu","su","qiao"]
 var width=.31 if flare else .263
 var hem=.295 if flare else .395
 var shirt="f6d9af" if farmer else cloth
 var bib=cloth if farmer else ("a65b36" if cut=="qiao" else PAPER)
 # Narrow waist, bell hem and facing. Shoulder seam hidden beneath the scarf.
 _profile(Vector3(0,.64,0),Vector3(.266,.211,.196),Vector3.ZERO,[
  Vector2(-1.,.74),Vector2(-.56,.85),Vector2(.36,1.),Vector2(.73,.88),Vector2(.95,.01)],shirt,16)
 _profile(Vector3(0,.457,0),Vector3(width,.515-hem,.212),Vector3.ZERO,[
  Vector2(-1.,.001),Vector2(-.964,.98),Vector2(-.51,.964),Vector2(.42,.874),Vector2(.86,.859)],cloth,16)
 oval(0,hem-.035,0,width,.021,.215,accent if flare else edge,16,0,ROUND)
 oval(0,.539,0,width*.912,.034,.2,edge,16,0,ROUND)
 if apron:
  oval(0,.543,.171,.158,.144,.047,bib,12,0,ROUND)
  for i in [-1,1]:
   oval(i*.127,.683,.171,.032,.065,.032,bib,8,-i*.25,ROUND)
   _stud(Vector3(.125*i,.644,.21),.021,GILT)
  oval(0,.51,.215,.103,.065,.019,"4978a2" if farmer else "cc8553",10,0,ROUND)
  if not farmer:_seal(Vector3(0,.512,.233),.044,LIGHT_GILT)
 elif cut=="cen":
  for j in 3:oval(0,.555+j*.058,.178,.144,.015,.021,PAPER,9)
 else:
  oval(0,.555,.198,.013,.169,.021,edge,7)
  for j in 3:_stud(Vector3(0,.472+j*.087,.217),.021,GILT)
  for i in [-1,1]:oval(.156*i,.487,.154,.059,.025,.032,accent,7,i*.29)
 # A folded kerchief with a brass clockwork fastener.
 oval(0,.776,0,.28,.082,.222,accent,16,0,OVAL)
 _stroke(Vector3(0,.781,.231),Vector3(.124,.728,.266),Vector3(.181,.657,.207),.044,.022,accent)
 _stroke(Vector3(.013,.778,.222),Vector3(-.116,.72,.224),Vector3(-.224,.759,.146),.032,.024,accent)
 _badge(Vector3(.017,.744,.24),.053)
 if cut=="yu":
  oval(0,.589,.211,.034,.317,.028,"924525",8,.817,ROUND)
  oval(-.209,.437,.177,.119,.117,.068,"8e4028",9,0,ROUND)
  oval(-.209,.496,.21,.131,.069,.058,"c2693e",10,0,ROUND)
  _stud(Vector3(-.209,.451,.267),.024,GILT)
 if farmer or cut in ["mo","ting","xia","qiao"]:
  oval(0,.602,-.195,.205,.177,.096,EDGE,12,0,ROUND)
  oval(0,.655,-.215,.209,.111,.096,"ba6031",12,0,ROUND)
  for i in [-1,1]:
   oval(.133*i,.609,-.283,.027,.143,.026,"7d382a",7,0,ROUND)
   _stud(Vector3(.13*i,.593,-.316),.024,GILT)
  _stud(Vector3(0,.607,-.326),.081,"6b362c")
  _stud(Vector3(0,.607,-.353),.063,GILT)
  _stud(Vector3(0,.607,-.378),.046,"26596a")
  for a in [-.68,.9]:oval(sin(a)*.018,.607+cos(a)*.018,-.406,.009,.028,.009,PAPER,5,-a,PELLET)

func _sleeve(i):
 var glove=crown=="straw" or cut in ["mo","qiao","cen"]
 var shirt="f6d9af" if crown=="straw" else cloth
 var trim=accent if crown!="straw" else cloth
 oval(i*.304,.662,0,.121,.153,.128,shirt,12,.176*i,OVAL)
 oval(i*.302,.631,.114,.052,.013,.017,Color(shirt).lightened(.28),7,.19*i)
 oval(i*.339,.558,0,.103,.057,.105,trim,10,.123*i,ROUND)
 oval(i*.345,.538,0,.102,.016,.104,LIGHT_GILT,10,.123*i,CAMEO)
 oval(i*.352,.455,.022,.079,.093,.081,skin,9,.11*i)
 oval(i*.356,.434,.034,.091,.041,.095,EDGE if glove else trim,9,0,CAMEO)
 oval(i*.356,.384,.048,.081,.086,.091,"bc6637" if glove else skin,10,0,ROUND)
 oval(i*.297,.402,.108,.044,.053,.042,"e39049" if glove else skin,8,i*.35)
 _stud(Vector3(i*.375,.442,.119),.018,GILT)
 if cut=="lu" and i==1:
  oval(.426,.527,.146,.023,.229,.024,EDGE,7,-.34,ROUND)
  oval(.515,.766,.143,.083,.129,.041,"c47b39",9,-.34)
  oval(.522,.768,.171,.057,.093,.018,"92502b",8,-.34)
 if cut=="ma" and i==1:
  oval(.368,.3,.165,.012,.103,.017,EDGE,6)
  oval(.368,.234,.16,.105,.107,.098,"ffcb62fc",10,0,ROUND)
  for side in [-1,1]:
   oval(.368,.234+.094*side,.16,.114,.026,.105,EDGE,10,0,CAMEO)
   oval(.368+side*.075,.234,.203,.012,.091,.012,EDGE,6)
  oval(.368,.233,.251,.02,.069,.015,"fff9cafd",6,.17,TUFT)
  _stud(Vector3(.368,.139,.16),.033,GILT)

func _shoe(i):
 var x=.127*i
 oval(x,.303,0,.112,.14,.125,edge,10,0,ROUND)
 oval(x,.228,0,.109,.049,.119,PAPER,10,0,ROUND)
 oval(x,.154,0,.118,.087,.133,"82422d",10,0,ROUND)
 oval(x,.2,.002,.129,.039,.144,"a95031",11,0,ROUND)
 oval(x,.103,.061,.119,.069,.178,"a85634",12,0,ROUND)
 oval(x,.037,.052,.127,.035,.193,"402337",12,0,ROUND)
 oval(x,.068,.055,.125,.016,.192,"d28847",12,0,CAMEO)
 oval(x,.161,.14,.082,.024,.022,EDGE,8,.27*i)
 _stud(Vector3(x+i*.03,.172,.155),.024,GILT)

func _bust():
 var senior=cut in ["he","cen","qiao"]
 # Full temples, round cheeks and a soft chin. The changing curvature
 # follows the eyes and the smile instead of flattening the lower face.
 oval(0,1.232,-.079,.469,.381,.399,hair,24,0,OVAL)
 _profile(Vector3(0,1.16,.036),Vector3(.429 if senior else .413,.371 if senior else .351,.367),Vector3.ZERO,[
  Vector2(-1.,.001),Vector2(-.98,.26),Vector2(-.915,.5),Vector2(-.801,.686),
  Vector2(-.631,.845),Vector2(-.438,.949),Vector2(-.2,.993),Vector2(.15,1.),
  Vector2(.54,.933),Vector2(.767,.773),Vector2(.959,.383),Vector2(1.,.001)],skin,28)
 for s in [-1,1]:
  oval(s*.404,1.075,.051,.068,.078,.054,skin,10)
  oval(s*.423,1.079,.093,.034,.043,.016,"d97654",8)
  if cut in ["he","xia","autumn","spring","su","yu"]:
   _stud(Vector3(s*.431,1.017,.102),.022,GILT)
   _stud(Vector3(s*.43,.982,.102),.026,accent)
  # Blush and the few freckles that distinguish a sunny complexion.
  var tint=Color(skin).lerp(Color("e74e47"),.59)
  _profile(Vector3(.244*s,1.016,.321 if senior else .312),Vector3(.072,.035,.014),Vector3(.29,.654*s,.066*s),LENS,tint,11)
  if cut in ["ting","mo","sprout","spring","su","honey","lu"]:
   for k in 3:
    _stud(Vector3((.224+k*.031)*s,1.03+.015*(k%2),.349-.021*k),.008,"a34831")
  if senior:
   for k in 2:
    oval(s*.267,1.098-.03*k,.312,.027,.005,.006,"b26549",6,s*.16,PELLET)
  if cut in ["he","ma"] or (cut=="qiao" and s==1):
   _rim(Vector3(.16*s,1.087,.434),.114,.011,"613329")
   _stroke(Vector3(.261*s,1.132,.437),Vector3(.377*s,1.133,.321),Vector3(.421*s,1.12,.089),.013,.012,EDGE,5)
   _stroke(Vector3(.16*s-.101,1.138,.444),Vector3(.16*s-.084,1.174,.444),Vector3(.16*s-.053,1.187,.444),.007,.007,PAPER,4,5)
  if cut in ["he","ma"]:
   _stroke(Vector3(0,1.103,.443),Vector3(.041*s,1.1,.436),Vector3(.052*s,1.084,.433),.011,.013,"613329",3)
 # Nose, lip line and turned-up smile.
 oval(0,1.025,.387,.028 if not senior else .044,.023,.026,"de815b",8,.11,LENS)
 _stud(Vector3(-.007,1.035,.411),.008,PAPER)
 if cut in ["cen","qiao"]:
  oval(0,.922,.113,.357,.142,.294,hair,21)
  for s in [-1,1]:
   _stroke(Vector3(0,.984,.406),Vector3(.091*s,.955,.436),Vector3(.209*s,1.001,.341),.042,.023,gleam,7,7)
   for j in 2:oval(s*(.075+j*.104),.875+j*.028,.326-.026*j,.086,.101,.057,hair,8,-.4*s,TUFT)
  _stroke(Vector3(-.048,.932,.416),Vector3(0,.909,.413),Vector3(.056,.934,.412),.009,.009,PAPER)
 elif cut in ["ting","su","honey","lu"]:
  oval(0,.958,.353,.061,.037,.021,"7d3038",12,0,LENS)
  oval(0,.942,.37,.036,.014,.009,"ff8471",8)
  _stroke(Vector3(-.054,.976,.372),Vector3(0,.962,.377),Vector3(.055,.975,.372),.007,.006,PAPER)
 else:
  _stroke(Vector3(-.058,.963,.361),Vector3(0,.921,.352),Vector3(.062,.971,.363),.01,.011,"802f37",9,7)
  oval(.061,.969,.36,.014,.007,.009,"ac493e",6,-.37,PELLET)

func _rim(p,r,w,tint):
 # Circular wire frames with an uninterrupted silhouette, even in profile.
 var start=verts.size()
 var color=Color(tint)
 for i in 24:
  var radial=Vector3(sin(i*TAU/24),cos(i*TAU/24),0)
  for j in 5:
   var normal=radial*cos(TAU*j/5.)+Vector3.BACK*sin(TAU*j/5.)
   verts.append(p-pivot+radial*r+normal*w)
   normals.append(normal)
   colors.append(color)
   var at=start+5*i+j
   var next=start+5*i+(j+1)%5
   var b=start+5*((i+1)%24)+j
   var c=start+5*((i+1)%24)+(j+1)%5
   indices.append_array(PackedInt32Array([at,b,next,next,b,c]))

func _expression(closed):
 var bold=cut in ["mo","cen","qiao","honey","lu"]
 var lash=cut in ["ma","xia","ting","su","midnight","spring","autumn","yu"]
 var thick=.018 if bold else .012
 var lift=.017 if closed else 0.
 for s in [-1,1]:
  var x=(.165 if bold else .158)*s
  var y=1.105 if bold else 1.091
  var top=y+.109+lift
  _stroke(Vector3(x-s*.074,top,.392),Vector3(x,top+.04,.384),Vector3(x+s*.075,top+(.03 if bold else -.004),.335),thick,.011,under,6)
  if closed:
   _stroke(Vector3(x-.068,y-.025,.386+s*.025),Vector3(x,y+.05,.412),Vector3(x+.067,y-.026,.386-s*.025),.014,.013,PLUM,7)
   continue
  var qr=Vector3(.105,.395*s,.02*s)
  var h=.069 if bold else (.086 if cut!="he" else .073)
  # Soft ivory rim, dark limbal line, amber lower crescent and twin reflections.
  _profile(Vector3(x,y,.37),Vector3(.074,h,.031),qr,OVAL,"fff5da",14)
  _profile(Vector3(x-.005*s,y,.381),Vector3(.061,h*.993,.029),qr,OVAL,PLUM,14)
  _profile(Vector3(x-.004*s,y-.015,.394),Vector3(.048,h*.724,.019),qr,OVAL,iris,12)
  _profile(Vector3(x-.006*s,y+.013,.402),Vector3(.039,h*.659,.015),qr,OVAL,"24192c",11)
  _stroke(Vector3(x-.065*s,y+.043,.408),Vector3(x,y+h+.036,.398),Vector3(x+.071*s,y+.035,.353),.014,.014,PLUM,7)
  if lash:_stroke(Vector3(x+.029*s,y+.062,.391),Vector3(x+.071*s,y+.057,.373),Vector3(x+.094*s,y+.091,.353),.013,.011,PLUM,5)
  _stud(Vector3(x-.018,y+.033,.412+.008*s),.022,"fffdf4")
  _stud(Vector3(x+.013,y-.041,.411-.005*s),.011,"ffe798")
  oval(x,y-.058,.402,.018,.008,.008,Color(iris).lightened(.42),6)

func _fringe():
 # Directional clumps, a crown and sideburns instead of a scalloped cap.
 var style=cut
 var long=style in ["xia","midnight","yu","autumn"]
 var plait=style in ["ting","ma","spring","su"]
 var parted=style in ["he","lu","cen","qiao"]
 var part=.032 if parted else (.161 if style in ["xia","midnight","autumn","yu"] else .106)
 var flip=-1. if style in ["spring","honey","su","ma","yu"] else 1.
 if long:
  oval(0,1.023,-.289,.453,.415,.219,under,18,0,ROUND)
 for i in [-1,1]:
  var s=flip*i
  # Sidelocks frame the ears, with longer curls tucked behind them.
  var end=.918 if long else (1.023 if style in ["spring","su","ma"] else 1.081)
  _stroke(Vector3(.249*s,1.522,.246),Vector3(.393*s,1.303,.292),Vector3(.372*s,end,.183),.085,.087,hair,8,8)
  _stroke(Vector3(.316*s,1.411,.31),Vector3(.386*s,1.265,.33),Vector3(.379*s,1.177,.285),.012,.009,gleam)
  _stroke(Vector3(.194*s,1.511,-.133),Vector3(.548*s,1.193,-.09),Vector3(.367*s,.938,-.082),.106,.159,hair,8,8)
  if long:
   _stroke(Vector3(.343*s,1.176,-.21),Vector3(.476*s,.902,-.21),Vector3(.283*s,.575,-.202),.093,.131,hair,7,8)
   _stroke(Vector3(.347*s,1.031,-.381),Vector3(.42*s,.86,-.357),Vector3(.308*s,.619,-.287),.026,.021,gleam)
  if plait:
   for j in 4:
    var a=1.033-j*.093
    var b=(.419+.027*sin(1.36*j))*s
    oval(b,a,-.095,.073,.103,.088,hair,8,s*(.57 if j%2 else -.57),TUFT)
    oval(b,a+.028,-.008,.012,.043,.011,gleam,5,s*(.57 if j%2 else -.57),PELLET)
   oval(.404*s,.708,-.08,.093,.036,.103,accent,8,0,CAMEO)
   oval(.417*s,.626,-.075,.071,.08,.071,hair,8,.19*s,TUFT)
   _stud(Vector3(.416*s,.707,.019),.029,GILT)
  # Locks split from one off-centre part. Extend them onto the brow in
  # three layers. Highlights follow the curvature of the large tufts.
  var tip_y=1.172 if parted or i>0 else 1.218
  _stroke(Vector3(part*flip,1.538,.203),Vector3(.267*s,1.414,.432),Vector3(.341*s,tip_y,.291),.119,.079,hair,8,8)
  if not parted:
   var x=(-.161 if i==-1 else .264)*flip
   _stroke(Vector3(part*flip,1.485,.304),Vector3(.083*s,1.326,.454),Vector3(x,1.246,.378-absf(x)*.069),.096,.069,hair,8,8)
  _stroke(Vector3(.12*s,1.403,.413),Vector3(.18*s,1.365,.436),Vector3(.251*s,1.322,.435),.019,.012,gleam,5,5)
 if not parted:
  _stroke(Vector3(.126*flip,1.443,.334),Vector3(.061*flip,1.291,.456),Vector3(-.061*flip,1.177,.409),.071,.051,hair,9,8)
  _stroke(Vector3(.101*flip,1.369,.441),Vector3(.064*flip,1.328,.47),Vector3(.025*flip,1.303,.472),.013,.012,gleam,5,5)
 # Comb marks on the nape remain visible while walking away.
 for k in range(-2,3):
  var x=.143*k
  var back=-.476+absf(k)*.042
  var finish=.566 if long else .913+absf(k)*.021
  _stroke(Vector3(x*.69,1.478,back+.093),Vector3(x,1.15,back-.067),Vector3(x+.061,finish,back+.126),.114,.068,hair,7,7)

func _hat():
 # Woven sun hat. The turned rim and concentric rings are backed by the
 # straw engraving in gouache.gdshader. A tilted leaf pin reads from above.
 var brim=.56 if cut in ["midnight","autumn"] else .604
 oval(0,1.434,0,brim,.046,brim*.937,"ac5029",32)
 oval(0,1.451,0,brim+.009,.048,brim*.95,hat,32)
 _profile(Vector3(0,1.562,0),Vector3(.443,.156,.411),Vector3.ZERO,[
  Vector2(-.79,1.),Vector2(.23,.933),Vector2(.8,.794),Vector2(.93,.618),Vector2(1.,.001)],hat,24)
 oval(0,1.529,0,.452,.048,.427,accent,26,0,ROUND)
 oval(0,1.501,0,.456,.014,.429,LIGHT_GILT,26,0,CAMEO)
 if cut in ["spring","autumn"]:
  _blossom(Vector3(.329,1.547,.311),.094,accent if cut=="spring" else PAPER)
  _blossom(Vector3(.421,1.562,.222),.049,GILT)
 elif cut=="midnight":
  _seal(Vector3(.331,1.552,.328),.086,GILT,5)
  _seal(Vector3(.394,1.615,.26),.039,PAPER)
 elif cut=="honey":
  _clasp(Vector3(.315,1.544,.313),.083,"7dbbb3")
 else:
  _clasp(Vector3(.315,1.544,.313),.066,iris)
 var stem=Vector3(0,1.689,.016)
 _stroke(stem,stem+Vector3(-.034,.089,0),stem+Vector3(.015,.161,.012),.015,.014,"597338")
 _stroke(stem+Vector3(0,.127,0),stem+Vector3(.082,.223,0),stem+Vector3(.204,.211,.027),.054,.046,"80b837")
 _stroke(stem+Vector3(0,.103,0),stem+Vector3(-.086,.178,0),stem+Vector3(-.182,.157,.014),.042,.039,"acd43d")

func _dial(p,r):
 oval(p.x,p.y,p.z,r,r,r*.29,EDGE,16)
 oval(p.x,p.y,p.z+r*.17,r*.92,r*.92,r*.2,GILT,16)
 oval(p.x,p.y,p.z+r*.34,r*.74,r*.74,r*.155,PAPER,15)
 for a in [0.,-2.07]:
  oval(p.x+sin(a)*r*.29,p.y+cos(a)*r*.29,p.z+r*.51,r*.068,r*.36,r*.058,PLUM,6,-a,ROUND)
 _stud(p+Vector3.BACK*r*.547,r*.14,accent)

func _badge(p,r):
 match motif:
  0:_dial(p,r)
  1:
   _blossom(p,r,hat)
   oval(p.x-.034,p.y-.035,p.z,r*.33,r*.72,r*.19,"72b838",7,.814)
  2:
   _stud(p,r,GILT)
   _stud(p+Vector3.BACK*r*.41,r*.81,"204e66")
   _seal(p+Vector3.BACK*r*.98,r,PAPER)
  3:
   _seal(p,r*1.14,EDGE,5,.782)
   _seal(p+Vector3.BACK*.012,r,hat,5,.78)
   _seal(p+Vector3(.021,.018,.023),r*.5,PAPER)
  _:_clasp(p,r,iris)
