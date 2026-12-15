extends "res://src/atelier.gd"
## The currently grazing herd and invited visitor appear in the valley.
## Each model is assembled only when the selection changes. Three moving
## groups share the valley's cel-shaded material and its contact shadow.
const Life=preload("res://src/fauna_core.gd")
const Ink=preload("res://src/fauna_ink.gd")
const W=preload("res://src/world.gd")
const FIELD=[
	[Vector2i(-4,6),Vector2i(-3,9),Vector2i(-2,7),Vector2i(-7,8),Vector2i(-2,5)],
	[Vector2i(3,7),Vector2i(5,8),Vector2i(2,6),Vector2i(4,9),Vector2i(1,7)]
]
const FLIGHT=["bee","butterfly","firefly"]
const INK="392632"
const GOLD="ffbd4b"
const MILK="fff2ca"
var _active=[-1,-1]
var _models=[null,null]
var _sites=[null,null]
var _time=0.
var _next=0.

func update(v,dt):
	if not v.home.visible:return
	if not v.s.has("fauna") and _active[0]==-1 and _active[1]==-1:return
	var still="settings" in v.game and v.game.settings.get("reduced",false)
	if not still:_time+=dt
	_next-=dt
	var d=Life.state(v.s)
	for slot in 2:
		var i=int(d.graze if slot==0 else d.trail)
		var changed=_active[slot]!=i
		if changed:
			if is_instance_valid(_models[slot]):_models[slot].queue_free()
			_models[slot]=null
			_active[slot]=i
			if i!=-1:
				var shade=v.shadow_nodes.get("hero")
				_models[slot]=create(i,v.palette.figure,shade.mesh if shade else null)
				v.home.add_child(_models[slot])
		if i==-1:continue
		var model=_models[slot]
		if changed or _next<=0.:
			_sites[slot]=_spot(v.s,slot)
		model.visible=_sites[slot]!=null and not v.title
		if not model.visible:continue
		_walk(model,Life.BEASTS[i][1],_sites[slot],_time+slot*3.1)
	if _next<=0.:_next=.75

func _spot(s,slot):
	for p in FIELD[slot]:
		var key=W.key(p.x,p.y)
		if s.plots.has(key) or s.props.has(key) or s.machines.has(key) or W.feature(s,p.x,p.y)!="":continue
		if W.water(s,p.x,p.y):continue
		return Vector3(p.x,W.elev(s,p.x,p.y),p.y)
	return null

func _walk(actor,kind,origin,t):
	var air=kind in FLIGHT
	var a=.55*t+.57*sin(.74*t)
	var step=sin(a*8.)
	var lift=.84+.17*sin(t*3.7) if air else abs(step)*.022
	if kind in ["hare","bunny","frog","jerboa"]:lift*=4.1
	actor.position=origin+Vector3(.38*sin(a),.018,.34*cos(a))
	actor.rotation.y=a+1.58
	actor.get_child(0).position.y=lift
	var skull=actor.get_child(1)
	skull.position.y=skull.get_meta("rest")+lift
	skull.rotation.x=.085*sin(t*2.)+.31*pow(maxf(0.,sin(t*.88)),4.)
	skull.rotation.y=.28*cos(.92*t)
	var legs=actor.get_child(2)
	legs.position.y=legs.get_meta("rest")+lift
	legs.rotation.x=.24*step if not air else .22*sin(t*12.)
	legs.scale.x=1.+.24*sin(t*11.) if air else 1.

func _part(actor):
	var part=MeshInstance3D.new()
	part.position=pivot
	part.set_meta("rest",pivot.y)
	part.mesh=_finish()[1]
	actor.add_child(part)

func create(i,paint,contact):
	var actor=Node3D.new()
	var b=Life.BEASTS[i]
	var kind=b[1]
	var c=b[2]
	var d=b[3]
	var bird=kind in Ink.BIRDS
	var air=kind in FLIGHT
	var crawler=kind in ["snail","silk","frog","pangolin"]
	var height=.39 if crawler else .62
	var head_y=height+(.50 if kind in Ink.TALL else .26)
	if kind=="giraffe":head_y+=.28
	if kind in ["crane","egret","swan","goose","ostrich"]:head_y+=.31
	if kind=="owl":head_y+=.14
	if kind in ["capy","beaver","otter"]:head_y-=.10
	var head_z=.38 if bird or crawler else .49
	var amount=.76 if kind in Ink.SMALL or air or crawler or bird else 1.
	if kind in ["elephant","giraffe"]:amount=1.18
	if kind in ["quail","king","dove"]:amount=.63
	if kind in ["ostrich","crane"]:amount=1.04
	actor.scale=Vector3.ONE*amount
	material=paint
	pivot=Vector3.ZERO
	# Body, bib, saddle and tail form one fixed mesh.
	var radius=.355 if kind in ["wolf","fox","deer","giraffe","goat","ibex","bharal","cheetah","hare","leopard","crane","egret"] else .405
	if kind in ["elephant","capy","pig","boar","bear"]:radius=.46
	oval(0,height,0,radius,.358,.55,c,14)
	oval(0,height-.14,.07,.361,.265,.436,MILK,10)
	if kind in Ink.TALL or bird:
		var slim=kind in ["crane","egret","ostrich","goose","swan","giraffe"]
		oval(0,(height+head_y)*.5,.35,.152 if slim else .233,(head_y-height)*.5+.20,.166 if slim else .205,c,10)
		if kind=="giraffe":
			for side in [-1,1]:
				for j in 3:oval(.145*side,.813+j*.21,.338+(j%2)*.058,.035,.074,.065,d,8)
	if kind in ["cow","deer","cheetah","leopard","giraffe","guinea"]:
		for side in [-1,1]:
			for j in 3:
				oval(side*(.33 if j!=1 else .387),height+.073+j%2*.013,-.234+j*.217,.052,.13 if kind=="cow" else .062,.10 if kind=="cow" else .061,d,7)
	if kind=="yak":
		for side in [-1,1]:
			for j in 4:
				oval(.306*side,height-.106,.216-.172*j,.142,.356,.095,c,8,.062*side,TUFT)
	if kind in ["pony","donkey","mule","zebra"]:
		for j in 6:
			oval(0,height+.253+j*.055,.003+j*.057,.109,.147,.074,d,8,.13,TUFT)
	if kind=="camel":
		for side in [-1,1]:oval(0,height+.30,side*.20,.17,.192,.205,d,9)
	if kind in ["wool","alpaca","bunny","hedgehog"]:
		for j in 10:
			var a=TAU*j/10.
			oval(.31*sin(a),height+.074,.419*cos(a),.159,.226,.17,c,8,a, TUFT if kind=="hedgehog" else OVAL)
	if kind in ["pony","donkey","mule","camel"]:
		oval(0,height+.29,0,.414,.114,.298,"a44537",11)
		oval(0,height+.37,0,.32,.106,.227,"78402e",11)
		for side in [-1,1]:oval(side*.404,height+.20,0,.032,.064,.061,GOLD,7)
	if kind in ["zebra","chipmunk","bee","cat","pangolin","silk","badger"]:
		for j in 3:
			var ratio=1. if j==1 else .92
			oval(0,height+.026,-.237+j*.21,.41*ratio,.358*ratio,.077,d,10)
	if kind=="snail":
		oval(0,height+.291,-.08,.38,.38,.386,c,12)
		for side in [-1,1]:
			oval(side*.27,height+.291,-.08,.15,.272,.272,d,11)
			oval(side*.36,height+.291,-.08,.09,.149,.149,c,10)
	if kind=="frog":
		for side in [-1,1]:
			oval(.39*side,.225,-.036,.188,.301,.271,c,10,-.76*side)
			oval(.44*side,.078,-.017,.222,.058,.211,d,10)
	if kind in ["beaver","otter","jerboa","monkey"]:
		if kind=="beaver":
			oval(-.014,height-.17,-.596,.232,.083,.346,d,10)
		else:
			for j in 5:
				oval(-.046*j,height+.037*j*j-.106,-.452-.069*j,.074,.124,.121,d if j==4 else c,8,.29)
	elif kind in Ink.DOGS or kind in Ink.SQUIRRELS or kind in Ink.CATS:
		oval(0,height+.18,-.492,.155,.37,.173,c,9,.42,TUFT)
		oval(-.132,height+.441,-.492,.133,.146,.15,d,9)
		if kind in Ink.SQUIRRELS:
			for j in 3:
				oval(-.027-j*.069,height+.176+j*.118,-.493,.185,.056,.19,d,8,.42)
	elif bird:
		for side in [-1,1]:
			oval(side*.345,height+.04,-.07,.154,.204,.351,d,9)
			oval(side*.16,height+.12,-.441,.122,.102,.284,d,9)
			if kind in ["guinea","quail","owl","eagle","dove","king"]:
				for j in 3:oval(.488*side,height+.044,-.212+.113*j,.023,.049,.049,MILK if kind!="dove" else c,7)
		if kind in ["turkey","pheasant","rooster"]:
			var nr=9 if kind=="turkey" else 5
			for j in nr:
				var theta=(j-(nr-1)*.5)*(.316 if nr==9 else .237)
				var x=.347*sin(theta)
				var y=height+.365*cos(theta)
				oval(x,y,-.453,.119,.372,.071,d if j%2 else c,9,-theta,TUFT)
				oval(.551*sin(theta),height+.55*cos(theta),-.401,.093,.108,.055,GOLD,8,-theta)
		elif kind in ["dove","king"]:
			oval(0,height-.03,-.638,.116,.094,.31,d,8)
		if kind=="duck":oval(0,height+.19,.22,.353,.091,.29,MILK,12)
	elif kind=="firefly":
		oval(0,height,-.401,.295,.28,.31,d,10)
	else:
		oval(0,height+.03,-.481,.131,.133,.147,d,8)
	if i<24:
		oval(0,head_y-.19,head_z-.06,.334,.081,.266,"d6513d",11)
		oval(0,head_y-.264,head_z+.181,.077,.082,.067,GOLD,8)
	_part(actor)
	pivot=Vector3(0,head_y,head_z)
	if kind=="lion":oval(0,head_y,head_z-.078,.483,.497,.315,d,12)
	var coat=d if kind in ["wool","snail"] else c
	var broad=kind in ["owl","elephant","tfox","panda","frog"]
	var head_width=.405 if broad else .321 if bird else .353
	oval(0,head_y,head_z,head_width,.308,.295,coat,15)
	if kind in ["pony","donkey","mule","zebra","alpaca","yak","wool"]:
		for j in 4:
			oval((j-1.5)*.099,head_y+.236,head_z+.108,.102,.112,.098,d if kind in ["pony","mule","zebra"] else c,8,.26)
	if kind=="goat":oval(-.013,head_y-.246,head_z+.18,.091,.161,.065,d,8,.31,TUFT)
	if kind=="crane":oval(0,head_y+.247,head_z-.02,.206,.094,.199,"d54538",12)
	if kind in ["dove","swan","egret","king"]:
		oval(0,head_y-.131,head_z+.179,.209,.112,.128,MILK if kind!="king" else d,11)
	if kind in ["swan","king"]:oval(0,head_y+.032,head_z+.213,.261,.085,.084,INK,10)
	for side in [-1,1]:
		if kind in Ink.HORN or kind in ["deer","giraffe"]:
			oval(side*.212,head_y+.28,head_z-.02,.066,.183,.063,MILK if kind in Ink.HORN else d,8,-.43*side,TUFT)
			if kind=="deer":
				oval(side*.293,head_y+.374,head_z,.036,.085,.039,d,7,.33*side)
				oval(side*.301,head_y+.457,head_z-.02,.036,.139,.037,d,7,.1*side)
			if kind in ["ibex","bharal","buffalo"]:
				for j in 5:
					var a=-.45+j*.61
					var r=.14 if kind=="buffalo" else .102
					oval(side*(.289+r*sin(a)),head_y+.281+r*cos(a),head_z-.041,.063,.072,.072,d if j%2 else MILK,7)
		if kind=="fennec":
			oval(side*.251,head_y+.318,head_z-.024,.187,.314,.092,c,10,-.44*side,TUFT)
			oval(side*.263,head_y+.336,head_z+.054,.121,.193,.044,d,10,-.44*side)
		elif kind in ["bunny","hare","jerboa","donkey","mule"]:
			oval(side*.156,head_y+.39,head_z-.052,.115,.261,.088,c,9,-.23*side)
			oval(side*.158,head_y+.388,head_z+.027,.062,.195,.032,d,8,-.23*side)
		elif kind=="elephant":
			oval(side*.391,head_y+.071,head_z-.022,.213,.28,.113,c,9)
		elif kind in Ink.CATS or kind in Ink.DOGS or kind in ["pig","boar","raccoon","redpanda"]:
			oval(side*.238,head_y+.197,head_z-.049,.122,.215,.109,d,8,-.34*side,TUFT)
		elif bird:
			if kind in ["rooster","turkey","pheasant"]:oval(side*.057,head_y+.28,head_z,.079,.112,.09,"d54538",7)
		elif air or kind=="snail":
			oval(side*.139,head_y+.291,head_z+.02,.026,.166,.022,INK,7,-side*.3)
			oval(side*.184,head_y+.44,head_z+.02,.055,.055,.052,GOLD,7)
		elif kind!="frog":
			oval(side*.308,head_y+.14,head_z-.042,.135,.104,.081,d,8,-side*.47)
		if kind in ["boar","elephant"]:
			oval(side*.157,head_y-.192,head_z+.228,.054,.156,.06,MILK,8,-.42*side,TUFT)
		if kind=="owl":
			oval(side*.167,head_y+.038,head_z+.163,.182,.188,.106,d,11)
			oval(side*.164,head_y+.041,head_z+.19,.151,.161,.102,MILK,10)
		if kind=="frog":
			oval(side*.178,head_y+.192,head_z+.127,.159,.142,.128,c,10)
		if kind in ["redpanda","collie","fox","wolf","squirrel","tfox"]:
			oval(side*.193,head_y-.087,head_z+.153,.143,.127,.102,d,9)
		if kind in ["panda","raccoon","badger","redpanda","collie"]:
			oval(side*.173,head_y+.052,head_z+.188,.116,.135,.071,d,9,-side*.49)
		var ey=head_y+(.208 if kind=="frog" else .032)
		var ez=head_z+(.284 if kind=="owl" else .254)
		oval(side*.153,ey,ez,.088 if kind in ["owl","frog"] else .052,.09 if kind in ["owl","frog"] else .074,.046,INK)
		oval(side*.14,ey+.029,ez+.038,.016,.023,.017,MILK,7)
		oval(side*.227,head_y-.037,head_z+.217,.049,.028,.02,"e89575",7)
	if bird:
		var bill=d if kind in ["swan","king"] else GOLD
		var width=.161 if kind in ["swan","duck","goose"] else .103
		oval(0,head_y-.051,head_z+.319,width,.070,.283 if kind in ["egret","crane","king"] else .126,bill,8)
		if kind in ["rooster","turkey"]:oval(0,head_y-.186,head_z+.249,.065,.094,.063,"d54538",8)
	elif kind=="frog":
		oval(0,head_y-.058,head_z+.246,.215,.064,.058,d,9)
	elif kind=="beaver":
		for side in [-1,1]:oval(side*.051,head_y-.144,head_z+.251,.054,.096,.048,MILK,8,0.,ROUND)
		oval(0,head_y-.045,head_z+.292,.083,.054,.061,INK)
	elif kind=="elephant":
		oval(0,head_y-.191,head_z+.256,.081,.298,.098,c,9)
	else:
		var snout=kind in ["pig","cow","boar","buffalo","donkey","mule"]
		oval(0,head_y-.094,head_z+.228,.168,.107,.146,"ed9878" if snout else MILK,10)
		if snout:
			for side in [-1,1]:oval(side*.066,head_y-.091,head_z+.364,.022,.028,.018,INK,7)
		else:oval(0,head_y-.053,head_z+.351,.057,.037,.029,INK,7)
	_part(actor)
	pivot=Vector3(0,height-.10,0)
	for side in [-1,1]:
		if air:
			var tone=d if kind=="butterfly" else "ade7e6"
			oval(side*.38,height+.22,0,.34,.069,.22,tone,10,.44*side)
			oval(side*.57,height+.306,0,.087,.045,.128,GOLD,9,.44*side)
			continue
		if not crawler:
			for j in (1 if bird else 2):
				var z=.025 if bird else -.251+j*.505
				oval(side*.202,.26,z,.05 if bird else .104,.218,.054 if bird else .114,GOLD if bird else c,8,0.,ROUND)
				oval(side*.202,.082,z+.023,.11,.081,.151,GOLD if bird else d,8,0.,ROUND)
		else:oval(side*.242,.113,.14,.157,.114,.329,d,9)
	_part(actor)
	if contact:
		var shadow=MeshInstance3D.new()
		actor.add_child(shadow)
		shadow.position.y=.007
		shadow.rotation.y=PI*.5
		shadow.mesh=contact
		shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return actor
