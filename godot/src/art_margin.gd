extends RefCounted
## One ink plate holds reeds, garden flowers, succulents, shell imprints
## and river fish. No node, physics or process callback per decoration.
const PAINT=preload("res://assets/art_margin.gdshader")
const GREEN="18494a"
const LEAF="498852"
const LIGHT="c8e56e"
const CREAM="fff5cb"
const INK="463442"
const SAGE="75ac5c"
var paint=ShaderMaterial.new()
var card=QuadMesh.new()

class Fringe:
 var slots={}
 var order=[]
 var mm=MultiMesh.new()
 func _init(g,width,quad):
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_custom_data=true
  mm.mesh=quad
  mm.instance_count=width*width
  mm.visible_instance_count=0
  var node=MultiMeshInstance3D.new()
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.multimesh=mm
  node.extra_cull_margin=1.36
  g.get_node("Ground").add_child(node)
 func add(id,at,kind,f,scale):
  if not slots.has(id):
   slots[id]=order.size()
   order.append(id)
   mm.visible_instance_count=order.size()
  var slot=slots[id]
  mm.set_instance_transform(slot,Transform3D(Basis.IDENTITY*scale,at))
  mm.set_instance_custom_data(slot,Color((kind+.5)/8.,f,0.,1.))
 func erase(id):
  if not slots.has(id):return
  var slot=slots[id]
  var last=order.pop_back()
  slots.erase(id)
  if id!=last:
   order[slot]=last
   slots[last]=slot
   mm.set_instance_transform(slot,mm.get_instance_transform(order.size()))
   mm.set_instance_custom_data(slot,mm.get_instance_custom_data(order.size()))
  mm.visible_instance_count=order.size()

func place(g,width,id,x,y,z,kind,f,scale):
 if not card.material:
  paint.shader=PAINT
  paint.set_shader_parameter("sheet",_page())
  card.material=paint
 if not g.has_meta("fringe"):
  g.set_meta("fringe",Fringe.new(g,width,card))
 g.get_meta("fringe").add(id,Vector3(x,y,z),kind,f,scale)

func light(day,cloud,clock):
 if not card.material:return
 paint.set_shader_parameter("sunlight",day)
 paint.set_shader_parameter("rain",cloud)
 paint.set_shader_parameter("clock",clock)

func _p(c,d,line="",width=3):
 var edge=' stroke="#%s" stroke-width="%s"'%[line,width] if line else ''
 return '<path d="%s" fill="#%s"%s/>'%[d,c,edge]

func _g(x,y,a=0,k=1.):
 return '<g transform="translate(%s %s) rotate(%s) scale(%s)">'%[x,y,a,k]

func _clump():
 var out=_p(GREEN,"M12 106 Q27 97 41 104 Q11 84 18 75 L41 94 Q29 69 31 61 Q54 77 58 96 Q58 62 65 53 Q75 73 70 100 Q85 67 105 68 L87 94 Q98 85 118 87 L95 102 Q109 100 114 108 Q95 121 66 117 Q18 121 12 106Z")
 out+=_p(LEAF,"M19 105 L45 104 L19 78 L55 105 L39 72 L59 95 L65 63 L69 105 L96 74 L82 104 L111 90 L94 106 L107 106 L78 115 L42 112Z")
 out+=_p(LIGHT,"M21 105 L36 103 L49 109Z M42 78 L58 101 L56 105Z M76 107 Q88 84 96 83Z M83 110 L102 102 L98 107Z")
 return out

func _reed(which):
 var out=""
 for data in [[39,111,-16,.74],[58,111,1,1.],[72,111,19,.87],[77,111,38,.59]]:
  out+=_g(data[0],data[1],data[2]+(5 if which else 0),data[3])
  out+=_p(LEAF,"M-3 -3 L-2 -85 L2 -85 L3 -3Z",GREEN,2.8)
  out+=_p(LIGHT,"M-2 -17 L-2 -87 L1 -85Z")
  if which==0:
   out+=_p("853d2b","M-6 -62 V-90 Q-6 -96 -1 -96 V-102 L2 -102 V-96 Q7 -95 7 -91 V-62 Q6 -57 1 -57 Q-6 -57 -6 -62Z",INK,3.4)
   out+=_p("e3933a","M-5 -66 V-89 Q-5 -97 3 -92 L3 -66 L0 -62Z")
   out+=_p(CREAM,"M-4 -81 V-91 L0 -93 L-1 -83Z")
  else:
   out+=_p("d98763","M-2 -39 Q-16 -51 -9 -64 L-13 -63 Q-11 -84 -3 -87 L-4 -96 Q1 -106 8 -107 L5 -95 L11 -97 L8 -84 Q17 -73 8 -65 L12 -65 Q8 -46 -2 -39Z",INK,2.4)
   out+=_p(CREAM,"M-5 -51 L-8 -64 L-4 -61 L-9 -69 L-3 -84 L4 -99 L2 -84 L8 -89 L5 -73 L9 -77 L4 -64 L5 -58Z")
  out+='</g>'
 return out+_clump()+_p("edfff6","M4 113 L48 116 L18 118Z M77 119 L122 113 L114 118Z")

func _flower(petals,mid):
 var out=""
 for i in 6:
  out+=_g(0,0,i*60)
  out+=_p(petals,"M0 0 Q-20 -12 -7 -24 L0 -21 Q12 -26 11 -14 L6 0Z",INK,2.4)
  out+=_p(CREAM,"M-6 -16 L-5 -22 L0 -19 L7 -22 L3 -17Z")
  out+='</g>'
 out+=_p(mid,"M-8 -5 L-2 -12 L7 -7 L9 4 L2 9 L-8 6Z",INK,3.)
 out+=_p(CREAM,"M-6 -4 L-3 -9 L3 -6 L-3 -2Z")
 return out

func _aster():
 var out=_clump()
 for data in [[36,68,-22,.7],[67,45,9,1.08],[96,81,35,.72]]:
  out+=_g(data[0],data[1],data[2],data[3])
  out+=_p(LEAF,"M-2 52 V7 H3 V32 Q15 20 26 20 L4 42 V52Z",GREEN,4)
  out+=_flower("fff4c7" if data[0]!=67 else "ff976a","ffb91a")+"</g>"
 return out

func _lotus():
 var out=_p("285464","M7 105 Q3 80 48 71 L80 71 L110 86 L83 92 L120 94 Q118 117 72 117Z")
 out+=_p("64ab5a","M10 98 Q11 80 45 78 L102 84 L75 91 L113 95 Q110 113 71 112Z")
 out+=_p(LIGHT,"M11 100 Q15 79 56 77 L43 83 L31 97Z M99 107 L109 99 L86 100Z")
 for i in [-2,2,-1,1,0]:
  out+=_g(59,95,i*31,.85+.19*abs(i))
  out+=_p("db4770","M0 1 Q-33 -18 1 -47 Q28 -16 0 1Z","763850",2.9)
  out+=_p("ffad9b","M0 -8 Q-17 -21 1 -43 Q20 -23 0 -8Z")
  out+=_p(CREAM,"M-8 -23 Q-6 -33 0 -43 L6 -27 L1 -30Z")+"</g>"
 return out+_p("ffe163","M47 88 L58 76 L72 85 L65 93 L52 95Z","963548",2.7)

func _agave():
 var out=_p("834135","M6 99 Q3 81 66 82 L117 89 L122 105 L103 115 L36 115Z")
 for i in [0,-1,1,-2,2,-3,3]:
  out+=_g(64,108-5*abs(i),i*24,.99-.132*abs(i))
  out+=_p("276565","M0 0 Q-32 -22 -18 -49 L-21 -58 L-14 -55 L3 -100 L14 -55 L21 -58 L19 -49 Q32 -27 0 0Z",INK,4.2)
  out+=_p("52ac84","M-2 -7 Q-25 -22 -13 -52 L2 -91 L9 -52 L0 -40Z")
  out+=_p("aede85","M-16 -28 Q-12 -55 1 -86 L-4 -59Z")+"</g>"
 return out+_g(42,76,33,.77)+_flower("f14a45","f7883b")+"</g>"

func _cactus():
 var out=_p("93482e","M17 99 Q34 85 80 88 L107 104 L93 113 L31 116Z")
 out+=_p("1c6261","M47 109 V85 Q20 90 16 71 L16 54 Q28 44 33 55 V65 Q33 73 46 71 V33 Q65 8 79 35 V55 Q91 58 92 50 V38 Q105 25 111 40 V53 Q106 74 78 72 V109Z",INK,5.)
 out+=_p("46a274","M49 106 V33 Q63 18 70 33 L68 104Z M18 54 Q26 46 27 56 L33 75 Q19 75 18 54Z M94 37 Q106 28 103 45 Q104 65 83 64 L82 60 Q97 55 94 37Z")
 out+=_p("abdc8c","M53 32 L60 30 L54 94Z M93 56 L98 38 L101 40Z")
 out+=_p(CREAM,"M40 52 L52 55 L48 59Z M63 70 L72 71 L66 74Z M69 51 L79 42 L74 51Z M83 92 L74 94 L75 88Z M9 56 L18 59 L17 64Z")
 return out+_g(59,21,-12,.683)+_flower("fc525c","ee8530")+"</g>"+_g(94,101,15,.423)+_flower("ffe091","f78345")+"</g>"

func _ammonite():
 var out=_p("ac5741","M9 75 Q-4 34 28 16 Q77 -9 103 34 Q126 81 88 107 L119 116 L81 121 Q25 122 9 75Z")
 out+=_p("f2ad59","M14 75 Q4 33 35 21 Q78 8 94 39 Q107 68 86 86 C51 112 21 74 40 52 Q52 35 68 46 L75 62 Q61 48 55 60 C49 89 91 72 77 49 Q60 24 36 42 Q9 81 59 99 L82 111 Q29 111 14 75Z")
 return out+_p(CREAM,"M26 36 L36 21 L53 18 L51 30Z M57 18 L72 20 L66 32 L56 30Z M73 31 L78 22 L87 33 L80 40Z M86 45 L94 42 L98 57 L85 59Z M84 66 L97 62 L93 76 L82 73Z M76 77 L85 86 L74 91 L69 80Z M63 82 L66 93 L54 92 L54 79Z")

func _koi():
 var out=_p("236675","M5 35 Q27 33 35 55 L66 43 L70 26 L83 38 L101 42 Q122 48 123 63 Q116 92 83 89 L65 100 L64 84 L38 69 L13 93 L19 65Z")
 out+=_p("ffbf84","M8 37 Q30 39 37 58 L74 44 L71 29 L86 42 L104 47 Q130 60 106 77 L86 82 L66 95 L70 79 L38 65 L19 84 L23 62Z")
 out+=_p("fff4cd","M8 37 Q26 41 32 54 L24 61Z M27 66 L36 65 L19 84Z M37 60 Q76 33 103 49 Q131 63 103 75 L77 75Z M68 91 L72 81 L83 82Z")
 out+=_p("ee4c31","M45 60 L57 50 Q70 53 62 61 L66 68Z M69 55 Q68 41 84 45 L88 52 L75 59Z M74 67 Q83 58 90 67 L97 77 L75 77Z M99 53 Q108 47 116 59 L112 68 L105 65Z")
 out+=_p(INK,"M96 48 L98 44 L103 46 L102 51Z M99 73 L105 74 L103 78 L97 78Z")
 return out+_p("c4f7ef","M99 35 L119 45 L123 51 L115 45Z M91 93 Q111 90 127 73 Q120 92 91 93Z M5 50 L11 57 L3 55Z")

func _page():
 var svg='<svg xmlns="http://www.w3.org/2000/svg" width="512" height="256"><g stroke-linejoin="round">'
 var designs=[_reed(0),_reed(1),_aster(),_lotus(),_agave(),_cactus(),_ammonite(),_koi()]
 for i in 8:svg+=_g(128*(i%4),128*(i/4))+designs[i]+"</g>"
 var page=Image.new()
 if page.load_svg_from_string(svg+"</g></svg>")!=OK:push_error("Unreadable vegetation atlas")
 page.fix_alpha_edges()
 page.generate_mipmaps()
 return ImageTexture.create_from_image(page)
