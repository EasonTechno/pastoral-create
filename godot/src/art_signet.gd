extends RefCounted
## A flush brass dial in the lane, the blossom landing and the sand port.
## Each plate is engraved once. The moving jewel is painted in world space
## in ground_art so player-built tiles always interrupt the inlay correctly.
const PAPER = "fff0b5"
const BRASS = "efa94b"
const WOOD = "965039"
const INK = "313247"
const BANDS = ["256573","9a4164","2a566e"]
const ENAMEL = ["153b50","532f54","563548"]
const JEWELS = ["64d7bd","ff8295","63e8f4"]

static func _circle(radius,fill,x=0,y=0):
 return '<circle cx="%s" cy="%s" r="%s" fill="#%s"/>'%[x,y,radius,fill]

static func _path(data,fill,stroke="",width=3):
 var line=' stroke="#%s" stroke-width="%s"'%[stroke,width] if stroke else ''
 return '<path fill="#%s" d="%s"%s/>'%[fill,data,line]

static func _frame(k):
 var out=""
 # Pinion teeth and the chamfered arcs on the outside of the casting.
 for i in 24:
  out+='<g transform="rotate(%d)">'%(i*15)
  out+=_path("M-25 -197 L-18 -232 L17 -232 L26 -197Z",WOOD,INK,5)
  out+=_path("M-15 -201 L-13 -229 H14 L18 -201Z",BRASS)
  out+=_path("M-16 -216 L-13 -229 H14 L15 -222 H-8Z",PAPER)
  out+='</g>'
 out+=_circle(215,INK)+_circle(208,BRASS)+_circle(202,PAPER)+_circle(196,WOOD)
 out+=_circle(188,BANDS[k])+_circle(154,INK)+_circle(147,BRASS)+_circle(138,PAPER)+_circle(133,ENAMEL[k])
 for i in 48:
  out+='<g transform="rotate(%s)">'%(i*7.5)
  if i%12==0:
   out+=_path("M0 -216 L19 -173 L0 -127 L-19 -173Z",BRASS,INK,5)
   out+=_path("M0 -216 V-127 L-19 -173Z",PAPER)
   out+=_path("M0 -193 L8 -173 L0 -152 L-8 -173Z",JEWELS[k],INK,4)
  elif i%4==0:
   out+=_path("M0 -189 L10 -172 L0 -154 L-10 -172Z",PAPER,INK,3)
  elif i%2==0:
   out+=_circle(7,BRASS,0,-168)+_circle(4,PAPER,-2,-171)
  else:
   out+=_path("M-3 -181 H3 L1 -169 H-2Z",BRASS)
  out+='</g>'
 for i in 8:
  out+='<g transform="rotate(%s)">'%(22.5+45*i)
  out+=_path("M0 -126 L6 -110 L17 -104 L6 -99 L0 -84 L-6 -99 L-17 -104 L-6 -110Z",PAPER)
  out+='</g>'
 return out

static func _emblem(k):
 var out=""
 if k==1:
  # Five petals in cream champlevé, each folded along its carmine edge.
  for i in 5:
   out+='<g transform="rotate(%s)">'%(72*i)
   out+=_path("M0 -12 Q-67 -35 -34 -96 Q-17 -117 0 -94 Q26 -125 39 -87 Q52 -42 0 -12Z","eb5772",BRASS,6)
   out+=_path("M0 -17 Q-47 -48 -32 -88 Q-23 -115 1 -84 Q37 -120 36 -71 Q27 -86 22 -66 Q9 -71 3 -43 L-10 -57Z","ffd5b0")
   out+=_path("M-28 -83 Q-24 -102 -7 -86 L-20 -82 L-24 -67Z",PAPER)
   out+='</g>'
 elif k==2:
  # A blue crystal sun and fine spokes from the navigation instrument.
  for i in 12:
   out+='<g transform="rotate(%s)">'%(30*i)
   out+=_path("M-18 -42 L0 -123 L18 -42Z",BRASS,WOOD,4)
   out+=_path("M-18 -42 L0 -123 V-42Z",PAPER)
   out+='</g>'
  out+=_circle(68,INK)+_circle(61,JEWELS[k])+_circle(52,"1487a0")
  out+=_path("M-46 23 L-7 -51 L16 -48 L-29 43Z M-15 49 L32 -42 L42 -32 L-2 51Z","53cabc")
 else:
  # Four long compass points echo the star at the mill's axle.
  for i in 8:
   out+='<g transform="rotate(%s) scale(%s)">'%[i*45,1. if i%2==0 else .72]
   out+=_path("M-42 -30 L0 -141 L42 -30 L0 4Z",BRASS,INK,5)
   out+=_path("M-42 -30 L0 -141 V-6Z",PAPER)
   out+=_path("M0 -120 L22 -39 L0 -26Z",WOOD)
   out+='</g>'
 out+=_circle(37,INK)+_circle(31,PAPER)+_circle(24,BANDS[k])
 out+=_path("M-19 0 L0 -23 L19 0 L0 23Z",JEWELS[k])
 out+=_path("M-16 -3 L0 -21 L-4 -2Z","ffffff")
 return out

static func engrave(k):
 var paper=Image.new()
 var drawing='<svg xmlns="http://www.w3.org/2000/svg" viewBox="-256 -256 512 512" width="512" height="512"><g stroke-linejoin="round">'+_frame(k)+_emblem(k)+'</g></svg>'
 if paper.load_svg_from_string(drawing)!=OK:push_error("Unreadable landing dial")
 paper.fix_alpha_edges()
 paper.generate_mipmaps()
 return ImageTexture.create_from_image(paper)
