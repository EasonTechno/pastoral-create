extends RefCounted
## One reusable mesh per mature crop. Positions are authored relative to
## the center of a one-meter bed. Wind and daylight come from the caller.
const UP=Vector3.UP
var points=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()

func build(id:String,material)->Mesh:
 points.clear()
 normals.clear()
 colors.clear()
 match id:
  "wheat3":_wheat()
  "pumpkin3":_pumpkin()
  "carrot3":_carrot()
  _:return null
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=points
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_COLOR]=colors
 # Mature stalks may exceed one grid unit, so the wind shader uses
 # continuous local height for this mesh instead of tiled world height.
 var uvs=PackedVector2Array()
 uvs.resize(points.size())
 uvs.fill(Vector2(0.,1.25))
 arrays[Mesh.ARRAY_TEX_UV]=uvs
 var result=ArrayMesh.new()
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 result.surface_set_material(0,material)
 return result

func _face(a:Vector3,b:Vector3,c:Vector3,tint):
 var n=(c-a).cross(b-a).normalized()
 var col=Color(tint)
 for p in [a,b,c]:
  points.append(p)
  normals.append(n)
  colors.append(col)

func _rad(angle):
 return Vector3(sin(angle),0,cos(angle))

func _ring(p,r,n,a=0.):
 var out=PackedVector3Array()
 for i in n:out.append(p+_rad(i*TAU/n+a)*r)
 return out

func _band(low,high,tint):
 for i in low.size():
  var j=(i+1)%low.size()
  _face(low[i],high[i],low[j],tint)
  _face(low[j],high[i],high[j],tint)

func _cap(ring,tip,tint):
 for i in ring.size():_face(tip,ring[(i+1)%ring.size()],ring[i],tint)

# Folded blades are solid from overhead and from either side near ground.
func _blade(start,dir,reach,rise,width,droop,base,tip):
 var axis=dir.cross(UP)*width
 var mid=start+dir*reach*.48+UP*rise*.72
 var end=start+dir*reach+UP*(rise-droop)
 var ridge=mid+UP*(width*.46)-dir*width*.41
 var left=mid-axis
 var right=mid+axis
 _face(start,left,ridge,base)
 _face(start,ridge,right,base)
 _face(end,ridge,left,tip)
 _face(end,right,ridge,tip)
 _face(start,right,left,base)
 _face(end,left,right,base)

func _wheat():
 # Different strides and bends keep the field from forming rows of spikes.
 for i in 8:
  var angle=i*2.399963
  var d=_rad(angle)
  var p=d*sqrt(i/7.)*.381+UP*.013
  var h=.53+.097*sin(i*8.15)+.041*cos(i*2.46)
  var bend=_rad(angle*.63)*.063
  var knee=p+UP*h*.53+bend*.33
  var head=p+UP*h+bend
  var stem=_ring(knee,.025,3,angle)
  _band(_ring(p,.028,3,angle),stem,"b07a29")
  _band(stem,_ring(head,.021,3,angle),"ecaf35")
  _blade(p+UP*.092,d,.163,h*.79,.055,.018,"b67e1f","efbf38")
  _blade(knee,-d,.177,.31,.044,.038,"de8e26","ffe66e")
  # Overlapping grain scales on a bowed rachis, rising to a pale awn.
  var slope=bend*.96
  var base=_ring(head,.036,4,angle)
  var top=_ring(head+UP*.284+slope,.046,4,angle)
  _band(base,top,"df8822")
  _cap(top,head+UP*.387+slope*1.42,"ffe97b")
  for level in 3:
   var anchor=head+UP*(level*.084)+slope*(level*.293)
   for n in 3:
    var ray=_rad(n*TAU/3.+angle+level*PI/3.)
    var side=UP.cross(ray)*.065
    var mid=anchor+UP*.076+ray*.055
    var apex=anchor+UP*.161+ray*.075+slope*.24
    var ridge=mid+ray*.031
    _face(anchor,mid-side,ridge,["ee9624","fcb32f","ffbd32"][level])
    _face(anchor,ridge,mid+side,["f5a31d","ffbd2d","ffcf4e"][level])
    _face(apex,ridge,mid-side,["ffc13d","ffcf4b","ffdf67"][level])
    _face(apex,mid+side,ridge,["ffd03c","ffe45d","fff393"][level])

func _pumpkin():
 for i in 8:
  _blade(UP*.075,_rad(i*TAU/8.),.51,.119,.153,.078,"306036","709831")
 # A continuous fluted surface keeps adjacent lobes joined as they sway.
 var rings=[]
 for layer in [[.035,.238],[.136,.358],[.274,.41],[.406,.391],[.519,.322],[.578,.19],[.511,.049]]:
  var ring=PackedVector3Array()
  for k in 32:
   var lobe=sin(k*PI*.25)
   var r=layer[1]*(.805+.195*absf(lobe))*(1.+.025*cos(k*.58))
   ring.append(_rad(k*TAU/32.)*r+UP*(layer[0]+.017*absf(lobe)))
  rings.append(ring)
 var light=["ce4a25","fa7318","ff8c17","ffa11c","ffb73c","fd981c"]
 var shade=["a73b25","d55115","e86513","f67d12","fa9119","dc5d15"]
 for i in 6:
  for k in 32:
   var j=(k+1)%32
   var low=rings[i]
   var high=rings[i+1]
   var col=shade[i] if k%4 in [0,3] else light[i]
   _face(low[k],high[k],low[j],col)
   _face(low[j],high[k],high[j],col)
 var base=_ring(UP*.505,.088,6)
 var middle=_ring(Vector3(.019,.638,.013),.057,6)
 var top=Vector3(-.031,.727,.046)
 var cut=_ring(top,.048,6)
 _band(base,middle,"57842d")
 _band(middle,cut,"719339")
 _cap(cut,top+UP*.007,"d9c76c")
 _blade(UP*.604,_rad(1.14),.32,.125,.142,.139,"369247","81b931")
 # A curling tendril along the fruit's shoulder.
 var lower=UP*.644
 for i in 14:
  var a=i*.59
  var radius=.11-.0053*i
  var upper=Vector3(-.147+cos(a)*radius,.649+sin(a)*radius,.058+.003*i)
  var w=Vector3(.012*cos(a),.012*sin(a),0)
  var last=Vector3(.012*cos(a-.59),.012*sin(a-.59),0)
  _face(lower-last,upper+w,upper-w,"98bd36")
  _face(lower-last,lower+last,upper+w,"98bd36")
  _face(lower-last,upper-w,upper+w,"80a028")
  _face(lower-last,upper+w,lower+last,"80a028")
  lower=upper

func _carrot():
 for i in 4:
  var angle=PI*.25+i*PI*.5
  var p=_rad(angle)*.331
  var h=.245+.019*cos(i*2.17)
  var tip=p+UP*h
  var belt=_ring(p+UP*h*.61,.147,8,angle)
  var rim=_ring(tip,.095,8,angle)
  _band(_ring(p,.093,8,angle),belt,"ef5f18")
  var fold=_ring(p+UP*h*.876,.137,8,angle)
  _band(belt,fold,"ff821b")
  _band(fold,rim,"ff9e22")
  _cap(rim,tip+UP*.033,"ffb33b")
  # A tuft of folded, alternating serrated fronds.
  for k in 6:
   var dir=_rad(angle+k*TAU/6.)
   var axis=UP.cross(dir)
   var start=tip+dir*.041
   var rise=.403+.093*sin(2.28*k+i)
   var lean=.184+.062*cos(k*11.4)
   var end=start+dir*lean+UP*rise
   var root=start+UP*.192+dir*lean*.18
   _blade(start,dir,lean,rise,.063,0.,"237a3f","8dc833")
   for sign_x in [-1,1]:
    var tooth=root+axis*sign_x*.108+UP*.117+dir*.058
    var edge=root+axis*sign_x*.032
    var finish=end.lerp(root,.42)
    _face(edge,tooth,finish,"53af39")
    _face(edge,finish,tooth,"549733")
  _blade(tip, _rad(angle+.23),.073,.557,.054,.016,"398641","a4d844")
