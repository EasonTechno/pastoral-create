extends RefCounted
## Three continuous rings of cut landscape beyond the streamed valley.
## Each rotates by a different fraction of walking distance, so the
## nearer silhouettes slide across the distant ice on the horizon.
var screen
var sets={}
var ink=ShaderMaterial.new()
var paper=PackedVector3Array()
var tint=PackedColorArray()
var chosen=0
const RANGE=[88.,72.,54.]
const BASE=[8.6,5.2,2.65]
const PEAK=[11.2,7.5,4.35]

func _triangle(a,b,c,shade,layer):
 for pt in [a,b,c]:
  paper.append(pt)
  tint.append(Color(shade,float(layer)/2.,clampf((pt.y+2.)/17.,0.,1.)))

func _peak(style,bank,k,count):
 var f=TAU*k/count
 var rhythm=sin(f*17.+bank)*.124+cos(f*12.-bank)*.117
 var summit=pow(.5+.5*sin(f*(9.+2.*bank)+.78*cos(f*7.)+bank),1.32)
 var tip=BASE[bank]+PEAK[bank]*(summit+rhythm)
 if style==1:tip=tip*.84+.67*sin(f*31.)
 elif style==2:tip=snappedf(tip,1.27)
 elif style==3:tip+=1.42*sin(f*24.+bank)+.49*sin(f*45.)
 else:tip+=.6*cos(f*26.-bank)
 var r=RANGE[bank]+1.72*cos(f*11.)
 return Vector3(cos(f)*r,tip,sin(f)*r)

func _range(style):
 if sets.has(style):return sets[style]
 var steps=[0,288,128,240,144][style]
 for bank in 3:
  var a=_peak(style,bank,0,steps)
  for k in steps:
   var b=_peak(style,bank,k+1,steps)
   var aa=Vector3(a.x,-13.,a.z)
   var bb=Vector3(b.x,-13.,b.z)
   var split=a.y<b.y
   var scale=.02 if style==1 else (.17 if style==3 else .12)
   var value=.4+scale*(1. if split else -1.)
   var middle=(aa+bb+a+b)*.25
   middle-=Vector3(middle.x,0,middle.z).normalized()*1.61
   _triangle(aa,a,middle,value-.07,bank)
   _triangle(a,b,middle,value,bank)
   _triangle(bb,b,middle,value+.045,bank)
   _triangle(aa,bb,middle,value-.06,bank)
   var lip=.024 if style==2 else (.079 if style==4 else .042)
   var u=a.lerp(aa,lip)
   var t=b.lerp(bb,lip)
   var inside=Vector3(middle.x,0,middle.z).normalized()*.45
   if bank==0:
    _triangle(a-inside,b-inside,t-inside,.99,bank)
    _triangle(a-inside,t-inside,u-inside,.99,bank)
   if bank==2:
    for j in 2:
     var at=a.lerp(b,.28+.42*j)-inside
     if k%5==1:continue
     var tree=(b-a).normalized()*.496
     tree.y=0.
     var top=at+Vector3.UP*(1.35+.81*sin(k*1.56+j))
     _triangle(at-tree,at+tree,top,.26,bank)
   a=b
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=paper
 data[Mesh.ARRAY_COLOR]=tint
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 sets[style]=mesh
 paper.clear()
 tint.clear()
 return mesh

func draw(v,day,amber,cloud):
 if not v.style or v.survey or not v.home.visible:
  if screen:screen.hide()
  return
 if not screen:
  screen=MeshInstance3D.new()
  screen.name="Distant ranges"
  ink.shader=preload("res://assets/backcloth.gdshader")
  screen.material_override=ink
  screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  v.add_child(screen)
 screen.show()
 if chosen!=v.style:
  chosen=v.style
  screen.mesh=_range(chosen)
 var p=v.camera.position
 screen.position=Vector3(p.x,.19*v.ground,p.z)
 ink.set_shader_parameter("weather",Vector3(day,amber,cloud))
 ink.set_shader_parameter("travel",fposmod((p.x*.77+p.z*.42)*.0017,TAU))
