extends RefCounted
## A single opaque cutout per tree. Species and season share one plate and
## one material. Neither turning the map nor zooming regenerates the art.
const PAPER=preload("res://assets/woodcut.gdshader")
const PALETTE={
 "oak":["294036","235749","39804b","68a83b","98cb43","cce765","fff4a4"],
 "pine":["1b3643","1c4b4c","28675b","328966","62ad68","94d280","d6ec98"],
 "pink":["673448","a33d57","c64f66","e97984","ff99a2","ffc1b3","fff1d1"],
 "gold":["693132","983936","c3572c","eb8334","ffad3e","ffd762","fff3ab"],
 "pear":["1f3837","175247","27724a","31914d","6cb84d","a2d55b","e8ef81"],
 "fir":["1a3340","164257","1d5f64","307c70","4a9c77","76bf7c","cedd8b"],
 "rose":["573147","9b2f47","c54e64","f57478","ff957c","ffb678","ffebaf"],
 "lemon":["5e392a","864932","bf7424","e79f31","ffc746","ffe478","fff6bb"],
 "spruce":["1e3346","1f4950","396959","538751","90ac58","aec768","e7db83"],
 "red":["5b2835","842536","b03b31","e34b2e","fd7632","ffae4a","ffe88d"],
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

func plant(v,g,id,x,y,z,t):
 var shade=v.timber.to_html(false)
 if shade!=wood:
  cache.clear()
  wood=shade
 var theme=THEMES[id][v.old_season]
 var key=id+str(v.old_season)
 if not cache.has(key):
  p=PALETTE[theme]
  cache[key]=_print(_art(id,v.old_season))
 var tree=MeshInstance3D.new()
 tree.mesh=cache[key]
 tree.position=Vector3(x,y,z)
 tree.extra_cull_margin=4.
 var size=.89+.22*t
 if v.s.planet==0:
  if abs(x)<10 and z>=0 and z<=5:size*=.614
  elif abs(x)<10 and abs(z)<10:size*=.79
 tree.scale=Vector3.ONE*size
 tree.rotation.y=TAU*t
 tree.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 tree.set_meta("tree",true)
 g.add_child(tree)

func light(_v,day,cloud,time_):
 sun=day
 clouds=cloud
 time=time_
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
 return out+"</g>"

func _pine(season):
 var out=_sprig(145,1.,0)+_sprig(112,.886,1)+_sprig(80,.714,2)+_sprig(51,.522,3)
 if season==3:
  out+=_path("fffefe","M18 145 L42 144 L48 150 L55 146 L58 156 L35 152 L28 154Z M76 164 L99 170 L121 159 L112 170 L101 175 L94 183Z M134 149 L147 151 L174 146 L150 160 L137 159Z M108 124 L119 112 L140 114 L162 105 L147 117 L139 127 L116 118Z M46 87 L77 87 L68 94Z")
 else:
  for pos in [[63,151],[121,137],[80,110],[113,82]]:
   out+=_group(pos[0],pos[1],.8,18)+_path("ba6735","M-5 -5 Q0 -12 5 -5 L7 2 L1 11 L-6 4Z","562b28",2.1)+_path("f9bf6e","M-3 -4 L4 -4 L0 0Z M-2 1 L3 1 L1 5Z")+"</g>"
 return out

func _art(id,season):
 return _trunk()+(_pine(season) if id=="pine" else _crown(id,season))
