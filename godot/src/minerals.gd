extends RefCounted
## Small ink plates for survey mode. The five reusable cards only occupy
## a single tile each, with the high crystal points peeking above it.
const PAINT=preload("res://assets/minerals.gdshader")
const VEINS={
 "ore":["5b362e","955238","d28545","f6c275","ffefbc"],
 "copper":["622e35","a33731","e3612d","ff9e46","ffdf86"],
 "coal":["221f37","302d4a","424363","656989","a2a9cd"],
 "crystal":["29395e","3457a5","199fc9","57ecd7","e4fff5"]
}
var cache={}
var sun=1.
var clouds=0.
var time=0.

func plant(_v,g,id,x,h,z,t):
 var kind=id if VEINS.has(id) else "stone"
 if not cache.has(kind):cache[kind]=_plate(kind)
 var item=MeshInstance3D.new()
 item.mesh=cache[kind]
 item.position=Vector3(x,h,z)
 item.scale=Vector3.ONE*(.946+.112*t)
 item.rotation.y=TAU*t
 item.extra_cull_margin=1.1
 item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 g.add_child(item)

func light(_v,day,cloud,clock):
 sun=day
 clouds=cloud
 time=clock
 for mesh in cache.values():_light(mesh.material)

func _light(mat):
 mat.set_shader_parameter("daylight",sun)
 mat.set_shader_parameter("overcast",clouds)
 mat.set_shader_parameter("clock",time)

func _plate(kind):
 var image=Image.new()
 var svg='<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><g stroke-linejoin="round" stroke-linecap="round">'+_art(kind)+'</g></svg>'
 if image.load_svg_from_string(svg,1.5)!=OK:push_error("Cannot rasterize mineral illustration")
 image.fix_alpha_edges()
 image.generate_mipmaps()
 var mat=ShaderMaterial.new()
 mat.shader=PAINT
 mat.set_shader_parameter("sheet",ImageTexture.create_from_image(image))
 mat.set_shader_parameter("ore",0. if kind=="stone" else 1.)
 mat.set_shader_parameter("crystal",1. if kind=="crystal" else 0.)
 _light(mat)
 var mesh=QuadMesh.new()
 mesh.material=mat
 return mesh

func _path(fill,data,stroke="",width=4):
 var line=' stroke="#%s" stroke-width="%s"'%[stroke,width] if stroke else ""
 return '<path fill="#%s" d="%s"%s/>'%[fill,data,line]

func _group(x,y,size,angle):
 return '<g transform="translate(%s %s) rotate(%s) scale(%s)">'%[x,y,angle,size]

func _shale(x,y,size,angle):
 var out=_group(x,y,size,angle)
 out+=_path("514c61","M-42 -4 L-33 -29 L-12 -41 L13 -40 L32 -28 L42 -8 L39 8 L25 19 L-8 22 L-31 17 L-43 6Z","332f43",5.4)
 out+=_path("7c7886","M-39 -5 L-28 -22 L-11 -30 L21 -28 L36 -14 L23 2 L25 14 L1 17 L-13 9 L-26 12 L-40 4Z")
 out+=_path("b5acaa","M-35 -18 L-31 -28 L-11 -39 L8 -38 L17 -27 L12 -12 L-6 0 L-24 -5Z")
 out+=_path("958e9b","M13 -36 L29 -26 L35 -15 L23 -5 L10 -11 L17 -25Z M-24 -4 L-10 1 L-15 8 L-24 8Z")
 out+=_path("e4d7be","M-32 -25 L-13 -36 L6 -35 L-9 -29 L-23 -26 L-32 -16Z M-8 -5 L4 -11 L-1 -4Z")
 out+=_path("5c5367","M11 -15 L5 -4 L6 3 L-5 10 L1 1 L-2 -5Z M-32 -9 L-25 -9 L-21 -3Z")
 out+=_path("5d536d","M-9 -23 L-4 -19 L-7 -21 L-8 -14 L-11 -9 L-9 -19 L-16 -20Z M16 5 L25 1 L20 6 L17 13Z")
 out+=_path("e7cbc1","M-29 -11 L-23 -7 L-24 -11Z M-7 -30 L1 -33 L7 -29Z M19 -11 L24 -20 L24 -14Z")
 return out+"</g>"

func _nugget(p,x,y,size,angle):
 var out=_group(x,y,size,angle)
 out+=_path(p[1],"M-16 7 L-19 -8 L-8 -19 L9 -17 L18 -9 L16 6 L6 14 L-8 13Z",p[0],5.7)
 out+=_path(p[2],"M-15 -8 L-7 -17 L9 -15 L15 -9 L12 1 L4 9 L-7 9 L-15 4Z")
 out+=_path(p[3],"M-15 -6 L-9 -15 L2 -15 L7 -7 L0 3 L-9 1Z M9 -11 L14 -9 L11 -3 L6 0Z")
 out+=_path(p[4],"M-13 -7 L-8 -15 L1 -13 L-3 -7 L-7 -3Z")
 return out+"</g>"

func _gem(p,x,y,size,angle):
 var out=_group(x,y,size,angle)
 out+=_path(p[1],"M-13 3 L-18 -45 L-3 -68 L15 -49 L13 -4 L3 11Z",p[0],5.)
 out+=_path(p[2],"M-11 2 L-15 -45 L-4 -62 L12 -48 L1 -36 L4 8Z")
 out+=_path(p[3],"M-15 -45 L-4 -63 L13 -48 L0 -39Z M-14 -42 L-3 -34 L1 4 L-10 0Z M5 -28 L12 -37 L10 -24 L5 -19Z")
 out+=_path(p[4],"M-14 -45 L-4 -63 L-1 -44 L11 -48 L0 -41Z M-12 -38 L-7 -34 L-7 -24 L-11 -17Z")
 out+=_path(p[4],"M-6 -20 L-2 -23 L0 -20 L-6 -12Z M6 -19 L11 -23 L9 -18 L6 -15Z M-2 -34 L2 -30 L1 -26 L-4 -31Z")
 out+=_path("fff7a2","M-7 -2 L-4 -8 L-1 -2 L5 0 L-1 2 L-4 7 L-7 2 L-11 0Z")
 return out+"</g>"

func _spark(x,y,size):
 return _group(x,y,size,0)+_path("fff9d5","M-2 -3 L0 -14 L3 -3 L13 0 L3 3 L0 12 L-3 3 L-12 0Z")+"</g>"

func _art(kind):
 var out=_path("3e3849","M12 80 L47 57 L104 66 L119 96 L85 112 L42 110 L15 99Z")
 if kind=="stone":
  out+=_shale(70,73,1.09,4)
  out+=_path("568450","M27 52 L39 36 L53 30 L78 34 L68 40 L60 39 L57 46 L44 48 L40 54Z")
  out+=_path("b4d462","M29 49 L43 34 L64 31 L56 38 L46 39 L42 46Z")
  out+=_shale(34,91,.554,-11)+_shale(95,98,.438,4)
 elif kind=="crystal":
  var p=VEINS[kind]
  out+=_shale(65,87,1.,0)
  out+=_gem(p,39,76,.752,-28)+_gem(p,87,78,.922,28)+_gem(p,64,80,1.06,-3)
  out+=_shale(38,99,.449,7)+_gem(p,72,96,.571,21)+_shale(99,97,.39,-10)
  out+=_spark(88,29,.927)+_spark(39,69,.59)
 elif kind=="coal":
  var p=VEINS[kind]
  out+=_shale(64,88,.978,5)
  out+=_nugget(p,83,57,1.41,4)+_nugget(p,49,61,1.62,-21)
  out+=_nugget(p,33,89,.862,17)+_nugget(p,86,87,1.18,12)
  out+=_path("bfcee0","M58 58 L64 48 L65 56 L59 64Z M80 84 L93 78 L88 84Z")
 else:
  var p=VEINS[kind]
  out+=_shale(60,80,1.061,-6)
  out+=_path(p[0],"M30 80 L47 62 L53 61 L70 45 L79 48 L62 72 L50 71 L34 89Z")
  out+=_path(p[3],"M28 80 L43 64 L52 64 L61 53 L60 65 L49 69 L38 78Z")
  out+=_nugget(p,49,46,1.144,-14)+_nugget(p,86,57,.972,17)
  out+=_nugget(p,58,83,.75,-20)+_shale(91,94,.585,4)
  out+=_nugget(p,98,83,.575,-7)+_shale(27,98,.365,-8)
  out+=_spark(38,36,.91)
 out+=_path("968997","M10 101 L18 97 L23 104 L18 109 L9 108Z M83 114 L88 108 L98 113 L91 117Z","373344",3.6)
 return out
