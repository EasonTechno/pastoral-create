extends RefCounted
## The first three stages of the original kitchen garden. Folded leaves
## sit on the same ground line as ripe produce. Different silhouettes
## distinguish a germinating plant, a full rosette and a flowering crop.
const PAINT=preload("res://assets/sheaves.gdshader")
const EAR=["rice","wheat","corn"]
const ROOTS=["carrot","beet","potato"]
const RUNNERS=["melon","pumpkin"]
const INK="194b42"
const SEED="ffc96b"
const TIPS={
 "wheat":"e4d64f","corn":"cae754","rice":"ace75b",
 "potato":"a2d254","carrot":"c3e25c","beet":"dba24b",
 "pumpkin":"abdf5c","melon":"85d87b","berry":"b0df48",
 "tomato":"aedd57","grape":"7ada83","cotton":"a8d054"
}
const BUD={
 "tomato":"ffdf48","potato":"c791ed","carrot":"ff8731","beet":"ef4c7c",
 "melon":"fff2a5","berry":"fff7db","pumpkin":"ffae36","cotton":"ffd5ad","grape":"a4e474"
}

static func _path(col,d,stroke="",width=3.7):
 var edge=' stroke="#%s" stroke-width="%s"'%[stroke,width] if stroke else ''
 return '<path fill="#%s" d="%s"%s/>'%[col,d,edge]

static func _at(x,y,rot=0,k=1.):
 return '<g transform="translate(%s %s) rotate(%s) scale(%s)">'%[x,y,rot,k]

static func _leaf(tip,slender=false):
 var leaf=""
 if slender:
  leaf=_path("478e39","M-5 5 Q-18 -25 -3 -55 Q9 -33 2 5Z",INK,4.6)
  leaf+=_path(tip,"M-7 -5 Q-12 -25 -3 -48 L0 -38Z")
 else:
  leaf=_path("2a8647","M-1 6 Q-27 -10 -15 -31 L-11 -27 Q-9 -37 2 -42 Q19 -33 13 -21 L19 -23 Q17 -6 -1 6Z",INK,4.)
  leaf+=_path("73b43b","M-14 -15 L-13 -24 L-8 -21 Q-7 -35 2 -37 L10 -26 L3 -24 L9 -23 Q10 -13 -2 -6Z")
  leaf+=_path(tip,"M-3 1 L-4 -16 L-11 -18 L-4 -21 L-2 -28 L1 -21 L7 -24 L2 -17Z M0 -35 L5 -32 L0 -29Z")
 return leaf

static func _flower(col):
 var bud=_path(col,"M-5 2 Q-17 -1 -12 -7 L-8 -8 Q-7 -21 5 -12 Q16 -15 16 -7 L11 0 Q17 11 3 11 Q-7 17 -9 8Z","704337",3.4)
 bud+=_path("fff7bf","M-6 -2 L-8 -6 L-3 -5 L-2 -12 L3 -8 L1 -4 L10 -8 L7 -1Z")
 return bud+_path("e47d30","M-4 1 L0 -4 L5 -1 L3 5 L-2 6Z")

static func _seedling(id):
 var tip=TIPS[id]
 var out=_path("93c544","M60 101 Q64 87 61 76 L66 73 Q70 84 66 100Z",INK)
 out+=_at(63,80,-53,.66)+_leaf(tip,id in EAR)+"</g>"
 out+=_at(65,79,38,.79)+_leaf(tip,id in EAR)+"</g>"
 out+=_path(SEED,"M53 101 L51 94 L58 88 L64 98 L69 92 L78 94 L76 101Z","7c4933",3.3)
 return out

static func _blade(id,stage):
 var out=""
 var tip=TIPS[id]
 var corn=id=="corn"
 for pair in [[42,-20],[78,23],[63,-6]]:
  var size=(.79 if stage==1 else 1.36)*(.94 if pair[0]!=63 else 1.)
  out+=_at(pair[0],99,pair[1],size)
  out+=_leaf(tip,true)
  out+=_at(-3,-7,-43,.719)+_leaf(tip,not corn)+"</g>"
  out+=_at(0,-6,36,.761)+_leaf(tip,not corn)+"</g>"
  if stage==2:
   out+=_path("b3c939","M-3 -35 L-6 -54 L-4 -61 L-10 -68 L-2 -67 L0 -74 L7 -68 L5 -60 L8 -56 L0 -35Z",INK,2.8)
   out+=_path("f6eb82","M-1 -43 L-4 -55 L1 -51 L3 -59 L4 -54Z M-5 -64 L2 -68 L1 -61Z")
  out+="</g>"
 return out

static func _rosette(id,stage):
 var out=""
 var tip=TIPS[id]
 var high=id not in ROOTS and id not in RUNNERS
 var y=72 if high and stage==2 else 89
 var slim=id=="carrot"
 out+=_path("7aaf41","M59 101 L57 70 L63 59 L68 64 L66 100Z",INK,4.)
 for a in [-57,56,-17,19]:
  var width=.84 if stage==1 else 1.14
  if abs(a)==17:width*=1.11
  out+=_at(63,y,a,width)+_leaf(tip,slim)+"</g>"
 if stage==2:
  if id in ["carrot","beet"]:
   out+=_path(BUD[id],"M42 96 Q44 76 63 83 Q87 78 88 99 L75 106 L50 104Z","693742",4.)
   out+=_path("ffe08f","M48 95 Q51 85 60 89 L55 94Z")
  else:
   out+=_at(43,y-26,18,.969)+_flower(BUD[id])+"</g>"
   out+=_at(85,y-21,-16,.818)+_flower(BUD[id])+"</g>"
 if id in RUNNERS:
  out+='<path fill="none" stroke="#285f46" stroke-width="5" d="M64 94 Q122 89 101 59 Q91 54 93 65 L96 67"/>'
 if high:
  out+=_at(65,95,69,1.02)+_leaf(tip)+"</g>"
  out+=_at(65,96,-71,.863)+_leaf(tip)+"</g>"
 return out

static func plate(id,stage):
 var out='<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128"><g stroke-linejoin="round" stroke-linecap="round">'
 out+='<ellipse cx="64" cy="100" rx="40" ry="12" fill="#67332d"/>'
 out+=_path("ac5d32","M25 99 L39 90 L52 94 L78 91 L100 98 L87 102 L50 103Z")
 if stage==0:out+=_seedling(id)
 elif id in EAR:out+=_blade(id,stage)
 else:out+=_rosette(id,stage)
 out+=_path("da9150","M31 102 L42 96 L47 103Z M82 106 L92 101 L99 105Z")
 var image=Image.new()
 if image.load_svg_from_string(out+"</g></svg>",1.5)!=OK:return null
 image.fix_alpha_edges()
 image.generate_mipmaps()
 var paint=ShaderMaterial.new()
 paint.shader=PAINT
 paint.set_shader_parameter("sheet",ImageTexture.create_from_image(image))
 paint.set_shader_parameter("flutter",.045 if id in EAR else .027)
 var mesh=QuadMesh.new()
 mesh.material=paint
 return mesh

static func plant(sheets,g,id,stage,pos,t):
 # The crop cache already broadcasts the weather and clock each frame.
 var key="sprout/%s/%d"%[id,stage]
 if not sheets.has(key):sheets[key]=plate(id,stage)
 if not sheets[key]:return false
 var plant_node=MeshInstance3D.new()
 plant_node.mesh=sheets[key]
 plant_node.position=pos
 plant_node.scale=Vector3.ONE*(.968+t*.064)
 plant_node.extra_cull_margin=1.
 plant_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 g.add_child(plant_node)
 return true
