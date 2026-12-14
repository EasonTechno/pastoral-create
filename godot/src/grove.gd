extends RefCounted
## One painted crown mesh per species and season. Individual trees can still
## disappear behind the camera, while distant trees share the terrain draw.
const SWATCH = {
 "oak":["206255","35855a","60a745","8dc446","b5d950","e2ef81"],
 "pine":["184356","195862","257367","308b69","56ac74","97d794"],
 "gold":["9b3b39","ca5636","ea8032","fca336","ffd05c","fff097"],
 "pink":["983c60","c25170","ea6c87","fa90a0","ffb5b8","ffe1ce"],
 "summer":["155255","227058","389656","63b749","8ace4a","cfeb74"],
 "maple":["8b3041","b33b37","df5334","f57a34","ffac44","ffd675"],
 "snow":["274858","45717b","75a3b9","a3c9dd","daeff8","fffbed"]
}
const PETALS=["ffbc33","fff3bd","fffefa","fa6051","cab5fa"]
var cache={}
var bark_tint:Color
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var uvs=PackedVector2Array()
var wind=Vector2(0,2)
var leaf=[]
var blossom=false
var simple=false

func _palette(id,season):
 if season==3:return "snow"
 if id=="oak" and season==1:return "summer"
 if id=="oak" and season==2:return "maple"
 if id=="pink" and season==2:return "gold"
 return id

func plant(v,g,a,id,x,y,z,t,near):
 var theme=_palette(id,v.old_season)
 var size=.91+t*.18
 if not near:
  # The far silhouette costs six to eight instances in the terrain batch.
  var c=SWATCH[theme]
  v.put(a,x,y+1.39,z,.45,2.8,.45,v.timber)
  var root=Vector3(x,y,z)
  if id=="pine":
   for i in 5:
    var radius=(2.26-i*.46)*size
    var basis=Basis.from_euler(Vector3(.119,t*TAU+i*.89,.113))
    var at=root+Vector3.UP*(1.63+i*.674)*size
    a.append([Transform3D(basis*Basis.from_scale(Vector3(radius,.871*size,radius)),at),Color(c[mini(4,i+1)])])
  else:
   v.put(a,x,y+3.04*size,z,2.42*size,1.71*size,2.40*size,c[1])
   for i in 5:
    var angle=t*TAU+i*TAU/5.
    var basis=Basis.from_euler(Vector3(-.57,angle,.462))
    var at=root+(_radial(angle)*.966+Vector3.UP*(3.15+.32*cos(i*3.5)))*size
    a.append([Transform3D(basis*(1.496*size),at),Color(c[2+i%2])])
   var top=Basis.from_euler(Vector3(.36,t*TAU,.29))
   a.append([Transform3D(top*Basis.from_scale(Vector3(1.92,1.16,1.91)*size),root+Vector3.UP*3.96*size),Color(c[4])])
  return
 var kind=theme+(" fir" if id=="pine" else "")
 simple=v.detail==0
 # A mod can change the bark between loads. Do not retain old palettes.
 if bark_tint!=v.timber:
  cache.clear()
  bark_tint=v.timber
 var key=kind+(" low" if simple else "")
 if not cache.has(key):
  blossom=theme=="pink"
  leaf=[]
  for tint in SWATCH[theme]:leaf.append(Color(tint))
  _roots(theme,v.timber)
  _trunk(v.timber,id=="pine")
  wind=Vector2(1,2)
  if id=="pine":_fir()
  else:_crown()
  wind=Vector2(0,2)
  cache[key]=_finish(v.box.material)
 var tree=MeshInstance3D.new()
 tree.mesh=cache[key]
 tree.position=Vector3(x,y,z)
 tree.rotation.y=t*31.68
 tree.scale=Vector3.ONE*size
 tree.set_meta("tree",true)
 g.add_child(tree)

func _finish(material):
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertices
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_COLOR]=colors
 arrays[Mesh.ARRAY_TEX_UV]=uvs
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 mesh.surface_set_material(0,material)
 vertices.clear()
 normals.clear()
 colors.clear()
 uvs.clear()
 return mesh

func _tri(a:Vector3,b:Vector3,c:Vector3,hue:Color):
 var normal=(c-a).cross(b-a).normalized()
 for point in [a,b,c]:
  vertices.append(point)
  colors.append(hue)
  normals.append(normal)
  uvs.append(wind)

func _radial(angle):
 return Vector3(sin(angle),0,cos(angle))

func _ring(center,radius,n,phase,noise):
 var points=PackedVector3Array()
 for i in n:
  var angle=TAU*i/n+phase
  var r=radius*(1.+noise*sin(9.71*i+phase))
  points.append(center+_radial(angle)*r+Vector3.UP*noise*cos(i*3.13+phase)*radius)
 return points

func _join(low,high,col):
 for i in low.size():
  var j=(i+1)%low.size()
  _tri(low[i],high[i],low[j],col)
  _tri(low[j],high[i],high[j],col)

func _roots(theme,bark):
 # A small opaque contact shape works even without shadow maps on mobile.
 var shade=Color("91aabc") if theme=="snow" else bark.lerp(Color("3c5e43"),.59)
 var center=Vector3.UP*.039
 var edge=_ring(Vector3.UP*.012,.455,10,.174,0.)
 for i in 10:
  var j=(i+1)%10
  _tri(center,edge[j],edge[i],shade)
  if i%2==0:
   var root=(edge[i]+edge[j])*.47+Vector3.UP*(.035+.038*cos(i))
   var hill=root*.35+Vector3.UP*(.21+.07*sin(i))
   _tri(edge[i],hill,root,bark)
   _tri(root,hill,edge[j],bark.darkened(.12))

func _trunk(bark,fir):
 var foot=_ring(Vector3.DOWN*.06,.4,7,.1,0.)
 var stem=_ring(Vector3(.012,.52,0),.221,7,.17,.05)
 var fork=_ring(Vector3(-.065,1.41,.02),.197,7,.26,.08)
 var neck=_ring(Vector3(.09,2.66,0),.137,7,.08,0.)
 _join(foot,stem,bark.darkened(.12))
 _join(stem,fork,bark.lightened(.05))
 _join(fork,neck,bark)
 if fir:return
 for i in 4:
  var d=_radial(i*1.571)
  var root=_ring(Vector3(-.04,1.17+.18*i,.01),.148,5,0.,0.)
  var elbow=_ring(d*.6+Vector3.UP*(1.64+.17*i),.127,5,0.,0.)
  var tip=_ring(d*.87+Vector3.UP*(2.49+.1*i),.074,5,0.,0.)
  _join(root,elbow,bark.lightened(.035))
  _join(elbow,tip,bark)

# Paint a pair of sunlit leaf shapes turned slightly out of the crown.
func _sprig(p,d,k,size):
 var side=Vector3(d.z,0,-d.x)
 for sign_x in [-1,1]:
  var mid=p+Vector3.UP*size*.5+side*size*.39*sign_x+d*.032
  var tip=mid+Vector3.UP*size*.4+side*size*.57*sign_x+d*.056
  var left=mid-side*size*.5
  var right=mid+side*size*.5
  _tri(p,left,tip,leaf[k])
  _tri(p,tip,right,leaf[k])

func _flower(p,d):
 var side=Vector3(d.z,0,-d.x)
 for i in 5:
  var angle=TAU*i/5.
  var ray=side*cos(angle)+Vector3.UP*sin(angle)
  var span=ray.cross(d)*.054
  var body=p+ray*.087+d*.027
  var tip=p+ray*.129+d*.035
  _tri(p,body-span,tip,leaf[5])
  _tri(p,tip,body+span,leaf[5])

func _puff(p,r,h,tier,phase):
 var n=6 if simple else 7
 var low=_ring(p+Vector3.DOWN*h*.63,r*.79,n,phase,.089)
 var wide=_ring(p,r,n,phase+.22,.08)
 var cap=_ring(p+Vector3.UP*h*.71,r*.71,n,phase+.35,.085)
 var base=p-Vector3.UP*h*.96
 var tip=p+Vector3.UP*h
 for i in n:
  var j=(i+1)%n
  _tri(base,low[i],low[j],leaf[0])
  _tri(tip,cap[j],cap[i],leaf[tier+2])
  # A staggered light break rather than continuous horizontal bands.
  var shade=leaf[tier+int(i%3==1)]
  _tri(low[i],wide[i],low[j],leaf[tier-1])
  _tri(low[j],wide[i],wide[j],shade)
  _tri(wide[i],cap[i],wide[j],leaf[tier+1])
  _tri(wide[j],cap[i],cap[j],leaf[tier+1+int(i%3==0)])
  if i%(3 if simple else 2)==0:
   var d=_radial(TAU*i/n+phase+.22)
   if blossom and (simple or i>0):_flower(wide[i]+d*.005,d)
   else:_sprig(wide[i]-d*.024,d,tier+2,.123+.043*cos(i*5.2+phase))

func _tassel(p,phase):
 var q=_ring(p,.392,5,phase,.113)
 var cap=_ring(p+Vector3.UP*.211,.282,5,phase+.14,.11)
 var point=p-Vector3.UP*.266
 var crest=p+Vector3.UP*.315
 for i in 5:
  var j=(i+1)%5
  _tri(point,q[i],q[j],leaf[1])
  _tri(q[i],cap[i],q[j],leaf[2])
  _tri(q[j],cap[i],cap[j],leaf[3])
  _tri(crest,cap[j],cap[i],leaf[3])
  if i%2:
   var d=_radial(phase+TAU*i/5.)
   if blossom:_flower(q[i]+d*.012,d)
   else:_sprig(q[i],d,4,.127)

func _crown():
 # Interlocking staggered boughs, from underpainting to the sunlit crest.
 for i in 6:
  var a=i*TAU/6.
  _puff(_radial(a)*1.036+Vector3.UP*(2.85+.23*cos(i*2.26)),.98,.87,1,i*1.97)
  if simple:continue
  _tassel(_radial(a+.41)*1.6+Vector3.UP*(2.68+.227*cos(i*2.26)),i*.473)
  _tassel(_radial(a+.18)*1.74+Vector3.UP*(3.21+.249*cos(i*2.26)),i*.716)
 for i in 5:
  var a=.53+i*TAU/5.
  _puff(_radial(a)*.91+Vector3.UP*(3.61+.21*sin(i*3.7)),.935,.77,2,i*2.17)
 _puff(Vector3(0,4.076,0),1.12,.753,3,1.1)

func _fir():
 for i in 4:
  var n=10 if simple else 14
  var r=1.46-.256*i
  var p=Vector3.UP*(1.48+.825*i)
  var brim=_ring(p,r,n,.25*i,.102)
  var mid=_ring(p+Vector3.UP*.43,r*.742,n,.25*i,.094)
  var peak=p+Vector3.UP*1.47
  for k in n:
   var j=(k+1)%n
   _tri(p+Vector3.UP*.07,brim[k],brim[j],leaf[0])
   _tri(brim[k],mid[k],brim[j],leaf[mini(4,i+1)])
   _tri(brim[j],mid[k],mid[j],leaf[mini(4,i+1+k%2)])
   _tri(peak,mid[j],mid[k],leaf[mini(5,i+2)])

# Alpha .89 is the meadow motion tag in gouache.gdshader, not translucency.
func meadow(a,x,y,z,r,t,n,autumn,compact):
 var base=Vector3(x,y,z)
 var olive="938134" if autumn else "438b49"
 var lime="e7bc5b" if autumn else "a7d54d"
 if r<.58:
  var root=base+Vector3(t*.52-.26,0,-.21)
  _blade(a,root,-.67,t*6.,.215-.06*r,.075,olive)
  if not compact:_blade(a,root,.15,t*6.,.23,.057,"bf9e39" if autumn else "76b449")
  _blade(a,root,.77,t*6.,.165,.066,lime)
 if n<.272:
  var stem=base+Vector3(r*.4-.2,0,t*.4-.07)
  var height=.215+.16*t
  var petal=Color(PETALS[int(t*5)%5],.89)
  _blade(a,stem,0.,0.,height,.037,olive)
  if not compact:_blade(a,stem+Vector3.UP*.05,1.,t*6.,.148,.064,lime)
  var top=stem+Vector3.UP*height
  for angle in [0.,PI*.5]:
   var frame=Basis.from_euler(Vector3(.33,t*TAU,0))*Basis(Vector3.UP,angle)
   a.append([Transform3D(frame*Basis.from_scale(Vector3(.235,.064,.093)),top),petal])
  a.append([Transform3D(Basis.from_scale(Vector3(.094,.109,.094)),top+Vector3.UP*.012),Color("ffad23",.89)])

func _blade(a,root,lean,yaw,height,width,tint):
 var frame=Basis.from_euler(Vector3(0,yaw,lean))
 var mid=root+frame.y*(height*.5-.008)
 a.append([Transform3D(frame*Basis.from_scale(Vector3(width,height,width*.78)),mid),Color(tint,.89)])
