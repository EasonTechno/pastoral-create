extends "res://src/atelier.gd"
## Shared swatches for the hand-drawn book and the articulated actors.
# Hair, skin, coat, trim, accessories, highlights, eye, paper, reflection, height.
const INK = {
 "he":["d8d2bd","ffcc97","207362","ef7954","ffe2a0","fff8df","753d3d","639e72","a9d86a",.90],
 "mo":["643135","e99d64","255370","d97538","8be5e1","b15635","346370","39878b","80cbbc",1.02],
 "ting":["4e2e2b","ffbe88","f7af34","246d5f","9ed958","975338","477959","71b8b3","dded92",.91],
 "cen":["545061","de9360","29435b","e99b3f","fff3d5","ada396","764338","5986a4","8dd4d5",1.07],
 "ma":["9b3632","ffca9b","b9403a","f7bc42","ffdf8c","e67439","8a4124","b85344","f4a74a",.97],
 "xia":["373151","ffd3b5","554483","5bc2cc","ffda65","776199","615495","625080","a385c4",.98]
}
const LOC = {"he":Vector3(-6,0,-2),"mo":Vector3(3,0,-7),"ting":Vector3(7,0,-4),
 "cen":Vector3(5,0,-5),"ma":Vector3(3,0,-3),"xia":Vector3(-2,0,-16)}
const DARK = "38253a"
const IVORY = "fff7d6"

var swatch=[]

func dress(v,id,tones=[],cap="",key=""):
 if tones.is_empty():tones=INK[id]
 swatch=tones
 skin=tones[1]
 hair=tones[0]
 cloth=tones[2]
 accent=tones[3]
 hat=tones[4]
 material=v.palette.figure
 var body=Node3D.new()
 v.home.add_child(body)
 body.name="Visitor_"+(key if key else id)
 body.scale=Vector3.ONE*tones[9]
 pivot=Vector3.ZERO
 _tunic(id)
 _face(id)
 _crown(cap if cap else id)
 _mount(body)
 for sign_ in [1,-1]:
  pivot=Vector3(.329*sign_,.735,0)
  oval(.315*sign_,.656,0,.115,.175,.132,cloth,9,.14*sign_,ROUND)
  oval(.34*sign_,.53,0,.097,.083,.121,accent,9,0.,ROUND)
  oval(.35*sign_,.424,.015,.084,.096,.09,skin)
  oval(.31*sign_,.44,.079,.039,.05,.046,skin,6)
  if id=="ma" and sign_==1:
   for j in [-1,1]:
    oval(.358,.303+.087*j,.078,.116,.037,.106,"7c3729",8)
    oval(.358,.318,.078+.095*j,.012,.094,.013,"7c3729",6)
   oval(.358,.299,.078,.097,.082,.093,hat,8,0.,ROUND)
  _mount(body)
 for sign_ in [1,-1]:
  pivot=Vector3(.129*sign_,.352,0)
  _boot(sign_)
  _mount(body)
 return body

func _mount(parent):
 var part=MeshInstance3D.new()
 var piece=_finish()
 part.position=piece[0]
 part.mesh=piece[1]
 parent.add_child(part)

func _tunic(id):
 oval(0,.58,0,.288,.273,.221,cloth,14,0.,ROUND)
 oval(0,.453,0,.291,.054,.226,accent,13,0.,ROUND)
 oval(0,.593,.217,.155,.185,.024,IVORY if id in ["mo","he"] else cloth,10,0.,ROUND)
 for j in 3:
  if id=="cen":oval(0,.515+.078*j,.234,.152,.018,.02,IVORY,10)
  else:oval(0,.507+.086*j,.246,.022,.022,.013,hat,6)
 oval(0,.777,.01,.299,.071,.239,accent,15)
 oval(.121,.735,.221,.061,.121,.03,accent,9,.52,TUFT)
 if id in ["mo","ting","xia"]:
  oval(0,.605,-.208,.236,.209,.115,"723b30",11,0.,ROUND)
  oval(0,.65,-.232,.251,.144,.115,"b45d37",11,0.,ROUND)
  oval(0,.604,-.347,.041,.041,.014,hat,7)

func _face(id):
 oval(0,1.206,-.078,.492,.399,.416,hair,18)
 oval(0,1.135,.035,.453,.35,.395,skin,23,0.,ROUND)
 for side in [-1,1]:
  oval(.447*side,1.099,.04,.061,.08,.064,skin,8)
  oval(.392*side,1.243,.176,.078,.163,.116,hair,10,-side*.226)
  oval(.168*side,1.092,.402,.056,.078,.034,DARK,12,0.,ROUND)
  oval(.168*side,1.065,.427,.044,.04,.016,swatch[6])
  oval(.171*side-.012,1.114,.434,.02,.021,.011,"fffdeb",7)
  oval(.161*side,1.207,.411,.065,.016,.018,hair,8,.124*side)
  oval(.278*side,1.013,.355,.069,.027,.021,"f68167",8,side*.13)
  if id in ["he","ma"]:
   for j in 10:
    var p=Vector2.from_angle(TAU*j/10)*.108
    oval(.169*side+p.x,1.084+p.y,.446,.013,.043,.013,"703b32",6,TAU*j/10)
   oval(0,1.102,.447,.064,.013,.01,"743834",6)
 if id=="cen":
  oval(0,.947,.123,.387,.204,.282,hair,15)
  for i in [-1,1]:oval(i*.083,.983,.41,.119,.031,.042,swatch[5],9,.173*i)
 else:
  for i in [-1,1]:oval(i*.027,.955,.423,.035,.011,.013,"9b4041",7,.22*i)
 for i in range(-2,3):
  oval(i*.13,1.348,.371-absf(i)*.034,.115,.108+.017*i,.077,hair,9,-.56 if i<1 else .28,TUFT)
 if id in ["ting","ma"]:
  for side in [-1,1]:
   for i in 4:
    oval((.419+.034*sin(i))*side,1.083-i*.119,-.123,.087,.098,.09,hair,8)
   oval(.412*side,.751,-.138,.108,.037,.111,accent,7)
 if id=="xia":oval(0,.987,-.279,.453,.411,.19,hair,16,0.,ROUND)

func _crown(id):
 match id:
  "he":
   oval(0,1.651,-.176,.247,.19,.181,hair,14)
   oval(0,1.56,-.153,.233,.046,.219,accent,12)
   oval(.025,1.64,-.162,.405,.02,.021,"a34926",9,.22)
   for j in 5:
    var p=Vector2.from_angle(j*TAU/5)*.071
    oval(-.319+p.x,1.474+p.y,.269,.052,.052,.052,accent,7)
   oval(-.319,1.474,.314,.047,.047,.047,hat,7)
  "mo":
   oval(0,1.405,0,.502,.062,.453,"764229",19,0.,ROUND)
   for i in [-1,1]:
    oval(.188*i,1.425,.406,.143,.143,.087,"8b4221",14)
    oval(.188*i,1.425,.455,.122,.122,.067,"ffc65c",14)
    oval(.188*i,1.425,.493,.104,.099,.044,hat,14)
    oval(.188*i-.017,1.456,.538,.046,.014,.01,"ffffff",7,.46)
    oval(.111*i,1.543,.123,.118,.201,.144,hair,9,-.7,TUFT)
  "ting":
   oval(0,1.423,0,.594,.076,.565,cloth,24)
   oval(0,1.532,0,.475,.198,.466,cloth,24,0.,ROUND)
   oval(0,1.511,0,.492,.035,.474,accent,21)
   for i in [-1,1]:
    oval(.206*i,1.691,.214,.095,.094,.098,hat,10)
    oval(.206*i,1.71,.301,.05,.054,.023,DARK,8)
    oval(.206*i-.011,1.725,.324,.013,.015,.01,IVORY,6)
  "cen":
   oval(0,1.455,.117,.509,.053,.466,cloth,22)
   oval(0,1.496,0,.455,.077,.421,cloth,20,0.,ROUND)
   oval(0,1.587,-.026,.547,.165,.501,hat,20,.09)
   oval(0,1.548,.459,.055,.07,.027,accent,9)
  "ma":
   oval(0,1.499,0,.502,.138,.449,cloth,18,0.,ROUND)
   oval(0,1.559,-.124,.516,.162,.445,cloth,18,.2)
   oval(-.152,1.732,-.15,.098,.092,.096,accent)
   for i in [-1,1]:
    oval(.46*i,1.125,0,.102,.152,.16,accent,12)
    oval(.481*i,1.125,.025,.102,.095,.111,hat,10)
   oval(0,1.423,0,.504,.043,.46,accent,18)
  "xia":
   oval(0,1.486,-.032,.541,.095,.489,cloth,22,.13)
   oval(-.039,1.571,-.036,.539,.178,.49,cloth,22,.16)
   oval(-.156,1.733,-.033,.044,.046,.043,accent)
   for j in 5:
    var p=Vector2.from_angle(-j*TAU/5+PI*.5)*.048
    oval(-.328+p.x,1.45+p.y,.397,.035,.081,.017,hat,7,-j*TAU/5,TUFT)
