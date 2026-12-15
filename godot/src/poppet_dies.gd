extends RefCounted
## Cut each costume in a 100-unit pattern book. Every stock has its own
## outline and shaping rules. The main plates are solids with front, back
## and side faces, separated by small gaps like an assembled paper puppet.
const INKS=["", "57384b","0f2435","302049","643748"]
const LINEN="ffedc5"
const GOLD="ffc042"
const CREAM="fff8db"
const SADDLE="8c4226"
const VERMILION="da4931"
const TEAL="197773"
const D=0.0082
var material=ShaderMaterial.new()
var style=0
var wash=false
var block=false
var oil=false
var paper=false
var ink
var wardrobe={}
var stock={}
var points=PackedVector3Array()
var normal=PackedVector3Array()
var colors=PackedColorArray()
var faces=PackedInt32Array()
var pin=Vector2.ZERO
var head=false
var angle=0.
var cloth
var trim
var hat
var iris
var skin
var hair
var gleam
var cut
var crown
var motif
var senior=false
var farmer=false

func _init(n):
 style=n
 material.shader=preload("res://assets/poppets.gdshader")
 material.set_shader_parameter("craft",n)
 wash=n==1
 block=n==2
 oil=n==3
 paper=n==4
 ink=Color(INKS[n])

func human(actor):
 var key=actor.torso.mesh.get_instance_id()
 if wardrobe.has(key):return wardrobe[key]
 var pattern=actor.get_meta("paper_pattern")
 var swatches=pattern[2]
 cut=pattern[0]
 crown=pattern[1]
 motif=pattern[3]
 hair=Color(swatches[0])
 skin=Color(swatches[1])
 cloth=Color(swatches[2])
 trim=Color(swatches[3])
 hat=Color(swatches[4])
 gleam=Color(swatches[5])
 iris=Color(swatches[6])
 farmer=crown=="straw"
 senior=cut in ["he","qiao","cen"]
 var pieces=[]
 for back in [false,true]:
  var pose=[]
  pin=Vector2.ZERO
  _coat(back)
  pose.append(_finish())
  pin=Vector2(0,81.3)
  head=true
  _portrait(back)
  pose.append(_finish())
  if not back:
   for blink in [false,true]:
    _eyes(blink)
    pose.append(_finish())
  head=false
  pieces.append(pose)
 for i in [1,-1]:
  pin=Vector2(26.7*i,69.9)
  _arm(i)
  pieces.append(_finish())
 for i in [1,-1]:
  pin=Vector2(12.8*i,34.6)
  _boot(i)
  pieces.append(_finish())
 wardrobe[key]=pieces
 return pieces

func _finish():
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=points
 data[Mesh.ARRAY_NORMAL]=normal
 data[Mesh.ARRAY_COLOR]=colors
 data[Mesh.ARRAY_INDEX]=faces
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 mesh.surface_set_material(0,material)
 points.clear()
 normal.clear()
 colors.clear()
 faces.clear()
 return mesh

func _point(p,z):
 var pos=p
 if head:
  if angle:pos=(pos-Vector2(0,150.)).rotated(angle)+Vector2(0,150.)
  var t=pos.y-pin.y
  if wash:pos=Vector2(pos.x*.91+3.4*sin(t*.049),pos.y+t*.037)
  if block:pos=Vector2(pos.x*(1.05-.012*floor(t*.031)),pos.y-t*.029)
  if oil:pos=Vector2(pos.x+4.2*sin(t*.061)-t*.026,pos.y-2.3*sin(pos.x*.056))
 elif pin==Vector2.ZERO:
  if wash:pos.x=pos.x*.89+1.6*sin(.078*pos.y)
  if oil:pos.x+=2.7*sin(.053*pos.y)
 var uv=(pos-pin)*.01
 return Vector3(uv.x,uv.y,z*D)

func _v(p,n,c):
 points.push_back(p)
 normal.push_back(n)
 colors.push_back(c)

func _tri(a,b,c):
 faces.push_back(a)
 faces.push_back(b)
 faces.push_back(c)

func _shade(t,m):
 return Color(t).lerp(ink,m)

func _sun(t,m):
 return Color(t).lerp(Color(CREAM),m)

func _path(poly,z,pigment,thick=0.):
 var order=Geometry2D.triangulate_polygon(poly)
 if order.is_empty():return
 var base=points.size()
 var n=poly.size()
 var c=Color(pigment)
 var inset=thick*(2.4 if paper else (1.9 if block else 1.15))
 var average=Vector2.ZERO
 if thick:
  for q in poly:average+=q
  average/=n
 var fade=c.lerp(ink, .27 if paper else (.14 if wash else .19))
 for q in poly:
  var tone=c
  if thick and (wash or oil):
   var t=clampf((q.x-q.y-average.x+average.y)*.022,-1.,1.)
   tone=c.lerp(fade,t) if t>0. else _sun(c,-t*(.30 if wash else .12))
  _v(_point(q,z),Vector3.BACK,tone)
 for j in range(0,order.size(),3):
  _tri(base+order[j],base+order[j+2],base+order[j+1])
 if not thick:return
 # A broad burnished rim for the print, a narrow cut fibre for card.
 var rim=ink if block else (Color("f6e2b1") if paper else _shade(c,.51))
 var offset=Vector3(0,0,-D*inset)
 var back=points.size()
 for j in n:_v(points[base+j]+offset,Vector3.FORWARD,fade)
 for j in range(0,order.size(),3):
  _tri(back+order[j],back+order[j+1],back+order[j+2])
 for j in n:
  var a=points[base+j]
  var b=points[base+(j+1)%n]
  var u=(b-a).cross(Vector3.BACK).normalized()
  var tip=points.size()
  var edge=fade if u.y<-.17 else rim
  _v(a,u,edge)
  _v(b,u,edge)
  _v(a+offset,u,edge)
  _v(b+offset,u,edge)
  _tri(tip,tip+1,tip+2)
  _tri(tip+2,tip+1,tip+3)
 # The outside die preserves a raised lip and an offset contact shadow.
 var outline=PackedVector2Array()
 var bias=Vector2(.9,-1.35) if paper else (Vector2(-.66,.5) if wash else Vector2(.49,-.7))
 for q in poly:
  outline.append(q+bias+(q-average).normalized()*(1.43 if block else (.66 if wash else .89)))
 _path(outline,z-.64,ink if (block or oil) else (Color("ffefce") if wash else _shade(c,.67)))

func cutout(list,z,color,depth=0.):
 var path=PackedVector2Array()
 for k in range(0,list.size(),2):path.append(Vector2(list[k],list[k+1]))
 _path(path,z,color,depth)

# Two adjoining triangles meet at a scored ridge. Independent normals on
# either side keep the glint moving across real relief as the camera turns.
func crease(a:Vector2,b:Vector2,c:Vector2,d:Vector2,z,rise,left,right):
 var peak=_point(a,z)
 var ridge=_point(c,z+rise)
 _facet(peak,_point(b,z),ridge,Color(left))
 _facet(peak,ridge,_point(d,z),Color(right))

func _facet(a,b,c,tint):
 var first=points.size()
 var n=(b-a).cross(c-a).normalized()
 if n.z<0.:n=-n
 _v(a,n,tint)
 _v(b,n,tint)
 _v(c,n,tint)
 _tri(first,first+2,first+1)

func oval(x,y,w,h,z,c,depth=0.,rot=0.,facets=0):
 var poly=PackedVector2Array()
 var count=facets
 if not count:count=(10 if block else 16) if maxf(w,h)>8. else (7 if block else 10)
 for j in count:
  var a=TAU*(float(j)+(.5 if block else 0.))/count
  var radius=1.
  if wash:radius+=.029*sin(3.*a+y)+.017*sin(5.*a+x)
  if oil:radius+=.048*sin(2.*a+x)+.024*sin(4.*a+z)
  poly.append(Vector2(x,y)+Vector2(sin(a)*w,cos(a)*h).rotated(rot)*radius)
 _path(poly,z,c,depth)

func stroke(x,y,u,v,a,b,w,z,c,broad=.09):
 var p=Vector2(x,y)
 var q=Vector2(u,v)
 var r=Vector2(a,b)
 var poly=PackedVector2Array()
 var right=PackedVector2Array()
 var n=4 if block else 7
 for j in n+1:
  var t=float(j)/n
  var at=p.lerp(q,t).lerp(q.lerp(r,t),t)
  var delta=(q-p).lerp(r-q,t).orthogonal().normalized()
  var weight=w*lerpf(broad,1.,sin(t*PI))
  poly.append(at+delta*weight)
  right.append(at-delta*weight)
 right.reverse()
 poly.append_array(right)
 _path(poly,z,c)

func star(x,y,r,z,c,n=4,f=.41):
 var p=PackedVector2Array()
 for j in 2*n:
  var a=j*PI/n
  p.append(Vector2(x,y)+Vector2(sin(a),cos(a))*r*(f if j%2 else 1.))
 _path(p,z,c)

func button(x,y,r,z,c=GOLD):
 oval(x,y,r,r,z,ink)
 oval(x-.23,y+.3,r*.78,r*.78,z+.65,c)
 oval(x-r*.23,y+r*.25,r*.27,r*.27,z+1.3,CREAM)

func blossom(x,y,r,z,tone):
 for j in 5:
  var a=TAU*j/5.
  oval(x+sin(a)*r*.59,y+cos(a)*r*.59,r*.35,r*.50,z+.04*j,tone,0.,-a)
 button(x,y,r*.36,z+1.)

func dial(x,y,r,z):
 oval(x,y,r,r,z,ink,.53)
 star(x,y,r,z+.7,GOLD,10,.88)
 oval(x,y,r*.7,r*.7,z+1.4,CREAM)
 for t in [.16,-2.18]:
  stroke(x,y,x+.28*r*sin(t),y+.28*r*cos(t),x+.59*r*sin(t),y+.59*r*cos(t),r*.079,z+2.,ink,.85)
 oval(x,y,r*.15,r*.15,z+2.6,VERMILION)

func _coat(back):
 var aproned=farmer or cut in ["lu","qiao","he","su","mo"]
 var shirt="f9d7a2" if farmer else cloth
 var band=trim if not farmer else cloth
 var flare=cut in ["spring","autumn","he","xia","ma","ting","su","yu"]
 var hem=26 if flare else 32
 var edge=37 if flare else 30
 if block:
  cutout([-27,78,25,76,21,60,edge,hem+4,edge*.73,hem-1,-edge*.83,hem-3,-edge,hem+6,-21,59],1,cloth,1.7)
  for i in 8:
   var x=(i-4)*edge*.21
   cutout([x,hem+2,x+1.8,hem+3,x+5.,52],2,_sun(cloth,.29))
 elif oil:
  cutout([-27,77,26,76,19,55,edge+6,hem+11,17,hem-3,-12,hem-5,-edge,hem+4,-18,50],1,cloth,1.)
  for i in 7:
   stroke(-14+i*3.9,55.,-22+i*6.,hem+4,-edge+i*9,hem+6,1.6,1.8,_sun(cloth,.32))
 elif paper:
  cutout([-26,78,25,77,21,57,edge,hem+6,0,hem-2,-edge,hem+6,-21,57],1,cloth,1.6)
  for s in [-1,1]:
   crease(Vector2(s*17,58),Vector2(s*edge,hem+6),Vector2(s*14,hem+2),Vector2(0,hem-1),1.28,3.1,_shade(cloth,.39),_sun(cloth,.19))
 else:
  cutout([-26,79,25,76,18,57,23,46,edge+5,hem,17,hem+2,-6,hem-6,-edge,hem+3,-25,45,-22,60],1,cloth,1.)
  stroke(-edge,hem+5,-8,hem-9,edge,hem+4,1.5,1.8,_sun(cloth,.52))
 oval(0,66,25,17,1.7,shirt,.68)
 cutout([-24,54,22,53,24,47,-22,48],2.8,_shade(cloth,.44))
 if back:
  cutout([-20,66,-19,41,-14,37,15,37,21,43,21,65,15,71,-14,71],5,SADDLE,1.5)
  cutout([-21,68,22,68,19,56,-2,51,-20,56],6,"c3753a",.9)
  for s in [-1,1]:
   cutout([s*11,68,s*16,68,s*15,42,s*11,42],7,"733329")
   button(s*13,55,2.8,8)
  dial(0,52,9.5,8.)
 elif aproned:
  var suit=cloth if farmer else ("ab5338" if cut=="qiao" else LINEN)
  cutout([-15,67,15,67,15,52,19,36,0,33,-19,36,-15,52],4,suit,.72)
  for s in [-1,1]:
   cutout([s*11,68,s*13,74,s*17,75,s*15,64],4.4,suit)
   button(s*12,64,2.4,5)
  cutout([-10,54,10,54,10,44,0,40,-10,44],6,_sun(cloth,.24) if farmer else trim)
  star(0,48,4.1,7,CREAM)
  for i in 5:oval(-7+i*3.5,52,1,.49,7,LINEN)
 else:
  cutout([-1,68,1,68,1,37,-1,37],4,_shade(cloth,.49))
  for i in 3:button(0,62-i*9,2.42,5)
  if cut=="yu":
   cutout([-21,76,-17,78,25,47,23,42],5,SADDLE)
   oval(21,44,12,10,6,SADDLE,.73)
   button(21,45,3,7)
 # The scarf shape is the principal direction cue at game scale.
 if wash:
  stroke(-15,71,-47,51,-73,87,5.6,-1.,trim,.29)
  stroke(-21,72,-59,42,-67,60,3.1,-.9,_sun(trim,.35),.36)
  stroke(-27,66,-51,57,-73,87,.75,.1,_sun(trim,.68))
 elif oil:
  stroke(-14,75,-47,49,-62,61,8.,-.9,trim,.43)
  stroke(-62,61,-77,72,-53,83,5.9,-.81,trim,.18)
  stroke(-36,65,-81,46,-61,78,2.,-.58,_sun(trim,.52))
 else:
  var flow=-47 if block else -52
  cutout([-9,75,-30,78,flow+2,68,flow-4,74,flow+1,60,-41,64,-22,62],-.9,trim,.8)
  if paper:
   crease(Vector2(flow+2,68),Vector2(-30,78),Vector2(-41,64),Vector2(flow+1,60),-.52,2.,_sun(trim,.17),_shade(trim,.35))
 cutout([-29,77,28,78,20,70,4,65,-18,69],8,trim,.82)
 stroke(-25,76,-11,69,21,73,1.3,9,_sun(trim,.62))
 if motif==0:dial(2,72,6.3,10)
 elif motif==1:blossom(2,72,6.3,10,LINEN)
 else:
  button(2,72,6.4,10)
  oval(2,72,3.95,3.95,11.69,TEAL)
  star(2,72,3.3,12.34,LINEN,5 if motif==3 else 4)

func _arm(i):
 var sleeve="ffdcaa" if farmer else cloth
 var glove=farmer or cut in ["qiao","mo","cen"]
 var h=44 if wash else 48
 cutout([i*22,72,i*27,78,i*35,75,i*40,67,i*40,60,i*36,h,i*24,h,i*20,60],1.8,sleeve,1.)
 cutout([i*23,58,i*39,60,i*40,52,i*24,50],3,trim,.74)
 cutout([i*24,55,i*39,57,i*40,55,i*24,53],4.1,LINEN)
 oval(i*32,h-3,7,11,3.2,skin,.7)
 oval(i*33,h-10,8.5,8.9,5.2,"bd663b" if glove else skin,.9)
 oval(i*27,h-8,4,5,6.1,"dd8948" if glove else skin)
 if paper or block:
  button(i*29,68,5.,5.)
  stroke(i*28,70,i*29,68,i*30,66,.8,7.,SADDLE,.79)
 if i==1 and cut=="lu":
  cutout([36,30,33,30,40,64,43,64],7,SADDLE)
  oval(43,72,7.8,12.,8,"c47135",1.,-.25)
  oval(43,72,5.,8.,9,SADDLE,0.,-.25)
 if i==1 and cut=="ma":
  cutout([31,37,33,37,31,27,30,27],7,SADDLE)
  cutout([21,28,39,28,39,14,22,14],8,GOLD,1.)
  oval(30,21,4,5,9,CREAM)
  for y in [13,29]:oval(30,y,10,2.7,10,SADDLE)

func _boot(i):
 var x=i*12.8
 var toe=16 if block else 14
 oval(x,28,10.8,15,0,_shade(cloth,.42),1.)
 cutout([x-10,26,x+10,26,x+10,21,x-10,21],1,CREAM)
 cutout([x-11*i,21,x+10*i,21,x+i*toe,10,x+i*(toe+1),3,x-10*i,3],2,SADDLE,.96)
 oval(x+3*i,8.,12.,6.8,3,"a75633",.92)
 oval(x+2*i,3.,14.,2.8,3.8,ink)
 oval(x,20,12,3,4,"cb703d")
 button(x+3*i,16,3,5)

func _portrait(rear):
 var long=cut in ["xia","midnight","yu","autumn"]
 var plait=cut in ["ting","ma","spring","su"]
 var parted=cut in ["he","lu","cen","qiao"]
 var shade=_shade(hair,.39)
 if long:
  cutout([-42,120,38,120,49,62,20,72,-5,62,-28,68,-55,63,-42,90],-7.,shade,1.5)
 if block:
  cutout([-46,117,-40,141,-15,156,18,151,44,136,48,104,31,92,13,85,-34,94,-54,98],-3,hair,1.9)
 elif paper:
  oval(0,119,46,37,-4,hair,1.9,0,14)
  for i in 7:
   oval(-39+i*13,99+absf(i-3)*2.6,10,13,-3.4+.19*i,_shade(hair,.18 if i%2 else .35))
 else:
  oval(0,119,47,39,-3,hair,1.3)
 if plait:
  for s in [-1,1]:
   for j in 4:
    var b=42+s*1.4*j
    oval(b*s,99-j*8,7.6,10.2,-5.+j*.36,hair,.77,(.47 if j%2 else -.47)*s)
    stroke(b*s-3,105-j*8,b*s+1,98-j*8,b*s+3,96-j*8,1.,-4.+j*.36,gleam)
   oval(46*s,64,7,9,-4,hair,.8)
   oval(46*s,70,10,4.,-3,trim)
 if rear:
  for s in [-1,1]:
   for j in 3:
    stroke((j*8+8)*s,141,(j*15-1)*s,100,(j*12+6)*s,(67 if long else 92)+j*3,9.1,-1.9+j*.75,_shade(hair,.18 if j%2 else .29))
    stroke((j*8+8)*s,123,(j*15-1)*s,109,(j*12+5)*s,101,.93,1.+j*.18,gleam)
 else:
  for s in [-1,1]:
   oval(s*40,106,6.3,8.6,-1,skin,.71)
   oval(s*41,106,3.6,5,.1,"d16b4e")
   if cut in ["he","su","ma","spring","autumn","xia"]:
    button(s*42,98,3.2,1.)
    oval(s*42,94,2.3,3.4,2,trim)
  if block:
   cutout([-38,127,-19,143,22,141,41,120,36,100,28,91,3,82,-21,86,-36,97,-41,111],2.,skin,1.74)
   cutout([-36,110,-27,92,-15,87,-34,95],3.,_shade(skin,.37))
  elif paper:
   cutout([-41,114,-33,134,-9,143,24,140,37,129,40,108,34,96,23,88,3,82,-19,86,-32,93,-39,105],2.,skin,2.)
   cutout([-39,105,-25,92,3,82,-20,86,-32,93],3.,_shade(skin,.24))
   cutout([32,97,40,111,35,98,24,88,3,82],3.,_shade(skin,.19))
  else:
   oval(0,114,41 if senior else 39.7,32,2.,skin,1.84,0.,24)
   stroke(-35,107,-28,87,0,84,2.29,2.9,_sun(skin,.65))
  for s in [-1,1]:
   var x=25*s
   oval(x,101,7.2 if wash else 6.3,3.7,4,Color(skin).lerp(Color("e65047"),.68),0.,s*.19)
   if block or paper:
    for k in 3:
     stroke(x+k*3-4,99,x+k*3-3,101,x+k*3-2,103,.6,5,VERMILION,.78)
   elif oil:
    stroke(x-6,102,x,104,x+4,105,1.1,5,"ff9864")
    stroke(x-2,101,x+2,100,x+8,101,.77,5,VERMILION)
   if cut in ["ting","mo","sprout","spring","su","honey","lu"]:
    for k in 3:oval((21+3*k)*s,101+1.4*(k%2),.75,.86,6,SADDLE)
  cutout([-2,103,1.,105,3,102,-1,100],4.3,"d67857")
  if cut in ["qiao","cen"]:
   cutout([-31,96,-23,97,0,91,26,98,33,95,24,82,8,79,2,74,-21,81],5,hair,.82)
   for s in [-1,1]:
    stroke(0,98,10*s,91,24*s,99,4,6.,gleam)
    stroke(2*s,86,8*s,89,12*s,89,.96,6.,gleam)
   stroke(-4,91,0,88,6,92,.8,7,CREAM)
  elif cut in ["ting","su","honey","lu"]:
   oval(0,95.2,6.4,4,5,"6b2637")
   oval(0,93.6,3.8,1.7,6,"fb745d")
   stroke(-5,97,0,95.7,5.4,97,.81,7,LINEN)
  else:
   stroke(-6.5,96.,-.7,89.8,7.5,97.1,1.02,4.1,"962c30",.58)
   oval(7.4,97,1.3,.98,5.,"ac493e")
  # A different outer curve and parting for each illustrated treatment.
  var flip=-1 if cut in ["spring","honey","su","ma","yu"] else 1
  var part=(0 if parted else 11)*flip
  for s in [-1,1]:
   var tip=90 if long else 108
   if block:
    cutout([part,144,s*42,138,s*45,tip,s*39,tip-7,s*32,124,s*27,119,s*23,123,s*17,119],6.,hair,1.)
    for k in 3:cutout([(18+k*4)*s,135,(20+k*4)*s,135,(26+k*5)*s,123],7.2,gleam)
   elif paper:
    cutout([part,146,s*35,145,s*45,127,s*43,tip,s*37,tip-3,s*32,121,s*21,126,s*17,120],6,hair,1.)
    cutout([s*43,125,s*38,123,s*43,tip],7.,gleam)
    stroke(part,143,14*s,125,34*s,120,5.3,7.6,_shade(hair,.29))
   else:
    stroke(20*s,146,49*s,130,37*s,tip-5,9.,5.8,hair)
    stroke(part,145,15*s,122,36*s,119,12.,6.3,hair)
    stroke(part+s*6,140,22*s,129,34*s,124,1.8,7.4,gleam)
    if oil:
     stroke(30*s,137,61*s,102,38*s,96,5.9,6.,_shade(hair,.21))
     stroke(39*s,128,53*s,114,43*s,105,1.6,7.7,gleam)
   if cut in ["he","ma"] or (cut=="qiao" and s==1):
    _glasses(s)
  if not parted:
   stroke(part,144,part-12*flip,123,-13*flip,119,6.4,8.1,hair)
   stroke(part*1.2,143,6*flip,117,-5*flip,116,4.4,8.6,hair)
   stroke(part,137,5*flip,125,-9*flip,121,1.,9.3,gleam)
  if cut in ["he","ma"]:
   stroke(-6,109,0,112,6,109,1.,10.,ink,.96)
 _crown(rear)

func _glasses(s):
 for j in 14:
  var a=TAU*j/14
  var b=TAU*(j+.5)/14
  var c=TAU*(j+1)/14
  stroke(s*16+11.4*sin(a),109+11.4*cos(a),s*16+11.4*sin(b),109+11.4*cos(b),s*16+11.4*sin(c),109+11.4*cos(c),1,9.8,ink,1.)
 stroke(s*27,111,s*34,113,s*39,113,.97,9.1,ink,.83)
 stroke(s*16-8,115,s*16-6,118,s*16-4,118,.71,10.7,CREAM)

func _eyes(closed):
 var bold=cut in ["mo","cen","qiao","honey","lu"]
 for s in [-1,1]:
  var x=(16.2 if bold else 15.6)*s
  var y=109 if bold else 108
  stroke(x-7*s,119,x,124,x+7*s,119+(3 if bold else 0),1.77 if bold else 1.16,4.3,_shade(hair,.51))
  if closed:
   stroke(x-6.3,y-2,x,y+4.,x+6.3,y-2,1.7,5,ink,.46)
   continue
  var h=7.8 if bold else 8.8
  oval(x,y,7.2,h,4.,CREAM)
  oval(x-s*.4,y,6.1,h,5.,ink)
  oval(x-s*.38,y-1.43,4.92,h*.75,5.8,iris)
  oval(x-s*.6,y+1.0,4.04,h*.61,6.5,ink)
  stroke(x-6.3*s,y+4,x,y+h+3.9,x+s*7.2,y+3,1.32,7.,ink,.32)
  if cut in ["ma","xia","ting","su","midnight","spring","autumn","yu"]:
   stroke(x+4*s,y+6,x+8*s,y+6,x+9*s,y+9,1.1,7.,ink)
  oval(x-1.68,y+3.27,2.42,2.26,7.4,CREAM)
  oval(x+1.63,y-3.66,1.16,1.18,7.5,LINEN)
  stroke(x-2.6,y-4.8,x,y-6.6,x+2.6,y-4.8,.84,7.7,_sun(iris,.58))

func _crown(back):
 angle=[0.,.116,-.047,.154,-.071][style]
 match crown:
  "straw","su":
   var band=trim if farmer else cloth
   var straw=_shade(hat,.36)
   # Each artist cuts the brim and crown to a separate pattern.
   if block:
    cutout([-63,138,-45,146,-39,164,-23,174,25,171,41,161,44,145,66,139,54,134,-44,134],10.,hat,2.)
    cutout([-63,138,66,139,54,133,-44,133],11.,straw)
    for k in range(-5,6):
     var x=k*6.4
     cutout([x,154.,x+1.9,154,x*1.13-3,165],11.,straw)
   elif paper:
    cutout([-40,145,-37,160,-22,170,22,170,38,160,42,144],10.,hat,2.)
    crease(Vector2(-22,170),Vector2(-37,160),Vector2(-40,145),Vector2(-17,145),10.3,2.4,_sun(hat,.3),straw)
    crease(Vector2(22,170),Vector2(15,144),Vector2(42,144),Vector2(37,160),10.3,2.4,_sun(hat,.39),_shade(hat,.21))
    cutout([-61,142,-38,150,37,151,62,143,47,135,3,132,-50,134],13.,hat,1.5)
    crease(Vector2(-61,142),Vector2(-38,150),Vector2(-22,141),Vector2(-50,134),13.2,3.,_sun(hat,.24),straw)
    crease(Vector2(62,143),Vector2(37,151),Vector2(21,141),Vector2(47,135),13.2,3.,_sun(hat,.14),straw)
    crease(Vector2(0,145),Vector2(-50,134),Vector2(3,132),Vector2(47,135),13.2,3.4,_shade(hat,.08),_sun(hat,.32))
   elif wash:
    oval(-2,157,43,18,10.,hat,1.7,-.08)
    oval(1,140,71,7.8,11.,straw,1.4,-.02,27)
    oval(0,143,72,8.,12.,hat,1.1,-.01,27)
    stroke(-59,141,-22,132,56,139,1.6,13.,_sun(hat,.56))
   else:
    oval(-5,156,44,17.,10.,hat,1.7,.025)
    stroke(-72,143,-8,132,65,144,8.,11.,straw,.23)
    stroke(-70,147,4,135,65,147,7.7,12.,hat,.23)
    for k in 8:
     stroke(k*13-64,143,k*12-55,140,k*11-41,141.,1.2,13.,_sun(hat,.69))
   cutout([-42,147,-40,157,39,156,43,148,18,145,-14,145],15.,band,.65)
   stroke(-43,148.,0,143,44,149,1.3,16,LINEN,.64)
   if not back:
    if cut in ["su","spring","autumn"]:
     blossom(29,152,10.4,17.,CREAM if cut!="su" else VERMILION)
     blossom(42,149,6.1,18.7,GOLD)
    elif cut=="midnight":
     star(33,151,11.,18,GOLD,5)
    else:
     button(31,151,8.4,17.)
     oval(31,151,5.1,5.1,19.,iris)
     star(31,151,4.1,20.,CREAM)
   var sway=[0.,14.,5.,-11.,0.][style]
   stroke(-5.,168,-6.,181,sway,187.,1.35,12.,TEAL,.8)
   stroke(sway-5,182,sway+6,194,sway+19,192,4.3,13.,"82b53b")
   stroke(sway-4,181,sway-13,190,sway-26,186,4.3,13.,"9ac947")
   if paper:
    crease(Vector2(-3,182),Vector2(7,192),Vector2(19,192),Vector2(7,185),13.3,3.6,"a9d768",TEAL)
    crease(Vector2(-4,181),Vector2(-16,188),Vector2(-26,186),Vector2(-16,181),13.3,3.6,"c2d94a",TEAL)
  "qiao":
   cutout([-38,140,-42,180,40,181,37,143],10.,_shade(cloth,.25),1.78)
   cutout([-39,147,-39,160,39,159,39,147],11.,SADDLE)
   for i in [148,159]:stroke(-39,i,0,i-3,40,i,1.,12.,GOLD,.77)
   oval(0,142,54,5.1,13,cloth,1.)
   for s in [-1,1]:
    oval(s*7,188,7,6.7,10.,GOLD,.4)
    oval(s*7,188,4,4.,11.,ink)
   cutout([-2,177,2,177,2,188,-2,188],12.,GOLD)
   if not back:dial(0,154,13.9,14.)
  "lu":
   for j in 5:
    oval(15*j-30,166+sin(j*.78)*9.,20,17,10.+j,hat,.95)
   oval(0,159,39.,14.,15.,CREAM)
   cutout([-42,143,-44,163,44,163,41,143],16.,hat,.62)
   for k in range(-2,3):stroke(k*13,148,k*14,157,k*15,162,1.2,17.,_shade(hat,.24))
   oval(0,142,45.,6.,18.,trim,.62)
   if not back:blossom(-29,144,8.1,19.,cloth)
  "yu","cen":
   oval(0,162,51,16.5,10.,hat if crown=="cen" else cloth,1.46,.045)
   oval(0,152,45,7.,11.,_shade(cloth,.27),.81)
   oval(0,148,46,2.1,12.4,GOLD)
   oval(0,142,48.,5.2,13.7,cloth,.91)
   if not back:
    button(0,154,11.4,14.1,trim)
    if crown=="cen":
     stroke(0,160,0,154,0,148,1.2,16.,ink,.9)
     stroke(-7,152,0,144,7,152,1.1,16.,ink,.7)
     stroke(-5,156,0,156,5,156,1.1,16.,ink,.8)
    else:
     for s in [-1,1]:
      for j in 3:stroke(s*8,154+j*3,s*20,153+j*4,s*(23+j*4),155+j*4,1.35,15.,GOLD,.67)
     cutout([-11,159,11,159,11,147,-11,147],17.,CREAM)
     for s in [-1,1]:stroke(s*11,159,s*5,155,0,153,.82,18.,SADDLE,.82)
     oval(0,152,2.2,2.2,19.,VERMILION)
  "he":
   oval(-4,168,20,18,8,hair,1.6)
   oval(-2,158,26,5,9.,trim)
   stroke(-39,162,-2,168,43,179,1.8,10.,SADDLE,.7)
   button(42,179,5,11.)
   blossom(-34,139,11,11.,trim)
   blossom(-22,145,7,11.9,hat)
  "mo":
   for j in range(-2,3):
    stroke(j*12,142,j*12-6,162,j*12+14,178-absf(j)*4,11.,9.+j*.25,hair)
    stroke(j*12,150,j*12,166,j*12+7,170-absf(j)*4,1.5,10.2,gleam)
   oval(0,148,46.,6.7,11.1,SADDLE,1.)
   if not back:
    for s in [-1,1]:
     var x=s*18
     oval(x,149,16,16,13.,ink,1.)
     oval(x,149,14,14,14.,GOLD)
     oval(x,149,12,12,15.,TEAL)
     oval(x,149,9.9,9.9,16.,hat)
     stroke(x-7,147,x-2,151,x+3,156,1.46,17.,CREAM,.79)
     stroke(x+1,143,x+4,146,x+7,149,1.2,17.,CREAM,.8)
  "ting":
   oval(0,154,45.,19.,10.,cloth,1.43)
   oval(0,143,55.,6.1,11.,cloth,1.31)
   oval(0,149,46,3.2,12.,trim)
   for s in [-1,1]:
    oval(s*18,170,10.,11.1,13.,hat,.9)
    if not back:
     oval(s*18,171,8.,8.,14.,CREAM)
     oval(s*18,171,5.,6.,15.,ink)
     oval(s*18-1,173,1.8,1.8,16.,CREAM)
   if not back:stroke(-7,162.,0,153.,7,162.,1.06,14.,ink)
  "ma":
   oval(-4,157,45,18,10,cloth,1.4)
   oval(-20,174,10.,12,11.,trim,1.1)
   for i in range(-3,4):
    stroke(i*12,144,i*12,162,i*9-13,171,2.25,12.,_sun(cloth,.27))
   oval(0,145,48,7.,13,trim,1.)
   for s in [-1,1]:
    oval(s*44,111,10,14,11,trim,1.2)
    oval(s*46,111,8.,10.,12,hat)
    star(s*46,111,6.,13,cloth)
  "xia":
   oval(-3,155,51.,17.,10.,cloth,1.81,.12)
   oval(-12,171,5.,6.,11.,trim,.9)
   oval(0,144,48,5,11.3,trim,.7,.11)
   for k in 5:star(-30+k*11,154+k%2*6.,3.2,12.,CREAM)
   stroke(33,153,42,149,44,130,.7,12.,GOLD,.95)
   star(32,153,11.,13.,hat,5,.49)
   star(44,130,5.,13.,hat)
 if motif>=0 and not back:
  var x=32 if crown in ["he","mo","ting"] else -32
  if motif==0:dial(x,151.,6.94,21)
  elif motif==1:blossom(x,151.,7.5,21.,CREAM)
  else:star(x,151.,7.6,21.,GOLD,4 if motif==2 else 5)
 angle=0.

func pet(species):
 if stock.has(species):return stock[species]
 pin=Vector2.ZERO
 var ginger="e47726"
 var pink="f68171"
 var fleece="f2d9b3" if wash or oil else LINEN
 var meadow="ffdfa4"
 var ivory="f6e6cb" if wash else CREAM
 if species in ["cow","sheep"]:
  var lamb=species=="sheep"
  for i in 4:
   var x=-33+i*17
   var c=SADDLE if lamb else ivory
   cutout([x-5,37,x+6,36,x+4,4,x-4,4],1.-(i%2)*4,_shade(c,.24) if i%2 else c,.8)
   oval(x,5,5.8,4.8,2.,ink)
  if lamb:
   oval(-46,48,7,9,0.,fleece,1.)
   oval(-10,43,37,23,3.,meadow,1.6)
   for k in 11:
    var a=TAU*k/11.
    oval(-10+32*sin(a),43+19*cos(a),11.,11.,4.+k*.22,ivory,.66)
   for k in 3:
    var wool=-30+k*15
    oval(wool,45.+4*(k%2),12.,11.,7.+k*.29,fleece)
    stroke(-34+k*15,48.,-28+k*15,53.,-24+k*15,47.,1.,8.,CREAM)
    if oil:
     stroke(wool+6,41,wool-12,35,wool-6,52,1.9,8.2,"dca577")
     stroke(wool-8,52,wool-4,62,wool+9,50,2.2,8.4,CREAM)
    elif paper:
     crease(Vector2(wool,54),Vector2(wool-8,44),Vector2(wool-1,39),Vector2(wool+8,44),7.9,2.6,CREAM,fleece)
    elif wash:
     stroke(wool-13,64,wool-9,77,wool+4,70,4.7,5.22,fleece,.23)
  else:
   if wash or oil:
    stroke(-35,54,-68,69,-58,41,2.,2.,SADDLE,.75)
    stroke(-59,47,-57,36,-66,31,4.,2.7,ink,.21)
   else:
    stroke(-35,54,-58,42,-51,23.,1.65,2.,_shade(ivory,.21),.85)
    oval(-51,23,4.8,7.,2.7,ink)
   if paper:
    cutout([-49,52,-37,64,-21,69,13,65,29,57,25,30,8,20,-26,20,-44,29],3.,ivory,1.9)
    crease(Vector2(-44,29),Vector2(-26,20),Vector2(-9,48),Vector2(-33,52),3.2,3.,fleece,"e9c8a4")
   else:oval(-10,44,39,24.,3.,ivory,1.9)
   oval(-27,57,14.,10.,4.,ink)
   oval(-16,46,8.,8.,5.,ink)
   oval(2,34,10.,8.,4.,ink)
   cutout([19,50,40,40,35,35,15,44],7.,VERMILION,.6)
   button(29,33,6.4,8.)
  for s in [-1,1]:
   if not lamb:
    cutout([28+11*s,72,28+17*s,89,28+22*s,68],8.,GOLD,.86)
   oval(28+s*23,67,10.,5.8,8.,SADDLE if lamb else ink,1.,s*.32)
   oval(28+s*23,67,6.,3.,9.,pink,0.,s*.32)
  oval(28,58,24,20.,10.,SADDLE if lamb else ivory,1.6)
  if lamb:
   for i in 3:oval(15+i*12,73+4*(i%2),10.,9.,11.+i*.49,LINEN,.84)
  else:oval(13.,69.,7.8,8,11.,ink)
  for s in [-1,1]:
   _bead(28+9.7*s,60.,13.,3.4)
   oval(28+16.*s,54,3.6,1.8,14.,pink)
  oval(28,48,11. if lamb else 15.,7.8,15.,meadow if lamb else "ffb191",1.)
  if lamb:
   oval(28,50,2.63,1.6,16,ink)
   stroke(24.,46,28,44.,32.,46.,.69,16.,SADDLE)
  else:
   for s in [-1,1]:oval(28+s*5,49,1.67,2.46,16,SADDLE)
 elif species=="cat":
  if oil:
   stroke(-12,11,-43,13,-40,39,5.2,1.,ginger,.86)
   stroke(-40,39,-35,64,-24,48,5.,1.2,ginger,.66)
   stroke(-26,53,-23,49,-27,43,4.7,2.,LINEN,.18)
   stroke(-42,34,-39,55,-30,54,1.,2.15,LINEN)
  elif wash:
   stroke(-10,11,-45,12,-49,54,5.,1.,ginger,.87)
   stroke(-49,48,-55,58,-51,68,4.4,2.,fleece)
   for i in 2:oval(-48+i*2,44-i*8,4.,2.,2.2,SADDLE)
  else:
   stroke(-10,11,-39,14,-32,44.,5.2,1.,ginger,.81)
   oval(-33,43,5.,7.,1.86,CREAM)
   for i in 2:oval(-33+i,34-i*8,4.,2.,2.2,SADDLE)
  oval(-3,19,17,16,4.,ginger,1.)
  oval(4.,18.,10.,12.,5.,CREAM)
  for s in [-1,1]:
   oval(2+9*s,5,7.,5.,6.,CREAM,.9)
   cutout([6+21*s,44,6+19*s,64,6+5*s,53],7.,ginger,1.)
   cutout([6+18*s,47,6+17*s,59,6+9*s,52],8.,pink)
   if paper:
    crease(Vector2(6+19*s,64),Vector2(6+21*s,44),Vector2(6+16*s,49),Vector2(6+5*s,53),8.1,2.3,SADDLE,pink)
  oval(5.,27,16.,3.,7.,TEAL,.6)
  button(6,23,4.,8.)
  oval(6,42,23.,17.,9.,ginger,1.54)
  for s in [-1,1]:
   _bead(6+9*s,42.,11.,3.55)
   for j in 2:stroke(6+12*s,36.,6+21*s,36.-j*3,6+26*s,40-j*6,.61,12.,ink,.53)
   oval(6+3*s,36.,5.1,4.2,13.+s*.15,CREAM)
  for j in [-1,0,1]:stroke(6+7*j,57,6+6*j,54,6+5*j,50.,1.7,12,SADDLE,.26)
  oval(6,38,2.1,1.63,14.,ink)
 else:
  for s in [-1,1]:oval(6*s,3.,5.3,3.1,1.,VERMILION,.7)
  oval(-2,16.,14.,12.,3.,GOLD,1.4)
  oval(-14,21,7.,3.8,4.,meadow,.71,-.58)
  if paper:
   crease(Vector2(-1,16),Vector2(-15,10),Vector2(-18,16),Vector2(-15,22),4.1,4.,VERMILION,"efa028")
  elif wash or oil:
   for i in 3:stroke(-6,12,-19,11+i*3,-24-i*2,18+i*5,3.3,4.+i*.22,_sun("ed9228",i*.22))
  else:oval(-8,15,8.,5.3,5.,"ec8f23",.8,.22)
  oval(4,27,17,14,6.,"ffdb4a",1.3)
  for s in [-1,1]:
   _bead(4+7*s,27,7.5,2.39)
   oval(4+s*11,24.,2.1,1.,8.,pink)
  cutout([0,24,4,25,9,24,4,20],9.,VERMILION,.5)
  stroke(2.,40.,0.,44.,-5.,45.,2.,7.,"ffa02a")
  stroke(3.,40.,5.,46.,10.,46.,2.4,7.,GOLD)
 stock[species]=[_finish()]
 return stock[species]

func _bead(x,y,z,r):
 oval(x,y,r*1.14,r*1.43,z,CREAM)
 oval(x,y,r,r*1.31,z+1.,ink)
 oval(x-r*.28,y+r*.38,r*.38,r*.38,z+1.7,CREAM)
