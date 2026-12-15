extends RefCounted
## Herbarium plates. Layers use the same umber contour, split leaf planes,
## reflected light and cut highlights as the valley. Shared between the
## inventory, the specimen dial and orthographic plants.
const Catalog=preload("res://src/garden_catalog.gd")
const BROWN="522f2a"
const DARK="234b38"
const LEAF="508e43"
const BRIGHT="aad54d"
const GOLD="ffdc79"

static func _path(d,c,edge:="",w:=3.):
	return '<path d="'+d+'" fill="'+("#"+c if c else "none")+'"'+(' stroke="#%s" stroke-width="%.1f"'%[edge,w] if edge else "")+'/>'

static func _dot(x,y,r,c,edge:="",w:=2.):
	return '<circle cx="%d" cy="%d" r="%.1f" fill="#%s"'%[x,y,r,c]+(' stroke="#%s" stroke-width="%.1f"'%[edge,w] if edge else "")+'/>'

static func _turn(x,y,angle,scale,layer):
	return '<g transform="translate(%d %d) rotate(%d) scale(%.2f)">'%[x,y,angle,scale]+layer+"</g>"

static func _light(c):
	return Color(c).lerp(Color("fff18e"),.47).to_html(false)

static func _shade(c):
	return Color(c).lerp(Color("572e39"),.38).to_html(false)

static func _leaf(c:=LEAF,rib:=BRIGHT):
	return _path("M0 0Q-21 -9 -16 -28L-12 -25Q-15 -37 3 -49Q22 -40 17 -23L12 -25Q19 -9 0 0Z",c,DARK,3.3)+_path("M1 -4Q-13 -23 3 -47Q15 -38 14 -26L9 -30Q17 -14 1 -4Z",_light(c))+_path("M0 0L2 -38M1 -17L10 -26M0 -22L-8 -31","",rib,2.7)

static func _green(kind,c):
	var rib=c if kind in ["leaf","stalk"] else BRIGHT
	var sprig=_leaf(c if kind=="salad" else LEAF,rib)
	var svg=""
	for l in [[55,104,-70,1.04],[69,100,63,1.11],[68,95,25,1.2],[58,91,-31,1.32],[50,106,-41,.86],[72,105,55,.86]]:
		svg+=_turn(l[0],l[1],l[2],l[3],sprig)
	return svg

static func _cluster(kind,c):
	var spike=""
	var hi=_light(c)
	if kind=="herb" or kind=="cluster":
		spike=_path("M0 64Q-6 40 0 -12","",DARK,5)
		for i in 4:
			for side in [-1,1]:
				spike+=_turn(side,41-i*9,45*side,.39,_leaf())
		for point in [[0,0],[-7,-9],[6,-10],[1,-16]]:
			spike+=_dot(point[0],point[1],6,c,BROWN,2)+_dot(point[0]-2,point[1]-2,2,hi)
		return spike
	spike=_path("M0 67L0 -22","",BROWN,7)+_path("M0 66L0 -21","",hi,3)
	for i in 4:
		for side in [-1,1]:
			var x=side*(5+i) if kind=="panicle" else side*4
			var y=18-i*10+(4 if side==1 else 0)
			if kind=="awn":spike+=_turn(x,y,11*side,1,_path("M0 0L0 -24","",BROWN,2))
			spike+=_turn(x,y,(27 if kind=="awn" else 39)*side,1,_path("M0 6Q-9 2 0 -13Q10 2 0 6Z",c,BROWN,2.1)+_path("M0 3Q-4 0 0 -9Z",hi))
	if kind=="foxtail":spike+=_path("M-2 -30Q14 -33 8 -18","",hi,5)
	return spike

static func _grain(kind,c):
	var svg=""
	var spike=_cluster(kind,c)
	for stem in [[29,56,-26,.83],[91,51,27,.89],[49,46,-14,.94],[76,53,11,.99],[63,42,2,1.03]]:
		svg+=_turn(stem[0],stem[1],stem[2],stem[3],spike)
	return svg+_turn(63,106,-50,.97,_leaf())+_turn(56,109,68,1.03,_leaf())

static func _rosette(kind,c):
	var hi=_light(c)
	var svg=_path("M47 96L43 52L77 56L73 102Z",LEAF,DARK)
	if kind in ["spear","reed","stalk"]:
		for i in 5:
			var shoot=_path("M-6 0L-8 -54Q1 -92 8 -54L6 0Z",c,DARK,3)
			for y in [0,-20,-40]:shoot+=_turn(0,y,0,1,_path("M-5 -9L7 -13","",hi,3))
			shoot+=_path("M-4 -4L-5 -48M-3 -54L1 -62","",hi,2)
			svg+=_turn(42+i*11,99,16*(i-2),1.18-absf(i-2)*.16,shoot)
	elif kind=="floret":
		for a in [[42,61],[67,54],[87,58],[61,39],[50,66],[72,67]]:
			svg+=_dot(a[0],a[1],24,_shade(c),DARK,3.4)
			for b in [[-10,1],[-5,-10],[6,-9],[9,4],[1,-2]]:
				svg+=_dot(a[0]+b[0],a[1]+b[1],9,c)+_dot(a[0]+b[0]-3,a[1]+b[1]-4,4,hi)
	elif kind in ["rosette","thorn","globe"]:
		svg+=_dot(64,58,40,c,DARK,4)
		for i in 8:
			svg+=_turn(64,50,45*i,1.04 if kind=="globe" else .8,_leaf(c,hi))
		for i in 5:svg+=_turn(64,51,30+i*72,.53,_leaf(hi,c))
		svg+=_dot(64,51,6,GOLD,DARK)
	else:
		for i in 7:
			svg+=_turn(65,79,(i-3)*29,1.37-absf(i-3)*.115,_leaf(c if kind=="salad" else LEAF,c))
	return svg+_turn(64,103,-50,.93,_leaf())+_turn(62,103,57,1.05,_leaf())

static func _root(kind,c):
	var hi=_light(c)
	var shape=""
	match kind:
		"ginger","tuber","root":
			shape=_path("M-14 -19Q-20 -37 1 -35Q19 -34 16 -13L5 26Q0 36 -7 30L-9 23Z",c,BROWN,3.4)
			shape+=_path("M-13 -18Q-16 -32 -1 -33L-5 26Z",hi)
			shape+=_path("M-12 -8L-1 -6M4 3L11 2M-6 15L0 16","",_shade(c),3)
			if kind=="ginger":shape+=_dot(-13,-7,10,c,BROWN)+_dot(16,6,9,hi,BROWN)
		"lotus":
			shape=_dot(0,0,23,hi,BROWN,4)
			for i in 6:shape+=_turn(0,0,i*60,1,_dot(0,-13,5,_shade(c),c,1))
			shape+=_dot(0,0,5,_shade(c))
		_:
			shape=_path("M0 30Q-32 26 -22 -3Q-6 -16 -5 -29L5 -29Q9 -13 21 -6Q30 16 0 30Z",c,BROWN,3)
			shape+=_path("M-16 15Q-25 -6 0 -20Q-14 5 -8 23Z",hi)
			shape+=_path("M0 28Q14 -3 3 -18M1 27Q-14 12 -4 -9","",_shade(c),2)
	var svg=""
	for i in 3:
		svg+=_turn(38+25*i,62+int(i==1)*19,(i-1)*32,1.,shape)
		svg+=_turn(38+25*i,43+int(i==1)*14,(i-1)*37,.78,_leaf())
	return svg

static func _pod(kind,c):
	var hi=_light(c)
	var inner=""
	if kind=="chili":
		inner=_path("M-6 -30C20 -39 29 24 -13 31Q1 15 -8 -10Q-15 -21 -6 -30Z",c,BROWN,3)
		inner+=_path("M-4 -22Q11 -9 5 13","",hi,5)
	elif kind in ["bean","lash","nut","pod"]:
		inner=_path("M-1 -30Q14 -18 14 0Q9 22 -4 31Q-14 29 -13 19Q-3 0 -10 -15Z",_shade(c),BROWN,3)
		for i in 4:
			var x=[0,3,2,-3][i]
			inner+=_dot(x,-16+12*i,8,c,BROWN,1.8)+_dot(x-3,-19+12*i,2.8,hi)
	else:
		inner=_path("M0 -30C17 -28 8 -14 15 5Q23 32 -2 31Q-26 25 -14 4Q-7 -10 -11 -18Q-10 -30 0 -30Z",c,BROWN,3.4)
		inner+=_path("M-5 -19Q0 -14 -6 15Q-11 20 -12 11Z",hi)
		if kind=="gourd":inner+=_path("M4 -24Q0 -2 5 22","",_shade(c),3)
	inner+=_path("M-12 -19Q-7 -28 0 -33L5 -41L8 -40L6 -29L12 -20L1 -23L-3 -16L-5 -22Z",BRIGHT,DARK,2)
	var svg=_path("M22 66Q38 4 96 32L87 68","",DARK,7)
	for i in [0,2,1]:
		svg+=_turn(36+i*29,60+int(i==1)*13,(1-i)*15,.94+int(i==1)*.15,inner)
	return svg

static func _fruit(kind,c):
	var hi=_light(c)
	var low=_shade(c)
	var f=""
	match kind:
		"pear": f=_path("M0 -29C16 -28 10 -17 23 1Q30 31 -2 30Q-31 29 -22 -3C-9 -18 -18 -27 0 -29Z",c,BROWN,3.6)
		"lemon": f=_path("M-3 -30Q13 -31 21 -9Q28 22 6 26L3 32L-5 30L-7 25Q-31 17 -21 -10Z",c,BROWN,3.6)
		"apple","peach":f=_path("M0 -20C34 -39 37 16 11 27L1 24Q-20 34 -27 1Q-28 -32 0 -20Z",c,BROWN,3.8)
		"banana":f=_path("M-11 -30Q-25 21 22 11L25 17Q-30 50 -21 -27Z",c,BROWN,3.6)+_path("M-17 -19Q-23 12 8 20","",hi,4)
		"strawberry":f=_path("M0 31Q-14 27 -25 1C-39 -36 35 -35 26 -5Q13 24 0 31Z",c,BROWN,3.4)
		"cacao","pineapple","lantern":f=_path("M0 31Q-31 14 -19 -16Q-1 -44 19 -16Q30 12 0 31Z",c,BROWN,3.6)
		_:f=_dot(0,0,26,c,BROWN,3.7)
	if kind!="banana":
		f+=_path("M-10 20Q11 24 17 -6Q22 11 9 20Q1 25 -10 20Z",low)
		f+=_path("M-17 -2Q-18 -13 -8 -15","",hi,6)
		f+=_dot(-16,-8,2.85,"fff2c9")
		match kind:
			"stripe","cacao","lantern":
				f+=_path("M1 -24Q-13 0 -1 23M0 -24Q22 -3 9 20M4 -23Q27 -6 21 10M-6 -21Q-24 0 -9 21","",low,3)
			"peach","plum":f+=_path("M-2 -19Q16 -8 -2 20","",low,2.4)
			"strawberry","rough","orange":
				for p in [[-8,-4],[2,3],[-8,9],[5,13],[10,-6]]:
					f+=_dot(p[0],p[1],2.35,hi)
			"pineapple":f+=_path("M-15 -12L11 15M-18 1L5 22M-5 -20L17 2M-17 5L7 -18M-11 16L17 -9M-3 24L17 4","",low,2.6)
	if kind=="berry":
		f+=_path("M-6 -13L1 -12L7 -17L8 -10L15 -6L8 -1L6 6L0 0L-9 0L-4 -7Z",low)
	elif kind=="pome":
		f+=_path("M-9 -21L-14 -34L-5 -31L0 -38L6 -31L13 -34L8 -21Z",hi,BROWN,2)
	elif kind in ["strawberry","pineapple","orange","lantern"]:
		for i in range(-2,3):f+=_turn(0,-19,i*41,.54 if kind=="pineapple" else .29,_leaf())
	else:
		f+=_path("M-1 -20L5 -34","",BROWN,4)+_turn(1,-26,65,.5,_leaf())
	var svg=""
	if kind in ["berry","cherry"]:
		for a in [[47,44],[78,46],[25,66],[93,69],[53,84],[72,84],[58,61]]:
			svg+=_turn(a[0],a[1],a[0]-68,.64,f)
	elif kind in ["pineapple","stripe","pome"]:
		svg+=_turn(64,66,8,1.39 if kind=="stripe" else 1.18,f)
	else:
		for a in [[37,56,-24,.97],[87,52,18,.97],[60,79,8,1.11]]:
			svg+=_turn(a[0],a[1],a[2],a[3],f)
	return svg

static func _fungi(kind,c):
	var cap=_path("M-8 20Q-3 6 -6 -8L6 -8Q2 7 12 22L1 26Z","fce2a7",BROWN,3)
	if kind=="fan":
		cap+=_path("M0 14Q-47 -4 -20 -15Q-17 -32 6 -22Q35 -28 25 -4Z",c,BROWN,3)
		cap+=_path("M0 13L-20 -7M0 13L-8 -17M0 13L7 -16M0 13L19 -5","",_light(c),2)
	else:
		cap+=_path("M-23 -3Q-20 -26 0 -26Q24 -26 24 -2Q1 12 -23 -3Z",c,BROWN,3)
		cap+=_path("M-16 -9Q-9 -22 7 -20","",_light(c),4)+_dot(11,-9,3,"fff2bf")
	var svg=""
	for a in [[44,57,-21,1.01],[81,54,11,1.26],[31,81,-18,.82],[88,82,34,.81],[56,83,4,1.04]]:
		svg+=_turn(a[0],a[1],a[2],a[3],cap)
	if kind=="enoki":
		for i in 5:svg+=_turn(39+i*12,92,11*(i-2),.48,cap)
	return svg

static func art(id):
	var kind=Catalog.ART[id][0]
	var c=Catalog.ART[id][1]
	var svg=_green(kind,c)
	if id in ["celery","leek","asparagus","bokchoy"]:return svg+_fiddleheads(id,c)
	if id in ["tea","mint","basil","chard","mustard"]:return svg+_herbs(id,c)
	if id in ["loofah","bittermelon","cucumber","okra"]:return svg+_vine(id,c)
	if id in ["cherry","mulberry","raspberry"]:return svg+_berry(id,c)
	if Catalog.GROUP[id]=="豆类" or id=="sesame":return svg+_pulse(id,c)
	match kind:
		"awn","panicle","foxtail","herb","cluster":svg+=_grain(kind,c)
		"salad","rosette","floret","leaf","stalk","spear","globe","reed","thorn":svg+=_rosette(kind,c)
		"bulb","garlic","root","tuber","lotus","ginger":svg+=_root(kind,c)
		"bean","nut","pod","lash","gourd","long","chili":svg+=_pod(kind,c)
		"cap","enoki","fan":svg+=_fungi(kind,c)
		_:svg+=_fruit(kind,c)
	if id in ["truffle","orange","lime","kiwi","fig"]:svg+=_slice(id,c)
	return svg

static func crest(line):
	var base=["317f99","be5a2e","8357a8"][line]
	var mark=[
		"M-10 3Q-4 -9 10 -9Q9 7 -6 6L4 -4Z",
		"M-10 -1L-5 -9L5 -9L10 -1L5 8L-5 8Z",
		"M0 -11L3 -4L11 -3L6 3L7 10L0 6L-7 10L-6 3L-11 -3L-3 -4Z"
	][line]
	var svg=_path("M-9 4L-13 23L0 17L9 23L8 4Z",base,BROWN,2.3)
	for i in 8:svg+=_turn(0,0,i*45,1,_path("M-4 -9L-4 -16L4 -16L4 -9Z",GOLD,BROWN,2.3))
	svg+=_dot(0,0,13.3,base,GOLD,2.4)+_path(mark,"fff4b7")
	return _turn(102,26,9,1.19,svg)

# Special silhouettes, cut faces and veins keep neighboring species
# legible even on a phone when the crop plate is only a few dozen pixels.
static func _fiddleheads(id,c):
	var svg=""
	for i in 5:
		var length=.83 if id=="leek" else .66
		var stem=_path("M-5 8Q0 -31 -9 -59L5 -59L8 8Z","efebaf" if id=="bokchoy" else c,DARK,3)
		if id=="asparagus":
			for n in 4:stem+=_turn(0,-44+n*6,(n%2)*24-12,1,_path("M-7 -14L5 -4L-1 0Z","5b763a",DARK,1.8))
			stem+=_path("M-9 -52Q-10 -68 -4 -74Q8 -69 5 -53L-3 -62Z","705878",DARK,2)
		elif id=="leek":
			stem+=_path("M-6 -37L-13 -80L-3 -62L9 -88L8 -40Z",LEAF,DARK,3)+_path("M2 -51L5 -73","",BRIGHT,1.6)
		else:
			var spread=3 if id=="celery" else 1
			for j in spread:
				stem+=_turn(-2,-41,28*(j-1) if spread>1 else 0,.64 if spread>1 else 1.03,_leaf(LEAF,"fff1b1" if id=="bokchoy" else BRIGHT))
		stem+=_path("M2 -4L-3 -36","","fff3ab",2)
		svg+=_turn(42+i*11,91,(i-2)*14,length+.28-absf(i-2)*.13,stem)
	return svg+_turn(57,105,54,.72,_leaf())+_turn(52,103,-56,.7,_leaf())

static func _herbs(id,c):
	var svg=_path("M65 103Q64 51 58 28","",DARK,5)
	var leaf=_leaf(c,"cbf898")
	match id:
		"tea":
			leaf=_path("M0 0Q-19 -23 0 -51Q25 -23 0 0Z","377744",DARK,3)+_path("M1 -3L0 -49Q21 -22 1 -3Z",c)+_path("M0 0L0 -40M0 -23L7 -32M0 -17L-6 -26","",BRIGHT,2.)
		"basil":
			leaf=_path("M0 0C-24 -3 -24 -38 0 -45C22 -33 26 -3 0 0Z","368753",DARK,3)+_path("M0 -3L1 -43C20 -32 23 -10 0 -3Z",BRIGHT)+_path("M0 0L0 -41","",c,2.)
		"mustard","chard":
			leaf=_leaf("256541",c)+_path("M0 0L0 -33M0 -20L-9 -28M0 -9L11 -21","",c,4.)
	for i in 3:
		for side in [-1,1]:
			svg+=_turn(60+3*i,51+19*i,side*(47+12*i),.88+.115*i,leaf)
	svg+=_turn(60,46,1,.74,leaf)
	if id=="tea":
		for i in 5:svg+=_turn(71,57,72*i,1,_dot(0,-8,6,"fff9d3",BROWN,1.6))
		svg+=_dot(71,57,6,GOLD,BROWN,1.4)
	elif id=="mint":
		for y in [40,34,27,23]:svg+=_dot(77,y,5,"c0a3d8",BROWN,1.7)
	elif id=="basil":
		for i in 4:svg+=_dot(57+6*(i%2),52+6*i,4,"fff0cb",BROWN,1.4)
	return svg

static func _pulse(id,c):
	var hi=_light(c)
	var dark=_shade(c)
	var pod=""
	match id:
		"peanut":
			pod=_path("M1 -31Q17 -26 12 -15Q6 -3 15 11Q19 25 1 31Q-15 30 -16 15Q-4 1 -13 -12Q-20 -29 1 -31Z",c,BROWN,3.4)
			pod+=_path("M-11 -20L9 -12M-7 -9L7 -5M-9 1L10 8M-11 12L12 21M-10 23L1 27M-5 -23L-4 22M4 -23L6 22","",hi,2)
		"sesame":
			pod=_path("M-12 15Q-9 -3 -16 -25Q-7 -34 1 -21L6 -30Q18 -32 14 -14Q9 -3 12 22L0 28Z",c,BROWN,3)+_path("M1 -20L0 24","",dark,3)
			for j in 6:pod+=_dot(-5+10*(j%2),-13+j*6,3,"fff5d0")
		"lentil","chickpea":
			var seed=_path("M-12 -3Q-10 -15 0 -10L12 -15L9 -6Q16 5 5 10Q-10 13 -12 -3Z",c,BROWN,2.8) if id=="chickpea" else _dot(0,0,11,c,BROWN,2.5)
			seed+=_path("M-6 1Q-5 -7 3 -5","",hi,3)
			pod+=_path("M-12 18Q-3 1 -17 -9Q-5 -30 16 -25Q6 -15 17 3Q8 22 -12 18Z",BRIGHT,DARK,3.)
			pod+=_turn(-5,-6,-25,1,seed)+_turn(3,10,27,1,seed)
		"kidneybean","lima","broadbean":
			var bean=_path("M-9 -8C-24 12 5 20 12 4Q17 -8 6 -13L1 -7Q-1 -3 -9 -8Z",c,BROWN,2.8)
			bean+=_path("M-10 -1Q-12 6 -4 8","",hi,3)+_path("M-4 -2L3 -4","","fff9ac",2)
			pod=_turn(-2,-10,-24,1,bean)+_turn(1,13,22,1,bean)
		"cowpea","snowpea":
			pod=_path("M0 -32Q29 -14 -2 27L-10 31Q1 3 -5 -15Z" if id=="cowpea" else "M0 -31Q29 -10 1 27L-12 30Q-24 6 0 -31Z",c,DARK,3)
			for j in 4:pod+=_dot([3,5,3,-2][j],-13+j*10,4. if id=="cowpea" else 6.8,hi,DARK,1.5)
		_:
			return _pod("pod",c)
	var svg=_path("M24 49Q52 -3 100 47","",DARK,6)
	for a in [[36,50,18,.93],[87,48,-22,1.04],[60,78,18,1.06]]:
		svg+=_turn(a[0],a[1],a[2],a[3],pod)
	return svg

static func _vine(id,c):
	var hi=_light(c)
	var body=_path("M-8 -29C-14 -10 -18 17 -3 32L5 31Q21 -10 8 -29Z",c,DARK,3.4)
	if id=="okra":
		body=_path("M-10 -26L-9 -8L0 39L9 -7L11 -26Z",c,DARK,3.4)+_path("M-9 -26L0 -32L10 -26L12 -18L-10 -18Z",hi,DARK,2.5)
	if id=="bittermelon":
		for k in 4:
			for x in [-9,-2,7]:
				body+=_dot(x,-15+k*11+int(x>1)*4,4.8,hi if x<0 else c,"447337",1.5)
	else:
		body+=_path("M-3 -20L-2 22","",hi,3.)
		if id=="loofah":body+=_path("M5 -23Q11 3 4 24M-8 -24Q-15 -2 -7 16","",DARK,1.9)
		if id=="cucumber":
			for j in 6:body+=_dot(-6+12*(j%2),-18+7*j,1.8,"fff3ab")
	var svg=_path("M23 45C16 14 60 25 65 43C75 6 97 20 101 49","",DARK,6)
	for i in [0,2,1]:
		svg+=_turn(33+i*30,56+int(i==1)*15,(i-1)*9,.82+int(i==1)*.34,body)
	return svg

static func _slice(id,c):
	var disc=_dot(0,0,22,c,BROWN,3.2)
	if id in ["orange","lime"]:
		disc+=_dot(0,0,18,_light(c),"fff8d2",3.)
		for j in 8:disc+=_turn(0,0,j*45,1,_path("M0 0L0 -17","","fff8d2",1.9))
	elif id=="kiwi":
		disc+=_dot(0,0,19,"a8ce56")+_dot(0,0,8,"fff8b6")
		for j in 10:disc+=_turn(0,0,j*36,1,_dot(0,-12,1.8,BROWN))
	elif id=="fig":
		disc+=_dot(0,0,17,"cf5a60","ffdda2",4)
		for j in 12:disc+=_turn(0,0,j*30,1,_dot(0,-11,1.7,"ffca82"))
	elif id=="truffle":
		disc+=_path("M-16 10L-6 1L-8 -9L-1 -18M-6 1L5 5L16 0M9 5L13 13M-8 -8L2 -6L11 -14","","dbb894",1.8)
	return _turn(85,88,-8,1.07,disc)

static func _berry(id,c):
	var branch=_path("M23 75Q46 -10 98 56","",DARK,6)
	var fruit=""
	if id=="cherry":
		fruit=_dot(0,0,19,c,BROWN,3.4)+_path("M-12 -5Q-9 -13 -4 -12","",_light(c),4.)
		branch+=_path("M48 72L72 25L82 76","",BROWN,4)
		branch+=_turn(72,25,-67,.78,_leaf())+_turn(70,25,94,.81,_leaf())
		branch+=_turn(50,78,-4,1.24,fruit)+_turn(84,76,16,1.06,fruit)
	else:
		for i in 4:
			for j in 3:
				var x=(j-1)*(10-i*.72)
				var y=i*9+j%2*3
				fruit+=_dot(x,y,7.6,c,BROWN,1.65)+_dot(x-1,y-2,2.,_light(c))
		fruit+=_turn(0,-4,-75,.43,_leaf())+_turn(0,-4,75,.51,_leaf())
		for p in [[37,44,25],[89,38,-13],[61,70,-4]]:
			branch+=_turn(p[0],p[1],p[2],1.13,fruit)
	return branch

static func cultivar(svg,id,line):
	# Cool jade young leaves, honey-colored margins or amethyst seams.
	# Keep contour ink unchanged for legibility over dark soil.
	var tint=[Color("72ddd8"),Color("ffd65a"),Color("bf8cdd")][line]
	var strength=.21+.07*(Catalog.ALL.find(id)%5)
	var remap={}
	var parts=svg.split("#")
	for i in range(1,parts.size()):
		var code=parts[i].left(6)
		if not remap.has(code):
			var col=Color(code)
			if col.v>.45:
				var hue=col.lerp(tint,strength*(.75 if col.v>.9 else 1.))
				remap[code]=hue.to_html(false)
			else:remap[code]=code
		parts[i]=remap[code]+parts[i].substr(6)
	var flourish=""
	match line:
		0:
			flourish=_path("M12 33Q18 16 31 14M18 37L25 29","","f5f4ca",3.)
		1:
			for p in [[15,37],[26,26],[29,43]]:
				flourish+=_dot(p[0],p[1],4.5,GOLD,"875a29",1.6)
		2:
			var star=_path("M0 -10L3 -3L10 0L3 3L0 10L-3 3L-10 0L-3 -3Z","fff5b5","92456e",2.)
			flourish+=_turn(22,25,-8,1.,star)+_turn(31,42,14,.7,star)
	return "#".join(parts)+flourish+crest(line)
