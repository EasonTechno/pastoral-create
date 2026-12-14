extends "res://src/atelier.gd"
## Single-surface, foot-anchored friends. Tiny high-contrast markings use
## fewer profile rings than the silhouettes, especially in the flock.
const MILK="fff2d0"
const COCOA="34212f"
const ROSE="f58b7a"
const GINGER="ec883a"
const SPOT=[Vector2(-1.,.002),Vector2(-.45,.9),Vector2(.48,.9),Vector2(1.,.002)]
const EAR=[Vector2(-1.,.001),Vector2(-.69,1.),Vector2(.45,.54),Vector2(.92,.24),Vector2(1.,.001)]

func build(id:String,ink_material:Material)->ArrayMesh:
 material=ink_material
 pivot=Vector3.ZERO
 match id:
  "cat":_cat()
  "chick":_chick()
  "cow":_cow()
  "sheep":_sheep()
 return _finish()[1]

func _eye(i,x,y,z,r):
 var rot=Vector3(0,.35*i,0)
 _profile(Vector3(i*x,y,z),Vector3(r,r*1.37,r*.62),rot,LENS,COCOA,9)
 oval(i*x-r*.14,y+r*.48,z+.64*r,r*.35,r*.38,r*.21,"fffef5",6,0,SPOT)
 oval(i*x+r*.12,y-r*.67,z+.58*r,r*.38,r*.18,r*.15,"da8240",5,0,SPOT)

func _blush(i,x,y,z,w):
 _profile(Vector3(i*x,y,z),Vector3(w,w*.5,w*.34),Vector3(.18,.69*i,0),SPOT,ROSE,7)

func _chick():
 oval(0,.178,-.032,.153,.133,.157,"ffb628",12)
 oval(0,.285,.056,.18,.154,.156,"ffdf54",16)
 oval(0,.141,.078,.105,.085,.069,"fff4a5",9,0,LENS)
 _profile(Vector3(.002,.221,-.17),Vector3(.064,.092,.057),Vector3(-.62,0,0),TUFT,"fff19c",8)
 for i in [-1,1]:
  oval(.069*i,.033,.014,.051,.033,.074,"fa802c",8,0,LENS)
  oval(.16*i,.181,-.036,.054,.09,.078,"ffc433",8,i*.37,TUFT)
  _eye(i,.071,.287,.192,.025)
  _blush(i,.105,.249,.171,.025)
 # Split beak and a swept two-feather crest.
 oval(0,.241,.21,.036,.013,.044,"dd5725",8,0,LENS)
 oval(0,.257,.218,.048,.022,.051,"fc8a24",10,0,LENS)
 oval(.015,.433,.035,.018,.052,.029,"fc881d",7,-.58,TUFT)
 oval(-.02,.423,.044,.018,.043,.026,"ffb427",7,.47,TUFT)

func _cat():
 oval(0,.208,-.06,.136,.142,.206,GINGER,11)
 oval(0,.207,.087,.105,.122,.082,MILK,9)
 # Upright ringed tail with a cream tip.
 _profile(Vector3(.033,.297,-.277),Vector3(.046,.116,.051),Vector3(-.51,0,-.28),OVAL,GINGER,8)
 oval(.07,.427,-.324,.049,.094,.051,"be5327",7,-.19,LENS)
 oval(.091,.494,-.309,.053,.085,.051,GINGER,8,-.44)
 oval(.131,.54,-.287,.046,.054,.043,MILK,7,-.6,LENS)
 for i in [-1,1]:
  for z in [-.189,.063]:
   oval(.081*i,.112,z,.05,.1,.058,GINGER,7,0,ROUND)
   oval(.081*i,.045,z+.019,.06,.045,.069,MILK,7,0,LENS)
 oval(0,.277,.071,.136,.039,.124,"269289",10,0,ROUND)
 oval(0,.235,.193,.036,.038,.037,"ffbf2c",8,0,LENS)
 oval(0,.224,.226,.008,.006,.004,"a26628",6,0,SPOT)
 oval(-.011,.247,.226,.007,.007,.005,"fffbdc",6,0,SPOT)
 oval(0,.435,.134,.217,.166,.17,GINGER,16)
 for i in [-1,1]:
  oval(.139*i,.568,.111,.083,.12,.076,GINGER,8,-.26*i,EAR)
  oval(.146*i,.578,.151,.049,.078,.04,ROSE,8,-.26*i,EAR)
  _eye(i,.084,.438,.285,.031)
  _blush(i,.134,.397,.26,.031)
  oval(.034*i,.383,.278,.058,.046,.032,MILK,9,0,LENS)
  oval(.018*i,.377,.307,.02,.006,.007,"8e4534",6,.35*i,SPOT)
  _profile(Vector3(.044*i,.554,.237),Vector3(.014,.039,.014),Vector3(-.86,.09*i,-i*.19),TUFT,"b55027",6)
 _profile(Vector3(0,.543,.247),Vector3(.016,.051,.019),Vector3(-.83,0,0),TUFT,"ba5228",7)
 oval(0,.394,.313,.021,.014,.012,"793139",7,0,SPOT)

func _hooves(x,z,y,tone):
 for i in [-1,1]:
  for j in [-1,1]:
   oval(i*x,y*.56,j*z-.054,x*.377,y*.45,x*.42,tone,7,0,ROUND)
   oval(i*x,y*.157,j*z-.047,x*.398,y*.157,x*.462,COCOA,7,0,LENS)

func _cow():
 _hooves(.174,.22,.344,MILK)
 oval(0,.454,-.073,.298,.26,.397,MILK,14)
 oval(.036,.453,-.46,.03,.15,.034,MILK,6,.22,LENS)
 oval(.074,.317,-.477,.052,.076,.053,COCOA,7,.32,LENS)
 # Dark saddle and asymmetric flank markings.
 oval(-.106,.612,-.179,.167,.112,.189,COCOA,9)
 oval(.229,.452,-.158,.083,.172,.166,COCOA,9,.15)
 oval(-.231,.422,.035,.071,.112,.132,COCOA,8,-.3)
 oval(0,.566,.346,.263,.219,.209,MILK,16)
 oval(-.161,.666,.44,.092,.107,.075,"56353d",10,-.42)
 oval(0,.385,.255,.211,.059,.166,"cf503a",10,0,LENS)
 oval(0,.303,.392,.06,.071,.049,"ffc744",8,0,LENS)
 for i in [-1,1]:
  oval(.179*i,.771,.285,.046,.11,.052,"ffc975",7,-.23*i,EAR)
  oval(.277*i,.693,.308,.105,.066,.058,COCOA,8,.35*i)
  oval(.285*i,.687,.341,.076,.042,.031,"f29a89",7,.35*i,LENS)
  _eye(i,.122,.589,.529,.036)
  _blush(i,.171,.527,.499,.039)
  oval(.064*i,.47,.627,.017,.023,.013,"934143",7,-i*.3,SPOT)
 oval(0,.454,.528,.171,.097,.107,"ffab94",14)
 oval(.027,.766,.425,.077,.047,.066,COCOA,8,.29,TUFT)

func _sheep():
 _hooves(.15,.188,.285,"9e593b")
 oval(0,.402,-.062,.257,.229,.341,"ffecbc",12)
 oval(0,.414,-.408,.066,.081,.061,MILK,7,0,LENS)
 # Interlocking lobes along the spine preserve a woolly outline in plan view.
 for j in range(3):
  var z=j*.177-.229
  oval(0,.564,z,.139,.11,.139,MILK,8,0,LENS)
  for i in [-1,1]:
   oval(.174*i,.456,z,.12,.149,.14,MILK,8,0,LENS)
   oval(.151*i,.343,z,.121,.116,.131,"ffedc5",7,0,SPOT)
 oval(0,.488,.317,.201,.169,.164,"ac623a",14)
 for i in [-1,1]:
  oval(.225*i,.557,.316,.108,.057,.063,"8c5038",8,-i*.44,LENS)
  oval(.238*i,.552,.349,.074,.033,.04,"f59e81",7,-i*.44,LENS)
  _eye(i,.084,.494,.46,.031)
  _blush(i,.129,.453,.432,.026)
  oval(.115*i,.625,.334,.104,.086,.121,MILK,9,0,LENS)
  oval(.019*i,.401,.52,.02,.005,.007,"8f4833",6,i*.36,SPOT)
 oval(0,.662,.338,.093,.093,.129,"fff8d9",9)
 oval(0,.411,.466,.096,.059,.061,"ffcf95",10,0,LENS)
 oval(0,.423,.526,.026,.017,.013,COCOA,7,0,SPOT)
