extends RefCounted
## A clockwork skimmer for the dry sea. Separate silk spars fold in flight.
var wing
var keel
const BRASS="f8b643"
const SUN="fff4c8"
const BROWN="613437"
const INK="17293f"
const RED="e64a31"
const BLUE="166579"

func _path(c,d,line="",width=3):
 var edge=' stroke="#%s" stroke-width="%s"'%[line,width] if line else ''
 return '<path fill="#%s" d="%s"%s/>'%[c,d,edge]

func _image(width,out):
 var svg='<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="200"><g stroke-linejoin="round">'%width+out+"</g></svg>"
 var picture=Image.new()
 if picture.load_svg_from_string(svg)!=OK:push_error("Unreadable wind skimmer")
 picture.fix_alpha_edges()
 return ImageTexture.create_from_image(picture)

func _sail():
 var out=_path(BLUE,"M4 62 Q98 0 193 35 Q151 117 13 166Z",INK,6)
 out+=_path(SUN,"M9 68 Q90 9 181 39 Q130 114 14 156Z",BRASS,5)
 out+=_path(RED,"M39 52 Q47 113 19 151 L59 134 Q84 81 80 36Z M114 31 L92 112 Q114 102 126 88 L151 34Z")
 out+=_path(BROWN,"M9 60 Q99 1 192 34 L171 55 Q95 31 9 78Z M9 118 Q100 86 169 61 Q125 112 16 155Z")
 out+=_path(SUN,"M15 122 L147 74 L135 83 L15 144Z")
 out+=_path(BRASS,"M7 61 Q110 8 189 36 L175 43 Q95 22 7 71Z M10 120 L160 67 L148 75 L10 128Z")
 out+=_path(BLUE,"M59 65 L89 55 L110 72 L97 92 L69 102 L58 87Z",INK,4)
 out+=_path(SUN,"M74 59 L88 72 L109 68 L94 81 L100 99 L80 89 L60 100 L72 80 L58 72 L78 71Z")
 out+=_path(BRASS,"M159 31 L190 35 L179 55 L163 49Z",BROWN,4)
 return _image(200,out)

func _body():
 var out=_path(BLUE,"M10 181 L35 127 L45 127 L70 181 L41 169Z",INK,6)
 out+=_path(BRASS,"M13 173 L32 135 L39 157 L46 135 L64 172 L42 163Z")
 out+=_path("94412b","M14 73 Q14 35 40 6 Q69 39 67 81 L52 149 L32 149Z",INK,6)
 out+=_path(BRASS,"M20 65 Q18 40 40 12 Q59 37 62 70Z M19 114 L58 113 L51 130 L25 130Z")
 out+=_path(BLUE,"M23 68 Q23 46 40 35 Q56 46 57 68Z",INK,4)
 out+=_path("a9f8e5","M25 63 Q27 44 41 40 L36 64Z")
 out+=_path(BRASS,"M18 78 L29 67 L53 67 L65 82 L62 100 L51 111 L30 111 L16 96Z",BROWN,4)
 out+=_path(BLUE,"M23 85 L36 72 L50 77 L57 90 L49 103 L30 102Z")
 out+=_path(SUN,"M40 69 L46 83 L59 88 L46 94 L40 107 L34 94 L21 88 L34 83Z")
 return _image(80,out)

func draw(canvas,p,shadow,heading,k,t,alpha):
 if not wing:
  wing=_sail()
  keel=_body()
 var flap=.943+.081*sin(5.42*t)
 var bank=.127*sin(2.12*t)
 var turn=heading+.085*sin(t*2.12)
 var tint=Color(1.,.998,.971,alpha)
 var size0=.224*k
 if canvas._edge(shadow)>.1:
  canvas.draw_set_transform(shadow,turn,Vector2(1.,.35)*k)
  canvas.draw_circle(Vector2.ZERO,24.,Color("3e2734",.14*alpha),true,-1.,true)
 for s in [-1.,1.]:
  canvas.draw_set_transform(p,turn,Vector2(s*(flap+bank*s),1.)*size0)
  canvas.draw_texture(wing,Vector2(0.,-93.),tint)
 canvas.draw_set_transform(p,turn,Vector2.ONE*size0)
 canvas.draw_texture(keel,Vector2(-40.,-93.),tint)
 canvas.draw_set_transform(Vector2.ZERO)
