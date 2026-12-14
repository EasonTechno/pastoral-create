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

const DISTRICT={
 "qiao":["623b34","e19860","235b68","cc6530","a5e2dc","ae7751","3f7778",null,null,1.03],
 "su":["753130","f9b481","387356","f3b440","f9d995","ba5331","4c8855",null,null,.945],
 "lu":["493448","ecac77","a83c3f","407475","fff0d5","825644","894934",null,null,1.01],
 "yu":["463052","f5be91","384f80","dc5740","f0bf68","836d8d","4c729b",null,null,.979]
}

func dress(v,id,tones=[],cap="",key="",pin=-1):
 if tones.is_empty():tones=DISTRICT[id] if id in DISTRICT else INK[id]
 var actor=_fit(v.home,v.palette.figure,id,cap if cap else id,tones,pin)
 actor.name="Visitor_"+(key if key else id)
 actor.scale=Vector3.ONE*tones[9]
 return actor

func _hat():
 match crown:
  "qiao":_clockmaker()
  "su":_nursery()
  "lu":_chef()
  "yu":_post()
  "he":_hairpin()
  "mo":_engineer()
  "ting":_frog()
  "cen":_mariner()
  "ma":_wool()
  "xia":_stars()
 if motif!=-1:
  # The fair programme marks both cap and lapel with the same enamel sign.
  var at={"he":Vector3(.376,1.366,.324),"mo":Vector3(-.391,1.381,.317),
   "ting":Vector3(-.339,1.518,.367),"cen":Vector3(.328,1.524,.345),
   "ma":Vector3(.325,1.443,.385),"xia":Vector3(-.309,1.492,.405)}
  _badge(at[crown],.067)

func _clockmaker():
 # Short stovepipe with a leather band, monocle and winding key.
 oval(0,1.421,0,.525,.046,.5,"482638",25)
 oval(0,1.448,0,.535,.041,.5,cloth,26)
 _profile(Vector3(0,1.607,0),Vector3(.384,.22,.37),Vector3.ZERO,[
  Vector2(-1.,1.),Vector2(.04,.979),Vector2(.858,1.08),Vector2(.97,1.03),Vector2(1.,.001)],edge,22)
 oval(0,1.549,0,.403,.075,.393,"8b4129",21,0,ROUND)
 for s in [-1,1]:
  oval(0,1.55+.06*s,0,.404,.013,.393,GILT,22,0,CAMEO)
  _stud(Vector3(s*.304,1.548,.252),.033,GILT)
  _rim(Vector3(-.083+s*.058,1.899,-.086),.059,.017,GILT)
 oval(-.083,1.847,-.086,.021,.089,.026,"c27935",8,0,ROUND)
 _dial(Vector3(0,1.571,.419),.14)
 _rim(Vector3(.16,1.087,.439),.111,.009,GILT)
 _stroke(Vector3(.27,1.095,.441),Vector3(.401,.78,.292),Vector3(.306,.745,.056),.009,.009,GILT)

func _nursery():
 # Upturned straw sunbonnet with a side knot and a spray of blossoms.
 oval(0,1.417,0,.609,.069,.565,"9f5228",26)
 oval(0,1.449,0,.614,.063,.571,hat,26)
 oval(0,1.529,0,.454,.222,.43,hat,23,0,ROUND)
 oval(0,1.529,0,.47,.067,.449,cloth,24,0,ROUND)
 for s in [-1,1]:
  _stroke(Vector3(.336,1.525,.314),Vector3(.389+s*.094,1.637,.352),Vector3(.409+s*.132,1.686,.351),.041,.018,cloth)
 _blossom(Vector3(.271,1.527,.389),.096,"d64635")
 _blossom(Vector3(.401,1.559,.313),.076,IVORY)
 _blossom(Vector3(.153,1.565,.445),.052,accent)
 for s in [-1,1]:
  oval(.094*s,1.534,-.421,.114,.075,.061,cloth,9,.39*s,TUFT)
  oval(.091*s,1.375,-.458,.038,.178,.029,cloth,7,.24*s,TUFT)
 _stud(Vector3(0,1.526,-.485),.067,accent)

func _chef():
 # Five lobes on the top of the toque and pleated linen above the tie.
 oval(0,1.501,0,.442,.143,.409,hat,22,0,ROUND)
 oval(0,1.435,0,.463,.061,.434,accent,24,0,ROUND)
 oval(0,1.437,0,.468,.017,.439,IVORY,24,0,ROUND)
 for k in 5:
  var x=k*.138-.276
  oval(x,1.56,.396-x*x*1.17,.024,.081,.013,"e9c4a9",6,x,TUFT)
 for j in 5:
  var a=j*TAU/5.
  oval(.27*sin(a),1.692+.02*cos(a),.249*cos(a),.261,.184,.248,hat,12,.31*sin(a))
 oval(0,1.753,0,.272,.162,.263,IVORY,13)
 _blossom(Vector3(-.312,1.447,.334),.081,cloth)

func _post():
 # Messenger's visor, gold wing and cream envelope under a wax seal.
 oval(0,1.438,.116,.456,.048,.435,edge,22)
 oval(0,1.478,.107,.466,.031,.442,cloth,24)
 oval(0,1.513,0,.465,.086,.444,edge,22,0,ROUND)
 oval(0,1.602,-.056,.526,.161,.481,cloth,23,-.064,ROUND)
 oval(0,1.509,0,.471,.025,.447,GILT,22,0,CAMEO)
 for side in [-1,1]:
  for k in 3:
   oval((.151+.017*k)*side,1.534+.037*k,.434,.112,.021,.034,LIGHT_GILT,8,.26*side)
 oval(0,1.574,.472,.114,.071,.017,PAPER,9,0,ROUND)
 for s in [-1,1]:
  oval(s*.054,1.598,.49,.068,.009,.008,"914126",6,s*.543,PELLET)
 _stud(Vector3(0,1.556,.494),.028,accent)
 _seal(Vector3(.316,1.615,.381),.052,GILT)

func _hairpin():
 oval(0,1.47,-.068,.411,.187,.381,hair,20)
 oval(0,1.671,-.143,.217,.188,.201,hair,14)
 oval(0,1.592,-.146,.248,.055,.208,accent,13,0,ROUND)
 for i in [-1,1]:
  oval(i*.082,1.711,-.013,.086,.126,.052,gleam,9,-i*.5)
 oval(.021,1.676,-.142,.405,.019,.019,"954324",11,.266)
 _stud(Vector3(.405,1.782,-.141),.042,GILT)
 _stud(Vector3(.43,1.788,-.142),.031,accent)
 _blossom(Vector3(-.338,1.408,.318),.103,accent)
 _blossom(Vector3(-.217,1.474,.365),.067,hat)

func _engineer():
 # Tousled quiff breaking out of the strap. Concentric bezels hold
 # blue enamel lenses, each with two offset streaks of reflected sky.
 oval(0,1.47,-.034,.445,.19,.414,hair,21,0,ROUND)
 oval(0,1.478,0,.473,.056,.465,EDGE,24,0,ROUND)
 oval(0,1.492,0,.482,.022,.469,"b3622f",24,0,CAMEO)
 for j in range(-2,3):
  var x=j*.118
  _stroke(Vector3(x*.81,1.421,.198),Vector3(x,1.631,.252),Vector3(x+.133,1.803-absf(x)*.516,.106),.116,.119,hair,6,7)
  _stroke(Vector3(x,1.567,.309),Vector3(x+.031,1.649,.288),Vector3(x+.078,1.718-absf(x)*.35,.229),.017,.016,gleam,5)
 for i in [-1,1]:
  var x=.187*i
  _stud(Vector3(.387*i,1.468,.265),.031,GILT)
  oval(x,1.47,.401,.163,.161,.091,EDGE,18)
  oval(x,1.47,.455,.143,.143,.076,GILT,18)
  oval(x,1.47,.48,.125,.121,.074,"28445a",18)
  oval(x,1.471,.511,.104,.098,.05,hat,16)
  oval(x-.025,1.496,.559,.058,.014,.008,"ffffff",8,.674)
  oval(x+.046,1.456,.557,.031,.009,.008,IVORY,6,.685)
 _stud(Vector3(0,1.483,.456),.035,GILT)

func _frog():
 oval(0,1.395,0,.583,.053,.548,"98512b",26)
 oval(0,1.426,0,.597,.067,.559,cloth,26)
 oval(0,1.523,0,.471,.208,.449,cloth,24,0,ROUND)
 oval(0,1.504,0,.478,.034,.456,accent,24,0,ROUND)
 for i in [-1,1]:
  oval(.204*i,1.711,.241,.108,.115,.101,hat,12)
  oval(.204*i,1.727,.316,.081,.08,.045,PAPER,11)
  oval(.204*i,1.727,.348,.055,.058,.022,DARK,9)
  _stud(Vector3(.204*i-.015,1.742,.37),.017,IVORY)
  oval(.124*i,1.583,.426,.043,.017,.014,"e4753f",8)
 _stroke(Vector3(-.062,1.624,.426),Vector3(0,1.563,.458),Vector3(.062,1.624,.426),.012,.017,EDGE)

func _mariner():
 oval(0,1.42,.118,.487,.051,.453,edge,22)
 oval(0,1.449,.114,.493,.034,.461,cloth,23)
 oval(0,1.493,0,.467,.081,.442,cloth,22,0,ROUND)
 oval(0,1.495,0,.473,.021,.451,accent,22,0,CAMEO)
 oval(0,1.623,-.052,.546,.154,.506,hat,24,.063,ROUND)
 oval(0,1.541,.45,.111,.115,.051,accent,14)
 oval(0,1.547,.488,.015,.072,.014,DARK,8,0,ROUND)
 oval(0,1.566,.494,.047,.009,.014,DARK,7,0,ROUND)
 _stud(Vector3(0,1.608,.494),.018,IVORY)
 _stroke(Vector3(-.067,1.519,.491),Vector3(0,1.427,.518),Vector3(.067,1.519,.491),.014,.012,DARK,7)

func _wool():
 oval(0,1.55,-.038,.465,.194,.437,cloth,22,-.047,ROUND)
 oval(-.108,1.661,-.091,.319,.144,.333,cloth,17,.22)
 oval(-.226,1.791,-.099,.111,.107,.114,accent,10)
 for i in range(-3,4):
  var x=.121*i
  _stroke(Vector3(x,1.475,.406-x*x*1.13),Vector3(x-.014,1.639,.426-x*x*1.13),Vector3(x*.64-.135,1.752,.163),.029,.027,Color(cloth).lightened(.13),6,6)
 oval(0,1.429,0,.491,.083,.466,accent,24,0,ROUND)
 oval(0,1.406,0,.503,.019,.471,hat,24,0,CAMEO)
 for i in [-1,1]:
  oval(.451*i,1.102,.044,.112,.163,.163,accent,12)
  oval(.481*i,1.102,.059,.101,.111,.133,hat,11)
  _seal(Vector3(.477*i,1.105,.194),.061,cloth)

func _stars():
 oval(0,1.455,-.012,.475,.066,.444,accent,22,.103,ROUND)
 oval(-.041,1.55,-.017,.543,.185,.492,cloth,23,.15)
 oval(-.128,1.729,-.058,.049,.066,.046,accent,9,-.163,ROUND)
 _seal(Vector3(.322,1.494,.369),.118,EDGE,5,.51)
 _seal(Vector3(.322,1.496,.382),.099,hat,5,.51)
 _stroke(Vector3(.373,1.498,.366),Vector3(.433,1.412,.277),Vector3(.439,1.287,.238),.008,.009,GILT,6)
 _seal(Vector3(.437,1.29,.239),.049,hat)
 for k in 4:
  var x=-.272+k*.119
  _seal(Vector3(x,1.536+.051*(k%2),.473-maxf(-x-.056,0.)*.36),.03 if k%2 else .019,PAPER)
