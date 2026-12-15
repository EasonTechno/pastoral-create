extends RefCounted
## The nine lamps are a reading of the saved public works, never a second
## progress counter. No geometry, textures or draw calls before the first one.
const COUNT=9
const EYE=Vector3(0.,9.88,0.)
const O=Vector3.ZERO
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const INK="23263e"
const BLUE="164961"
const BRASS="e99a39"
const IVORY="ffeca1"
const COPPER="924133"
const LIT="ffe876fd"
var bracket
var orb
var meridian
var orbit
var zodiac
var stars
var phase=0.
var count=0
var reduced=false

func install(v):
 # Called during setup while the shared fairground drawing buffer may
 # still be in use. First paint is deferred to the next completed frame.
 if "settings" in v.game:reduced=v.game.settings.get("reduced",false)

func update(v,dt):
 var next=0
 if v.home.visible:
  next=clampi(v.s.get("chronicle",{}).get("done",[]).size(),0,COUNT)
 if next==0:
  if is_instance_valid(bracket):bracket.hide()
  count=0
  return
 var d=v.fair
 # A replacement for the level-three compass at the apex only. It is
 # animated by Fair again when a different save has no projects.
 if is_instance_valid(d._beacon):d._beacon.hide()
 var visible=v.houses.tower.visible and d._in_view(v.camera,v.houses.tower.position+EYE,3.1)
 if not visible:
  if is_instance_valid(bracket):bracket.hide()
  return
 if not is_instance_valid(bracket):_assemble(v,d)
 bracket.show()
 if next!=count:
  count=next
  stars.multimesh.visible_instance_count=count
 if "settings" in v.game:reduced=v.game.settings.get("reduced",false)
 if not reduced:phase=fposmod(phase+dt,TAU*100.)
 # Two true intersecting brass orbits. An inclined front dial keeps all
 # nine sockets countable even when the survey lens looks straight down.
 meridian.basis=Basis(Y,phase*.42)*Basis(Z,.46)
 orbit.basis=Basis(Y,-.31*phase)*Basis(X,.65)
 orb.basis=Basis(Z,-.269)*Basis(Y,phase*.17)
 var face=v.camera.global_basis
 zodiac.basis=face*Basis(Z,.121*sin(phase*.31))
 zodiac.position=face.z*.562

func _band(d,a,center,right,up,inner,outer,face,back):
 var normal=right.cross(up).normalized()
 for s in [-1.,1.]:
  a._circle(d,center,right,up*s,inner,outer,back,40)
  a._circle(d,center+normal*.014*s,right,up*s,inner+.026,outer-.021,face,40)
  a._circle(d,center+normal*.022*s,right,up*s,outer-.052,outer-.027,IVORY,40)

func _assemble(v,d):
 var a=d._astrarium
 bracket=Node3D.new()
 bracket.name="LanternSpire"
 bracket.position=EYE
 v.houses.tower.add_child(bracket)
 # Stepped copper foot, with teeth extending from an enamel drum.
 a._pipe(d,-1.821*Y,-1.303*Y,.318,BLUE,16)
 for i in 3:
  var y=Y*(-1.744+i*.217)
  var r=.56-.068*i
  a._pipe(d,y,y+.093*Y,r,COPPER,16)
  a._pipe(d,y+.056*Y,y+.106*Y,r+.009,BRASS,16)
  a._circle(d,y+.108*Y,Z,X,.265,r,IVORY,16)
 for i in 8:
  var f=Z.rotated(Y,i*PI*.25)
  var side=X.rotated(Y,i*PI*.25)
  var socket=-1.216*Y+f*.426
  var tip=-.834*Y+f*.908
  d._tri(socket-side*.143,socket+side*.143,tip,f,BRASS)
  d._tri(socket-side*.142,tip,socket+Y*.068+f*.235,-f,IVORY)
  a._ball(d,tip,.113,[COPPER,BRASS,IVORY,LIT,IVORY],6)
 a._mount(d,v,bracket,O)
 # Faceted sea glass, a gilt equator and arcs etched in the lens.
 a._ball(d,O,1.033,["122443","17366a","126780","2faeae","91e3d3"],24)
 for j in 8:
  var north=X.rotated(Y,j*PI*.25)
  var east=Z.rotated(Y,j*PI*.25)
  var prev=-Y*1.047
  for i in range(1,13):
   var t=PI*i/12.
   var cur=1.047*(north*sin(t)-Y*cos(t))
   var width=east*.024
   d._panel(prev-width,prev+width,cur+width,cur-width,(prev+cur).normalized(),BRASS)
   prev=cur
  var p=north*.993+east*.396
  d._star(p,east*.106,Y*.142,north,LIT,IVORY)
  if j%2==0:d._diamond(p-Y*.294,north*.035-east*.062,Y*.076,north,"8ef9e5")
 for y in [-.569,0.,.569]:
  var radius=sqrt(1.118-y*y)
  a._pipe(d,Y*(y-.022),Y*(y+.022),radius,BRASS if y==0. else "5cd4c3",24)
 a._ball(d,Y*1.096,.147,[COPPER,BRASS,IVORY,LIT,IVORY],8)
 orb=a._mount(d,v,bracket,O)
 _band(d,a,O,X,Y,1.192,1.332,BRASS,INK)
 for side in [-1.,1.]:
  a._ball(d,X*side*1.26,.162,[COPPER,BRASS,IVORY,LIT,IVORY],8)
 meridian=a._mount(d,v,bracket,O)
 _band(d,a,O,Z,X,1.459,1.596,BRASS,COPPER)
 a._ball(d,X*1.512,.214,["852d42","b53645","ea6732",BRASS,IVORY],10)
 a._ball(d,-X*1.512,.17,[INK,BLUE,"2ac8c4","b6fff6",IVORY],8)
 orbit=a._mount(d,v,bracket,O)
 # The raised sockets and the toothed frame are a single mesh.
 a._circle(d,O,X,Y,1.902,2.038,INK,54)
 a._circle(d,Z*.011,X,Y,1.924,2.007,BRASS,54)
 a._circle(d,Z*.016,X,Y,1.97,2.,IVORY,54)
 for j in COUNT:
  var u=Y.rotated(Z,-TAU*j/COUNT)
  var r=X.rotated(Z,-TAU*j/COUNT)
  var p=u*1.963
  for i in range(1,4):
   var axis=u.rotated(Z,-TAU*i/(4*COUNT))
   var edge=r.rotated(Z,-TAU*i/(4*COUNT))
   d._diamond(axis*1.976+Z*.022,axis*(.134 if i==2 else .081),edge*.061,Z,IVORY)
  d._disc(p+Z*.023,r*.342,u*.342,Z,INK,12)
  d._disc(p+Z*.035,r*.295,u*.295,Z,BRASS,12)
  d._disc(p+Z*.042,r*.251,u*.251,Z,BLUE,12)
  d._star(p+Z*.054,r*.158,u*.203,Z,"578489","54717d")
 zodiac=a._mount(d,v,bracket,O)
 # Every burning star shares one instanced mesh. The prefix is changed
 # only on progress or a save transition, never re-uploaded per frame.
 d._disc(Z*.069,X*.245,Y*.245,Z,"e57727",12)
 d._star(Z*.082,X*.307,Y*.351,Z,"fffdbd","ffdd46")
 d._star(Z*.087,X*.166,Y*.214,Z,"fffefa","fffbd0")
 stars=d._instanced(zodiac,COUNT)
 for j in COUNT:
  var rotation=Basis(Z,-TAU*j/COUNT)
  stars.multimesh.set_instance_transform(j,Transform3D(rotation,rotation.y*1.963))
 stars.multimesh.visible_instance_count=0
