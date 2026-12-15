extends RefCounted
## Each plate has a face and cut edge. Positions are local to a stage
## pivot and measured in field tiles, including the thickness of the card.
const INK=0
const SHADE=1
const BLUE=2
const SKY=3
const WALL=4
const PALE=5
const WHITE=6
const RED=7
const FLAME=8
const DEEP=9
const WOOD=10
const GOLD=11
const SUN=12
const TEAL=13
const LEAF=14
const PINK=15
const BROWN=16
const LIGHT=17
const SETS=[
 [],
 ["30384b","38516b","4e82a0","9ac0c3","e2b887","f2deb1","fff9e6","c45139","ec9363","8f3f44","a5654d","e6a24a","ffdd88","428e89","94b969","e68687","73453c","ffe793"],
 ["101f30","183544","16545b","6c9996","d8a360","efd296","fff1bc","c13823","ee6430","7c251d","9c4121","e0922b","ffd568","187365","609331","e16c35","482625","ffdf77"],
 ["18173f","232557","234489","5ba6ae","d97d33","f2b14d","ffefa5","c5391c","f76618","962034","a8442a","ee8f1f","ffdc43","157d71","8bae38","eb5267","4c2040","ffec85"],
 ["382b3f","334562","287689","87c6c5","d4915f","f4d29f","fff5da","cc3e36","f16b49","8f253a","a75736","eca040","ffda78","269789","7bb558","e37677","71374a","ffde8a"]
]
var dye=[]
var style=1
var thick=1.
var trim=INK
var span=0.
var lean=0.
var socket=Vector2.ZERO
var wheel=Vector2.ZERO
var points=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var lights=PackedVector2Array()
var axis=Vector2.RIGHT
var up=Vector2.UP
var shift=Vector2.ZERO
var winter=false
var _tint=Color.WHITE
var _lit=Vector2.ZERO

func setup(id:int,snow:bool):
 style=id
 winter=snow
 for entry in SETS[id]:dye.append(Color(entry))
 if winter:
  dye[SKY]=Color("cadfea")
  dye[WHITE]=Color("fffaf5")
 thick=[1.,.62,.84,1.,1.36][style]
 trim=[INK,SHADE,INK,INK,WHITE][style]
 orient(Vector2.ZERO,0.)

func begin(height=0.,slant=0.):
 span=height
 lean=slant
 orient(Vector2.ZERO,0.)

func orient(o,az):
 shift=o
 axis=Vector2.RIGHT.rotated(az)
 up=Vector2(-axis.y,axis.x)

func warp(q:Vector2)->Vector2:
 if span==0.:return q
 var r=q.y/span
 var x=q.x
 match style:
  1:
   # A slightly sunken floor and sagging roofline pulled by the chimney.
   return Vector2(x*(1.-.085*r)+lean*r*(.56+.64*r)+.023*sin(5.*q.y+1.4*x),q.y+.046*sin(1.73*x+2.03*r)+.064*r*x)
  2:
   return Vector2(x*(1.+.091*r)+lean*r,q.y+.035*absf(x))
  3:
   return Vector2(x*(.95+.092*r)+lean*r+.162*sin(TAU*(r-.056))+.045*cos(3.*q.y+1.06*x),q.y+.121*sin(1.48*x-r*3.5)+.092*x*r)
  _:
   return Vector2(x*(1.-.045*r)+lean*r,q.y)

func at(q:Vector2,layer:float)->Vector3:
 var p=warp(shift+axis*q.x+up*q.y)
 return Vector3(p.x,p.y,layer)

func finish(material):
 var mesh=ArrayMesh.new()
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=points
 data[Mesh.ARRAY_NORMAL]=normals
 data[Mesh.ARRAY_TEX_UV]=lights
 data[Mesh.ARRAY_COLOR]=colors
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 mesh.surface_set_material(0,material)
 points.clear()
 normals.clear()
 colors.clear()
 lights.clear()
 return mesh

func color(n):
 _tint=dye[n] if n is int else n
 _lit=Vector2(1.,0.) if n is int and n==LIGHT else Vector2.ZERO

func tri(a:Vector3,b:Vector3,c:Vector3,n:Vector3):
 points.append(a)
 points.append(b)
 points.append(c)
 normals.append(n)
 normals.append(n)
 normals.append(n)
 colors.append(_tint)
 colors.append(_tint)
 colors.append(_tint)
 lights.append(_lit)
 lights.append(_lit)
 lights.append(_lit)

func panel(a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3):
 tri(a,b,c,n)
 tri(a,c,d,n)

func cut(q:Array,z:float,hue,depth=0.,edge=SHADE,convex=false):
 var path=PackedVector3Array()
 var count=q.size()
 for p in q:path.append(at(p,z))
 color(hue)
 if convex:
  for i in range(1,count-1):tri(path[0],path[i],path[i+1],Vector3.BACK)
 else:
  var ids=Geometry2D.triangulate_polygon(PackedVector2Array(q))
  for i in range(0,ids.size(),3):tri(path[ids[i]],path[ids[i+1]],path[ids[i+2]],Vector3.BACK)
 if depth<=0.:return
 color(edge)
 var back=Vector3.FORWARD*depth
 for i in count:
  var a=path[i-1]
  var b=path[i]
  var n=Vector3(b.y-a.y,a.x-b.x,0.).normalized()
  panel(a,b,b+back,a+back,n)

func p(data:Array,z:float,hue,depth=0.,edge=SHADE):
 var path=[]
 for j in range(0,data.size(),2):path.append(Vector2(data[j],data[j+1]))
 cut(path,z,hue,depth,edge)

func fold(q:Array,z:float,x:float,y:float,rise:float,tones:Array):
 var apex=at(Vector2(x,y),z+rise)
 var last=at(q.back(),z)
 for j in q.size():
  var a=at(q[j],z)
  var n= (last-apex).cross(a-apex).normalized()
  if n.z<0.:n=-n
  color(tones[j%tones.size()])
  tri(apex,last,a,n)
  last=a

func rect(x,y,w,h,z,hue,depth=0.,edge=SHADE):
 var a=Vector2(x-w*.5,y-h*.5)
 var b=Vector2(x+w*.5,y-h*.5)
 var c=Vector2(x+w*.5,y+h*.5)
 var d=Vector2(x-w*.5,y+h*.5)
 if depth>0.:cut([a,b,c,d],z,hue,depth,edge,true)
 else:
  color(hue)
  panel(at(a,z),at(b,z),at(c,z),at(d,z),Vector3.BACK)

func mark(x1,y1,x2,y2,w,z,hue,end=-1.):
 var a=Vector2(x1,y1)
 var b=Vector2(x2,y2)
 var dir=(b-a).orthogonal().normalized()*.5
 var m=w*dir
 var n=dir*(w if end<0. else end)
 color(hue)
 panel(at(a+m,z),at(b+n,z),at(b-n,z),at(a-m,z),Vector3.BACK)

func stroke(path:Array,w,z,hue):
 for i in range(2,path.size(),2):mark(path[i-2],path[i-1],path[i],path[i+1],w,z,hue)

func oval(x,y,w,h,z,hue,n=12,depth=0.,edge=SHADE):
 var arc=[]
 for j in n:
  var t=TAU*j/n
  arc.append(Vector2(x+cos(t)*w,y+sin(t)*h))
 cut(arc,z,hue,depth,edge,true)

func dot(x,y,r,z,hue,n=12):oval(x,y,r,r,z,hue,n)

func glint(x,y,s,z,hue):
 for i in [-1.,1.]:
  mark(x,y,x+s*i,y,.41*s,z,hue,0.)
  mark(x,y,x,y+1.3*s*i,.4*s,z,hue,0.)

func cog(x,y,r,z,count=12):
 var ring=[]
 for i in count:
  for d in [-.46,-.26,.26,.46]:
   var u=Vector2.RIGHT.rotated((i+d)*TAU/count)
   ring.append(Vector2(x,y)+u*(r if absf(d)<.4 else .79*r))
 cut(ring,z,GOLD,.083*thick,WOOD)
 dot(x,y,r*.712,z+.005,BROWN,24)
 dot(x,y,r*.632,z+.01,BLUE,24)
 for j in 6:
  var t=TAU*j/6.
  mark(x,y,x+r*.71*cos(t),y+r*.71*sin(t),r*.127,z+.014,SUN)
 dot(x,y,r*.34,z+.018,GOLD)
 dot(x,y,r*.19,z+.021,INK)

func arch(x,y,w,h,z,hue,depth=0.,edge=SHADE):
 var r=w*.5
 var arch_top=h-r
 var contour=[Vector2(x-r,y),Vector2(x+r,y)]
 for i in 11:
  var t=PI*i/10.
  contour.append(Vector2(x+r*cos(t),y+arch_top+r*sin(t)))
 cut(contour,z,hue,depth,edge,true)

# A dark inlay under a relief is displaced by the depth of the gap and the
# angle of the light. The full silhouette is a single inexpensive cutout.
func inlay(start:int,gap:float):
 for i in range(start,points.size()):lights[i]=Vector2(0.,gap)

func window(x,y,w,h,z,frame=BLUE):
 var r=.066 if w>.56 else .046
 var first=points.size()
 arch(x+r*.38,y-r*.59,w+.095,h+.075,z,BROWN if style!=2 else INK)
 inlay(first,r*thick)
 arch(x,y,w+.09,h+.07,z+.045,trim,.045*thick,BROWN)
 arch(x,y,w,h,z+.063,frame,.026,BROWN)
 arch(x,y+.084,w-.143,h-.16,z+.071,LIGHT)
 rect(x,y+h*.45,w*.086,h-.14,z+.082,frame)
 rect(x,y+h-w*.56,w-.09,.064,z+.085,frame)
 rect(x,y-.018,w+.18,.104,z+.108,GOLD,.07,WOOD)
 mark(x-w*.43,y+.008,x+w*.58,y+.008,.028,z+.112,WHITE)
 if w>.67:mark(x-w*.253,y+h-.234,x-w*.253,y+.169,.055,z+.085,WHITE,.017)

func fan(x,y,r,z):
 var n=7 if style!=4 else 5
 dot(x,y,r*1.1,z,INK,22)
 dot(x,y,r,z+.014,SUN,22)
 dot(x,y,r*.844,z+.029,TEAL,24)
 for i in n:
  var u=Vector2.RIGHT.rotated(float(i)*TAU/n)
  var pt=Vector2(x,y)
  cut([pt,pt+u.rotated(-.32)*r*.5,pt+u*r*.76,pt+u.rotated(.32)*r*.5],z+.042,WHITE,0.,SHADE,true)
 dot(x,y,.35*r,z+.059,DEEP)
 dot(x,y,.22*r,z+.072,LIGHT)

func flag(x,y,z,s=1.):
 rect(x,y+.32*s,.05*s,.88*s,z,INK)
 dot(x,y+.78*s,.071*s,z+.01,GOLD)
 p([x,y+.7*s,x+.4*s,y+.76*s,x+.77*s,y+.59*s,x+.58*s,y+.48*s,x+.72*s,y+.36*s,x+.38*s,y+.48*s,x,y+.42*s],z+.014,RED,.05,DEEP)
 mark(x+.07*s,y+.605*s,x+.64*s,y+.61*s,.048*s,z+.018,SUN,0.)

func strokes(x,y,w,h,z,tone,rows=6,az=.23):
 for j in rows:
  var t=j/float(rows)
  var q=sin(7.7*x+4.71*y+1.1*t)
  var h0=h*(.57+.35*absf(q))
  if style==2:
   mark(x+(t-.5)*w,y,x+(t-.5)*w+az*h0,y+h0,.036,z,tone,.003)
  elif style==3:
   var ax=x+(t-.5)*w
   var ay=y+h0*.55
   var term=ax+az*h0
   mark(ax,y,term-.028,ay,.042,z,tone,.084)
   mark(term-.028,ay,term+.038,y+h0,.085,z,tone,.009)
  elif style==1:
   mark(x+(t-.5)*w,y,x+(t-.5)*w+az*h0,y+h0,.029,z,tone,.004)

func flower_box(x,y,w,z):
 rect(x,y-.065,w,.24,z,INK,.09,BROWN)
 rect(x,y-.03,w*.96,.182,z+.018,WOOD)
 rect(x,y+.064,w+.04,.069,z+.04,SUN)
 for j in 5:
  var fx=x+(j-2)*w*.18
  var fy=y+.157+.037*sin(j*2.16)
  mark(fx,y+.112,fx+.087,fy+.17,.16,z+.052,TEAL,.01)
  mark(fx,y+.112,fx-.066,fy+.14,.127,z+.054,LEAF,.01)
  dot(fx,fy+.06,.084,z+.065,[RED,SUN,FLAME,WHITE,PINK][j],7)
