extends RefCounted
## A design is a list of tapered solids. Both the printed plate and the
## in-world miniature are drawn from the same recipe, including orientation.
const D=preload("res://src/decor_book.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const A="452738"
const O="78362c"
const T="af5235"
const C="e27839"
const G="ffb738"
const L="ffe28b"
const E="ffffdb"
const LIGHT="ffdf73fd"
const B="133949"
const I="1d6371"
const V="189987"
const GLASS="58e2d2"
const RED="c83039"
const BRICK="ef5336"
const P="ff8a73"
const J="718624"
const LEAF="49b648"
const LIME="bed94a"
const ROOFS=["11857c","d8403e","427cb2","8743a5","488d33","dc6b24","159ea5","872b57"]
const VELVET=["f94c3d","179f91","dc4d83","ef8d35","2382aa","8854b0","3f862b","c53244"]
const COATS=["ffdc8e","fb9d53","f7cda2","d8e29b","fabd82","f7d681","e5c08c","ffcfbe"]
var parts=[]
var motions=[]
var roof
var coat
var trim

func build(id,bud=false):
	parts=[]
	motions=[]
	if D.flower(id):
		_plant(id,bud)
		return parts
	var typ=D.form(id)
	roof=ROOFS[typ%8]
	coat=COATS[(typ*3)%8]
	trim=VELVET[(typ+3)%8]
	# Cornerstones with brass striping
	rect(0,.029,0,.92,.059,.89,B)
	rect(0,.066,0,.88,.039,.85,G)
	rect(0,.102,0,.834,.054,.81,T)
	for x in [-.37,.37]:
		for z in [-.36,.36]:rect(x,.135,z,.093,.055,.09,L)
	var high=_foundation(typ)
	crown(D.crown(id),high)
	return parts

func mark(start,pivot,motion):
	# Non-overlapping part ranges use the same pivots in every orientation.
	if motion!="":motions.append([start,parts.size(),pivot,motion])

func solid(p,size,tone,n=4,top=1.,angle=Vector3.ZERO):
	parts.append([Transform3D(Basis.from_euler(angle) * Basis.from_scale(size),p),Color(tone),n,top])

func rect(x,y,z,w,h,d,tone,yaw=0.,roll=0.,pitch=0.):
	solid(Vector3(x,y,z),Vector3(w,h,d),tone,4,1.,Vector3(pitch,yaw,roll))

func cone(x,y,z,width,h,tone,ratio=1.,sides=8,d=0.):
	solid(Vector3(x,y,z),Vector3(width,h,width if d==0. else d),tone,sides,ratio)

func ball(p,w,col,ratio=1.):
	var size=Vector3(w,w*.47*ratio,w)
	solid(p-Y*size.y*.5,size,col,7,.38,Vector3(PI,0,0))
	solid(p+Y*size.y*.5,size,col,7,.36)

func pole(u,v,w,col,n=4,top=1.):
	var diff=v-u
	var basis=Basis(Quaternion(Y,diff.normalized())) * Basis.from_scale(Vector3(w,diff.length(),w))
	parts.append([Transform3D(basis,(u+v)*.5),Color(col),n,top])

func hoop(p,u,v,r,w,hue,count=12):
	var prev=p+r*u
	for step in range(1,count+1):
		var t=TAU*step/count
		var next=p+r*(u*cos(t)+v*sin(t))
		pole(prev,next,w,hue)
		prev=next

func wheel(x,y,z,r,shade=G,count=6):
	var p=Vector3(x,y,z)
	hoop(p,X,Y,r,r*.19,shade,10)
	for i in count:
		var t=TAU*i/count
		pole(p,p+Vector3(cos(t),sin(t),0)*r,r*.12,L)
	pole(p-Z*r*.21,p+Z*r*.22,r*.43,O,7)
	pole(p+Z*r*.22,p+Z*r*.28,r*.34,L,7)

func sail(p,r):
	for i in 4:
		var t=TAU*i/4.+.52
		var u=X*cos(t)+Y*sin(t)
		var v=Y*cos(t)-X*sin(t)
		pole(p,p+u*r,.033,O)
		solid(p+u*r*.61+v*r*.132,Vector3(r*.73,r*.28,.038),E,4,1.,Vector3(0,0,t))
		pole(p+u*r*.8,p+u*r*.8+v*r*.258,.04,BRICK)
	ball(p+Z*.032,.114,G)

func diamond(p,w,h,col):
	solid(p-Y*h*.25,Vector3(w,h*.5,w),Color(col).darkened(.13),5,.08,Vector3(PI,0,0))
	solid(p+Y*h*.25,Vector3(w,h*.5,w),col,5,.08)

func window(x,y,z,w,h):
	rect(x,y,z,w,h,.048,A)
	rect(x,y,z+.022,w*.81,h*.86,.026,LIGHT)
	rect(x,y,z+.04,w*1.08,.027,.028,O)
	rect(x,y,z+.04,.023,h*.99,.028,O)
	rect(x,y-h*.51,z+.03,w*1.2,.04,.058,C)

func wall(x,y,z,w,h,d,paint):
	rect(x,y+h*.5,z,w,h,d,paint)
	for side in [-1,1]:
		rect(x+side*(w*.5-.023),y+h*.5,z,.068,h+.025,d+.038,O)
		rect(x+side*w*.51,y+h*.5,z,.042,h*.45,d*.56,B)
		rect(x+side*(w*.51+.014),y+h*.5,z,.035,h*.34,d*.41,GLASS)
	rect(x,y+.025,z,w+.06,.06,d+.061,T)
	rect(x,y+h-.03,z,w+.048,.073,d+.07,O)
	rect(x,y+h*.34,z+d*.506,w*.263,h*.64,.071,B)
	rect(x,y+h*.328,z+d*.544,w*.192,h*.54,.043,V)
	rect(x,y+.077,z+d*.565,w*.3,.049,.12,G)
	for side in [-1,1]:
		window(x+side*w*.294,y+h*.52,z+d*.514,w*.176,h*.331)

func gable(x,y,z,w,d,h,col):
	# Ridge along X. Tiled fascia follows both slopes.
	var run=d*.5
	var length=Vector2(run,h).length()
	var rot=atan2(h,run)
	for side in [-1,1]:
		rect(x,y+h*.48,z+side*d*.25,w,.074,length+.05,B,0,0,rot*side)
		rect(x,y+h*.53+.032,z+side*d*.252,w-.022,.056,length-.01,col,0,0,rot*side)
		rect(x,y+.022,z+side*run,w+.039,.049,.045,G)
		for i in [1,2]:
			var t=i/3.
			rect(x,y+h*(1.-t)+.076,z+d*.5*t*side,w,.028,.042,Color(col).lightened(.17),0,0,rot*side)
		for end in [-1,1]:
			pole(Vector3(x+w*.49*end,y+.056,z+run*side),Vector3(x+w*.49*end,y+h+.062,z),.049,C)
	rect(x,y+h+.071,z,w+.069,.058,.073,G)
	return y+h+.094

func cap(y,w,h,col,sides=8,ratio=.36,d=0.):
	cone(0,y,0,w+.034,.059,B,1.,sides,d)
	cone(0,y+.036,0,w,.056,L,1.,sides,d)
	cone(0,y+.06+h*.5,0,w,h,col,ratio,sides,d)
	cone(0,y+.066+h,0,w*ratio+.055,.043,G,1.,sides)
	return y+.085+h

func fence(x,y,z,w,d,h,tone):
	for side in [-1,1]:
		rect(x+w*.5*side,y+h*.5,z,.044,h,d+.03,tone)
		rect(x,y+h*.5,z+d*.5*side,w+.03,h,.044,tone)

func struts(x,z,h,thick=.068):
	for sx in [-x,x]:
		for sz in [-z,z]:
			rect(sx,.122+h*.5,sz,thick,h,thick,O)
			rect(sx,.189,sz,thick+.052,.074,thick+.052,G)
			rect(sx,.105+h,sz,thick+.035,.099,thick+.035,C)

func tubes(y,w,h,col,num=8):
	for i in num:
		var t=TAU*i/num
		rect(w*sin(t),y,w*cos(t),.045,h,.055,col,t)

func _foundation(i):
	match i:
		0: # tapered flour mill
			cone(0,.554,0,.69,.85,coat,.72)
			cone(0,.241,0,.71,.085,O)
			cone(0,.304,0,.697,.029,G)
			cone(0,.72,0,.604,.027,T)
			cone(0,.918,0,.557,.104,T)
			tubes(.62,.279,.61,C,8)
			for side in [-1.,1.]:
				rect(side*.322,.492,0,.058,.224,.141,O)
				rect(side*.338,.497,0,.046,.166,.095,LIGHT)
				rect(side*.343,.379,0,.079,.045,.182,V)
				pole(Vector3(.19*side,.312,.269),Vector3(.163*side,.929,.23),.037,T)
			window(0,.456,.334,.145,.194)
			var hub=Vector3(0,.81,.39)
			var begin=parts.size()
			sail(hub,.427)
			mark(begin,hub,"sail")
			return cap(.978,.644,.24,roof)
		1: # bakery, canopy, woodstove
			wall(0,.132,0,.652,.535,.585,coat)
			for j in 7:
				rect((j-3)*.103,.56,.347,.107,.038,.225,BRICK if j%2==0 else E,0,0,.41)
				rect((j-3)*.103,.486,.439,.108,.063,.039,RED if j%2==0 else L)
			rect(.193,.87,-.117,.133,.48,.151,T)
			rect(.193,1.10,-.117,.17,.065,.18,O)
			return gable(0,.67,0,.793,.719,.297,roof)
		2: # tea house with layered, upturned eaves
			wall(0,.132,0,.57,.399,.53,coat)
			for sign_ in [-1,1]:
				ball(Vector3(sign_*.294,.41,.298),.119,BRICK,1.37)
				pole(Vector3(sign_*.293,.42,.298),Vector3(sign_*.293,.267,.298),.039,L)
			cap(.539,.812,.185,B,4,.43)
			return cap(.79,.624,.198,I,4,.27)
		3: # music pavilion
			struts(.294,.247,.592)
			rect(0,.393,-.249,.69,.544,.06,B)
			for key in 9:
				rect((key-4)*.068,.191,.235,.065,.091,.293,E if key%3!=1 else A)
				rect((key-4)*.068,.426,-.202,.054,.456-.065*abs(key-4),.098,G)
			return cap(.729,.79,.31,roof,6)
		4: # clock shop
			wall(0,.129,0,.537,.739,.598,coat)
			rect(0,.758,.32,.58,.114,.105,I)
			pole(Vector3(0,.849,.31),Vector3(0,.849,.397),.383,E,12)
			hoop(Vector3(0,.849,.405),X,Y,.181,.038,G)
			rect(-.081,.85,.426,.169,.026,.027,A,0,.51)
			rect(.028,.91,.426,.021,.157,.03,A,0,-.28)
			return cap(.88,.727,.26,I,4)
		5: # bookshelves
			struts(.302,.237,.679)
			rect(0,.464,-.23,.662,.663,.075,B)
			for level in 3:
				rect(0,.17+level*.21,0,.62,.041,.482,O)
				for n in 6:
					rect((n-2.5)*.092,.26+level*.21,.032,.076,.155-float((n+level)%3)*.027,.247,VELVET[(n+3*level)%8],0,.15 if n==2 else 0.)
			return gable(0,.81,0,.72,.65,.167,roof)
		6: # glasshouse
			rect(0,.362,0,.66,.455,.629,GLASS)
			for x in [-.32,-.105,.105,.32]:
				rect(x,.36,0,.043,.46,.675,B)
				for s in [-1.,1.]:
					pole(Vector3(x,.565,.344*s),Vector3(x,.86,0),.033,B)
			fence(0,.30,0,.687,.653,.047,G)
			return gable(0,.572,0,.681,.671,.247,V)
		7: # cloth dyer
			rect(0,.405,-.14,.62,.553,.245,T)
			for j in 4:
				var x=(j-1.5)*.17
				pole(Vector3(x,.68,.022),Vector3(x,.264,.342),.144,VELVET[j])
				pole(Vector3(x-.088,.676,.026),Vector3(x+.088,.676,.026),.055,L)
			return cap(.656,.76,.182,roof,4)
		8: # boat & sea wall
			rect(0,.145,0,.855,.06,.79,I)
			solid(Vector3(0,.26,.052),Vector3(.644,.185,.374),O,6,1.34)
			rect(0,.385,.05,.664,.086,.47,G)
			wall(-.019,.428,0,.39,.224,.251,coat)
			return gable(0,.654,0,.58,.383,.151,I)
		9: # winch & well
			cone(0,.284,0,.715,.32,T,1.,10)
			tubes(.28,.35,.291,C,10)
			cone(0,.433,0,.758,.057,L,1.,10)
			cone(0,.47,0,.59,.043,V,1.,10)
			for x in [-.32,.32]:rect(x,.663,0,.075,.529,.083,O)
			rect(0,.752,0,.799,.052,.06,G)
			var begin=parts.size()
			wheel(.32,.755,.11,.155,C)
			mark(begin,Vector3(.32,.755,.11),"mill")
			return gable(0,.942,0,.81,.55,.268,roof)
		10: # water tower
			struts(.216,.216,.58)
			for z in [-.209,.209]:
				for r in [-.86,.86]:rect(0,.402,z,.68,.049,.042,C,0,r)
			cone(0,.85,0,.75,.467,I,.91,10)
			tubes(.83,.35,.43,C,10)
			for y in [.65,.982]:cone(0,y,0,.777,.052,G,1.,10)
			return cap(1.082,.789,.212,roof,10)
		11: # lighthouse
			for j in 5:
				cone(0,.231+.192*j,0,.62-.052*j,.196,E if j%2 else RED,.916,10)
			cone(0,1.113,0,.524,.085,B)
			cone(0,1.266,0,.324,.252,LIGHT)
			tubes(1.25,.181,.256,B,4)
			return cap(1.398,.502,.172,I)
		12: # boardwalk
			rect(0,.149,0,.869,.053,.799,I)
			for j in 6:
				rect(0,.195+.073*sin(j*PI*.2),(j-2.5)*.14,.581,.048,.126,coat)
			struts(.308,.22,.655)
			for side in [-1,1]:rect(.303*side,.447,0,.055,.041,.754,C)
			return cap(.798,.74,.253,roof,4)
		13: # fish stall
			rect(0,.327,0,.723,.405,.573,B)
			cone(0,.527,0,.781,.092,I,1.,4,.688)
			for n in 3:
				diamond(Vector3((n-1)*.191,.664,.391),.134,.308,[E,C,GLASS][n])
			struts(.33,.246,.745)
			return gable(0,.872,0,.815,.744,.167,roof)
		14: # jetty
			rect(0,.151,0,.866,.064,.804,GLASS)
			for j in 7:rect((j-3)*.105,.209,0,.097,.067,.736,coat)
			for x in [-.311,.311]:
				for z in [-.274,.274]:cone(x,.308,z,.112,.29,O)
			cone(0,.432,0,.375,.37,C,.85)
			hoop(Vector3(0,.372,.285),X,Y,.15,.069,E)
			return .614
		15: # fountain
			for n in 3:
				cone(0,.213+n*.243,0,.642-.153*n,.152,I,1.19,10)
				cone(0,.287+n*.243,0,.682-.162*n,.056,GLASS,1.,10)
				cone(0,.373+n*.243,0,.151,.143,L)
			for x in [-.113,.113]:pole(Vector3(x,.719,0),Vector3(x*2.42,.323,0),.043,GLASS)
			return .948
		16: # forest retreat
			wall(0,.13,0,.543,.444,.613,coat)
			for j in 4:
				for x in [-.29,.29]:
					pole(Vector3(x,.181+j*.111,-.353),Vector3(x,.181+j*.111,.353),.105,C,6)
			return gable(0,.552,0,.737,.731,.438,roof)
		17: # twin towers
			for side in [-1,1]:
				cone(side*.205,.579,0,.383,.906,coat if side==1 else T,.92,6)
				cone(side*.205,1.175,0,.457,.35,roof,.086,6)
				window(side*.205,.747,.176,.122,.216)
			rect(0,.962,0,.283,.104,.282,G)
			return 1.027
		18: # bird hide
			struts(.26,.258,.835)
			for x in [-.13,.13]:rect(x,.525,.327,.047,.811,.044,C)
			for j in 6:rect(0,.26+.116*j,.327,.277,.04,.046,coat)
			rect(0,.977,0,.78,.104,.736,O)
			fence(0,1.053,0,.722,.645,.142,G)
			return 1.065
		19: # inn
			wall(0,.129,0,.712,.43,.517,T)
			wall(0,.571,0,.508,.377,.52,coat)
			for x in [-.36,.36]:ball(Vector3(x,.584,.21),.134,LIGHT)
			return gable(0,.95,0,.802,.64,.245,roof)
		20: # granary
			cone(0,.536,0,.691,.806,coat,1.05,12)
			tubes(.54,.347,.82,O,12)
			for y in [.28,.849]:cone(0,y,0,.771,.046,L,1.,12)
			window(0,.455,.359,.175,.336)
			return cap(.953,.814,.337,roof,12)
		21: # beehive
			for n in 5:
				cone(0,.21+.148*n,0,.7-.072*n,.119,G if n%2==0 else C,1.11,6)
				cone(0,.271+.148*n,0,.72-.069*n,.035,O,1.,6)
			rect(0,.294,.344,.208,.097,.081,A)
			return cap(.904,.555,.174,G,6)
		22: # mountain lodge
			wall(0,.14,0,.611,.46,.491,coat)
			gable(0,.512,0,.744,.834,.633,roof)
			return gable(0,.884,0,.784,.472,.326,E)
		23: # ceremonial gate
			for x in [-.245,.245]:
				rect(x,.515,0,.137,.806,.204,RED)
				rect(x,.244,0,.232,.211,.31,B)
				ball(Vector3(x,.732,.18),.101,LIGHT,1.45)
			rect(0,.904,0,.873,.09,.21,O)
			rect(0,.778,0,.749,.062,.091,G)
			return cap(.969,.931,.158,roof,4,.43,.373)
		24: # caravan
			rect(0,.52,0,.706,.492,.535,I)
			for z in [.317,-.317]:
				for x in [-.238,.238]:wheel(x,.319,z,.18,O)
			window(0,.531,.281,.163,.157)
			for n in 5:
				var rot=(n-2)*.46
				rect(0,.718+.285*cos(rot),.281*sin(rot),.776,.057,.168,trim if n%2==1 else E,0,0,-rot)
			return 1.021
		25: # picnic
			struts(.214,.176,.371)
			rect(0,.505,0,.763,.095,.458,C)
			for z in [.31,-.31]:
				rect(0,.305,z,.731,.065,.151,O)
				for x in [-.278,.278]:rect(x,.22,z,.093,.217,.099,T)
			for x in [-.231,.231]:
				cone(x,.566,0,.163,.031,E)
				ball(Vector3(x,.617,0),.109,BRICK)
			return .553
		26: # fruit stall
			rect(0,.305,0,.767,.35,.621,C)
			fence(0,.481,0,.77,.61,.115,O)
			for x in [-.254,0,.254]:
				for z in [-.16,.014,.194]:
					ball(Vector3(x,.559,z),.153,RED if x<0 else G if x>0 else LEAF)
			return .679
		27: # newspaper kiosk
			wall(0,.129,0,.581,.609,.511,V)
			rect(0,.412,.357,.703,.097,.165,G)
			for n in 4:rect((n-1.5)*.142,.531,.328,.108,.201,.047,E,0,-.16,.317)
			return cap(.751,.807,.111,roof,4,.7)
		28: # carousel
			cone(0,.224,0,.777,.168,trim)
			cone(0,.566,0,.101,.572,L)
			var begin=parts.size()
			for j in 5:
				var a=TAU*j/5.
				var x=.307*sin(a)
				var z=.307*cos(a)
				rect(x,.541,z,.028,.61,.028,L)
				rect(x,.499,z,.174,.099,.072,E,a)
				rect(x+.083*cos(a),.572,z-.083*sin(a),.066,.119,.071,C,a)
			mark(begin,Vector3(0,.51,0),"orbit")
			return cap(.847,.885,.211,roof,10)
		29: # stable
			struts(.285,.264,.574,.101)
			rect(0,.443,-.278,.64,.635,.064,T)
			for i_ in 3:
				var x=(i_-1)*.242
				rect(x,.347,.266,.111,.43,.081,coat)
				rect(x,.334,0,.145,.336,.246,G,0,0,.192)
			rect(0,.396,.317,.762,.063,.055,O)
			for horse in [-1,0,1]:
				var x=horse*.237
				var fur=[C,L,O][horse+1]
				for side in [-1,1]:
					pole(Vector3(x+side*.046,.61,.161),Vector3(x+side*.056,.702,.141),.053,fur,5,.205)
				ball(Vector3(x,.573,.191),.153,fur,1.21)
				ball(Vector3(x,.513,.262),.124,coat,.791)
				rect(x,.591,.256,.023,.085,.026,E)
				for side in [-1,1]:ball(Vector3(x+side*.046,.587,.244),.025,A)
			return gable(0,.746,0,.746,.776,.236,roof)
		30: # circus
			cone(0,.439,0,.706,.581,E)
			for j in 8:
				var a=TAU*j/8.
				rect(.334*sin(a),.432,.334*cos(a),.143,.605,.059,RED,a)
			rect(0,.327,.357,.188,.422,.108,B)
			return cap(.732,.816,.526,RED,8,.13)
		31: # theatre
			rect(0,.23,0,.818,.218,.714,O)
			rect(0,.641,-.274,.782,.697,.085,B)
			for x in [-.311,.311]:
				rect(x,.719,0,.142,.697,.577,trim)
				rect(x,.602,0,.153,.063,.589,G)
			rect(0,1.04,0,.818,.166,.661,RED)
			for n in 7:ball(Vector3((n-3)*.118,1.024,.336),.059,LIGHT)
			return 1.124
		32: # glass palace
			cone(0,.455,0,.718,.65,GLASS,1.,8)
			tubes(.455,.354,.65,G,8)
			cap(.773,.822,.267,I,8,.74)
			return cap(1.122,.665,.182,GLASS)
		33: # pipe organ
			for n in 9:
				var h=.632+.111*abs(n-4)
				var x=(n-4)*.091
				cone(x,.131+h*.5,0,.078,h,G,1.,6)
				cone(x,.094+h,0,.086,.045,I,1.,6)
			rect(0,.331,.128,.784,.28,.159,T)
			for i_ in 9:rect((i_-4)*.081,.508,.199,.07,.072,.163,E if i_%3 else B)
			return .798
		34: # pyramid
			for j in 6:
				var w=.847-.121*j
				rect(0,.176+j*.121,0,w,.15,w,I if j%2 else G)
			return .863
		35: # sun dial
			cone(0,.31,0,.319,.376,coat,1.2,8)
			cone(0,.54,0,.801,.08,B,1.,12)
			cone(0,.596,0,.753,.039,L,1.,12)
			for j in 12:
				var a=TAU*j/12
				rect(.308*sin(a),.616,.308*cos(a),.028,.024,.11,T,a)
			pole(Vector3(-.231,.61,.167),Vector3(.031,.9,.167),.05,I)
			return .617
		36: # launch pad
			cone(0,.315,0,.403,.312,B,.82)
			for n in 4:
				var a=n*PI*.5
				rect(.249*sin(a),.36,.249*cos(a),.107,.526,.111,RED,a,0,-.5)
				cone(.331*sin(a),.192,.331*cos(a),.159,.121,G)
			return cap(.521,.624,.111,E)
		37: # brass orbital desk
			cone(0,.237,0,.618,.207,B,.73)
			cone(0,.478,0,.193,.353,GLASS,.71)
			hoop(Vector3(0,.531,0),X,Vector3(0,.483,.875),.409,.046,G)
			ball(Vector3(.381,.583,.135),.136,RED)
			return cap(.681,.396,.124,I)
		38: # observatory
			cone(0,.411,0,.761,.539,coat,1.,12)
			tubes(.413,.379,.531,O,10)
			cap(.687,.852,.278,I,12,.763)
			return cap(1.014,.653,.198,V,12,.324)
		39: # floating island
			cone(0,.482,0,.184,.685,GLASS,.796,6)
			for y in [.216,.442,.685]:cone(0,y,0,.426,.041,G,1.,10)
			cone(0,.884,0,.378,.263,T,2.,7)
			cone(0,1.046,0,.842,.101,LEAF,1.,8)
			for j in 5:
				var t=j*TAU/5.
				ball(Vector3(sin(t)*.307,1.13,cos(t)*.307),.183,LIME if j%2 else J)
	return 1.113

# Individually recognisable silhouettes even on small displays. Each gold
# plinth is the same diameter so every shop accepts every sign.
func crown(i,y):
	cone(0,y+.017,0,.214,.052,B,.83)
	cone(0,y+.056,0,.154,.045,G,1.1)
	cone(0,y+.157,0,.049,.227,O,.94)
	y+=.256
	var p=Vector3(0,y,0)
	var begin=parts.size()
	match i:
		0:sail(p+Z*.051,.281)
		1:
			cone(0,y+.076,0,.036,.191,T)
			ball(p+Y*.188,.086,G)
			for j in 4:
				rect(.051+j*.096,y+.037-.03*sin(j*2),.012*cos(j),.105,.206-.018*j,.036,RED if j!=1 else E,0,-cos(j)*.099)
		2:
			for j in 8:
				var a=j*TAU/8
				ball(p+Vector3(sin(a)*.109,0,cos(a)*.109),.181,BRICK if j%2 else C,1.65)
			pole(p+Y*.11,p+Y*.238+X*.051,.087,J,5,.47)
			for x in [-.066,.066]:diamond(p+X*x+Z*.185,.069,.129,LIGHT)
		3:
			ball(p,.235,BRICK)
			ball(p+Vector3(.108,.101,0),.143,G)
			for j in 3:
				ball(p+Vector3(.047+.043*j,.163+sin(j*1.57)*.026,0),.062,RED)
				pole(p-X*.08,p+Vector3(-.159-.056*j,.183-.063*j,0),.075,[I,GLASS,J][j],5,.354)
			pole(p+X*.176+Y*.101,p+X*.259+Y*.087,.069,L,4,.061)
			ball(p+Vector3(.113,.111,.063),.036,A)
		4:
			cone(0,y,0,.261,.221,G,.581)
			cone(0,y-.099,0,.33,.084,L,.79)
			ball(p+Y*.103,.147,C,.85)
			ball(p-Y*.153,.113,T)
			hoop(p+Y*.178,X,Y,.063,.026,G,9)
		5:
			cone(0,y-.064,0,.46,.238,GLASS,.67,10)
			cone(0,y+.084,0,.316,.1,V,.321)
			cone(0,y-.143,0,.541,.061,G)
			for j in 6:
				var v=X*cos(j*TAU/6)+Z*sin(j*TAU/6)
				pole(p+v*.242-Y*.136,p+v*.151+Y*.054,.037,L)
			diamond(p+Y*.154,.102,.176,G)
		6:
			for j in range(-3,4):
				var a=j*.511
				ball(p+Vector3(.182*sin(a),.15*cos(a)-.063,0),.18-.028*abs(j),C if j%2 else L,1.28)
		7:
			wheel(0,y,.057,.203,V,8)
			for j in 8:
				var a=j*TAU/8
				rect(.212*cos(a),y+.212*sin(a),.051,.084,.055,.184,G,0,a+.41)
		8:
			rect(.005,y,0,.453,.044,.043,E)
			for j in 5:
				var h=.1+.18*sin((j+1)*PI/6)
				rect(.154-.069*j,y,0,.043,h,.054,L,0,.366)
			ball(p+X*.173,.157,I)
			ball(p+X*.193+Z*.077,.04,E)
			for s in [-1,1]:rect(-.231,y+s*.065,0,.101,.18,.035,BRICK,0,.408*s)
		9:
			ball(p,.254,GLASS)
			cone(0,y+.132,0,.231,.173,V,.045)
			ball(p+Vector3(-.04,.049,.096),.066,E)
		10:
			for j in 8:
				var v=Vector3(sin(j*PI/4),0,cos(j*PI/4))
				solid(p+v*.134,Vector3(.19,.079,.294),RED if j%2 else E,4,.47,Vector3(.452,j*PI/4,0))
			ball(p+Y*.079,.109,G)
		11:
			cone(0,y-.071,0,.274,.048,J,1.76)
			for j in 7:
				var v=Vector3(sin(j*TAU/7),0,cos(j*TAU/7))
				pole(p+v*.029-Y*.044,p+v*.152+Y*(.091 if j%2 else .131),.106,P if j%2 else E,5,.25)
			ball(p+Y*.043,.128,G)
		12:
			for j in 3:
				var a=j*TAU/3
				pole(p,p+(X*cos(a)+Y*sin(a))*.273,.064,V,6,1.96)
			ball(p+Z*.042,.155,L)
		13:
			cone(0,y-.069,0,.33,.105,I,1.53,6,.135)
			for s in [-1,1]:
				var h=.273+.049*s
				rect(.10*s,y+h*.5,0,.027,h,.031,O)
				cone(.1*s,y+h*.521,.026,.159,h*.7,L if s<0 else E,.385,4,.065)
		14:
			for s in [-1,1]:
				var h=.312+.103*s
				cone(.081*s,y+h*.5-.174,0,.125,h,T,.844,6)
				cone(.081*s,y+h-.174,0,.145,.073,C,1.,6)
				cone(.081*s,y+h-.136,0,.102,.012,A,1.,6)
		15:
			diamond(p,.23,.441,GLASS)
			for s in [-1,1]:diamond(p+X*.136*s-Y*.045,.144,.235,V)
		16:
			wheel(0,y,.023,.183,G)
			for j in 10:
				var a=j*TAU/10
				rect(.201*cos(a),y+.201*sin(a),.017,.086,.072,.122,G,0,a)
		17:
			cone(0,y-.036,0,.234,.275,L,.371,5)
			cone(0,y+.15,0,.182,.214,RED,.034,5)
			diamond(p+Y*.267,.065,.116,L)
		18:
			ball(p,.158,V,1.4)
			for s in [-1,1]:
				for j in 3:
					pole(p+X*.056*s-Z*.022*j,p+Vector3((.253-.034*j)*s,.156-.05*j,-j*.051),.103,E if j%2 else L,5,.106)
			pole(p+Z*.06,p+Z*.208,.078,C,5,.18)
		19:
			for s in [-1,1]:
				pole(p-X*.101*s-Y*.14,p+X*.126*s+Y*.17,.05,T)
				rect(.146*s,y+.189,0,.248,.098,.11,I,0,-.6*s)
				rect(.146*s,y+.189,0,.069,.112,.133,G,0,-.6*s)
		20:
			for j in 3:cone(0,y+.114*j-.039,0,.361-.059*j,.229,[I,V,LEAF][j],.071,7)
		21:
			for j in range(-5,6):
				var a=j*.396
				ball(p+Vector3(-.149*cos(a)+.049,.155*sin(a),0),.151-.021*abs(j),L)
			diamond(p+X*.133,.076,.146,GLASS)
		22:
			ball(p,.231,G)
			for j in 7:
				var a=j*TAU/7
				pole(p,p+Vector3(sin(a),cos(a),0)*.248,.126,L,4,.049)
		23:
			ball(p,.209,GLASS)
			for j in 3:hoop(p,Vector3(cos(j*PI/3),0,sin(j*PI/3)),Y,.219,.021,[G,T,L][j],10)
		24:
			ball(p,.291,BRICK)
			var u=Vector3(.8,.6,0)
			hoop(p,u,Z,.251,.032,L)
			ball(p+u*.251,.09,GLASS)
		25:
			var axis=Vector3(.82,.5,.24)
			for j in 4:pole(p+axis*(j*.118-.23),p+axis*(j*.118-.11),.081+.036*j,G if j%2 else I,8)
			pole(p+axis*.239,p+axis*.254,.156,GLASS,8)
		26:
			cone(0,y,0,.162,.212,LIGHT,1.15,6)
			cone(0,y-.111,0,.174,.059,B,1.21,6)
			cone(0,y+.142,0,.314,.091,I,.312,6)
			for x in [-.09,.09]:rect(x,y,0,.023,.225,.023,G)
			ball(p+Y*.206,.067,L)
		27:
			cone(0,y-.125,0,.124,.086,C,1.16,5)
			for s in [-1,1]:pole(p+X*s*.054-Y*.107,p+X*s*.135+Y*.069,.019,O)
			for i_ in 8:
				var t=i_*PI/4
				ball(p+Y*.187+Vector3(cos(t),0,sin(t))*.109,.176,RED if i_%2 else E,2.08)
			ball(p+Y*.349,.088,G)
	match i:
		0,12:mark(begin,p,"sail")
		1,3,8,18:mark(begin,p,"vane")
		4,19:mark(begin,p,"chime")
		7,16,22:mark(begin,p,"mill")
		9,27:mark(begin,p,"float")
		10,15,23,24,25:mark(begin,p,"orbit")

func _plant(id,bud):
	var f=D.family(id)
	var n=D.num(id)
	var count=D.PETALS[f][n]
	var col=D.tint(id)
	var tall=D.HEIGHT[f][n]*.0085+.081
	var leaf=[V,LEAF,J,LIME,"238b4f","6ba93c"][n%6]
	var tilt=.165*n
	# Raku bowl / water basin with hammered lip.
	var sides=[8,6,7,9,5][n%5]
	var wide=.385 if f==5 else .256+.008*n
	cone(0,.019,0,wide*1.15,.039,B,1.,sides)
	cone(0,.089,0,wide*1.12,.13,[T,I,RED,B,O,V,P][f%7],1.46,sides)
	cone(0,.112,0,wide*1.57,.024,G,1.,sides)
	cone(0,.169,0,wide*1.743,.055,L,1.,sides)
	cone(0,.198,0,wide*1.55,.023,GLASS if f==5 else O,1.,sides)
	for j in range(0,sides,2):
		var a=j*TAU/sides
		diamond(Vector3(sin(a)*wide*.724,.085,cos(a)*wide*.724),.043,.068,E)
	var base=Y*.208
	var begin=parts.size()
	var peak=base+Y*tall+X*.051*sin(tilt*4)
	if bud:
		_foliage(base,leaf,tilt,5,.222,.622)
		diamond(base+Y*.105,.089,.182,col)
		return
	match f:
		0,1,2,3,6,10,12:
			var open=[.6,.79,.989,.59,0.,0.,.978,0.,0.,0.,.697,0.,.86][f]
			var radius=.182 if f in [3,10] else .148
			var stems=2 if f in [0,2,6,12] and n not in [2,4,7] else 1
			if f==6:stems=3
			_foliage(base,leaf,tilt,6,.223,1.334 if f in [0,1] else .545)
			for g in stems:
				var q=peak
				if g>0:q+=X*(.213 if g==1 else -.193)+Vector3(0,-.132 if g==1 else -.184,.066)
				pole(base,q,.028,J,5,.64)
				if f in [2,3,10,12]:_foliage(base.lerp(q,.489),leaf,tilt+g,3,.153,.396)
				if f==1:
					_rosette(q,col,3,.172,1.18,tilt)
					_rosette(q+Y*.015,col.lightened(.27),3,.133,.305,tilt+PI)
				elif f==6:
					for j in count:
						var v=(X*sin(j*TAU/count)+Y*cos(j*TAU/count))*.112
						pole(q,q+v,.044,col,5,1.69)
					ball(q+Z*.029,.089,L)
				else:
					_rosette(q,col,count,radius*(.83 if g>0 else 1.),open,tilt+g)
					if f in [3,10]:_rosette(q+Y*.05,col.lightened(.34),maxi(4,count-3),.109,.43,tilt+.67)
		4,8:
			for j in 3:
				var a=tilt+j*TAU/3.
				var tip=peak+Vector3(.142*cos(a),-.053*j,.14*sin(a))
				pole(base,tip,.026,J)
				for k in range(1,4):
					_foliage(base.lerp(tip,k*.143),leaf,tilt+k*PI/4,2,.112 if f==4 else .149,.347)
				for k in count:
					var len_=.106 if f==8 else .074
					var x=base.lerp(tip,1.-float(k)*.45/count)
					var v=Vector3(cos(k*2.39),.54,sin(k*2.39))*len_
					pole(x,x+v,len_*.789,col.lightened(.15 if k%3==0 else 0.),5,.57)
		5:
			for j in 3:
				var a=tilt+TAU*j/3.
				cone(.147*cos(a),.226+j*.009,.147*sin(a),.253,.022,leaf,.875,7)
			pole(base,peak,.033,J)
			if n==8:
				_foliage(base,leaf,tilt,7,.135,3.728)
				cone(peak.x,peak.y-.121,0,.084,.267,col,.834)
			elif n in [4,6]:
				for k in count:
					var point_=peak-Y*.038*k
					ball(point_+Vector3(cos(k*2.39),0,sin(k*2.39))*.055,.121,col)
			else:_rosette(peak,col,count,.211,.768,tilt)
		7:
			var q=base
			_foliage(base,leaf,tilt,5,.221,.76)
			for k in count:
				var b=peak+Vector3(.063*k-.163,-.018*pow(k-1,2),.067*sin(k*PI*.5))
				pole(q,b,.021,J)
				var side=1 if k%2 else -1
				var end=b+Vector3(.035*side,-.079,.088*side)
				pole(b,end,.016,J)
				cone(end.x,end.y-.04,end.z,.119,.128,col,.416,6)
				ball(end-Y*.106,.051,L)
				q=b
		9:
			for side in [-1,1]:
				rect(.174*side,base.y+tall*.48,0,.035,tall,.037,T)
				diamond(Vector3(.174*side,peak.y,0),.083,.168,G)
			for r in range(1,5):
				var p=Y*base.y+Y*tall*r*.183
				rect(0,p.y,0,.474,.035,.044,O)
				_foliage(p+Z*.04,leaf,tilt+r,5,.145,.46)
			for j in count:
				var p=Vector3(.174*(1 if j%2 else -1),peak.y-tall*.743*j/count,.069+.046*cos(j*2.398))
				if n==0:
					for k in 4:ball(p+Z*.047-Y*.047*k,.105-k*.011,col)
				else:_rosette(p,col,5,.088,.901,j)
		11:
			for band in 3:
				for j in count:
					var a=TAU*j/count+tilt+band*.522
					var q=base+Vector3(cos(a),0,sin(a))*(.197-band*.048)+Y*tall*(.37+.235*band)
					if n in [1,2,4,5,7]:ball(q,.099,col.lightened(.069*band),1.43)
					pole(base,q,.107,col.lightened(.084*band),5,.441 if n!=2 else .982)
			ball(peak,.078,col.lightened(.15))
		13,14:
			var knee=base.lerp(peak,.239)+X*(.056 if n%2 else -.052)
			var trunk=base.lerp(peak,.542 if f==14 else .303)-X*.029
			pole(base,knee,.132,O,6,.73)
			pole(knee,trunk,.098,T,6,.735)
			_foliage(base,leaf,tilt,6,.136,.487)
			for j in 7:
				var a=j*2.392+tilt
				var spread=.117+.141*sin(PI*(j+.5)/7.)
				var q=peak+Vector3(spread*sin(a),-.058*j,spread*cos(a))
				var bend=trunk.lerp(q,.617)-Y*.071
				pole(trunk,bend,.047,O,5,.63)
				pole(bend,q,.031,C,5,.536)
				var mass=.392-.021*j
				var blossom=f==14 and n!=6
				ball(q-Y*.047,mass,leaf,.738)
				ball(q+Y*.037,mass*(.87 if blossom else .69),col if blossom else Color(leaf).lightened(.11),.848)
				var tip=q+Vector3(.025*sin(a),.117,.055)
				if j%2==0:_rosette(tip,col.lightened(.264),count,.092,.743,j)
				else:
					ball(q+Z*.133,.137,col.lightened(.251))
					ball(q+X*.112+Z*.081,.116,col)
		15:
			for j in count:
				var a=j*TAU/count+tilt
				var v=Vector3(sin(a),0,cos(a))
				var p=base+Y*tall*(.759+.241*sin(a))+v*(.099 if n==7 else .231)
				pole(base,p,.024,J)
				var side=Vector3(cos(a),0,-sin(a))*.12
				var q=p+v*.118+Y*(.173 if n==7 else -.079)
				for k in range(-1,2):
					pole(base.lerp(p,.557),q+side*k*.645-Y*abs(k)*.08,.106,col if k!=0 else col.lightened(.099),5,.22)
				pole(base.lerp(p,.546)+Y*.023,q+Y*.028,.023,LIME)
	if f not in [11,13,14]:
		mark(begin,base,"breeze")

func _foliage(p,tone,angle,count,w,h):
	for j in count:
		var a=j*TAU/count+angle
		var q=p+Vector3(cos(a),h+.143*sin(j*1.2),sin(a))*w
		var mid=p.lerp(q,.552)
		pole(p,mid,w*.154,J,5,2.65)
		pole(mid,q,w*.408,tone,5,.08)

func _rosette(p,col,n,r,openness,tilt):
	for j in n:
		var a=j*TAU/n+tilt
		var v=Vector3(cos(a),0,sin(a))
		var b=v*r*openness+Y*r*(1.143-openness+(.14 if j%2 else 0.))
		var w=r*clampf(4.56/n,.37,.77)
		pole(p,p+b,w*(.63 if n>6 else .86),col if j%2 else col.lightened(.148),5,1.37)
	ball(p+Y*r*(1.-openness*.816),r*.612,G)
