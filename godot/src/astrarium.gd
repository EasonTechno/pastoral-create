extends RefCounted
## Working ornaments for the mill, bridge and observatory. Static parts are
## baked once. All turning parts use the same axle angle, not separate timers.
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const O = Vector3.ZERO
const INK = "202c40"
const TEAL = "145261"
const LACQUER = "238582"
const GILT = "f2b64e"
const LIGHT = "ffe6a0"
const BRONZE = "b96737"
const WOOD = "67383a"
const RED = "cf3e34"
const CREAM = "fff3c2"
const WINDOW = "ffda72fd"
var drives = []
var sphere
var key_winder
var paddle
var wing_material
var ferry
var crests=[]
var phase=0.
var last=0.
var screw
var blades
var glaze=ShaderMaterial.new()
var egret
var feathers=[]
var pendulums=[]
var bezel

func _mount(d, v, parent, at, facing=Basis.IDENTITY, shadow=false):
 var part=MeshInstance3D.new()
 part.mesh=d._finish(v.palette.plain)
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 part.transform=Transform3D(facing,at)
 parent.add_child(part)
 return part

func _axle(part,ratio):
 drives.append([part,part.basis,ratio])
 return part

func _circle(d, c, a, b, inner, outer, hue, count=32):
 var n=a.cross(b).normalized()
 var last=a
 for i in range(1,count+1):
  var t=i*TAU/count
  var cur=a*cos(t)+b*sin(t)
  d._panel(c+inner*last,c+outer*last,c+outer*cur,c+inner*cur,n,hue)
  last=cur

func _pipe(d,p,q,r,hue,steps=8):
 var axis=(q-p).normalized()
 var a=axis.cross(X if absf(axis.dot(Y))>.94 else Y).normalized()
 var b=a.cross(axis)
 var last=r*a
 for i in range(1,steps+1):
  var t=i*TAU/steps
  var cur=r*(a*cos(t)+b*sin(t))
  d._panel(p+last,p+cur,q+cur,q+last,(last+cur).normalized(),hue)
  last=cur

func _tube(d,p,q,r):
 var axis=(q-p).normalized()
 _pipe(d,p,q,r,BRONZE)
 for a in [p,q]:
  var towards=axis if a==p else -axis
  _pipe(d,a,a+towards*r*.88,r*1.33,INK)
  _pipe(d,a+towards*r*.16,a+towards*r*.59,r*1.38,GILT)

func _cog(d,c,r,n,spokes=6,face=GILT):
 # Plane faces out of local +Z so wheels can be hung on any wall.
 var tooth=r*PI/n
 var thick=minf(r*.129,.1)
 var back=c-Z*thick
 _circle(d,back,Y,X,r*.66,r*.94,WOOD,n*2)
 _pipe(d,back,c,r*.95,WOOD,n*2)
 _circle(d,c,X,Y,r*.65,r*.96,INK,n*2)
 _circle(d,c+Z*.009,X,Y,r*.706,r*.938,face,n*2)
 _circle(d,c+Z*.018,X,Y,r*.803,r*.843,LIGHT,n*2)
 for i in n:
  var a=X.rotated(Z,TAU*i/n)
  var b=Y.rotated(Z,TAU*i/n)
  d._block(c+a*(r-.08*tooth)-Z*thick*.46,a*(.44*tooth),b*.516*tooth,Z*thick*.46,BRONZE)
  d._rect(c+a*(r-.08*tooth)+Z*.011,a*.44*tooth,b*.483*tooth,Z,face)
  d._rect(c+a*(r+.28*tooth)+Z*.018,a*.078*tooth,b*.466*tooth,Z,LIGHT)
 for i in spokes:
  var a=X.rotated(Z,TAU*i/spokes)
  var b=Y.rotated(Z,TAU*i/spokes)
  d._block(c+a*(r*.432)-Z*thick*.57,a*r*.277,b*r*.078,Z*thick*.306,BRONZE)
  d._rect(c+a*(r*.45),a*r*.249,b*r*.055,Z,face)
  d._diamond(c+a*(r*.819)+Z*.022,a*r*.089,b*r*.067,Z,WOOD)
 d._disc(c+Z*.021,X*r*.26,Y*r*.26,Z,INK)
 d._disc(c+Z*.031,X*r*.209,Y*r*.209,Z,LIGHT)
 d._disc(c+Z*.046,X*r*.149,Y*r*.149,Z,TEAL)
 d._diamond(c+Z*.057,X*r*.103,Y*r*.137,Z,CREAM)

func _mill(d,v):
 var base=v.houses.mill
 var east=Basis(Y,PI*.5)
 # Copper straps wrap the wall. A cast cradle carries two meshed pinions.
 for j in 8:
  var a=Z.rotated(Y,j*PI/4.)
  var b=X.rotated(Y,j*PI/4.)
  var tint=TEAL if j%2 else "123f51"
  for row in 2:
   var p=(1.819-.24*row)*a+(2.846+2.64*row)*Y
   d._block(p,a*.081,b*.414*(1.9-.24*row),Y*.157,tint)
   d._block(p+.138*Y,a*.107,b*.414*(1.914-.24*row),Y*.035,GILT)
   d._block(p-.156*Y,a*.097,b*.414*(1.914-.24*row),Y*.037,BRONZE)
   for k in [-1,0,1]:
    d._diamond(p+.101*a+b*.507*k,b*.06,Y*.079,a,LIGHT)
 for sign_ in [1.,-1.]:
  var point=Vector3(1.806,2.16,sign_*.527)
  _tube(d,point-X*.382,point+X*.269,.121)
  _tube(d,point+X*.269-Y*.104,point+X*.269+Y*1.764,.106)
  _tube(d,point+X*.269+Y*1.688,point-X*.451+Y*1.688,.116)
 for z in [-1.08,1.08]:
  var p=Vector3(1.95,.382,z)
  d._block(p,X*.097,Y*.42,Z*.146,TEAL)
  d._block(p+Y*.399,X*.13,Y*.084,Z*.172,GILT)
 _tube(d,Vector3(1.53,1.235,0),Vector3(3.856,1.235,0),.159)
 for j in 2:
  var pos=Vector3(2.303,3.918+j*.63,-j*1.123)
  _tube(d,pos-1.364*X,pos,.12)
  d._disc(pos-.136*X,-Z*.61,Y*.61,X,TEAL,16)
 _mount(d,v,base,O)
 # Paddle ends enter the river at y = -.295. Two independent ring faces
 # and bevels keep the shape legible when the survey camera is reversed.
 for side in [-1.,1.]:
  var z=Z*.477*side
  _circle(d,z,X,Y*side,1.227,1.466,WOOD)
  _circle(d,z+Z*.012*side,X,Y*side,1.285,1.442,BRONZE)
  _circle(d,z+Z*.019*side,X,Y*side,1.378,1.433,LIGHT)
  _circle(d,z+Z*.031*side,X,Y*side,.49,.608,GILT,24)
  for i in 8:
   var a=X.rotated(Z,TAU*i/8)
   var b=Y.rotated(Z,TAU*i/8)
   d._block(z*.831+.663*a,.657*a,.11*b,.082*Z,WOOD)
   d._rect(z+.848*a,.467*a,.036*b,side*Z,BRONZE)
   d._diamond(z+.047*Z*side+1.328*a,.081*a,.066*b,side*Z,CREAM)
 for i in 16:
  var a=X.rotated(Z,TAU*i/16.)
  var b=Y.rotated(Z,TAU*i/16.)
  var p=1.512*a
  d._block(p,a*.19,b*.064,Z*.519,TEAL)
  d._block(p+.129*a,a*.053,b*.086,Z*.555,GILT if i%2 else BRONZE)
  d._rect(p+.193*a,b*.083,Z*.548,a,LIGHT)
  d._rect(p+.088*b,a*.106,Z*.426,b,LACQUER)
 _cog(d,Z*.527,.564,12,4)
 _pipe(d,-.54*Z,.55*Z,.18,INK)
 paddle=_axle(_mount(d,v,base,Vector3(3.15,1.235,0),east,true),-1.)
 for j in 2:
  _cog(d,O,.823 if not j else .467,16 if not j else 9,5, GILT if not j else "e38540")
  var pos=Vector3(2.337,3.918+j*.63,-j*1.123)
  _axle(_mount(d,v,base,pos,east),1. if not j else -16./9.)
 var face=Vector3(0.,5.1,2.288)
 _cog(d,O,1.42,28,8)
 _axle(_mount(d,v,base,face),-.5)
 _cog(d,O,.52,10,5,BRONZE)
 _axle(_mount(d,v,base,face+Vector3(0,-1.938,0)),1.4)
 _wings(v)
 _cog(d,O,.837,16,4)
 d._disc(Z*.084,X*.608,Y*.608,Z,INK,20)
 _circle(d,Z*.095,X,Y,.439,.557,GILT,20)
 d._disc(Z*.108,X*.426,Y*.426,Z,TEAL,20)
 d._star(Z*.117,X*.454,Y*.454,Z,CREAM,GILT)
 _mount(d,v,v.rotor,Z*.312)

func _wings(v):
 # Single cel pass for both sides of four individually drawn wings.
 var verts=PackedVector3Array()
 var uv=PackedVector2Array()
 var ix=PackedInt32Array()
 for j in 4:
  var a=X.rotated(Z,j*PI*.5)
  var b=Y.rotated(Z,j*PI*.5)
  var k=verts.size()
  for pt in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
   verts.append(a*(pt.x*1.99-.248)+b*(4.563-pt.y*4.563)+Z*.193)
   uv.append(pt)
  ix.append_array([k,k+1,k+2,k,k+2,k+3])
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=verts
 arrays[Mesh.ARRAY_TEX_UV]=uv
 arrays[Mesh.ARRAY_INDEX]=ix
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 wing_material=ShaderMaterial.new()
 wing_material.shader=preload("res://assets/feathers.gdshader")
 wing_material.set_shader_parameter("paint",preload("res://assets/sunwing.svg"))
 mesh.surface_set_material(0,wing_material)
 blades=MeshInstance3D.new()
 blades.mesh=mesh
 blades.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
 v.rotor.add_child(blades)
 v.rotor.multimesh.visible_instance_count=0

func install(d,v):
 _mill(d,v)
 _dome(d,v)
 _market(d,v)
 _bridge(d,v)
 _enamel(d,v)
 _aviary(d,v)
 _escapement(d,v)

func animate(d,v,rank):
 _voyage(d,v)
 sphere.rotation.y=-TAU*v.s.hour/24.
 key_winder.rotation.y=.43+sin(v.time*.643)*.413
 # The source axle wraps at PI. Integrating only its shortest delta
 # keeps all the non-integer gear ratios continuous at that boundary.
 var angle=v.rotor.rotation.z
 phase=fposmod(phase+wrapf(angle-last,-PI,PI),TAU*90.)
 last=angle
 for drive in drives:
  drive[0].basis=drive[1]*Basis(Z,phase*drive[2])
 v.fields.material.set_shader_parameter("paddle",phase*3.5)
 var sun=v.game.farm.daylight()
 glaze.set_shader_parameter("sunlight",sun)
 glaze.set_shader_parameter("snow",float(d._winter))
 glaze.set_shader_parameter("cloud",0. if v.game.farm.weather()=="sun" else .91)
 glaze.set_shader_parameter("clock",v.time)
 # Clockwork egret at the old river lamp. Folding the two wings
 # leaves the runner and the cast bird's feet on the same pivot.
 var still="settings" in v.game and v.game.settings.get("reduced",false)
 var flutter=0. if still else smoothstep(.52,.92,cos(.473*v.time))
 var flap=.209+(.25+.65*sin(v.time*7.46))*flutter
 for i in 2:feathers[i].rotation.z=(1.-i*2.)*flap
 egret.rotation.y=-.94 if still else -.94+.32*sin(.76*v.time)
 var repaired=int(v.s.get("story",{}).get("chapter",0))>=8
 for bob in pendulums:bob.rotation.z=.357*sin(v.time*3.14159) if repaired else .11
 bezel.rotation.z=phase*.8
 wing_material.set_shader_parameter("daylight",sun)
 wing_material.set_shader_parameter("evening",4.*sun*(1.-sun))
 wing_material.set_shader_parameter("rank",float(rank))

func _ball(d,c,r,tints,steps=14):
 # Latitude bands form an opaque glass globe with drawn, two-step reflections.
 for j in range(5):
  var u=(j/5.-.5)*PI
  var w=((j+1)/5.-.5)*PI
  for i in range(steps):
   var a=Z.rotated(Y,i*TAU/steps)
   var b=Z.rotated(Y,(i+1)*TAU/steps)
   var normal=((a+b)*.5*cos((u+w)*.5)+Y*sin((u+w)*.5)).normalized()
   var color=tints[j]
   if i==1 and j in [2,3]:color=CREAM
   elif i==3 and j==3:color=LIGHT
   d._panel(c+r*(a*cos(u)+Y*sin(u)),c+r*(b*cos(u)+Y*sin(u)),
    c+r*(b*cos(w)+Y*sin(w)),c+r*(a*cos(w)+Y*sin(w)),normal,color)

func _dome(d,v):
 # A mechanical planetarium built into the east pitch of the cottage roof.
 var house=v.houses.cottage
 var p=Vector3(1.742,4.954,.364)
 var vault=p+Y*.243
 _pipe(d,p-1.79*Y,p,.975,TEAL,16)
 for j in 16:
  var a=Z.rotated(Y,j*TAU/16.)
  var b=X.rotated(Y,j*TAU/16.)
  var port=p+.993*a-Y*.393
  d._block(port,.069*b,.517*Y,.06*a,BRONZE)
  d._rect(port+.065*a,.03*b,.401*Y,a,LIGHT)
  var window=p+.971*a-.474*Y+.197*b
  d._rect(window,.137*b,.39*Y,a,INK)
  d._rect(window+.023*a,.111*b,.337*Y,a,WINDOW)
  d._rect(window+.026*a,.121*b,.018*Y,a,WOOD)
 _pipe(d,p-.19*Y,p+.126*Y,1.075,INK,16)
 _pipe(d,p-.159*Y,p-.056*Y,1.091,GILT,16)
 _pipe(d,p+.082*Y,p+.167*Y,1.125,BRONZE,16)
 _circle(d,p+.167*Y,Z,X,.788,1.125,GILT,16)
 _ball(d,vault,.915,["15475b","166775","21818e","48adad","8bdfca"],16)
 for i in 8:
  var a=X.rotated(Y,i*PI*.25)
  var b=a.cross(Y)
  for j in 5:
   var u=PI*.1*j
   var w=PI*.1*(j+1)
   var n=a*cos(u)+Y*sin(u)
   var m=a*cos(w)+Y*sin(w)
   var l=vault+.935*n
   var h=vault+.935*m
   d._panel(l-.036*b,l+.036*b,h+.036*b,h-.036*b,(n+m).normalized(),GILT)
 _pipe(d,vault+.868*Y,vault+1.048*Y,.16,BRONZE)
 _mount(d,v,house,O)
 # The orbital ring turns on the same simulated time as the village clock.
 var a=X.rotated(Z,.41)
 var b=Z.rotated(a,.23)
 var normal=a.cross(b).normalized()
 for side in [-1.,1.]:
  _circle(d,O,a,b*side,1.086,1.187,WOOD,32)
  _circle(d,normal*.018*side,a,b*side,1.096,1.166,GILT,32)
 _ball(d,a*1.138,.26,["94372a",RED,"fd973a",GILT,CREAM],10)
 _ball(d,a*-.999+b*.538,.157,[INK,TEAL,LACQUER,LIGHT,CREAM],10)
 _ball(d,Y*1.062,.154,[BRONZE,GILT,LIGHT,CREAM,CREAM],8)
 sphere=_mount(d,v,house,vault)
 # A small astronomical dial on the southern gable.
 var c=Vector3(0,4.042,2.285)
 d._disc(c,.707*X,.707*Y,Z,INK,24)
 _circle(d,c+.02*Z,X,Y,.53,.668,GILT,24)
 d._disc(c+.032*Z,.501*X,.501*Y,Z,TEAL,24)
 for j in 8:
  var f=X.rotated(Z,j*TAU/8.)
  d._diamond(c+.049*Z+.584*f,.065*f,.064*Y.rotated(Z,j*TAU/8.),Z,BRONZE)
 d._star(c+.055*Z,X*.441,Y*.489,Z,LIGHT,WINDOW)
 _mount(d,v,house,O)

func _market(d,v):
 var market=v.houses.market
 # Brass butterfly key, visible from both sides. A riveted stem grounds
 # the winding silhouette and keeps cloth clear of the rotating lobes.
 _pipe(d,3.24*Y,3.561*Y,.258,INK)
 _pipe(d,3.446*Y,3.52*Y,.278,GILT)
 _pipe(d,3.52*Y,3.94*Y,.105,BRONZE)
 _mount(d,v,market,O)
 for side in [-1.,1.]:
  var c=X*side*.424+Y*.314
  _pipe(d,c-.069*Z,c+.069*Z,.452,BRONZE,18)
  _pipe(d,c-.069*Z,c+.069*Z,.256,WOOD,18)
  for face in [-1.,1.]:
   var p=c+.07*face*Z
   _circle(d,p,X,face*Y,.237,.481,WOOD,18)
   _circle(d,p+.013*Z*face,X,face*Y,.264,.453,GILT,18)
   _circle(d,p+.021*Z*face,X,face*Y,.347,.412,LIGHT,18)
   d._diamond(p+side*.361*X+.028*Z*face,.084*X,.106*Y,face*Z,BRONZE)
 for face in [-1.,1.]:
  var p=.133*Z*face+.165*Y
  d._diamond(p,.271*X,.396*Y,face*Z,INK)
  d._diamond(p+.013*face*Z,.189*X,.333*Y,face*Z,GILT)
  d._diamond(p+.026*face*Z,.105*X,.179*Y,face*Z,RED)
 key_winder=_mount(d,v,market,3.817*Y)

func _bridge(d,v):
 # Curved teal rails, lanterns reflected by the water shader, gilded pegs.
 for side in [-1.,1.]:
  var out=Z*side
  for j in 16:
   var u=j/16.
   var w=(j+1)/16.
   var p=out*1.357+5.692*X*(u-.5)+Y*(.839+.396*sin(u*PI))
   var q=out*1.357+5.692*X*(w-.5)+Y*(.839+.396*sin(w*PI))
   var rise=((q-p).cross(Z)).normalized()
   d._block((p+q)*.5,.514*(q-p),.082*rise,.111*out,TEAL)
   d._block((p+q)*.5+Y*.059,.514*(q-p),.034*rise,.113*out,GILT)
   var post=(p+q)*.5
   var h=(post.y-.448)*.5
   d._block(post-h*Y,.036*X,h*Y,.045*out,TEAL)
   if j%4 in [1,2]:
    d._diamond(post-h*Y+.05*out,.079*X,.11*Y,out,LIGHT)
  for k in [-2,-1,0,1,2]:
   var at=X*(k*1.423)+out*1.354
   var end=at+Y*(.839+.396*cos(k*.25*PI))
   d._block((end+at)*.5,.14*X,.5*(end-at),.132*out,TEAL)
   d._block(end-.021*Y,.158*X,.076*Y,.158*out,BRONZE)
   d._block(end+.033*Y,.172*X,.037*Y,.172*out,LIGHT)
   if abs(k)==1:continue
   var rise=.192 if k==0 else .58
   var top=end+Y*rise
   _pipe(d,end,top,.082,INK)
   _pipe(d,top,top+.407*Y,.169,WINDOW)
   _pipe(d,top-.047*Y,top+.037*Y,.214,WOOD)
   _pipe(d,top+.337*Y,top+.431*Y,.218,TEAL)
   for i in 8:
    var a=Z.rotated(Y,i*TAU/8.)
    var b=Z.rotated(Y,(i+1)*TAU/8.)
    d._tri(top+.431*Y+.221*a,top+.431*Y+.221*b,top+.647*Y,(a+b+Y).normalized(),GILT if i%2 else LIGHT)
  var crest=out*1.502+Y*.564
  d._disc(crest,X*.549,Y*.584,out,INK,20)
  _circle(d,crest+out*.014,X,Y*side,.394,.502,GILT,20)
  d._star(crest+out*.023,X*.345,Y*.443,out,WINDOW,LIGHT)
  d._block(out*1.486-.09*Y,2.8*X,.068*Y,.044*out,TEAL)
  d._block(out*1.534-.124*Y,2.8*X,.023*Y,.019*out,GILT)
 _mount(d,v,v.home,Vector3(9.5,0,-4))

func _zeppelin(d,v):
 # The real-world model uses the ten canvas gores and copper keel drawn
 # in the dockyard. It costs no geometry until the first actual launch.
 const GORES=["efb855","ffdf98","ce4f33","f4aa4f","148988"]
 var balloon=Y*.63
 for j in 10:
  var a=PI*j/10.
  var b=PI*(j+1.)/10.
  var start=balloon-X*2.356*cos(a)
  var end=balloon-X*2.356*cos(b)
  var r=.836*sin(a)
  var w=.836*sin(b)
  var tint=GORES[mini(j,9-j)]
  var seam=GILT if j in [1,3,7,9] else WOOD
  for k in 16:
   var h=Y.rotated(X,k*TAU/16.)
   var u=Y.rotated(X,(k+1)*TAU/16.)
   var n=((u+h)*.5*sin((a+b)*.5)-X*.392*cos((a+b)*.5)).normalized()
   d._panel(start+h*r,end+h*w,end+u*w,start+u*r,n,tint)
   if j:
    d._panel(start+h*(r+.012)-X*.017,start+h*(r+.012)+X*.017,
     start+u*(r+.012)+X*.017,start+u*(r+.012)-X*.017,n,seam)
   if k in [1,14]:
    var p=start.lerp(end,.305)+h.lerp(u,.47)*lerpf(r,w,.305)
    d._rect(p+.021*n,(end+u*w-start-u*r)*.185,(h-u)*w*.046,n,LIGHT)
 for sign_ in [-1.,1.]:
  var side=Z*sign_
  for j in range(1,10):
   var a=PI*j/10.
   var b=PI*(j+1.)/10.
   var p=balloon-X*2.356*cos(a)+side*.836*sin(a)
   var q=balloon-X*2.356*cos(b)+side*.836*sin(b)
   d._block((p+q)*.5,(q-p)*.504,.056*Y,.019*side,INK)
   d._rect((p+q)*.5+.027*side,(q-p)*.494,.029*Y,side,GILT)
  var plate=balloon+.885*side
  d._disc(plate,X*.47,Y*.47,side,WOOD,24)
  d._disc(plate+.01*side,X*.43,Y*.43,side,LIGHT,24)
  d._disc(plate+.02*side,X*.394,Y*.394,side,TEAL,24)
  for j in [-2,-1,0,1,2]:
   var start=balloon+X*(.86*j)+side*.57
   var end=Y*-.802+X*(.75*j)+side*.451
   _pipe(d,start,end,.039,BRONZE,5)
   _pipe(d,end,end+.142*Y,.058,GILT,6)
  # Keel, five framed hatchways and glowing portholes.
  for j in 5:
   var frame=X*(j-2)*.602-Y*.905+.458*side
   d._rect(frame,.304*X,.266*Y,side,BRONZE)
   d._rect(frame+.014*side,.266*X,.231*Y,side,TEAL)
   d._disc(frame+.028*side,.145*X,.145*Y,side,GILT,10)
   d._disc(frame+.046*side,.101*X,.101*Y,side,WINDOW,10)
  var bow=1.524*X
  d._panel(bow-.66*Y+.447*side,bow+.721*X-.49*Y,bow+.164*X-1.275*Y,bow+.44*side-1.275*Y,side+X,WOOD)
  d._tri(bow-.609*Y+.447*side,bow+.734*X-.447*Y,bow+.227*X-.772*Y+.327*side,X+side,GILT)
  d._panel(bow+.055*X-.571*Y+.424*side,bow+.436*X-.463*Y,bow+.291*X-.11*Y,bow-.07*X-.24*Y+.362*side,side+X,"6cdbcf")
  d._tri(bow-.236*Y+.391*side,bow+.328*X-.074*Y,bow-.392*X-.117*Y,Y,TEAL)
  d._tri(bow-.236*Y+.391*side,bow-.392*X-.117*Y,bow-.472*X-.661*Y+.373*side,side,TEAL)
  d._rect(bow-.067*X-.376*Y+.413*side,.036*X,.185*Y,side,GILT)
 d._block(-Y*.967,1.529*X,.33*Y,.452*Z,WOOD)
 d._block(-Y*.629,1.582*X,.061*Y,.489*Z,GILT)
 d._block(-Y*1.27,1.522*X,.051*Y,.451*Z,BRONZE)
 d._block(-Y*1.36,1.325*X,.097*Y,.349*Z,INK)
 _pipe(d,-1.479*X-.929*Y,-2.016*X-.929*Y,.105,BRONZE)
 for sign_ in [-1.,1.]:
  _ball(d,balloon+X*sign_*2.312,.116,[BRONZE,GILT,LIGHT,CREAM,CREAM],8)
  var anchor=balloon-2.16*X
  var point=anchor-X*1.024+.339*Y*sign_
  var notch=anchor-X*.84
  for normal in [-Z,Z]:
   d._tri(anchor,point,notch,normal,"c84035" if sign_>0 else "a43530",1.7,1.)
   d._tri(anchor+.055*normal,point+.055*normal,point+.055*normal-sign_*.044*Y,normal,LIGHT,1.7,1.7)
 ferry=_mount(d,v,v.home,O)
 ferry.name="WindPacket"
 _cog(d,O,.293,12,4)
 var emblem=_mount(d,v,ferry,balloon+Z*.921)
 _cog(d,O,.293,12,4)
 var rear=_mount(d,v,ferry,balloon-Z*.921,Basis(Y,PI))
 for sign_ in [-1.,1.]:
  var a=Y*sign_
  for n in [X,-X]:
   d._panel(O,.674*a-.113*Z,.853*a,.608*a+.093*Z,n,"ae342d")
   d._rect(.683*a+.014*n,.047*a,.082*Z,n,LIGHT)
 _ball(d,O,.132,[WOOD,BRONZE,GILT,LIGHT,CREAM],8)
 screw=_mount(d,v,ferry,-1.991*X-.929*Y)
 crests=[emblem,rear]

func _voyage(d,v):
 var trip=v.s.get("airship",{}).get("trip",{})
 if trip.is_empty():
  if ferry:ferry.visible=false
  return
 if not ferry:_zeppelin(d,v)
 # High elliptical route over the east bank. On close-up construction
 # views it stays out of the way of touch targets and the working field.
 var t=v.time*.146
 var path=Vector3(17.+7.*sin(t),9.48+.239*sin(t*7.),-5.1+6.25*cos(t))
 ferry.visible=(not v.survey or v.survey_size>=11.) and d._in_view(v.camera,path,3.5)
 if not ferry.visible:return
 ferry.position=path
 ferry.rotation=Vector3(.075*sin(t*4.3),atan2(6.25*sin(t),7.*cos(t)),.047*cos(t*5.3))
 screw.rotation.x=t*57.
 for badge in crests:badge.rotation.z=t*4.8

# Dress the existing machine MultiMeshes once before the first chunk loads.
# Their placement ghosts, walking mode and survey mode share the same parts.
func _part(parts,pos,span,hue,frame=Basis.IDENTITY):
 parts.append([Transform3D(frame*Basis.from_scale(span),pos),Color(hue)])

func finish_tools(shapes):
 const TRIM={"293b51":"263342","496279":"87462f","20596b":"125563","26958b":"247a74",
  "8afff6":"ffda72fd","e9a23d":"ecaa46","ffdc77":"ffe098","93adc2":"cf9659",
  "bc693b":"b95a31","db7242":"ef9e46","192737":"1a2734","a74734":"a4342d"}
 for id in ["miner","furnace","solar","generator","assembler","smelter","sprinkler","harvester",
   "deepMiner","foundry","compressor","battery","reactor","refinery","belt","cable","fastBelt",
   "chest","ironBox","boiler"]:
  for part in shapes[id]:
   var tone=part[1].to_html(false)
   if TRIM.has(tone):part[1]=Color(TRIM[tone])
 # A sun collector opening like a golden flower. The centre and every
 # faceted mirror remain inside the same one-tile footprint.
 var panel=shapes.solar
 panel.resize(5)
 var head=Vector3(0.,.776,.0)
 var lean=Basis(X,.58)
 for i in 8:
  var leaf=lean*Basis(Y,i*PI*.25)
  _part(panel,head+leaf.z*.303,Vector3(.203,.079,.383),BRONZE,leaf)
  _part(panel,head+leaf.z*.314+leaf.y*.043,Vector3(.157,.036,.331),GILT,leaf)
  _part(panel,head+leaf.z*.326+leaf.y*.065,Vector3(.117,.028,.235),TEAL if i%2 else LACQUER,leaf)
  _part(panel,head+leaf.z*.402+leaf.y*.084,Vector3(.096,.016,.026),CREAM,leaf)
 for i in 2:
  var boss=lean*Basis(Y,i*PI*.25)
  _part(panel,head+boss.y*.071,Vector3(.327,.113,.323),INK,boss)
  _part(panel,head+boss.y*.14,Vector3(.268,.045,.268),GILT,boss)
 _part(panel,head+lean.y*.173,Vector3(.151,.038,.151),WINDOW,lean*Basis(Y,PI*.25))
 for side in [-1.,1.]:
  _part(panel,Y*.37+X*.221*side,Vector3(.098,.516,.125),LACQUER,Basis(Z,-.85*side))
  _part(shapes.furnace,Y*.768+Z*.385*side,Vector3(.819,.065,.048),GILT)
  _part(shapes.furnace,Y*.224+Z*.385*side,Vector3(.819,.071,.048),GILT)
  _part(shapes.miner,Y*.963+X*.388*side,Vector3(.106,.158,.568),GILT)
  _part(shapes.miner,Y*.594+X*.406*side,Vector3(.068,.381,.106),BRONZE)
  _part(shapes.chest,Y*.59+X*.319*side,Vector3(.058,.204,.826),GILT)
 _part(shapes.chest,Y*.749,Vector3(.32,.062,.317),TEAL,Basis(Y,PI*.25))
 _part(shapes.chest,Y*.796,Vector3(.242,.052,.237),GILT,Basis(Y,PI*.25))
 _part(shapes.chest,Y*.825,Vector3(.118,.037,.114),WINDOW)
 # Twin copper flues rise next to the furnace's original square chimney.
 for i in 2:
  var c=Vector3(.247,1.056,-.123+.235*i)
  _part(shapes.furnace,c,Vector3(.119,.325,.121),TEAL)
  _part(shapes.furnace,c+Y*.156,Vector3(.183,.065,.179),GILT)
  _part(shapes.furnace,c+Y*.192,Vector3(.113,.027,.113),INK)

func _enamel(d,v):
 # A separate thin shell catches the light on scalloped tiles. It follows
 # the same season and is parented to the original visibility controls.
 glaze.shader=preload("res://assets/art_glaze.gdshader")
 var house=v.houses.cottage
 for direction in [-1.,1.]:
  var side=direction*X
  var slope=(side-.817*Y).normalized()
  var n=(Y+.817*side).normalized()
  var peak=5.455*Y+n*.142
  var foot=peak+slope*4.116
  d._rect((peak+foot)*.5,(foot-peak)*.5,Z*2.339,n,"217e81")
 _mount(d,v,house,O).material_override=glaze
 for pick in 2:
  var parent=v.houses.mill if pick==0 else v.houses.tower
  var sides=8 if pick==0 else 4
  var apex=7.405 if pick==0 else 8.288
  var drop=1.7 if pick==0 else 2.074
  var radius=2.003 if pick==0 else 1.924
  for j in sides:
   var f=Z.rotated(Y,j*TAU/sides)
   var r=X.rotated(Y,j*TAU/sides)
   var n=(f+Y*radius/drop).normalized()
   var foot=f*radius+Y*(apex-drop)
   var span=r*radius*tan(PI/sides)
   d._tri(apex*Y,foot+span,foot-span,n,"dd5732" if pick==0 else "196b79")
  _mount(d,v,parent,O).material_override=glaze
  # Rolled copper hems and small flared endcaps under the finial.
  for j in sides:
   var f=Z.rotated(Y,j*TAU/sides)
   var r=X.rotated(Y,j*TAU/sides)
   var foot=f*radius+Y*(apex-drop)
   var span=r*radius*tan(PI/sides)
   var edge=span+foot
   var high=edge.lerp(apex*Y,.88)
   _pipe(d,edge,high,.047,BRONZE,6)
   _pipe(d,edge+Y*.031,high+Y*.034,.028,GILT,5)
   d._block(foot+f*.051-Y*.011,span,Y*.032,f*.038,BRONZE)
   d._block(foot+f*.061+Y*.029,span,Y*.027,f*.033,LIGHT)
   d._diamond(foot+f*.113-.12*Y,r*.131,Y*.177,f,INK)
   d._diamond(foot+f*.127-.12*Y,r*.083,Y*.129,f,GILT)
  _mount(d,v,parent,O)
 # Copper accents and cut brass ornament on the dormer's gable. A narrow
 # inlaid band and gutter lead into a pair of curved run-off pipes.
 for sign_ in [-1.,1.]:
  var side=X*sign_
  var slope=(side-.817*Y).normalized()
  var n=(Y+.817*side).normalized()
  var peak=5.455*Y+n*.159
  var foot=peak+slope*4.115
  _pipe(d,foot-2.469*Z,foot+2.469*Z,.081,BRONZE)
  _pipe(d,foot-2.49*Z+Y*.056,foot+2.49*Z+Y*.056,.047,LIGHT)
  for edge in [-1.,1.]:
   var end=peak+edge*2.39*Z
   d._block(end+2.066*slope,2.133*slope,.055*Z,.041*n,GILT)
   var beam=peak+edge*2.573*Z-.176*n
   for j in 7:
    var cap=beam+slope*(.591+.557*j)
    d._diamond(cap,.134*slope,.089*n,edge*Z,GILT if j%2 else LIGHT)
   _tube(d,foot+edge*1.581*Z,foot+edge*1.581*Z-side*.516-Y*.481,.061)
   var pipe=foot+edge*1.581*Z-side*.516-Y*.481
   _tube(d,pipe,pipe-1.692*Y,.074)
   _pipe(d,pipe-.8*Y,pipe-.669*Y,.105,GILT)
   # A little turned pendant makes the eaves visible from above.
   var endcap=foot+Z*edge*2.482-Y*.123
   _pipe(d,endcap-.31*Y,endcap,.047,INK)
   _ball(d,endcap-.338*Y,.147,[WOOD,BRONZE,GILT,LIGHT,CREAM],8)
 # A two-storey trumpet and copper ventilation coil behind the globe.
 var vent=Vector3(.95,4.88,-1.525)
 _tube(d,vent-.797*Y,vent+1.084*Y,.174)
 for j in 3:
  var at=vent+Y*(j*.253+.224)
  _pipe(d,at,at+.083*Y,.248,BRONZE,12)
  _circle(d,at+Y*.084,Z,X,.154,.248,LIGHT,12)
 var valve=vent+Y*1.121
 _pipe(d,valve-.175*Y,valve,.282,TEAL,12)
 _circle(d,valve,Z,X,.176,.295,GILT,12)
 d._disc(valve-Y*.036,X*.189,Z*.189,Y,INK,12)
 _mount(d,v,house,O)
 # The winding bezel around the enamelled star is geared to the mill.
 _circle(d,O,X,Y,.625,.783,BRONZE,28)
 _circle(d,Z*.01,X,Y,.662,.733,LIGHT,28)
 for i in 18:
  var r=Y.rotated(Z,i*TAU/18.)
  var u=X.rotated(Z,i*TAU/18.)
  d._rect(.782*r,r*.098,u*.074,Z,BRONZE)
  d._rect(.796*r+.008*Z,r*.062,u*.062,Z,GILT)
  d._diamond(.69*r+.019*Z,r*.057,u*.051,Z,TEAL)
 bezel=_mount(d,v,house,Vector3(0.,4.042,2.327))

func _aviary(d,v):
 # Brass and enamel egret from the first expedition stamp. The crank is
 # fixed to the parapet, the wing roots hinge on either side of the shaft.
 var rail=Vector3(8.066,1.158,-2.638)
 _pipe(d,-.05*Y,.092*Y,.166,INK,10)
 _circle(d,.093*Y,Z,X,.072,.163,LIGHT,10)
 for sign_ in [-1.,1.]:
  var base=X*sign_*.087+Y*.087
  _pipe(d,base,base+Y*.341,.027,WOOD,5)
  _pipe(d,base+Y*.114,base+Y*.219,.046,GILT,6)
 var body=Vector3(0.,.579,0.)
 _ball(d,body,.269,[INK,TEAL,"c8ded6",CREAM,"fffce4"],10)
 var neck=body+.138*Z
 var bend=neck+Y*.264+Z*.105
 var head=neck+Y*.451+Z*.073
 _pipe(d,neck,bend,.092,LIGHT)
 _pipe(d,bend,head,.078,CREAM)
 _pipe(d,head-.054*Y,head,.094,GILT)
 _ball(d,head,.146,[BRONZE,LIGHT,CREAM,"fffef3",CREAM],10)
 for s in [-1.,1.]:
  var side=s*X
  d._tri(head-.046*Y+side*.095,head+.044*Y+side*.106,head+.548*Z-Y*.093,side,GILT)
  d._tri(head+.011*Y+side*.107,head-.042*Y+side*.107,head+.552*Z-Y*.102,side,WOOD)
  d._tri(head+.092*Y,head+.023*Y,head-.376*Z-.039*Y,side,CREAM)
  d._disc(head+side*.157,.047*Z,.049*Y,side,INK,8)
  d._disc(body+side*.277,.145*Z,.146*Y,side,BRONZE,12)
  d._disc(body+side*.281,.104*Z,.109*Y,side,GILT,12)
 egret=_mount(d,v,v.home,rail)
 for sign_ in [1.,-1.]:
  var out=X*sign_
  for i in 5:
   var pivot=Z*(.157-.075*i)
   var tip=pivot+out*(.58-.046*i)-Z*(.176+.094*i)
   var mid=pivot+out*.243
   var width=Z*.067
   for n in [-Y,Y]:
    d._tri(pivot+width,pivot-width,tip,n,TEAL)
    d._tri(pivot+width,mid+width,tip,n,CREAM)
    d._tri(pivot+width+n*.009,mid+n*.009,tip+n*.009,n,GILT if i%2==0 else "e2eae2")
  _pipe(d,Z*.21,Z*-.206,.036,BRONZE,5)
  feathers.append(_mount(d,v,egret,body+out*.214+Y*.082))
 # Metal strapwork and the engraved keel of the footbridge.
 for s in [-1.,1.]:
  var f=s*Z
  var edge=f*1.069
  d._rect(edge+.016*Y,2.976*X,f*.074,Y,WOOD)
  d._rect(edge+.022*Y,2.976*X,f*.027,Y,GILT)
  for i in range(-5,6):
   var p=edge+X*i*.569
   d._diamond(p+.028*Y,X*.088,f*.136,Y,TEAL)
   d._diamond(p+.032*Y,X*.048,f*.075,Y,LIGHT)
  for i in range(-4,5):
   if i==0:continue
   var p=X*i*.534+Y*.078+f*1.471
   d._tri(p-X*.174,p+X*.174,p-.259*Y,f,INK)
   d._tri(p-X*.121+f*.019,p+X*.121+f*.019,p-.179*Y+f*.019,f,GILT)
 _mount(d,v,v.home,Vector3(9.5,0.,-4.))

func _escapement(d,v):
 var tower=v.houses.tower
 for k in 4:
  var pivot=Basis(Y,k*PI*.5)
  var f=pivot.z
  var r=pivot.x
  var pos=f*1.371+Y*2.341
  d._rect(pos,r*.697,Y*1.085,f,WOOD)
  d._rect(pos+f*.018,r*.624,Y*.991,f,GILT)
  d._rect(pos+f*.031,r*.582,Y*.942,f,INK)
  d._disc(pos+f*.044+Y*.353,r*.514,Y*.54,f,TEAL,16)
  for j in 7:
   var radial=r*cos(PI*j/6.)-Y*sin(PI*j/6.)
   d._diamond(pos+.061*f-Y*.164+radial*.521,r*.037,Y*.054,f,LIGHT)
  for s in [-1.,1.]:
   var pipe=pos+r*.771*s
   _tube(d,pipe-1.034*Y,pipe+1.165*Y,.07)
   _pipe(d,pipe-.103*Y,pipe+.103*Y,.097,LIGHT)
  _mount(d,v,tower,O)
  _pipe(d,O,-Y*1.136,.049,GILT,6)
  var bob=-1.126*Y
  d._disc(bob,X*.263,Y*.266,Z,BRONZE,16)
  _circle(d,bob+.021*Z,X,Y,.154,.248,LIGHT,16)
  d._star(bob+.031*Z,X*.166,Y*.196,Z,CREAM,WINDOW)
  pendulums.append(_mount(d,v,tower,pos+f*.142+Y*.832,pivot))
