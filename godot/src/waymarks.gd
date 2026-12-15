extends Node3D
## One visible stop at a time, two merged meshes and three moving pennants.
const Chart=preload("res://src/routes.gd")
const I=Chart.I
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const O=Vector3.ZERO
const INK="26253b"
const DARK="66322d"
const WOOD="a9502b"
const GOLD="eea83f"
const SUN="fff0a9"
const TEAL="185064"
const RED="d64128"
const ROSE="fb8561"
const GLASS=["122945","205572","319da6","86dbd5","d4ffef"]
const HONEY=["862527","cc5427","fcaa2e","ffde75","fff2c4"]
var d=preload("res://src/fair.gd").new()
var a=d._astrarium
var app
var site=-1
var lights=-1
var rotor
var axis=Y
var clock=0.
var banners=[]
var holder

func pipe(p,q,r,c,n=10):
 a._pipe(d,p,q,r,c,n)

func post(p,h,r,c):
 pipe(p,p+Y*h,r,c)
 d._disc(p+Y*h,Z*r,X*r,Y,c)

func beam(p,q,w,c):
 var mid=(p+q)*.5
 var along=(q-p)*.5
 var right=along.cross(Z if absf(along.normalized().z)<.8 else X).normalized()*w
 d._block(mid,right,along,along.cross(right).normalized()*w,c)

func drum(y,r,h,c):
 post(Y*y,h,r,c)
 a._circle(d,Y*(y+h+.006),Z,X,r*.88,r,SUN,20)

func arc(y,top,r1,r2,colors,n=20):
 for j in n:
  var v=Z.rotated(Y,j*TAU/n)
  var w=Z.rotated(Y,(j+1)*TAU/n)
  var normal=((v+w).normalized()*(top-y)+Y*(r1-r2)).normalized()
  d._panel(Y*y+v*r1,Y*y+w*r1,Y*top+w*r2,Y*top+v*r2,normal,colors[j%colors.size()])
  if j%4==0:pipe(Y*y+v*r1,Y*top+v*r2,.023,GOLD,6)

func ring(c,u,v,r,w,col,n=28):
 a._circle(d,c,u,v,r-w,r,col,n)
 a._circle(d,c,u,-v,r-w,r,col,n)
 for j in n:
  var t=j*TAU/n
  var next=(j+1)*TAU/n
  pipe(c+r*(u*cos(t)+v*sin(t)),c+r*(u*cos(next)+v*sin(next)),.025,SUN,4)

func ribs(y,r,h,c,n=8):
 for j in n:
  var q=Y*y+Z.rotated(Y,j*TAU/n)*r
  post(q,h,.065,c)
  post(q,.14,.1,GOLD)
  post(q+Y*(h-.11),.12,.1,GOLD)

func lantern(p,r,lit=true):
 a._ball(d,p,r,HONEY if lit else GLASS,10)
 post(p+Y*.7*r,.4*r,.55*r,GOLD)
 post(p-Y*r,.25*r,.6*r,DARK)

func cabin(r,h,body,roof):
 drum(.22,r,h,body)
 ribs(.24,r,h,WOOD)
 for i in 8:
  var v=Z.rotated(Y,(i+.5)*TAU/8)
  var u=Y.cross(v)
  var p=v*r+Y*(.23+h*.56)
  d._block(p,u*.265,Y*.41,v*.054,DARK)
  d._rect(p+v*.06,u*.21,Y*.35,v,SUN if lights==7 else "55afb2")
  d._rect(p+v*.065,u*.022,Y*.35,v,GOLD)
  d._rect(p+v*.066,u*.21,Y*.022,v,GOLD)
 drum(h+.23,r+.2,.13,INK)
 arc(h+.36,h+1.43,r+.28,.17,roof)
 drum(h+1.41,.22,.16,GOLD)

func sandstone():
 drum(0,1.51,.19,INK)
 drum(.17,1.45,.1,GOLD)
 drum(.26,1.24,.14,TEAL)
 for n in 12:
  var radial=Z.rotated(Y,n*TAU/12)
  d._block(radial*1.36+Y*.22,Y.cross(radial)*.085,Y*.123,radial*.18,GOLD)

func build(id):
 var pivot=O
 axis=Y
 match id:
  0:
   arc(0,2.94,1.19,.74,["efc67e","ffefa8","d88c51"])
   drum(.12,1.23,.15,WOOD)
   drum(2.82,1.02,.18,TEAL)
   arc(3.,4.03,1.06,.09,[RED,WOOD,ROSE])
   for j in 8:
    var v=Z.rotated(Y,j*PI/4.)
    beam(v*1.17,v*.74+Y*2.82,.055,DARK)
   pivot=Y*2.45+Z*1.36
   pipe(Y*2.45,pivot,.12,INK)
   axis=Z
  1:
   for i in range(-6,7):
    var u=i*.34
    var ht=.7-.133*u*u
    d._block(X*u+Y*ht,X*.175,Y*.11,Z*.92,WOOD if i%2==0 else DARK)
    for s in [-1,1]:
     var p=X*u+Y*ht+Z*s*.84
     if i%2==0:
      post(p,.89,.078,RED)
      post(p+Y*.86,.09,.14,GOLD)
      if abs(i)==6:lantern(p+Y*1.22,.24)
     if i<6:beam(p+Y*.73,p+X*.34+Y*(.73-.133*(.68*u+.1156)),.08,RED)
   for s in [-1,1]:post(X*s*.96+Y*.61,2.23,.1,RED)
   d._block(Y*2.78,X*1.47,Y*.13,Z*.135,DARK)
   d._block(Y*2.96,X*1.71,Y*.08,Z*.19,RED)
   pivot=Y*2.25
   axis=X
  2:
   sandstone()
   arc(.36,1.49,1.36,1.36,["228a92","4caeba","8ae3cd"])
   ribs(.27,1.37,1.28,GOLD,12)
   for j in 5:
    var lo=j*PI*.1
    var hi=lo+PI*.1
    arc(1.53+sin(lo)*1.44,1.53+sin(hi)*1.44,cos(lo)*1.4,cos(hi)*1.4,["2a9d99","5fcac4","9ae6db"],24)
   drum(1.46,1.46,.12,GOLD)
   pivot=Y*3.05
  3:
   for side in [-1,1]:
    for s in [-1,1]:
     beam(X*1.15*s+Z*side*.6,Y*1.6+Z*side*.6,.14,DARK)
    beam(X*-1.34+Z*side*.6,X*1.34+Z*side*.6,.11,WOOD)
   pivot=Y*1.64
   pipe(pivot-Z*.94,pivot+Z*.94,.21,GOLD)
   axis=Z
  4:
   sandstone()
   for j in 7:
    var r=1.21-j*j*.019
    drum(.32+j*.31,r,.21,"c56925" if j%2==0 else GOLD)
    drum(.53+j*.31,r-.06,.1,DARK)
   d._disc(Z*1.21+Y*.94,X*.24,Y*.36,Z,INK)
   arc(2.45,3.,.65,.12,[GOLD,SUN])
   pivot=Y*2.24
  5:
   cabin(.9,1.28,"ffd496",[RED,ROSE])
   arc(1.71,1.98,1.78,1.76,[DARK,WOOD])
   arc(1.98,2.94,1.8,1.03,["c42c23",RED,ROSE])
   arc(2.94,3.31,1.04,.15,[RED,ROSE])
   for n in 10:
    var v=Z.rotated(Y,n*TAU/10)
    d._disc(v*1.49+Y*2.39,Y.cross(v)*.19,(Y-v*.8)*.18,(v+Y*.8).normalized(),SUN)
   pivot=Y*3.42
  6:
   sandstone()
   for i in range(-4,5):
    var h=3.6-abs(i)*.51
    var p=X*i*.311+Y*.36-Z*.34
    post(p,h,.15,WOOD)
    post(p+Y*.39,h-.51,.153,GOLD)
    post(p+Y*h,.05,.17,SUN)
    d._disc(p+Y*(h+.055),Z*.121,X*.121,Y,INK)
    d._block(X*i*.267+Z*.66+Y*.65,X*.12,Y*.074,Z*.45,SUN)
    if i%3!=1:d._block(X*(i*.267+.121)+Z*.46+Y*.768,X*.07,Y*.07,Z*.24,INK)
   pivot=Y*1.14+Z*.73
   axis=Z
  7:
   for j in 5:arc(j*.72,(j+1)*.72,1.-j*.085,.915-j*.085,[RED if j%2==0 else "ffefcd"])
   drum(.08,1.16,.24,INK)
   drum(3.53,.89,.2,TEAL)
   ribs(3.72,.56,.84,DARK)
   arc(4.53,5.14,.94,.086,[RED,ROSE])
   lantern(Y*5.22,.175)
   pivot=Y*4.14
  8:
   sandstone()
   for i in 8:
    var v=Z.rotated(Y,i*PI/4)
    var t=Y.cross(v)
    var h=1.1+i%3*.49
    var p=v*1.24+Y*.31
    var mid=p+v*.39+Y*h
    for j in 6:
     var lo=t.rotated(Y,j*TAU/6)*.32
     var hi=t.rotated(Y,(j+1)*TAU/6)*.32
     var n=(lo+hi).normalized()
     d._panel(p+lo,p+hi,mid+hi,mid+lo,n,GLASS[1+j%3])
     d._tri(mid+lo,mid+hi,mid+v*.26+Y*.59,(n+Y).normalized(),GLASS[2+j%3])
   pivot=Y*2.68
  9:
   for z in [-.66,.66]:
    for s in [-1,1]:
     beam(X*1.3*s+Z*z,X*.48*s+Z*z+Y*3.5,.137,DARK)
     beam(X*1.1*s+Z*z+Y*.75,X*.7*-s+Z*z+Y*2.53,.088,WOOD)
    beam(X*-.83+Z*z+Y*2.73,X*.83+Z*z+Y*2.73,.117,GOLD)
   d._block(Y*3.57,X*1.21,Y*.16,Z*.87,TEAL)
   arc(3.73,4.51,1.55,.34,[WOOD,RED,ROSE],8)
   pivot=Y*2.78+Z*.923
   axis=Z
  10:
   sandstone()
   drum(.44,1.31,.14,GOLD)
   drum(.57,1.22,.09,TEAL)
   for i in 24:
    var v=Z.rotated(Y,i*PI/12)
    d._block(v*1.04+Y*.67,Y.cross(v)*.03,Y*.032,v*(.18 if i%3==0 else .09),SUN)
   for s in [-1,1]:
    d._tri(Y*.69-X*.79,Y*.69+X*.46,Y*2.83+X*.46,Z*s,GOLD if s==1 else WOOD)
   pivot=Y*2.37
  11:
   sandstone()
   arc(.44,1.33,1.08,.46,[WOOD,TEAL,TEAL])
   drum(1.28,.63,.19,GOLD)
   pivot=Y*2.86
   ring(pivot,X,Y,1.52,.118,TEAL)
   ring(pivot,Z,Y,1.49,.068,GOLD)
 a._mount(d,app.world,holder,O,Basis.IDENTITY,true)
 match id:
  0:
   for i in 4:
    var v=Y.rotated(Z,i*PI/2.)
    var t=Z.cross(v)
    beam(v*.12,v*2.12,.061,DARK)
    d._block(v*1.32+t*.25,v*.73,t*.214,Z*.034,SUN)
    for j in 4:d._block(v*(.71+j*.41)+t*.25,v*.026,t*.26,Z*.051,WOOD)
   a._cog(d,Z*.122,.45,12)
  1:
   arc(-.31,.34,.49,.23,[GOLD,WOOD,SUN])
   lantern(-Y*.41,.135)
   post(Y*.28,.26,.06,GOLD)
  2,5:
   post(O,.75,.063,GOLD)
   for j in 6:
    var f=Z.rotated(Y,j*PI/3.)
    a._ball(d,Y*.72+f*.39,.257,GLASS if id==2 else HONEY,8)
   lantern(Y*.87,.29)
  3:
   for i in 12:
    var v=Y.rotated(Z,i*PI/6.)
    var t=v.cross(Z)
    d._block(v*1.47,t*.189,v*.08,Z*.46,WOOD)
    for s in [-1,1]:
     beam(Z*s*.37,v*1.42+Z*s*.37,.06,DARK)
   for s in [-1,1]:ring(Z*s*.38,X,Y,1.456,.15,GOLD)
   a._cog(d,Z*.73,.49,12)
  4:
   for i in 3:
    var v=Z.rotated(Y,i*TAU/3)
    var p=v*1.5+Y*sin(i*4.)*.46
    a._ball(d,p,.18,HONEY,8)
    for s in [-1,1]:a._ball(d,p+Y*.16+v*.12*s,.104,GLASS,6)
  6,9:
   a._cog(d,O,.78 if id==9 else .54,20)
   a._cog(d,Z*.14,.35,12)
  7:
   lantern(O,.41)
   for i in 3:
    var v=Z.rotated(Y,i*TAU/3.)
    d._disc(v*.41,Y.cross(v)*.216,Y*.297,v,SUN)
  8,10,11:
   a._ball(d,O,.61,GLASS if id==8 else HONEY)
   for i in 2:
    var u=X.rotated(Z,.46-i*.88)
    ring(O,u,Z,.88+i*.27,.083,GOLD)
    a._ball(d,u*(.88+i*.27),.196,GLASS)
 rotor=a._mount(d,app.world,holder,pivot)
 for j in 3:
  var off=I.marker(id,j)
  var p=Vector3(off.x,0,off.y)
  var lit=(lights&(1<<j))!=0
  post(p,.18,.35,TEAL)
  post(p+Y*.18,.08,.296,GOLD)
  post(p+Y*.26,.79,.036,DARK)
  lantern(p+Y*1.1,.193,lit)
  var hue="178775" if lit else "e43821"
  for s in [-1,1]:
   d._tri(Y*.24,-Y*.24,X*.63,Z*s,hue)
   d._diamond(X*.2,X*.077,Y*.08,Z*s,SUN)
  banners.append(a._mount(d,app.world,holder,p+Y*.77))

func _process(dt):
 var next=-1
 if app.playing:
  var v=app.world
  var s=app.farm.s
  var where=v.survey_center if v.survey else Vector2(s.player.x,s.player.z)
  if where.length_squared()>52000.:
   for i in I.PLACES.size():
    var p=I.PLACES[i]
    if p[1]==s.planet and where.distance_squared_to(Vector2(p[2],p[3]))<58.*58.:
     next=i
     break
 if site!=next or (next>=0 and lights!=Chart.mask(app.farm.s,next)):
  if holder:holder.queue_free()
  holder=null
  banners.clear()
  site=next
  if next<0:return
  var p=I.PLACES[site]
  lights=Chart.mask(app.farm.s,next)
  holder=Node3D.new()
  holder.position=Vector3(p[2],0,p[3])
  add_child(holder)
  build(site)
 if site<0 or app.settings.reduced:return
 clock=fposmod(clock+dt*(1.3 if lights==7 else .66),TAU*20.)
 rotor.basis=Basis(axis,.34*sin(clock*3.) if site==1 else clock)
 for j in 3:banners[j].rotation.y=-.3+.18*sin(clock*3.2+j)
