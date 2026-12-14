extends RefCounted
## Architectural detail is batched once per building. Local +Z is the front.
## The four buildings and their sails keep their original visibility parents.
const SITES=["cottage","market","mill","tower"]
const O=Vector3.ZERO
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const WALNUT="593437"
const HONEY="d88445"
const LEMON="ffdb72"
const IVORY="fff1bc"
const INK="24384a"
const CORAL="d34835"

var _levels=[-1,-1,-1,-1]
var _pieces=[null,null,null,null,null]
var _winter=false
var _smoke
var _birds
var _beacon
var _vertices=PackedVector3Array()
var _normals=PackedVector3Array()
var _colors=PackedColorArray()
var _uv=PackedVector2Array()

func update(v,levels:Array,_dt:float):
 if not v.home.visible:return
 var snow=v.old_season==3
 if _winter!=snow:
  _winter=snow
  _levels.fill(-1)
 for i in 4:
  var rank=int(levels[i])
  if rank==_levels[i]:continue
  _levels[i]=rank
  match i:
   0:_cottage(rank)
   1:_market(rank)
   2:_mill(rank)
   3:_tower(rank)
  _install(i,v.houses[SITES[i]],v.palette.plain)
  if i==2:
   _sails(rank)
   _install(4,v.rotor,v.palette.plain)
  if i==3:
   if rank>=3 and not is_instance_valid(_beacon):_beacon=_compass(v)
   if is_instance_valid(_beacon):_beacon.visible=rank>=3
 if not is_instance_valid(_smoke):
  _smoke=_billows(v)
  _birds=_swallows(v)
 _animate(v)

func _install(i,parent,paint):
 if not is_instance_valid(_pieces[i]):
  var decoration=MeshInstance3D.new()
  parent.add_child(decoration)
  decoration.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  _pieces[i]=decoration
 _pieces[i].mesh=_finish(paint)

func _finish(paint):
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=_vertices
 arrays[Mesh.ARRAY_NORMAL]=_normals
 arrays[Mesh.ARRAY_COLOR]=_colors
 arrays[Mesh.ARRAY_TEX_UV]=_uv
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 mesh.surface_set_material(0,paint)
 _vertices.clear()
 _normals.clear()
 _colors.clear()
 _uv.clear()
 return mesh

func _point(p,n,col,wind):
 _vertices.append(p)
 _normals.append(n)
 _colors.append(col)
 _uv.append(Vector2(wind,2.) if wind>0. else Vector2.ZERO)

func _tri(a:Vector3,b:Vector3,c:Vector3,n:Vector3,hue,flutter=0.,hinge=0.):
 var tint=Color(hue)
 _point(a,n,tint,0.)
 if (b-a).cross(c-a).dot(n)>0:
  _point(c,n,tint,flutter)
  _point(b,n,tint,hinge)
 else:
  _point(b,n,tint,hinge)
  _point(c,n,tint,flutter)

func _panel(a,b,c,d,n,hue):
 _tri(a,b,c,n,hue)
 _tri(a,c,d,n,hue)

func _rect(p,u,w,n,hue):
 _panel(p-u-w,p+u-w,p+u+w,p-u+w,n,hue)

func _block(center,r,u,f,hue):
 for s in [-1.,1.]:
  _rect(center+s*r,u,f,r.normalized()*s,hue)
  _rect(center+s*u,r,f,u.normalized()*s,hue)
  _rect(center+s*f,r,u,f.normalized()*s,hue)

func _disc(center,r,u,f,hue,count=12):
 var previous=center+r
 for i in range(1,count+1):
  var t=i*TAU/count
  var current=center+r*cos(t)+u*sin(t)
  _tri(center,previous,current,f,hue)
  previous=current

func _diamond(center,r,u,f,hue):
 _panel(center-u,center+r,center+u,center-r,f,hue)

func _star(p,r,u,n,bright,shade):
 for side in [-1.,1.]:
  for tip in [-1.,1.]:
   var waist=p+.31*(r*side+u*tip)
   _tri(p,p+r*side,waist,n,bright if side==tip else shade)
   _tri(p,waist,p+u*tip,n,bright if side!=tip else shade)

func _pot(p,r,f,width):
 _block(p,r*width*.52,Y*.14,f*.184,WALNUT)
 _block(p+.096*Y,r*width*.56,Y*.05,f*.202,HONEY)
 for i in 8:
  var flower=p+(i-3.5)*width*.121*r+Y*(.26+.088*sin(i*1.92))
  var color=["ff765a","fff6bd","ffbe40","ff6084"][i%4]
  _diamond(flower-.073*Y,r*.215,Y*.23,f,"417445" if i%2 else "669e42")
  _diamond(flower+Y*.02,r*.136,f*.207,Y,"a1c546")
  _disc(flower+Y*.053+f*.13,.116*r,.105*(Y-f),f,color,6)
  _diamond(flower+Y*.067+f*.146,.052*r,.047*(Y-f),f,LEMON)

func _wheat(p,r,u,n):
 _rect(p,r*.033,u*.467,n,"ffd676")
 for side in [-1.,1.]:
  for j in 3:
   var q=p+side*r*.139+u*(j*.248-.25)
   var lean=.126*side*r+u*.16
   _diamond(q,.087*r-side*.074*u,lean,n,IVORY if j==2 else LEMON)
 _diamond(p+u*.513,r*.107,u*.208,n,IVORY)

func _cottage(rank):
 # Glazed scale tiles in overlapping courses, painted as a single roof.
 for s in [-1.,1.]:
  var side=s*X
  var slope=(side-.817*Y).normalized()
  var n=(Y+.817*side).normalized()
  var crest=Y*5.455
  var bottom=crest+4.142*slope
  _block((bottom+crest)*.5,slope*2.071,n*.063,Z*2.403,"164555")
  for row in 9:
   var start=crest+row*.449*slope
   for j in 9:
    var t=start+(j-4)*.524*Z
    var shade=["278c8b","238786","389e96","2c9792","268e8b"][posmod((row+1)*(row+1)+j*7+int(s),5)]
    if _winter:shade="d5edf1" if row<4 else ("56949f" if row%2 else "61a3ad")
    # Successive horizontal bands overlap their neighbors at the rounded lip.
    t+=n*(.07+.004*(9-row))-.092*slope
    var e=t+slope*.456
    _panel(t-Z*.263,t+Z*.263,e+Z*.263,e-Z*.263,n,shade)
    var lip=e+slope*.157
    _tri(e-Z*.263,e+Z*.263,lip,n,shade)
    _tri(e-Z*.263,e-Z*.157+slope*.127,lip,n,shade)
    _tri(e+Z*.263,e+Z*.157+slope*.127,lip,n,shade)
    if (row+j*3)%5==2:
     _rect(e-Z*.077-slope*.024+n*.008,Z*.113,slope*.026,n,"ecffff" if _winter else "75cec0")
  for end in [-1.,1.]:
   var trim=(bottom+crest)*.5+Z*end*2.39
   _block(trim,slope*2.157,n*.143,Z*.102,WALNUT)
   _block(trim+Z*end*.105+n*.011,slope*2.147,n*.067,Z*.029,HONEY)
  _block(bottom-n*.027,slope*.083,n*.125,Z*2.48,"13414b")
  _block(bottom+slope*.074+n*.051,slope*.036,n*.042,Z*2.488,"cacf8b" if not _winter else IVORY)
 # Ridge and endcap ornament.
 _block(Y*5.473,X*.187,Y*.132,Z*2.543,"16566a")
 _block(Y*5.584,X*.146,Y*.049,Z*2.553,"57bbaa" if not _winter else "fff4f0")
 for j in [-2,-1,0,1,2]:
  _block(Y*5.518+j*1.134*Z,X*.202,Y*.137,Z*.052,"df9d52")
 for end in [-1.,1.]:
  var cap=Y*5.491+Z*end*2.58
  _diamond(cap,.268*X,.312*Y,Z*end,WALNUT)
  _diamond(cap+Z*end*.016,.198*X,.242*Y,Z*end,LEMON)
  _diamond(cap+Z*end*.026,.105*X,.141*Y,Z*end,"d94635")
 _dormer()
 # Flower boxes on the south gable and western casement.
 if rank>=1:
  _pot(Y*3.032+Z*2.138,X,Z,1.31)
  _pot(-2.732*X+Y*.916,Z,-X,1.275)
  for side in [-1.,1.]:
   _pot(Y*.271+Z*2.14+X*1.89*side,X,Z,1.13)
 # Copper flue, brickwork and cast-iron cap.
 if rank>=2:
  var flue=Vector3(-1.86,5.19,-.7)
  _block(flue+Y*.19,.35*X,.225*Y,.352*Z,"b24f34")
  _block(flue+Y*.429,.472*X,.096*Y,.47*Z,"743645")
  _block(flue+Y*.51,.462*X,.044*Y,.465*Z,"ffb455")
  _rect(flue+Y*.558,.317*X,.316*Z,Y,WALNUT)
  for y in [.141,.283]:
   _block(flue+Y*y,.368*X,.023*Y,.369*Z,"ffcb7f")
 if rank>=3:
  # Courtyard sunshade and garden lanterns.
  for j in range(-3,4):
   var p=Vector3(j*.337,2.582,2.39)
   var shade="fff1bb" if j%2 else "ee6246"
   _block(p,X*.169,Y*.042+Z*.009,Z*.602-Y*.113,shade)
   _block(p+Z*.592-Y*.156,X*.168,Y*.108,Z*.049,shade)
  for s in [-1.,1.]:
   var p=Vector3(s*1.081,1.222,2.883)
   _block(p,X*.063,Y*1.22,Z*.064,WALNUT)
   _lantern(p+Y*.66+Z*.19,.82)

func _dormer():
 # West-facing arched loft window with a standing-seam copper hood.
 var window=Vector3(-2.171,4.367,.802)
 var front=-X
 _block(window-front*.535,Z*.683,Y*.488,front*.506,"f4d491")
 _tri(window+.403*Y-Z*.695,window+.403*Y+Z*.695,window+.954*Y,front,"fff0bc")
 for s in [-1.,1.]:
  var slope=(s*Z-.759*Y).normalized()
  var n=(Y+.759*s*Z).normalized()
  var eave=window+.673*Y+.426*s*Z-.483*front
  _block(eave,slope*.567,n*.081,front*.728,WALNUT)
  _block(eave+n*.087,slope*.56,n*.039,front*.743,"62b3a4" if not _winter else "ebfafb")
  for seam in [-.462,-.028,.406]:
   _block(eave+n*.127+front*seam,slope*.572,n*.037,front*.036,"78d4bf" if not _winter else "fbf7f5")
   _rect(eave+n*.129+front*(seam+.064),slope*.552,front*.024,n,"267e82" if not _winter else "a2dbe5")
  _block(eave+front*.73,slope*.598,n*.074,front*.047,"f3a14c")
  _block(window+Z*s*.655+Y*.047,Z*.062,Y*.49,front*.051,WALNUT)
 var w=window+Y*.116
 _disc(w,Z*.529,Y*.513,front,INK,16)
 _disc(w+front*.022,Z*.44,Y*.437,front,HONEY,16)
 _disc(w+front*.044,Z*.369,Y*.369,front,"ffdf81",16)
 _rect(w+front*.052,Z*.381,Y*.042,front,WALNUT)
 _rect(w+front*.054,Z*.042,Y*.379,front,WALNUT)
 _block(window-Y*.404,Z*.812,Y*.098,front*.163,WALNUT)

func _lantern(p,size):
 var ring=size*.172
 _block(p,X*ring,Y*size*.214,Z*ring,"fc7441")
 _block(p,X*ring*1.04,Y*size*.142,Z*ring*1.04,"ffe575")
 for sign_ in [-1.,1.]:
  _block(p+Y*size*.237*sign_,X*ring*1.1,Y*size*.042,Z*ring*1.1,WALNUT)
 _block(p-Y*.326*size,X*.049*size,Y*.078*size,Z*.049*size,"e73732")

func _market(rank):
 # Canvas canopy with scalloped edges. A renovated stall gets sea-green sailcloth.
 var fabric=["d6373d","ee513e","f9744d"] if rank==0 else ["105b69","169b9d","4ccfb7"]
 var width=.424
 for s in [-1.,1.]:
  var f=Z*s
  for j in range(-4,5):
   var pos=j*width*X
   var stripe="fff1c5" if j%2 else fabric[1]
   var accent="fffadc" if j%2 else fabric[2]
   var dark="f7cf87" if j%2 else fabric[0]
   var last=pos+Y*3.312
   for k in range(1,6):
    var t=float(k)/5.
    var current=pos+Y*(3.312-.46*t-.382*t*t)+f*(1.421*t)
    var norm=(Y+f*(.283+.484*t)).normalized()
    var span=X*width*.5
    _panel(last-span,last+span,current+span,current-span,norm,stripe)
    _rect(last.lerp(current,.5)+norm*.009-X*.163,X*.014,(current-last)*.5,norm,accent)
    if abs(j)==4:
     var edge=X*sign(j)*width*.5
     _panel(last+edge,current+edge,current+edge-Y*.308,last+edge-Y*.308,X*sign(j),dark)
    last=current
   var lip=last+f*.01
   _rect(lip-Y*.136,X*.212,Y*.163,f,dark)
   _rect(lip-Y*.057+f*.016,X*.211,Y*.047,f,accent)
   for k in 6:
    var u=PI*k/6.
    var v=PI*(k+1)/6.
    var mid=lip-Y*.255
    _tri(mid,mid-.212*X*cos(u)-.186*Y*sin(u),mid-.212*X*cos(v)-.186*Y*sin(v),f,dark)
  var badge=f*.949+Y*2.993
  var normal=(Y*.541+f*.841).normalized()
  var up=(Y*.841-f*.541).normalized()
  _disc(badge+normal*.027,.533*X,.533*up,normal,"7f3834" if rank==0 else INK,16)
  _disc(badge+normal*.038,.464*X,.464*up,normal,LEMON,16)
  _disc(badge+normal*.049,.417*X,.417*up,normal,"155260",16)
  _wheat(badge+normal*.063,X*.643,up*.595,normal)
  var pole=X*s*1.816
  _block(pole+Y*2.47,X*.055,Y*.889,Z*.055,WALNUT)
  _block(pole+Y*3.36,X*.108,Y*.117,Z*.108,HONEY)
  _block(pole+Y*3.482,X*.069,Y*.065,Z*.069,LEMON)
  if rank>=2:
   for k in [-1.,1.]:
    var p=pole+Z*k*1.18
    _block(p+Y*2.226,X*.029,Y*.322,Z*.026,WALNUT)
    _lantern(p+Y*1.769,1.14)
  if rank>=3:
   _block(pole+Y*3.941,X*.04,Y*.562,Z*.04,WALNUT)
   _block(pole+Y*4.497,X*.084,Y*.092,Z*.084,LEMON)
 if rank>=3:
  for i in 11:
   var a=i/11.
   var b=(i+1.)/11.
   var p=Vector3(3.632*(a-.5),4.36-.365*sin(a*PI),0.)
   var q=Vector3(3.632*(b-.5),4.36-.365*sin(b*PI),0.)
   _rect((p+q)*.5,(q-p)*.5,Y*.022,Z,WALNUT)
   var tint=[CORAL,LEMON,"efa9b2","26b5b1",IVORY][i%5]
   for normal in [-Z,Z]:
    _tri(p+X*.019,q-X*.019,(p+q)*.5-Y*.411,normal,tint,1.27)

func _spire(sides,top,low,drop,radius,swatches,gilt):
 var half=tan(PI/sides)
 for i in sides:
  var forwards=Z.rotated(Y,i*TAU/sides)
  var side=X.rotated(Y,i*TAU/sides)
  var n=(forwards+Y*radius/drop).normalized()
  for j in 6:
   var a=j/6.
   var b=(j+1.)/6.
   var p=forwards*(radius*a)+Y*(top-drop*a)
   var q=forwards*(radius*b)+Y*(top-drop*b)
   var u=side*(radius*a*half)
   var w=side*(radius*b*half)
   var color=swatches[(j+i*2)%swatches.size()]
   if _winter:color="f0fbff" if j<3 else "a6d5dc"
   if j==0:_tri(p,q+w,q-w,n,color)
   else:_panel(p-u,p+u,q+w,q-w,n,color)
   var seam=q+n*.011
   _panel(seam-w,seam+w,seam+w-(q-p)*.123,seam-w-(q-p)*.123,n,
    "fff4e2" if _winter else swatches[0])
  if gilt:
   var edge=(forwards+side*half)*radius-Y*drop
   var crossbar=Vector3(edge.z,0.,-edge.x).normalized()
   var out=crossbar.cross(edge).normalized()
   _block(Y*top+edge*.5,crossbar*.042,edge*.5,out*.047,"ffae43")
  var foot=forwards*radius+Y*low
  _block(foot-Y*.035,side*half*radius,Y*.072,forwards*.034,WALNUT)
  if gilt:
   _block(foot+Y*.018,side*half*radius,Y*.031,forwards*.063,LEMON)
   _diamond(foot-Y*.158+forwards*.067,side*.167,Y*.207,forwards,"f2a43b")

func _mill(rank):
 _spire(8,7.36,5.66,1.7,2.003,["ab3631","e85b38","e75835","dd4935","ed6740"],rank>=3)
 _block(7.394*Y,.177*X,.184*Y,.173*Z,WALNUT)
 _block(7.571*Y,.145*X,.071*Y,.145*Z,HONEY)
 _block(7.904*Y,.04*X,.323*Y,.04*Z,INK)
 _block(8.274*Y,.083*X,.099*Y,.083*Z,LEMON)
 # A two-sided swallowtail pennant. Its free points sample a wind channel.
 for f in [Z,-Z]:
  var a=Y*8.201
  var b=Y*7.728
  _tri(a,b,Vector3(.848,7.979,0),f,"d73534",1.67)
  _tri(a,Vector3(.848,7.979,0),Vector3(1.211,8.127,0),f,"f75135",1.95,1.67)
  _tri(b,Vector3(.848,7.979,0),Vector3(1.138,7.692,0),f,"d8362d",1.95,1.67)
  _diamond(Y*7.965+X*.242+f*.017,Y*.131,X*.126,f,LEMON)
 for i in 8:
  var f=Z.rotated(Y,i*TAU/8.)
  var side=X.rotated(Y,i*TAU/8.)
  if rank>=1:
   var signboard=Y*3.285+f*2.089
   _rect(signboard,.327*side,.306*Y,f,WALNUT)
   _rect(signboard+.015*f,.279*side,.263*Y,f,"1c8187")
   _wheat(signboard+.03*f,side*.458,Y*.356,f)
  if rank>=2:
   var base=f*1.581+Y*4.893
   _rect(base,side*.368,.486*Y,f,"9a3e36")
   _tri(base+side*.368-Y*.484,base-side*.368-Y*.484,base-Y*.819,f,"9a3e36")
   _rect(base+f*.009,side*.299,.453*Y,f,"d84b2c")
   _star(base+f*.019,.225*side,.315*Y,f,IVORY,LEMON)
   _block(base+f*.059+Y*.465,.41*side,.052*Y,.042*f,LEMON)

func _sails(rank):
 for i in 4:
  var f=X.rotated(Z,i*PI*.5)
  var u=Y.rotated(Z,i*PI*.5)
  var outer=.416*f+3.926*u
  var border=LEMON if rank>=3 else CORAL
  for sign_ in [-1.,1.]:
   var n=Z*sign_
   var p=outer+n*.115
   _rect(p,.357*f,.254*u,n,"de4c3c" if rank<3 else "f69b33")
   _rect(p+n*.008-u*.184,.357*f,.032*u,n,IVORY)
   _diamond(p+n*.016,.114*f,.135*u,n,IVORY)
   if rank>=1:
    var badge=f*.407+u*2.611+n*.132
    _disc(badge,.352*f,.517*u,n,"bf732e")
    _disc(badge+n*.011,.315*f,.472*u,n,"215460")
    _wheat(badge+n*.02,f*.703,u*.614,n)
  if rank>=3:
   _block(.413*f+4.201*u,.48*f,.082*u,.104*Z,border)
   _block(.037*f+2.566*u+Z*.167,.044*f,1.646*u,.018*Z,"ffca4e")
 _disc(Z*.466,X*.507,Y*.507,Z,WALNUT,16)
 _disc(Z*.477,X*.434,Y*.434,Z,"fdaf48",16)
 _disc(Z*.488,X*.342,Y*.342,Z,"205263",16)
 _star(Z*.499,.327*X,.327*Y,Z,"fff69a","ffca39")

func _tower(rank):
 _spire(4,8.242,6.168,2.074,1.924,["164257","1b6d7e","287f8a","268289","22898c"],rank>=2)
 if rank>=3:
  _block(8.583*Y,.063*X,.432*Y,.063*Z,WALNUT)
  _block(8.584*Y,.137*X,.08*Y,.137*Z,LEMON)
 for i in 4:
  var front=Z.rotated(Y,i*PI*.5)
  var side=X.rotated(Y,i*PI*.5)
  var origin=Y*4.98+front*1.449
  if rank>=1:
   # Midnight enamel and gilt on all four sides of the working clock.
   _block(origin-front*.121,1.12*side,1.094*Y,.068*front,"a86536")
   _block(origin-front*.076,1.054*side,1.041*Y,.058*front,"154866")
  _disc(origin,.89*side,.89*Y,front,INK,24)
  _disc(origin+.008*front,.829*side,.829*Y,front,LEMON if rank>=1 else HONEY,24)
  _disc(origin+.012*front,.732*side,.732*Y,front,IVORY if rank>=1 else "edbe76",24)
  for k in 12:
   var ang=TAU*k/12.
   var rad=side*sin(ang)+Y*cos(ang)
   var tangent=side*cos(ang)-Y*sin(ang)
   var marker=origin+front*.023+.62*rad
   _diamond(marker,.055*tangent,(.109 if k%3==0 else .068)*rad,front,INK)
  _disc(origin+front*.119,.102*side,.102*Y,front,INK,8)
  if rank>=1:
   for t in [-1.,1.]:
    for d in [-1.,1.]:
     _star(origin+.781*(side*t+Y*d),side*.191,Y*.21,front,IVORY,LEMON)
   _block(Y*3.893+1.36*front,side*1.339,Y*.053,front*.043,LEMON)
  if rank>=2:
   # The airmail balcony carries an envelope sealed in red wax.
   _block(Y*3.656+1.509*front,side*1.735,Y*.092,front*.24,WALNUT)
   _block(Y*3.755+1.733*front,side*1.738,Y*.043,front*.045,HONEY)
   _block(Y*3.517+1.713*front,side*1.596,Y*.074,front*.035,"1b7379")
   for x in [-1.55,-.99,.99,1.55]:
    _block(Y*3.442+1.567*front,side*.061,Y*.165,front*.073,HONEY)
   var mail=Y*3.581+1.791*front
   _rect(mail,.394*side,.265*Y,front,INK)
   _rect(mail+front*.008,.336*side,.214*Y,front,"ffd177")
   var flap=mail+front*.015
   _tri(flap+.333*side+.214*Y,flap-.333*side+.214*Y,flap-Y*.073,front,IVORY)
   _disc(flap+front*.008,.082*side,.082*Y,front,CORAL,8)
  if rank>=3:
   var post=(front+side)*1.632
   _block(post+Y*4.583,side*.062,Y*1.513,front*.062,"8a6746")
   _lantern(post+Y*2.856,1.45)

func _instanced(parent,count):
 var material=StandardMaterial3D.new()
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material.vertex_color_use_as_albedo=true
 material.cull_mode=BaseMaterial3D.CULL_DISABLED
 var instances=MultiMesh.new()
 instances.transform_format=MultiMesh.TRANSFORM_3D
 instances.use_colors=true
 instances.mesh=_finish(material)
 instances.instance_count=count
 for i in count:instances.set_instance_color(i,Color.WHITE)
 var effect=MultiMeshInstance3D.new()
 parent.add_child(effect)
 effect.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 effect.multimesh=instances
 return effect

func _billows(v):
 # Layered paper curls with a cooler underside.
 _disc(O,X*.89,Y*.85,Z,"dac5b7",9)
 _disc(Y*.117+Z*.018,X*.88,Y*.817,Z,"fff4da",9)
 _disc(X*.531-Y*.161+Z*.024,X*.47,Y*.479,Z,"fff8dd",8)
 _disc(-X*.553-Y*.229+Z*.034,X*.518,Y*.483,Z,"ffedcf",8)
 _disc(-X*.25+Y*.577+Z*.05,X*.231,Y*.123,Z,"fffdfa",7)
 return _instanced(v.houses.cottage,5)

func _swallows(v):
 # Each instance is one wing and half of the forked tail.
 _tri(O,X*.105-Z*.287,X*.498-Z*.418,Y,"26314c")
 _tri(O,X*.446-Z*.098,X*.498-Z*.418,Y,"26314c")
 _tri(X*.446-Z*.098,X*.498-Z*.418,X*.913+Z*.061,Y,"253349")
 _tri(X*.47-Z*.119,X*.49-Z*.344,X*.77-Z*.021,Y,"fdf0cb")
 _tri(X*.123-Z*.262,-Z*.54,O,Y,"26314c")
 _tri(X*.128-Z*.166,X*.194+Z*.411,O,Y,"27324a")
 return _instanced(v.home,6)

func _compass(v):
 # Paper-cut light on the weathervane stays legible at every camera angle.
 _disc(O,X*.564,Y*.564,Z,"a34226",24)
 _disc(Z*.012,X*.518,Y*.518,Z,"ffc448",24)
 _disc(Z*.022,X*.46,Y*.46,Z,"1a485d",24)
 _star(Z*.034,X*.823,Y*.95,Z,"b94c27","c46923")
 _star(Z*.045,X*.716,Y*.836,Z,"fff9ac","ffb728")
 _star(Z*.056,X*.35,Y*.415,Z,"fffef4","ffffdb")
 for a in [-1.,1.]:
  for b in [-1.,1.]:
   _diamond(X*(a*.482)+Y*(b*.482),.066*X,.103*Y,Z,"fff49b")
 return _instanced(v.houses.tower,1)

func _in_view(cam,p,margin):
 if cam.projection!=Camera3D.PROJECTION_ORTHOGONAL:return true
 var offset=cam.to_local(p)
 var half=cam.size*.5
 if abs(offset.y)>half+margin:return false
 return abs(offset.x)<=half*cam.get_viewport().get_visible_rect().size.aspect()+margin

func _animate(v):
 var t=v.time
 var face=v.camera.transform.basis
 if _levels[3]>=3:
  var tip=Y*9.106
  _beacon.visible=_in_view(v.camera,v.houses.tower.position+tip,1.1)
  if _beacon.visible:
   var pulse=.904+.057*sin(2.44*t)
   _beacon.multimesh.set_instance_transform(0,Transform3D(face*pulse,tip))
 var chimney=Vector3(-1.86,5.217+(.574 if _levels[0]>=2 else 0.),-.7)
 _smoke.visible=_in_view(v.camera,v.houses.cottage.position+chimney,3.7)
 if _smoke.visible:
  var tint=Color("9389a5").lerp(Color.WHITE,v.game.farm.daylight())
  for i in 5:
   var u=fposmod(t*.268+i*.2,1.)
   var size=.268*(.75+.74*sin(u*PI))*(1.-smoothstep(.689,1.,u))
   var offset=Vector3(u*.71+.192*cos(6.7*u+t*.74),u*2.642,u*.413)
   _smoke.multimesh.set_instance_transform(i,Transform3D(face*maxf(.001,size),chimney+offset))
   _smoke.multimesh.set_instance_color(i,tint)
 var pass_time=fposmod(t+20.,41.)
 var path=Vector3(-27.+5.35*pass_time,6.,-1.-.95*pass_time)
 _birds.visible=pass_time<10.2 and v.s.hour>5. and v.s.hour<20. and not v.title and _in_view(v.camera,path,4.2)
 if not _birds.visible:return
 for k in 3:
  var phase=t*8.1+k*1.35
  var at=path+Vector3(-k*1.37,.35*k+.252*sin(phase*.45),(1 if k==2 else -1)*k*.921)
  var angle=.44+.65*sin(phase)
  for i in 2:
   var mirror=1.-2.*i
   var wing=Basis(Y,-1.39)*Basis(Z,angle*mirror)*Basis.from_scale(Vector3(mirror,.9,1.)*.45)
   _birds.multimesh.set_instance_transform(2*k+i,Transform3D(wing,at))
