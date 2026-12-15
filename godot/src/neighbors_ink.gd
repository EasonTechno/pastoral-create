extends Control
## A little egg-tempera portrait. All accessories are laid out in the same
## coordinate space as the bust, including the miniature roster buttons.
const PALETTE = preload("res://src/neighbors_cast.gd").INK
const LINE = "422636"
const WHITE = "fff6d5"
const LIGHT = "fffdf2"
var id = "he"
var miniature = false
var happy = false
var blink = false
var hair
var skin
var cloth
var trim
var pin
var glint
var iris
var sky
var sun

func _init(key="",small=false,smile=false):
 if key:id=key
 miniature=small
 happy=smile
 mouse_filter=MOUSE_FILTER_IGNORE
 var c=PALETTE[id]
 hair=c[0];skin=c[1];cloth=c[2];trim=c[3];pin=c[4];glint=c[5];iris=c[6];sky=c[7];sun=c[8]

func animate():
 if miniature:return
 var f=create_tween().set_loops()
 f.tween_interval(4.1)
 f.tween_callback(_blink.bind(true))
 f.tween_interval(.135)
 f.tween_callback(_blink.bind(false))

func _blink(v):
 blink=v
 queue_redraw()

func _at(x=0.,y=0.,angle=0.,aspect=1.):
 var scale0=minf(size.x,size.y)*(.00452 if miniature else 1./250.)
 var origin=size*.5-Vector2(125,121 if miniature else 125)*scale0
 draw_set_transform(origin+Vector2(x,y)*scale0,angle,Vector2(1.,aspect)*scale0)

func _egg(x,y,w,h,c,e=0.,rot=0.,rim=LINE):
 _at(x,y,rot,float(h)/w)
 if e>0.:draw_circle(Vector2.ZERO,w+e,Color(rim),true,-1.,true)
 draw_circle(Vector2.ZERO,w,Color(c),true,-1.,true)
 _at()

func _path(coords):
 var p=PackedVector2Array()
 for i in range(0,coords.size(),2):p.append(Vector2(coords[i],coords[i+1]))
 return p

func _stroke(coords,c,w=2.4):
 var p=_path(coords)
 draw_polyline(p,Color(c),w,true)
 for v in [p[0],p[-1]]:draw_circle(v,w*.48,Color(c),true,-1.,true)

func _patch(coords,c,e=0.,rim=LINE):
 var p=_path(coords)
 draw_colored_polygon(p,Color(c))
 if e:
  p.append(p[0])
  draw_polyline(p,Color(rim),e,true)

func _star(x,y,r,c,points=4):
 var p=PackedVector2Array()
 for i in points*2:p.append(Vector2(x,y)+Vector2.from_angle(i*PI/points-PI*.5)*r*(.42 if i%2 else 1.))
 draw_colored_polygon(p,Color(c))

func _bloom(x,y,r):
 for i in 5:
  var q=Vector2(x,y)+Vector2.from_angle(i*TAU/5)*r*.69
  _egg(q.x,q.y,.48*r,.53*r,trim,1.25,i*TAU/5)
 _egg(x,y,.46*r,.46*r,"ffdd61",1.5)

func _paper():
 _egg(125,126,117,117,"ffdb83",3.5,0.,"192e37")
 _egg(125,126,112,112,sky,1.6)
 _egg(125,126,99,99,sun,1.2,0.,WHITE)
 _egg(125,127,95,95,sky)
 for i in 47:
  var v=Vector2.from_angle(i*TAU/47-.08)
  var p=Vector2(125,126)+v*108.
  draw_line(p,p-v*float(7 if i%3==0 else 4),Color(WHITE),1.7,true)
 _egg(126,134,89,89,sun)
 _egg(124,135,80,80,Color("fff6d4",.22))
 for i in 6:
  var x=33+i*31
  var y=102+i%3*19
  _egg(x,y,12,2,"ffe9a688")
 for side in [1,-1]:
  for j in 4:
   var x=125+side*(88-j*5)
   _egg(x,148+j*16,6,12,"cbc56d",1.4,.29*side)
   _egg(x+11*side,153+j*16,5,10,"ffe69a",1.4,.87*side)

func _torso():
 _patch([60,218,61,201,68,185,83,175,111,167,143,167,171,176,187,188,193,214,183,224,166,233,145,239,120,242,91,235,73,228],cloth,4.)
 _patch([62,215,68,191,80,181,88,182,81,202,80,228,70,223],"ffffff2b")
 _patch([147,232,155,188,174,177,186,188,192,212,181,222,164,232],"231e393b")
 if id in ["he","mo"]:
  _patch([90,185,99,183,105,204,143,204,149,184,157,184,157,204,165,232,144,239,121,240,89,233,88,205],WHITE,2.5)
  for x in [100,150]:_egg(x,207,4,4,"db773c",1.5)
  _patch([108,220,141,220,141,230,125,235,108,230],"deb57d",1.7)
  _stroke([111,223,138,223],WHITE,1.7)
 elif id=="cen":
  for y in [199,213,227]:_stroke([93,y,125,y+5,157,y],WHITE,6)
 else:
  _stroke([124,200,124,236],LINE,3.)
  for y in [212,228]:_egg(124,y,4.5,4.5,pin,1.75)
  if id=="xia":
   for i in 4:_star(148+i*6,224-i*8,5 if i%2 else 3,pin)
  if id=="ting":
   _patch([151,202,173,197,174,213,165,223,152,220],trim,2.)
   _egg(161,206,3,3,pin)
 _egg(125,180,44,17,trim,3.)
 _patch([134,190,158,180,165,196,164,212,149,206,135,197],trim,2.5)
 _stroke([155,191,161,203],WHITE,1.9)
 _egg(128,189,12,10,trim,2.6)
 _stroke([99,188,111,190],WHITE,1.9)

func _hairback():
 if id=="he":
  _egg(120,45,36,29,hair,3.)
  _egg(112,38,22,17,glint)
  _stroke([107,63,116,48,134,39],hair,3.)
  _stroke([70,56,161,30],LINE,9.)
  _stroke([70,56,161,30],"c5773b",5.)
  _egg(160,30,7,7,trim,2.)
  _egg(120,56,30,6,trim,2.)
 if id=="xia":
  _egg(126,129,70,84,hair,3.)
  _egg(164,157,28,47,hair,3.,-.17)
 _egg(125,115,69,69,hair,3.5)
 if id in ["ting","ma"]:
  for sign_ in [-1,1]:
   for j in 4:
    var x=125+sign_*(57+j*1.9)
    var y=147+j*13
    _egg(x,y,12,15,hair,2.3,sign_*(.52 if j%2 else -.5))
    _stroke([x-6,y-5,x+3,y+4],glint,2.9)
   _egg(125+sign_*63,188,12,5,trim,2.)
   _egg(125+sign_*64,201,9,10,hair,2.)
 for sign_ in [-1,1]:
  _egg(125+sign_*61,136,12,14,skin,2.8)
  _egg(125+sign_*62,137,7,8,"d97854")
  if id in ["he","xia"]:_egg(125+sign_*64,151,4,6,pin,1.8)

func _face():
 _egg(125,126,60,57,"de815e",3.6)
 _egg(126,122,58,55,skin)
 _egg(125,129,54,48,skin)
 _egg(100,118,30,32,"fff0aa23")
 for i in [-1,1]:
  var x=124+24*i
  _egg(x+12*i,145,12,6,"e9765ca9",0.,-.16*i)
  for j in [-1,0,1]:_stroke([x+11*i+j*4,141,x+8*i+j*4,146],"da644d",1.3)
  if id=="ting" or id=="mo":
   for j in 3:_egg(x+i*(j*5+8),139+j%2*4,1.3,1.4,"944832")
  _stroke([x-10,111+2*i,x-3,108,x+5,108,x+10,111-2*i],LINE,4.2 if id in ["cen","mo"] else 2.7)
  if blink or (happy and id in ["he","ma","ting"]):
   _stroke([x-8,132,x-6,127,x,124,x+6,126,x+8,131],LINE,4.)
  else:
   _egg(x,128,9,12,LIGHT,1.5)
   _egg(x-1,128,8,11,LINE)
   _egg(x-1,132,6,5,iris)
   _egg(x-2,126,5,7,"2d1d31")
   _egg(x-4,123,3.8,3.6,"ffffff")
   _egg(x+2,132,1.8,1.7,"ffe99e")
   _stroke([x-9,122,x-4,117,x+4,117,x+9,121],LINE,2.7)
   if id in ["ma","xia","ting"]:_stroke([x+5*i,119,x+12*i,116],LINE,2.7)
  if id=="he":
   _stroke([x+12*i,128,x+17*i,126],"bd694b",1.8)
   _stroke([x+12*i,132,x+16*i,134],"bd694b",1.8)
  if id in ["he","ma"]:
   _egg(x,130,18,18,"98e6ee21")
   draw_arc(Vector2(x,130),18.,0.,TAU,32,Color("693534"),2.6,true)
   _stroke([x-11,119,x-8,117,x-4,116],WHITE,2.)
   _stroke([x+17*i,128,x+33*i,121],"693534",2.8)
 if id in ["he","ma"]:_stroke([119,129,124,127,130,129],"693534",2.7)
 _patch([122,137,119,143,125,144],"d87c57")
 if id=="cen":
  _patch([70,141,84,154,101,158,119,156,144,156,162,151,182,138,180,162,169,175,152,184,137,187,128,193,116,188,99,185,81,174,72,157],hair,2.)
  for i in [-1,1]:
   _egg(125+i*15,154,18,6,glint,1.45,-.23*i)
   _stroke([125+28*i,165,125+22*i,170],glint,2.4)
  _stroke([116,163,123,165,132,163],WHITE,2.3)
 elif happy:
  _patch([113,154,123,155,136,153,133,160,125,164,118,162],"9f383b",1.9)
  _egg(125,161,5,2,"ff9e87")
 else:
  _stroke([116,155,121,158,127,158,133,154],"7f3740",2.7)

func _bangs():
 if id=="he":
  _egg(92,86,42,20,hair,2.1,-.68)
  _egg(151,81,43,20,hair,2.1,.55)
  _stroke([76,92,89,79,104,71],glint,6)
  _stroke([146,71,163,78,174,90],glint,5)
  _bloom(72,79,14)
 elif id=="mo":
  _patch([58,99,46,83,67,81,54,59,82,65,78,44,104,51,124,32,134,46,163,33,157,48,183,44,177,63,197,62,187,94,182,119,161,95,161,106,137,89,122,104,112,93,85,108,89,96,66,114],hair,2.8)
  _stroke([77,67,97,70,95,61,115,63],glint,6.)
 else:
  for i in range(-2,3):
   var x=122+i*22
   var rot=.7 if i<1 else -.65
   _egg(x,84+abs(i)*3,16,26,hair,1.8,rot)
   _egg(x-2,84+abs(i)*3,5,10,glint,0.,rot)
 for i in [-1,1]:_egg(125+54*i,101,8,22,hair,1.6,-.15*i)

func _hat():
 match id:
  "mo":
   _stroke([60,88,116,65,188,78],LINE,16)
   _stroke([60,88,116,65,188,78],"b56c34",10)
   for i in [-1,1]:
    var x=126+i*23
    _egg(x,73,21,19,"ee973e",3.)
    _egg(x,72,16,15,"2b6779",2.)
    _egg(x-1,69,13,11,pin)
    _stroke([x-9,74,x+1,62],LIGHT,4.)
    _stroke([x-2,75,x+5,67],LIGHT,1.7)
  "ting":
   _egg(125,68,68,36,cloth,3.)
   _egg(116,60,51,24,"ffd958")
   _egg(125,73,67,14,trim,3.)
   _egg(125,82,83,12,"c3692b",4.)
   _egg(125,78,83,11,cloth,2.)
   _stroke([57,78,84,73,109,72],WHITE,2.5)
   for i in [-1,1]:
    _egg(125+28*i,48,14,14,pin,2.5)
    _egg(125+28*i,46,9,9,WHITE,1.4)
    _egg(125+28*i,47,6,6,LINE)
    _egg(122+28*i,44,2.3,2.3,LIGHT)
   _stroke([118,57,124,60,132,57],LINE,2.6)
  "cen":
   _egg(126,64,80,32,pin,3.6,-.067)
   _egg(112,55,54,19,LIGHT)
   _egg(124,76,65,17,cloth,2.)
   _egg(125,87,66,13,cloth,2.6)
   _stroke([76,82,116,83,170,80],trim,3.)
   _egg(126,69,13,14,trim,2.)
   _stroke([126,61,126,77],LINE,2.4)
   _stroke([118,71,126,77,134,71],LINE,2.4)
   _stroke([122,65,130,65],LINE,2.)
  "ma":
   _egg(130,67,68,36,cloth,3.)
   _egg(113,57,45,23,glint)
   _egg(105,29,14,14,trim,3.)
   for i in range(-2,3):_stroke([110+i*10,39,110+i*15,61],cloth,2.)
   _egg(126,77,68,17,trim,3.)
   _stroke([72,76,122,80,180,73],WHITE,3.)
   for i in [-1,1]:
    var x=125+65*i
    _egg(x,126,11,21,trim,3.)
    _egg(x,126,8,13,pin,1.4)
    _star(x,125,7,cloth)
  "xia":
   _egg(121,72,67,17,trim,3.,-.15)
   _egg(116,62,80,31,cloth,3.,-.17)
   _egg(105,53,47,16,glint,0.,-.21)
   _egg(93,35,8,7,trim,2.)
   for j in 6:_star(65+j*13,62-j%2*13,4.6 if j%2 else 3,WHITE)
   _star(167,73,18,LINE,5)
   _star(167,73,15,pin,5)
   _stroke([177,82,183,99],"f8d081",2.4)
   _star(183,101,7,pin)

func _draw():
 _at()
 if not miniature:_paper()
 _hairback()
 _torso()
 _face()
 _bangs()
 _hat()
 if not miniature:
  for params in [[28,95,10],[41,77,5],[212,149,8],[197,177,6]]:
   _star(params[0],params[1],params[2],WHITE)
  _star(210,95,12,"ffda56")
  _star(210,95,6,WHITE)
  _star(43,139,6,WHITE)
