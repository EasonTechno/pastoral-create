extends RefCounted
## A single opaque cutout per tree. Species and season share one plate and
## one material. Neither turning the map nor zooming regenerates the art.
const PAPER=preload("res://assets/woodcut.gdshader")
const PALETTE={
 "oak":["19354b","1c5357","317459","5b994d","94b95d","bfd876","fff2a8"],
 "pine":["1e304a","16415c","166064","31876d","5aa96c","99c976","f0ed9c"],
 "pink":["502d50","8d3e60","b25169","e6737b","ff9b91","ffcbad","fff8ce"],
 "gold":["5e3335","8d4135","bc5d2f","dc8038","f0a14c","f6c86d","fff3ab"],
 "pear":["1f3837","175247","27724a","31914d","6cb84d","a2d55b","e8ef81"],
 "fir":["1a3340","164257","1d5f64","307c70","4a9c77","76bf7c","cedd8b"],
 "rose":["573147","9b2f47","c54e64","f57478","ff957c","ffb678","ffebaf"],
 "lemon":["5e392a","864932","bf7424","e79f31","ffc746","ffe478","fff6bb"],
 "spruce":["1e3346","1f4950","396959","538751","90ac58","aec768","e7db83"],
 "red":["5b2835","842536","b03b31","e34b2e","fd7632","ffae4a","ffe88d"],
 "lilac":["392c56","593e7a","89538f","b368af","de94c2","ffbdcf","ffe8d7"],
 "dawn":["563048","963554","c05876","e685a1","f7acb0","ffd4bc","fff8ee"],
 "peach":["643141","9f3e50","cc4f54","ec7369","ff976e","ffd499","fff6cf"],
 "snow":["2d4258","336076","548493","82a8ba","aacfe0","d8edf2","fffef1"]
}
const THEMES={
 "oak":["oak","pear","gold","snow"],"pink":["pink","rose","red","snow"],
 "gold":["gold","lemon","red","snow"],"pine":["pine","fir","spruce","snow"]
}

var cache={}
var time=0.
var sun=1.
var clouds=0.
var wood="8c552f"
var p=[]

# One draw call per wooded chunk. Retiring or chopping down a tree removes
# exactly its slot, even when the tile has already been rebuilt this frame.
class ShadeBatch:
 var mesh=MultiMesh.new()
 var keys=[]
 var slots={}
 func _init(g,width,plane):
  mesh.transform_format=MultiMesh.TRANSFORM_3D
  mesh.use_custom_data=true
  mesh.mesh=plane
  mesh.instance_count=width*width
  mesh.visible_instance_count=0
  var shade=MultiMeshInstance3D.new()
  shade.multimesh=mesh
  shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  g.get_node("Ground").add_child(shade)
 func add(tree,tags):
  var key=tree.get_instance_id()
  var slot=keys.size()
  if slot>=mesh.instance_count:return
  keys.append(key)
  slots[key]=slot
  mesh.set_instance_transform(slot,Transform3D(Basis.IDENTITY,tree.position))
  mesh.set_instance_custom_data(slot,tags)
  mesh.visible_instance_count=keys.size()
  tree.tree_exiting.connect(erase.bind(key),CONNECT_ONE_SHOT)
 func erase(key):
  var slot=slots[key]
  var last=keys.pop_back()
  slots.erase(key)
  if last!=key:
   keys[slot]=last
   slots[last]=slot
   mesh.set_instance_transform(slot,mesh.get_instance_transform(keys.size()))
   mesh.set_instance_custom_data(slot,mesh.get_instance_custom_data(keys.size()))
  mesh.visible_instance_count=keys.size()

const SHADE=preload("res://assets/canopy_shadow.gdshader")
const WASHES=[Color("1b2f50"),Color("132d4c"),Color("4e294c"),Color("344d89")]
var shade_material=ShaderMaterial.new()
var plane=PlaneMesh.new()

func _shade(v,g,tree,kind,x,y,z,size,t):
 if not g.has_node("Ground"):return
 if not plane.material:
  shade_material.shader=SHADE
  shade_material.set_shader_parameter("block",_canopy())
  plane.size=Vector2(4.,4.)
  plane.center_offset=Vector3(.5,.012,.5)
  plane.material=shade_material
  _sunlight(v)
  v.game.farm.dirty.connect(_terrain_edit.bind(v))
 if not g.has_meta("boughs"):
  g.set_meta("boughs",ShadeBatch.new(g,v.fields.side,plane))
 var mask=0
 for i in 16:
  var tx=x+i%4-1
  var tz=z+i/4-1
  if v.fields.elevation(v.s,tx,tz)==y:
   mask|=1<<i
 var seed=t*.48+(.51 if kind=="pine" else 0.)
 var tags=Color(float(mask&255)/255.,float(mask>>8)/255.,(size-.48)/.68,seed)
 g.get_meta("boughs").add(tree,tags)

# Digging at the diagonal or across a chunk seam need not recreate the
# tree. Refresh that single support bit on nearby loaded prints only.
func _terrain_edit(k,v):
 if k=="*":return
 var pair=k.split(",")
 var x=int(pair[0])
 var z=int(pair[1])
 var side=float(v.fields.side)
 var height=v.fields.elevation(v.s,x,z)
 for i in range(floori((x-2)/side),floori((x+1)/side)+1):
  for j in range(floori((z-2)/side),floori((z+1)/side)+1):
   var g=v.chunks.get(Vector2i(i,j))
   if not g or not g.has_meta("boughs"):continue
   var mm=g.get_meta("boughs").mesh
   for slot in mm.visible_instance_count:
    var root=mm.get_instance_transform(slot).origin
    var dx=x-roundi(root.x)+1
    var dz=z-roundi(root.z)+1
    if dx<0 or dx>3 or dz<0 or dz>3:continue
    var tags=mm.get_instance_custom_data(slot)
    var channel=dz/2
    var value=roundi(tags[channel]*255.)
    var bit=1<<(dx+4*(dz%2))
    if bool(value&bit)==(root.y==height):continue
    tags[channel]=float(value^bit)/255.
    mm.set_instance_custom_data(slot,tags)

func _sunlight(v):
 var season=clampi(v.old_season,0,3)
 var angle=clampf((v.s.hour-12.)/7.,-1.,1.)
 var tint=WASHES[season].lerp(Color("13203e"),.7*(1.-sun))
 tint.a=[.575,.602,.534,.489][season]*(.47+.53*sun)*(1.-.46*clouds)
 shade_material.set_shader_parameter("wash",tint)
 shade_material.set_shader_parameter("direction",Vector2.from_angle(.75+.235*angle))
 shade_material.set_shader_parameter("reach",[.96,.86,1.06,1.18][season]+angle*angle*.27*sun)
 shade_material.set_shader_parameter("clock",time)

func _canopy():
 # White is dense canopy, charcoal is a sunlit opening. The broad strokes
 # leave deliberate breaks instead of a regular oval at the crown edges.
 var body=_path("afafaf","M10 70 Q3 53 20 49 L15 46 L23 43 Q20 32 38 31 Q42 18 53 25 Q65 6 86 13 L88 8 L97 13 Q111 3 125 19 L137 16 L135 21 Q149 19 152 30 Q173 28 171 46 Q187 51 180 69 L186 75 L179 75 Q189 84 173 94 L178 100 L169 98 Q163 120 142 119 L136 126 L130 122 Q115 145 99 136 L92 142 L85 135 Q74 141 61 130 Q40 135 33 114 L25 115 L26 110 Q7 105 14 89 Q2 86 10 70Z")
 body+=_path("ffffff","M24 71 Q12 62 30 56 Q27 38 45 39 L44 33 L55 35 Q69 17 81 23 L87 18 Q107 10 113 25 Q130 21 143 36 Q161 36 157 52 Q175 58 164 78 Q174 96 147 100 Q148 113 132 108 Q129 123 111 118 Q97 138 71 122 L65 126 L62 120 Q42 119 39 101 L32 104 L30 96 Q14 95 24 71Z")
 body+=_path("222222","M19 53 Q34 42 29 53 L24 55Z M45 40 Q51 30 58 38 L50 44Z M52 47 L61 41 L60 47Z M19 87 Q24 77 32 81 L28 89Z M41 89 L50 84 L47 92Z M59 99 Q70 86 70 95 L65 100Z M52 109 L58 99 L59 106Z M86 120 Q89 110 98 115 L93 121Z M70 23 L80 20 L76 28Z M86 38 Q90 28 97 31 L95 37Z M102 29 L106 21 L112 26Z M120 48 L128 39 L131 45Z M142 54 Q153 49 149 57 L143 62Z M152 79 Q163 68 164 78 L156 81Z M137 89 L149 84 L146 89Z M120 112 Q128 103 136 107 L131 114Z M36 60 L42 55 L44 59Z M109 79 L115 73 L115 80Z")
 body+=_path("898989","M4 58 L9 53 L10 58Z M21 34 L26 29 L30 34Z M9 100 L10 108 L5 107Z M162 108 L176 109 L167 114Z M176 36 L184 42 L176 44Z M114 139 L125 135 L123 141Z")
 var svg='<svg xmlns="http://www.w3.org/2000/svg" width="192" height="150"><rect width="192" height="150" fill="black"/>'+body+'</svg>'
 var img=Image.new()
 if img.load_svg_from_string(svg)!=OK:push_error("Cannot rasterize canopy shadow")
 img.convert(Image.FORMAT_L8)
 img.generate_mipmaps()
 return ImageTexture.create_from_image(img)

func plant(v,g,id,x,y,z,t):
 var shade=v.timber.to_html(false)
 if shade!=wood:
  cache.clear()
  wood=shade
 var theme=THEMES[id][v.old_season]
 # Alternate etched trees on the outer forest belt. The original
 # species remains recognisable when harvesting by the survey camera.
 var wild=abs(x)>11 or z< -15 or z>11
 var variant=wild and t<.56 and v.old_season!=3
 var key=id+str(v.old_season)+("wild" if variant else "")
 var post_tree=v.s.planet==1 and id=="pink"
 var shape=int(t*3.)%3
 if post_tree:
  theme=["lilac","dawn","peach"][shape] if v.old_season!=3 else "snow"
  key="post"+theme+str(shape)
 if not cache.has(key):
  p=PALETTE[theme]
  cache[key]=_print(_orchard(shape) if post_tree else _art(id,v.old_season,variant))
  if post_tree:cache[key].surface_get_material(0).set_shader_parameter("chimes",true)
 var tree=MeshInstance3D.new()
 tree.mesh=cache[key]
 tree.position=Vector3(x,y,z)
 tree.extra_cull_margin=4.
 var size=.71+.365*t if not post_tree else .71+.37*fposmod(t*6.48,1.)
 if not v.survey:size=.906+.188*t
 elif v.s.planet==0:
  if abs(x)<10 and z>=0 and z<=5:size*=.614
  elif abs(x)<10 and abs(z)<10:size*=.79
 tree.scale=Vector3.ONE*size
 tree.rotation.y=TAU*t
 tree.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 tree.set_meta("tree",true)
 g.add_child(tree)
 _shade(v,g,tree,id,x,y,z,size,t)

func light(v,day,cloud,time_):
 sun=day
 clouds=cloud
 time=time_
 if plane.material:_sunlight(v)
 for stamp in cache.values():
  _set_light(stamp.surface_get_material(0))

func _set_light(mat):
 mat.set_shader_parameter("daylight",sun)
 mat.set_shader_parameter("overcast",clouds)
 mat.set_shader_parameter("clock",time)

func _print(pattern):
 var parchment=Image.new()
 var data='<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 192 224" width="192" height="224"><g stroke-linejoin="round" stroke-linecap="round">'+pattern+'</g></svg>'
 var err=parchment.load_svg_from_string(data,1.75)
 if err!=OK:push_error("Cannot rasterize tree illustration")
 parchment.fix_alpha_edges()
 parchment.generate_mipmaps()
 var shader=ShaderMaterial.new()
 shader.shader=PAPER
 shader.set_shader_parameter("sheet",ImageTexture.create_from_image(parchment))
 _set_light(shader)
 var verts=PackedVector3Array()
 var uv=PackedVector2Array()
 var indices=PackedInt32Array()
 for f in [0.,.083,.18,.333,.61,1.]:
  var i=verts.size()
  verts.append(Vector3(-.5,f,0.))
  verts.append(Vector3(.5,f,0.))
  uv.append(Vector2(0.,1.-f))
  uv.append(Vector2(1.,1.-f))
  if i:indices.append_array([i-2,i,i+1,i-2,i+1,i-1])
 var surface=[]
 surface.resize(Mesh.ARRAY_MAX)
 surface[Mesh.ARRAY_VERTEX]=verts
 surface[Mesh.ARRAY_TEX_UV]=uv
 surface[Mesh.ARRAY_INDEX]=indices
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
 mesh.surface_set_material(0,shader)
 return mesh

func _path(color,d,line="",width=1.7):
 var stroke=' stroke="#%s" stroke-width="%s"'%[line,width] if line else ""
 return '<path fill="#%s" d="%s"%s/>'%[color,d,stroke]

func _group(x,y,s=1.,angle=0):
 return '<g transform="translate(%s %s) rotate(%s) scale(%s)">'%[x,y,angle,s]

func _trunk():
 var out=_path(wood,"M68 205 Q80 198 82 176 L79 157 Q60 148 51 131 L60 129 Q68 140 83 142 L83 105 H101 L107 142 Q123 138 136 118 L142 125 Q130 150 109 158 L110 178 Q110 190 128 203 L109 200 L113 207 L99 202 L89 208 L88 202 Q75 207 68 205Z","482c2b",3.6)
 out+=_path("593134","M66 136 L90 133 L106 130 L128 134 L112 152 L103 158 Q99 187 111 195 L102 193 L104 199 L97 196 L92 199 L95 186 Q93 165 88 160 L84 178 L83 153Z")
 out+=_path("cc7b42","M77 201 Q86 191 86 169 L90 166 Q91 192 85 196Z M86 190 Q96 184 92 176 L92 191 L87 197Z")
 out+=_path("f3b258","M87 176 L89 168 L88 188 L85 191Z")
 out+=_path("285447","M49 201 Q57 196 64 199 L56 189 Q69 191 74 199 Q72 191 82 188 L78 198 Q84 196 86 202 Q68 208 49 201Z M108 204 Q114 192 121 192 L120 198 Q126 190 138 191 L131 196 Q143 192 146 202 Q133 206 108 204Z")
 out+=_path("a9ca51","M56 199 L66 200 L62 194 L73 202 L78 193 L77 201Z M116 201 L127 194 L124 199 L139 197 L127 202Z")
 return out

func _bough(x,y,s,angle,k):
 var out=_group(x,y,s,angle)
 out+=_path(p[k],"M-39 12 Q-49 8 -42 -6 L-44 -11 L-37 -11 Q-39 -20 -27 -23 L-29 -28 Q-17 -27 -13 -34 Q-7 -40 4 -35 L10 -40 L10 -35 Q22 -38 27 -28 L35 -28 L34 -22 Q44 -19 40 -7 Q50 -2 44 8 L46 17 L40 15 Q38 26 25 24 Q24 32 14 29 L10 34 L6 30 Q-2 35 -12 29 Q-24 32 -26 24 Q-39 25 -39 12Z",p[maxi(k-1,0)],2.6)
 out+=_path(p[k+1],"M-39 -4 Q-32 -20 -22 -19 Q-17 -34 -4 -31 Q13 -39 22 -25 Q33 -24 34 -11 Q44 -6 34 5 L37 10 L27 8 Q22 17 16 13 L10 18 L8 14 Q0 24 -11 15 Q-19 20 -24 10 Q-37 12 -39 -4Z")
 out+=_path(p[k+2],"M-36 -7 Q-34 -18 -25 -19 L-27 -23 L-19 -22 Q-15 -32 -6 -30 L-1 -35 L4 -31 Q17 -35 20 -26 Q31 -26 32 -16 L26 -16 L26 -10 Q18 -14 12 -6 L7 -11 Q0 -1 -5 -6 L-11 0 Q-18 -6 -23 0 L-29 -4 L-35 1Z")
 out+=_path(p[mini(k+3,6)],"M-28 -12 Q-25 -20 -18 -18 L-19 -22 L-12 -21 Q-11 -29 -1 -25 L-7 -20 L-2 -21 Q-5 -15 -16 -14 L-18 -10Z M0 -16 Q1 -23 9 -23 Q7 -18 0 -16Z M8 -16 Q15 -23 21 -16Z")
 out+=_path(p[k],"M-22 3 L-15 6 L-18 9Z M2 5 Q9 0 12 -1 L8 6Z M19 5 L22 -3 L28 -6 L25 1Z M-6 12 L-2 8 L2 12 L-2 14Z")
 out+=_path(p[k+2],"M-37 9 Q-32 8 -29 15 Q-35 16 -37 9Z M-27 18 L-27 12 L-22 14Z M19 19 Q23 14 30 14 Q26 20 19 19Z M9 24 L12 18 L17 21Z")
 # Scissor-cut leaves. Work back into the shadow with a second plate,
 # breaking the round outline and the stair-step at the base of a bough.
 out+=_path(p[mini(k+3,6)],"M-39 -7 Q-41 -20 -35 -20 L-36 -14 L-32 -17Z M-24 -24 Q-23 -31 -17 -30 L-13 -24Z M3 -26 Q7 -35 14 -31 L12 -27Z M29 -12 L39 -17 L36 -12 L33 -11 L35 -7Z")
 out+=_path(p[k+1],"M-16 -4 Q-11 -11 -6 -10 Q-9 -4 -16 -4Z M11 -5 Q13 -15 21 -14 L18 -9Z M14 1 L23 -6 L22 -2Z M-28 6 Q-28 0 -22 -1 L-23 4Z")
 out+=_path(p[maxi(k-1,0)],"M-34 16 L-28 15 L-25 21Z M-13 24 L-9 16 L-6 20Z M5 27 L7 19 L12 23Z M21 25 L25 19 L31 18Z M35 14 L39 6 L43 6Z")
 if k>=2:
  out+=_path(p[6],"M-23 -15 L-18 -20 L-16 -17 L-18 -14Z M-12 -23 L-6 -27 L-3 -24 L-6 -21Z M-4 -11 L0 -15 L2 -12Z")
 return out+"</g>"

func _apple(x,y,s,angle,golden):
 var out=_group(x,y,s,angle)
 out+=_path("ffe164" if golden else "ff6750","M0 -6 Q10 -11 10 -1 Q9 6 4 9 L-1 8 Q-9 10 -10 -3 Q-9 -10 0 -6Z","733038",2.3)
 out+=_path("ef8f25" if golden else "cc3142","M-7 2 Q5 6 7 -5 Q12 -2 4 7 L-2 7Z")
 out+=_path("fff6ad","M-7 -2 Q-6 -7 -2 -5 Q-3 0 -7 -2Z")
 out+=_path("356440","M0 -5 L-3 -12 L-1 -13 L1 -8 Q3 -15 10 -14 Q8 -7 1 -7Z","274636",1.)
 return out+"</g>"

func _flower(x,y,s,angle):
 return _group(x,y,s,angle)+_path("fff5e7","M-2 -3 Q-4 -11 2 -8 Q6 -7 4 -3 Q13 -4 9 2 L5 3 Q7 12 0 8 L-2 5 Q-7 11 -9 5 L-7 2 Q-12 -1 -8 -4Z","e75174",1.3)+_path("ffbb35","M-3 1 L-1 -3 L3 -2 L4 2 L0 4Z")+"</g>"

func _crown(id,season):
 var out=_path(p[1],"M17 120 Q7 83 39 57 Q59 24 100 21 Q151 39 169 86 L172 127 L154 151 L105 163 L69 155 L29 142Z",p[0],4.)
 out+=_bough(63,131,.804,18,0)
 out+=_bough(129,132,.794,-19,0)
 out+=_bough(96,151,.765,4,1)
 out+=_bough(151,104,.777,17,1)
 out+=_bough(42,106,.77,-23,2)
 out+=_bough(105,109,.974,-7,2)
 out+=_bough(136,74,.88,22,2)
 out+=_bough(65,69,.882,-21,3)
 out+=_bough(100,48,1.024,4,3)
 if season!=3:
  if id=="pink" and season==0:
   for pos in [[32,99],[63,76],[84,34],[91,50],[140,69],[127,80],[104,111],[80,119],[64,143],[45,116],[156,115],[119,144],[91,159]]:
    out+=_flower(pos[0],pos[1],.55+pos[1]%6*.065,pos[0])
  else:
   for pos in [[45,108],[72,79],[137,77],[106,122],[154,119],[71,146]]:
    out+=_apple(pos[0],pos[1],.73+pos[0]%4*.08,pos[0]%40-20,id=="gold" or id=="pink")
 else:
  out+=_path("fffef5","M24 113 Q36 122 47 114 L45 123 L32 125Z M63 146 L81 145 Q70 155 63 146Z M131 127 L157 120 Q156 139 145 129Z M92 168 Q109 168 124 159 Q121 171 114 168 L102 174Z")
 return out

func _sprig(y,s,k):
 var out=_group(96,y,s)
 out+=_path(p[k],"M0 -82 Q17 -50 38 -39 L32 -37 Q54 -19 68 -20 L63 -13 Q75 0 85 3 L75 7 L78 13 Q65 18 53 11 L55 20 Q40 24 34 21 L36 28 L21 25 L17 31 L10 28 L4 39 L-8 28 L-14 33 L-24 23 L-39 27 L-36 19 L-54 20 L-49 14 L-69 14 L-66 10 L-84 9 L-74 1 L-80 1 Q-60 -10 -56 -24 L-61 -23 Q-15 -49 0 -82Z",p[0],3.5)
 out+=_path(p[k+1],"M-67 1 L-36 -24 L-44 -24 L-18 -44 L0 -74 L31 -38 L24 -38 L55 -17 L47 -17 L70 2 L48 -3 L48 4 L29 1 L24 12 L20 5 L6 23 L0 17 L-8 22 L-18 6 L-23 13 L-24 4 L-42 8 L-36 0 L-49 2 L-47 -6Z")
 out+=_path(p[k+2],"M-59 -7 L-32 -27 L-39 -28 L-3 -61 L15 -39 L5 -35 L9 -28 L-2 -30 L-10 -15 L-15 -23 L-32 -8 L-29 -19Z M-13 -8 L0 -23 L-1 -15 L11 -19 L2 -1 L-1 -10 L-7 -1Z M24 -24 L36 -13 L26 -13Z")
 out+=_path(p[mini(6,k+3)],"M-48 -18 L-30 -28 L-35 -20Z M-29 -31 L-8 -47 L-20 -31 L-21 -37Z M-36 -6 L-26 -12 L-29 -6Z")
 out+=_path(p[k+2],"M-58 3 L-43 1 L-50 7Z M13 15 L21 7 L22 13Z M41 11 L48 6 L48 10Z M-12 5 L-6 10 L-11 11Z")
 out+=_path(p[k+2],"M1 6 L5 -1 L10 6 L7 13Z M29 10 L39 -2 L40 3 L34 10Z M-61 10 L-54 4 L-51 7Z M-20 15 L-17 10 L-10 21Z")
 out+=_path(p[mini(k+3,6)],"M-76 1 L-64 -9 L-67 -2Z M-57 -15 L-45 -22 L-45 -16Z M-42 -5 L-23 -18 L-34 -5Z M-17 -20 L-7 -32 L-10 -20Z M-2 -42 L2 -56 L5 -52 L3 -44Z")
 out+=_path(p[0],"M-65 4 L-49 -6 L-53 1Z M-28 13 L-17 -2 L-19 8Z M7 24 L10 14 L16 18Z M35 11 L39 10 L48 15Z M56 7 L62 1 L78 8Z")
 return out+"</g>"

func _pine(season):
 var out=_sprig(145,1.,0)+_sprig(112,.886,1)+_sprig(80,.714,2)+_sprig(51,.522,3)
 if season==3:
  out+=_path("fffefe","M18 145 L42 144 L48 150 L55 146 L58 156 L35 152 L28 154Z M76 164 L99 170 L121 159 L112 170 L101 175 L94 183Z M134 149 L147 151 L174 146 L150 160 L137 159Z M108 124 L119 112 L140 114 L162 105 L147 117 L139 127 L116 118Z M46 87 L77 87 L68 94Z")
 else:
  for pos in [[63,151],[121,137],[80,110],[113,82]]:
   out+=_group(pos[0],pos[1],.8,18)+_path("ba6735","M-5 -5 Q0 -12 5 -5 L7 2 L1 11 L-6 4Z","562b28",2.1)+_path("f9bf6e","M-3 -4 L4 -4 L0 0Z M-2 1 L3 1 L1 5Z")+"</g>"
 return out

func _pendant(x,y,scale_):
 var out=_group(x,y,scale_,-7)
 out+=_path("ffcf70","M-2 0 H2 L2 23 H-2Z","42264b",2.)
 out+=_path("ad4f37","M0 23 L6 27 L14 36 L0 58 L-14 36 L-6 27Z","48273f",3.)
 out+=_path("ffbd4a","M0 26 L10 36 L0 51 L-10 36Z")
 out+=_path("164562","M0 30 L6 36 L0 45 L-6 36Z")
 out+=_path("fffad0","M0 31 L1.6 35 L5 36 L1.6 37 L0 42 L-1.6 37 L-5 36 L-1.6 35Z M-8 23 H8 L6 26 H-6Z")
 return out+"</g>"

func _art(id,season,variant):
 var crown=_pine(season) if id=="pine" else _crown(id,season)
 if variant:
  # Tinkers hang a little copper plumb bob in the high woods.
  # It belongs to the shared stamp. The forest still uses one card.
  crown+=_pendant(50,145,.79) if id=="pine" else _pendant(147,128,.82)
  # A slender cypress and a broader, left-leaning tree break up
  # the forest silhouette without allocating new meshes per instance.
  if id=="pine":
   crown='<g transform="translate(27 0) scale(.71 1.02)">'+crown+'</g>'
  else:
   crown='<g transform="translate(1 27) skewX(-3) scale(1.03 .83)">'+crown+'</g>'
 return _trunk()+crown

# The chime orchard has three silhouettes, each with a different kind of
# suspended airmail. Cut glass, a brass bell and a lacquered letter box.
func _charm(x,y,size,kind):
 var out=_group(x,y,size)
 out+=_path("b9743a","M-1 -31 H1 V0 H-1Z","693a43",1.9)
 if kind==0:
  out+=_path("ff9529","M-11 3 Q0 -10 11 3 Q21 17 10 30 H-10 Q-21 19 -11 3Z","48254c",3.3)
  out+=_path("ffdf47","M-12 9 Q-2 3 12 9 L12 24 Q-3 19 -12 24Z")
  out+=_path("fffa99","M0 5 L3 12 L12 16 L3 17 L0 25 L-3 18 L-10 16 L-3 12Z")
  out+=_path("483467","M-9 -1 H9 V4 H-9Z M-10 28 H10 V33 H-10Z")
  out+=_path("fc5163","M-3 34 H3 L7 48 L1 45 L-4 50Z","71384a",1.9)
 elif kind==1:
  out+=_path("ed9a35","M-14 23 Q-10 21 -10 9 Q-8 -2 0 0 Q11 -1 11 13 L15 23 L6 25 Q1 36 -4 25Z","53314f",3.6)
  out+=_path("ffdc42","M-10 21 Q-8 3 -1 3 Q8 3 8 11 L4 16 L4 21Z")
  out+=_path("fffa9c","M-8 17 Q-5 2 -1 5 L0 11 H-3 L-4 17Z M-12 23 H12 L8 25 H-8Z")
 else:
  out+=_path("823C69","M-16 10 L0 -3 L16 10 L16 31 H-16Z","48254c",3.7)
  out+=_path("fff5c7","M-12 9 H12 V26 H-12Z")
  out+=_path("ffbf48","M-13 8 H13 L0 21Z","743f42",1.9)
  out+=_path("f33d4c","M-4 18 L0 14 L4 18 L0 22Z")
 return out+"</g>"

func _orchard(shape):
 var out=_trunk()
 # Knotted limb visible in the gap between clouds of blossom.
 out+=_path("713a42","M87 197 Q96 149 49 123 L29 96 L44 99 Q44 114 80 124 L68 74 L86 65 L100 119 Q145 125 151 77 L162 85 Q155 138 113 147 Q99 158 110 189 L99 180Z","4c2841",3.1)
 out+=_path("dc7340","M85 166 L78 138 L53 120 L81 130 L78 99 L90 136Z M107 140 L152 106 L138 129Z")
 out+=_path("da413b","M76 157 L106 151 L109 160 L81 167Z M93 159 Q68 198 31 171 L47 172 L49 164 Q58 180 84 157Z","712a41",2.6)
 out+=_path("ffcb47","M81 160 L107 155 L107 158 L82 163Z M94 152 L102 157 L96 166 L89 160Z")
 var branches=[
  [[45,105,.78,16,1],[131,95,.82,-8,1],[149,121,.69,-17,1],[102,110,.83,-26,2],[56,77,1.,-8,2],[106,68,1.13,16,3],[137,43,.78,14,3]],
  [[81,114,.95,-7,0],[139,104,.99,-11,1],[43,94,.871,18,1],[100,94,.93,8,2],[142,74,.804,-14,2],[95,54,1.01,-9,2],[58,47,.858,5,3]],
  [[60,89,1.08,13,1],[118,119,1.02,-7,1],[149,92,.744,-23,2],[75,111,.85,6,2],[110,71,.964,13,2],[51,65,.85,-18,3],[83,40,.802,7,3]]
 ]
 if shape==0:
  out+=_charm(52,139,.93,0)+_charm(148,149,.73,1)
 elif shape==1:
  out+=_charm(36,124,.78,1)+_charm(153,136,.93,2)
 else:
  out+=_charm(39,120,.79,0)+_charm(133,153,.81,0)
 for a in branches[shape]:
  out+=_bough(a[0],a[1],a[2],a[3],a[4])
  out+=_flower(a[0]-13,a[1]+3,.686,a[3])
  out+=_flower(a[0],a[1]+16,.453,-a[3])
 # Petals follow the branches down to the brasswork.
 for i in 3:
  var group=branches[shape][i]
  for j in 4:
   var x=group[0]-21.+7.*j
   var y=group[1]+24.+j*2.4
   out+=_group(x,y,.74,14-j*9.)
   out+=_path(p[4],"M-2 -2 Q-5 8 1 14 Q9 8 3 -1Z",p[1],2.4)
   out+=_path(p[6],"M1 1 L2 7 L0 10 L-1 4Z")+"</g>"
 return out
