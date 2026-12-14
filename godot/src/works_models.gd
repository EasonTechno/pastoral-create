extends Node3D
## Separate, streamed 3D layer for the skyworks. Every part type shares
## meshes with its copies. Only rotors, carried goods and rigid frames move.
const W=preload("res://src/works_core.gd")
const G=preload("res://src/world.gd")
const JADE="168078"
const SKY="6ed7c0"
const NAVY="193b48"
const HIDE="86402c"
const RED="cf4b32"
const SUN="ffbc42"
const CREAM="fff1c1"
const IRON="536977"
var app
var cache={}
var visible_parts={}
var frames={}
var joints={}
var clock=0.
var revision=-1
var planet=-1
var _map={}
var _notes={}

func reset():
	for v in visible_parts.values():v.node.queue_free()
	visible_parts.clear()
	frames.clear()
	joints.clear()
	_notes.clear()
	revision=-1
	planet=-1
	_map={}

func block(list,x,y,z,w,h,d,tone,yaw=0.,pitch=0.):
	var basis=Basis.from_euler(Vector3(pitch,yaw,0))*Basis.from_scale(Vector3(w,h,d))
	list.append([Transform3D(basis,Vector3(x,y,z)),Color(tone)])

func cog(list,r,tint,teeth=10):
	for i in teeth:
		var a=TAU*i/teeth
		block(list,sin(a)*r*.79,0,cos(a)*r*.79,r*.39,.105,r*.43,tint,a)
		if i%2==0:block(list,sin(a)*r*.4,-.02,cos(a)*r*.4,.055,.078,r*.6,HIDE,a)
		block(list,sin(a)*r*.66,-.01,cos(a)*r*.66,r*.57,.11,r*.12,CREAM,a)
	block(list,0,.02,0,.18,.17,.18,HIDE,PI*.25)
	block(list,0,.107,0,.105,.029,.105,SUN)

func _mesh(id:String):
	if cache.has(id):return cache[id]
	var hull=[]
	var spin=[]
	var center=Vector3(0,.52,0)
	var tools=W.TOOLS.has(id)
	var rail=id in W.CONVEYORS
	var shaft=id in W.LINK or id=="junction"
	var color=RED if id in ["oven","kiln","steam","chef","water"] else JADE
	var tint=W.Atlas.TINT[W.CHAPTER[id]-5] if id in W.CHAPTER else color
	if not tools and id!="rover":
		for sign_ in [-1,1]:
			block(hull,0,.10,.23*sign_,.14 if shaft else .58,.19,.12,HIDE)
			block(hull,0,.03,.23*sign_,.21 if shaft else .67,.055,.165,IRON)
		block(hull,0,.213,0,.41 if shaft else .778,.1,.47 if shaft else .71,NAVY)
		block(hull,0,.288,0,.4 if shaft else .72,.082,.39 if shaft else .68,SUN)
		for d in W.ports({"id":id,"d":0}):
			var a=-d*PI*.5
			block(hull,cos(a)*.35,.33,-sin(a)*.35,.35,.108,.11,IRON,a)
			block(hull,cos(a)*.43,.33,-sin(a)*.43,.082,.174,.174,SUN,a)
	if id.begins_with("forge_"):
		center=_foundry(hull,spin,id,tint)
	elif id in W.Atlas.SOURCES:
		center=_motor(hull,spin,id,tint)
	elif id in ["wind","water"]:
		block(hull,0,.55,0,.45,.5,.44,color)
		block(hull,0,.75,0,.56,.08,.54,CREAM)
		block(hull,0,.92,0,.35,.34,.36,RED)
		block(hull,0,1.1,0,.41,.09,.42,SUN)
		center=Vector3(0,1.04,.25)
		for i in (8 if id=="water" else 4):
			var a=i*TAU/(8 if id=="water" else 4)
			var blade=[]
			block(blade,.255,0,0,.49,.049,.059,HIDE)
			if id=="water":block(blade,.44,0,0,.104,.21,.298,SUN)
			else:
				block(blade,.31,.072,0,.368,.164,.038,CREAM)
				block(blade,.431,.072,.016,.051,.164,.045,RED)
				block(blade,.267,.146,0,.28,.024,.042,SUN)
			for t in blade:spin.append([Transform3D(Basis(Vector3.BACK,a),Vector3.ZERO)*t[0],t[1]])
		block(spin,0,0,.075,.167,.167,.15,SUN,0.,.08)
		block(spin,0,0,.164,.11,.11,.044,RED,0.,.08)
		block(spin,0,0,.191,.066,.066,.042,CREAM,0.,.08)
		for i in 4:
			var angle=TAU*i/4
			block(hull,.147*sin(angle),1.16,.147*cos(angle),.062,.103,.059,HIDE,angle)
	elif id=="rover":
		for z in [-.344,.344]:
			block(hull,0,.153,z,.94,.23,.19,NAVY)
			for i in 4:
				block(hull,-.334+i*.222,.147,z*1.255,.165,.154,.043,SUN)
				block(hull,-.334+i*.222,.147,z*1.28,.082,.09,.053,IRON)
		block(hull,0,.347,0,.88,.166,.69,RED)
		block(hull,-.067,.57,0,.515,.338,.485,JADE)
		block(hull,.203,.614,0,.065,.18,.387,SKY)
		block(hull,-.078,.756,0,.625,.08,.583,CREAM)
		block(hull,.298,.468,0,.221,.139,.46,SUN)
		for z in [-.12,.12]:block(hull,.42,.465,z,.04,.094,.096,CREAM)
		block(hull,-.32,.775,-.25,.077,.422,.076,IRON)
		block(hull,-.32,1.,-.25,.178,.091,.18,SUN)
	elif tools:
		for i in 2:block(hull,0,.56,0,.997,.104,.12,HIDE,i*PI*.5)
		block(hull,0,.604,0,.27,.14,.27,SUN,PI*.25)
		if id=="arm":
			center.y=.72
			_gearwheel(spin,.199,8,SUN)
			block(spin,.164,.121,0,.282,.061,.069,RED)
		if id!="arm":
			block(hull,0,.43,0,.62,.18,.63,JADE if id!="reaper" else RED)
			block(hull,0,.312,0,.57,.083,.566,SUN)
		if id in ["reaper","arch","picker"]:
			for i in 6:block(hull,.382,.3,i*.116-.283,.238,.049,.065,CREAM)
			if id=="arch":
				block(hull,.237,.349,0,.16,.104,2.47,HIDE)
				for s in [-1,1]:
					for i in 6:block(hull,.364,.31,s*(.43+i*.163),.26,.063,.102,CREAM)
			if id=="picker":block(hull,.23,.72,0,.22,.19,.22,RED,PI*.25)
		elif id in ["pump","rainbar"]:
			block(hull,0,.816,0,.122,.32,.122,SKY)
			center.y=1.
			if id=="rainbar":
				block(hull,0,.861,0,.09,.095,2.18,SUN)
				for d in [-1,1]:
					block(hull,0,.8,1.05*d,.153,.163,.147,SKY)
					block(hull,0,.716,1.05*d,.21,.071,.21,NAVY)
			block(spin,0,0,0,.89,.085,.085,CREAM)
			for side in [-1,1]:block(spin,side*.413,-.092,0,.079,.136,.079,"65e5ff")
		elif id in ["fork","palm","selectfork","selectpalm","shuttle"]:
			if id not in ["fork","palm"]:
				block(hull,0,.731,0,.331,.197,.197,SKY if id=="shuttle" else RED if id=="selectpalm" else JADE)
				block(hull,0,.791,0,.331,.056,.211,CREAM)
			for side in [-1,1]:
				block(hull,.204,.23,side*.237,.432,.139,.074,CREAM if id in ["fork","selectfork"] else RED)
				block(hull,.45,.284,side*.237,.06,.166,.082,SUN)
		elif id in ["sower","twins","nurse"]:
			if id=="twins":
				block(hull,0,.43,.7,.147,.125,1.08,SUN)
				block(hull,0,.47,1.,.43,.3,.41,JADE)
				block(hull,0,.62,1.,.51,.064,.49,CREAM)
			if id=="nurse":
				_octagon(hull,0,.78,0,.151,.24,SKY)
				_octagon(hull,0,.9,0,.168,.063,SUN)
			for i in 4:block(hull,.25,.366,i*.14-.2,.236,.179,.076,CREAM)
	elif rail:
		for sign_ in [-1,1]:block(hull,0,.415,.315*sign_,1.,.17,.081,RED if id=="sort" else JADE)
		for i in 5:block(hull,i*.197-.39,.41,0,.16,.147,.54,IRON if i%2 else NAVY)
		for side in [-1,1]:block(hull,.116,.492,side*.084,.27,.038,.063,SUN,side*.697)
		if id in W.BRANCH or id in W.Atlas.SORTERS:block(hull,-.22,.509,0,.067,.128,.46,SKY if id=="sort" else RED,.36)
		if id in W.Atlas.ROUTERS or id in W.Atlas.SORTERS:
			for side in [-1,1]:
				block(hull,-.17,.593,side*.313,.094,.391,.097,tint)
				block(hull,-.17,.77,side*.313,.149,.079,.148,SUN)
			if id in W.Atlas.SORTERS:
				block(hull,-.17,.808,0,.154,.084,.708,CREAM)
				block(hull,-.17,.901,0,.119,.16,.162,SKY,PI*.25)
			if id in ["chute","bridge"]:
				for side in [-1,1]:
					block(hull,.17,.645,side*.315,.72,.08,.082,SUN)
					for i in (2 if id=="bridge" else 3):
						block(hull,.04+i*.146,.683,side*.315,.058,.069,.1,CREAM)
	elif id in W.Atlas.TEETH:
		center.y=.519
		_gearwheel(spin,.298+.0048*W.TEETH[id],W.TEETH[id],tint)
		block(hull,0,.369,0,.362,.125,.35,JADE)
	elif id in W.Atlas.TRAVEL:
		center.y=.573
		_octagon(hull,0,.408,0,.296,.16,tint)
		_gearwheel(spin,.33,12,SUN)
		block(spin,.203,.148,0,.452,.062,.108,RED)
		block(spin,.354,.185,0,.094,.124,.103,CREAM)
		for j in (2 if id in ["weave","spiral","square"] else 1):
			block(hull,0,.459,0,.949,.111,.091,IRON,PI*.5*j+(.785 if id=="diagonal" else 0.))
	elif id in W.Atlas.CAMS:
		center.y=.561
		var cam=W.Atlas.CAMS[id]
		_octagon(hull,0,.412,0,.243,.171,JADE)
		for n in cam[2]:
			var ang=TAU*n/cam[2]
			block(spin,.213*sin(ang),0,.213*cos(ang),.131,.127,.195,SUN if n<cam[1] else HIDE,ang)
		block(spin,0,.04,0,.257,.19,.237,IRON)
		block(spin,0,.154,0,.162,.083,.153,CREAM,PI*.25)
	elif id in W.Atlas.TIMERS:
		center.y=.684
		_octagon(hull,0,.476,0,.258,.285,tint)
		_octagon(hull,0,.632,0,.289,.076,SUN)
		block(hull,0,.673,0,.357,.044,.357,CREAM,PI*.25)
		for n in 8:
			var angle=n*PI*.25
			block(hull,.21*sin(angle),.695,.21*cos(angle),.038,.03,.057,HIDE,angle)
		block(spin,.086,.042,0,.23,.045,.059,RED)
		block(spin,0,.056,.062,.05,.04,.165,JADE)
		block(spin,0,.087,0,.09,.059,.09,SUN,PI*.25)
	elif id in W.Atlas.LOGIC:
		block(hull,0,.434,0,.419,.277,.442,JADE)
		block(hull,0,.572,0,.471,.069,.488,CREAM)
		for front in [-1,1]:
			block(hull,0,.638,front*.155,.116,.137,.122,tint)
			block(hull,0,.748,front*.155,.139,.123,.133,SKY if front==1 else SUN,PI*.25)
		center.y=.642
		block(spin,0,0,0,.349,.06,.064,RED)
	elif id in W.Atlas.RATIOS:
		center.y=.541
		block(hull,0,.439,0,.542,.194,.369,tint)
		var ratio=W.Atlas.RATIOS[id]
		var r=.192+.024*absf(ratio)
		_gearwheel(spin,r,8 if ratio<1. else 12,SUN if ratio>0 else RED)
		block(spin,0,.117,0,.227,.103,.227,CREAM,PI*.25)
	elif id in ["small","large","bearing","slide","traction","reverse","speed","brake","spring","junction"]:
		center.y=.492
		cog(spin,.281 if id in ["small","speed","reverse","brake"] else .431,RED if id in ["small","bearing","slide"] else SUN,8 if id=="small" else 12)
		block(hull,0,.369,0,.362,.125,.35,JADE)
		if id=="slide":block(hull,0,.424,0,1.02,.082,.126,IRON)
	elif shaft:
		block(hull,0,.429,0,.327,.164,.36,JADE)
		if id=="sensor":
			block(hull,0,.602,0,.294,.196,.31,SKY,PI*.25)
			block(hull,0,.665,.151,.15,.131,.083,NAVY)
		elif id=="drum":
			for i in 4:block(hull,i*.128-.2,.57,0,.072,.314,.39,SUN if i%2 else HIDE)
		elif id=="clutch":
			block(hull,.087,.638,0,.081,.32,.074,IRON)
			block(hull,.082,.81,0,.18,.16,.16,RED)
		else:block(spin,0,0,0,.23,.139,.138,SUN)
	elif id in ["drop","bin","feed"]:
		for i in 4:
			var a=i*PI*.5
			block(hull,sin(a)*.317,.53,cos(a)*.317,.713,.393,.08,HIDE if id=="bin" else JADE,a)
			block(hull,sin(a)*.322,.743,cos(a)*.322,.756,.083,.099,SUN,a)
		if id=="feed":
			for i in 4:
				var a=i*PI*.5
				block(hull,sin(a)*.213,.592,cos(a)*.213,.422,.067,.203,IRON,a,-.66)
			block(hull,0,.541,0,.301,.021,.297,NAVY)
		if id!="feed":
			block(hull,0,.81,0,.734,.09,.734,"bc6939" if id=="bin" else SKY)
			for side in [-1,1]:
				block(hull,side*.233,.838,0,.08,.09,.735,CREAM)
				for edge in [-1,1]:block(hull,side*.233,.902,edge*.266,.059,.036,.062,HIDE)
			block(hull,0,.868,0,.24,.069,.237,SUN,PI*.25)
			block(hull,0,.91,0,.125,.062,.127,IRON,PI*.25)
	elif id=="bell":
		block(hull,0,.461,0,.54,.149,.531,SUN)
		block(hull,0,.642,0,.42,.263,.421,SUN)
		block(hull,0,.787,0,.313,.149,.31,CREAM)
		block(hull,0,.91,0,.112,.104,.11,RED)
	else:
		block(hull,0,.53,0,.678,.39,.648,color)
		block(hull,0,.698,0,.735,.086,.704,CREAM)
		block(hull,0,.496,.335,.401,.185,.055,NAVY)
		for i in 3:block(hull,i*.119-.119,.49,.365,.064,.129,.044,SUN if color==RED else SKY)
		center.y=.818
		if color==RED:
			block(hull,-.196,.899,-.174,.216,.365,.218,HIDE)
			block(hull,-.196,1.079,-.174,.259,.084,.259,IRON)
			block(hull,.14,.792,.105,.272,.1,.293,SUN)
		elif id=="press":
			for sign_ in [-1,1]:block(hull,sign_*.247,.935,0,.072,.44,.217,IRON)
			block(hull,0,1.157,0,.601,.098,.335,RED)
			block(spin,0,0,0,.336,.134,.324,SUN)
		else:cog(spin,.305,CREAM if id=="mill" else SUN)
	cache[id]=[_bake(hull),_bake(spin),center]
	return cache[id]

func _bake(pieces):
	if not pieces:return null
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=app.world.box
	mm.instance_count=pieces.size()
	for i in pieces.size():
		mm.set_instance_transform(i,pieces[i][0])
		mm.set_instance_color(i,pieces[i][1])
	return mm

func _piece(parent,mesh):
	var part=MultiMeshInstance3D.new()
	part.multimesh=mesh
	# Shares the world's stepped light and quality-aware ink pass.
	part.material_override=app.world.palette.objects
	parent.add_child(part)
	return part

func _spawn(k,t):
	var art=_mesh(t.id)
	var node=Node3D.new()
	add_child(node)
	_piece(node,art[0])
	var rotor=null
	if art[1]:
		rotor=_piece(node,art[1])
		rotor.position=art[2]
		if t.id in ["wind","frostwheel","cloudwheel"]:
			rotor.rotation.x=-.68
			rotor.position.y+=.18
		if t.id.begins_with("forge_") and t.id!="forge_airship" and W.PART[t.id][1] in ["drum","shaft","traction","saw"]:
			rotor.rotation.x=-.34
	var rack=null
	if t.id=="arm" and int(t.opt)>=6:
		if not cache.has("rack"):
			var bar=[]
			block(bar,.5,0,0,1.,.108,.104,HIDE)
			for side in [-1,1]:block(bar,.5,.039,.052*side,1.,.068,.041,SUN)
			for i in 4:block(bar,.24*i+.11,.065,0,.023,.095,.153,CREAM)
			cache.rack=_bake(bar)
		rack=_piece(node,cache.rack)
		rack.position.y=.61
		rack.visible=false
	var goods=null
	if t.id in W.CONVEYORS:
		if not cache.has("parcel"):
			var box=[]
			block(box,0,0,0,.28,.233,.276,HIDE)
			block(box,0,0,0,.075,.256,.297,SUN)
			cache.parcel=_bake(box)
		goods=_piece(node,cache.parcel)
	var p=W.pos(k)
	return {"node":node,"rotor":rotor,"goods":goods,"rack":rack,"telescopic":t.id=="arm" and int(t.opt)>=6,"angle":float(t.phase)/2560.,"id":t.id,"p":Vector2(p),"height":0.,"cell":t}

func _process(dt):
	if not app or not app.playing or not app.farm.s.has("works"):
		if revision!=-1:reset()
		return
	var s=app.farm.s
	var scene=app.world
	var w=s.works
	var m=W.land(s)
	var cells=m.cells
	var changed=planet!=s.planet or w.rev!=revision or not is_same(_map,cells)
	clock-=dt
	if changed or clock<=0.:
		clock=.18
		if changed:
			frames.clear()
			joints.clear()
			var groups=W.bind_bodies(cells)
			for k in groups:
				if groups[k].jam:continue
				for child in groups[k].units:
					frames[child]=k
					if groups[k].paths.has(child):joints[child]=groups[k].paths[child]
			revision=int(w.rev)
			planet=int(s.planet)
			_map=cells
		var center=scene.survey_center if scene.survey else Vector2(s.player.x,s.player.z)
		var nearby={}
		for k in cells:
			var p=W.pos(k)
			if Vector2(p).distance_squared_to(center)>2500.:continue
			var t=cells[k]
			var v=visible_parts.get(k)
			if v and (v.id!=t.id or v.telescopic!=(t.id=="arm" and int(t.opt)>=6)):v=null
			if not v:v=_spawn(k,t)
			v.cell=t
			v.height=G.height(s,p.x,p.y)+(.48 if s.plots.has(k) else .96 if s.machines.has(k) else .0)
			if t.id=="bell" and t.count>_notes.get(k,t.count) and not app.audio._buses.is_empty() and app.settings.volume>0. and Vector2(p).distance_to(center)<18.:
				app.audio._note("bell",[88,86,83,81,78,76,74,71][int(t.opt)],.14,0)
			if t.id=="bell":_notes[k]=t.count
			nearby[k]=v
		for k in visible_parts:
			if not nearby.has(k) or nearby[k].node!=visible_parts[k].node:visible_parts[k].node.queue_free()
		visible_parts=nearby
	var alpha=1. if app.settings.reduced else minf(1.,dt*12.)
	for v in visible_parts.values():
		v.angle=fposmod(v.angle+wrapf(float(v.cell.phase)/2560.-v.angle,-.5,.5)*alpha,1.)
	for k in visible_parts:
		var v=visible_parts[k]
		var t=v.cell
		var p=v.p
		var h=v.height
		var rot=0.
		if frames.has(k) and visible_parts.has(frames[k]):
			var b=visible_parts[frames[k]]
			var path=joints.get(k,[])
			p=W.body_point(b.p,p,b.cell,b.angle,path)
			h=b.height+.384
			rot=W.body_rotation(b.cell,b.angle,path)
		v.node.position=Vector3(p.x,h,p.y)
		v.node.rotation.y=-int(t.d)*PI*.5-rot
		var a=v.angle*TAU*8.
		if v.rack:
			var length=0.
			if frames.has(k) and visible_parts.has(frames[k]):
				length=(1.-cos(TAU*visible_parts[frames[k]].angle))*(2. if t.opt==7 else 1.)
			v.rack.visible=length>.01
			if v.rack.visible:v.rack.scale.x=length
		if v.rotor:
			if t.id=="arm":
				v.rotor.visible=bool(t.opt)
				if v.rotor.visible and frames.has(k) and visible_parts.has(frames[k]):
					v.rotor.rotation.y=-W.joint_angle(int(t.opt),visible_parts[frames[k]].angle)
			elif t.id in ["wind","water","frostwheel","cloudwheel"]:v.rotor.rotation.z=a
			elif t.id in ["forge_airship","forge_boat","forge_horse","forge_globe"]:
				v.rotor.rotation.y=-a*.125
				v.rotor.position.y=1.092+.038*sin(a)
			elif t.id.begins_with("forge_"):
				match W.PART[t.id][1]:
					"press","reaper","clutch":v.rotor.position.y=.842+.086*(sin(a)+1.)
					"drum","shaft","traction","saw":v.rotor.rotation.z=a
					_:v.rotor.rotation.y=-a
			elif t.id=="press":v.rotor.position.y=.838+.097*(sin(a)+1.)
			else:v.rotor.rotation.y=-a
		if v.goods:
			v.goods.visible=bool(not t.out.is_empty())
			v.goods.position=Vector3(fposmod(v.angle*(32. if t.id=="runner" else 16.),1.)*.74-.37,.63,0)

# Faceted enameled castings. These components share the world's palette
# material and are batched into one fixed and one animated mesh per design.
func _octagon(list,x,y,z,r,h,tint):
	for i in 2:block(list,x,y,z,r*1.85,h,r*.768,tint,i*PI*.5)
	for i in 4:
		var angle=i*PI*.5+PI*.25
		block(list,x+sin(angle)*r*.722,y,z+cos(angle)*r*.722,r*.765,h*.992,r*.399,tint,angle)

func _gearwheel(list,r,teeth,tint):
	var width=PI*r/teeth
	for i in teeth:
		var a=i*TAU/teeth
		block(list,r*.884*sin(a),0,r*.884*cos(a),width,.097,r*.226,tint,a)
		block(list,r*.736*sin(a),-.01,r*.736*cos(a),width*1.55,.079,r*.22,SUN,a)
	for i in 3:block(list,0,-.016,0,r*1.41,.061,.064,HIDE,i*PI/3.)
	block(list,0,.018,0,.164,.146,.16,IRON,PI*.25)
	block(list,0,.104,0,.096,.04,.097,CREAM,PI*.25)

func _motor(hull,spin,id,tint):
	var center=Vector3(0,.751,0)
	if id in ["lunar","solar","rainwheel"]:
		_octagon(hull,0,.524,0,.227,.385,NAVY)
		_octagon(hull,0,.706,0,.252,.074,SUN)
		var plate=SKY if id=="rainwheel" else SUN if id=="solar" else "bfc5ef"
		for i in 8:
			var a=i*PI*.25
			var lip=.368 if i%2==0 else .31
			block(spin,sin(a)*lip,0,cos(a)*lip,.19,.069,.23,plate,a,-.36)
			block(spin,sin(a)*.421,.061,cos(a)*.421,.153,.076,.069,CREAM,a)
		_octagon(spin,0,.115,0,.153,.29,plate)
		block(spin,0,.282,0,.15,.109,.15,CREAM,PI*.25)
	elif id in ["frostwheel","cloudwheel"]:
		block(hull,0,.703,0,.201,.786,.212,HIDE)
		block(hull,0,1.025,.081,.24,.216,.292,SUN)
		center=Vector3(0,1.026,.273)
		var blades=6 if id=="frostwheel" else 3
		for i in blades:
			var vane=[]
			block(vane,.282,0,0,.455,.07,.066,CREAM)
			block(vane,.308,.051,0,.274,.172,.073,SKY if blades==6 else tint,0.,-.362)
			block(vane,.482,.024,.014,.063,.115,.085,SUN)
			var transform=Transform3D(Basis(Vector3.BACK,TAU*i/blades),Vector3.ZERO)
			for t in vane:spin.append([transform*t[0],t[1]])
		block(spin,0,0,.023,.192,.178,.126,RED)
	else:
		_octagon(hull,0,.571,0,.341,.451,tint)
		_octagon(hull,0,.783,0,.366,.083,SUN)
		var glow=SKY if id=="crystaldrive" else RED if id=="woodfire" else "a3d265"
		block(hull,0,.568,.316,.344,.247,.057,NAVY)
		for i in 3:block(hull,(i-1)*.09,.543,.349,.048,.135,.037,glow)
		center=Vector3(0,.872,0)
		_gearwheel(spin,.327,10,HIDE)
		block(spin,0,.23,0,.235,.296,.228,glow,PI*.25)
		block(spin,0,.381,0,.164,.091,.157,CREAM,PI*.25)
	return center

func _foundry(hull,spin,id,tint):
	var info=W.PRODUCTS[W.JOBS[id][0]]
	var motif=W.PART[id][1]
	var center=Vector3(0,.854,0)
	var heat=motif in ["steam","oven"]
	var light=SUN if heat else SKY
	var glass="6fcccd" if info.tech<2 else "b2b1ed"
	var timber="995333"
	# Cast legs, glazed inspection port and a roof band in workshop enamel.
	block(hull,0,.502,0,.687,.396,.678,tint)
	block(hull,0,.44,0,.713,.073,.706,timber)
	block(hull,0,.69,0,.746,.091,.73,CREAM)
	block(hull,0,.753,0,.71,.065,.691,NAVY)
	block(hull,0,.783,0,.62,.043,.609,tint)
	for side in [-1,1]:
		block(hull,.29*side,.519,.344,.067,.344,.068,SUN)
		for edge in [-1,1]:
			block(hull,.307*side,.813,.298*edge,.072,.051,.076,SUN,PI*.25)
			block(hull,.307*side,.844,.298*edge,.032,.014,.036,CREAM,PI*.25)
		block(hull,.29*side,.619,.39,.042,.045,.034,HIDE)
		block(hull,side*.352,.536,0,.032,.178,.281,HIDE)
		for i in info.cost.size():block(hull,side*.38,.54,(i-1)*.078,.032,.126,.035,SUN)
	block(hull,0,.535,.353,.447,.229,.054,NAVY)
	for i in info.turns:
		var gap=.377/info.turns
		block(hull,(i-(info.turns-1)*.5)*gap,.551,.385,gap*.68,.123,.029,light)
	if id in ["forge_airship","forge_boat","forge_horse","forge_globe"]:
		_showpiece(hull,spin,id)
		return Vector3(0,1.092,0)
	match motif:
		"oven","steam":
			for side in [-1,1]:
				var h=.341+info.tech*.069 if side==-1 else .219
				block(hull,side*.173,.782+h*.5,-.199,.163,h,.185,timber)
				block(hull,side*.173,.782+h,-.199,.197,.073,.211,SUN)
				block(hull,side*.173,.839+h,-.199,.156,.054,.171,IRON)
			center=Vector3(0,.858,.134)
			_octagon(spin,0,0,0,.172,.163,RED)
			for i in 4:block(spin,0,.106,0,.396,.038,.046,SUN,i*PI/4.)
		"press","reaper","clutch":
			for side in [-1,1]:
				block(hull,side*.258,1.002,0,.082,.53,.186,IRON)
				block(hull,side*.258,1.18,0,.127,.104,.21,SUN)
			block(hull,0,1.26,0,.674,.105,.314,tint)
			block(hull,0,1.329,0,.491,.056,.192,CREAM)
			_octagon(hull,0,1.365,0,.114,.05,SUN)
			block(hull,0,1.403,0,.098,.065,.098,NAVY,PI*.25)
			for sign_ in [-1,1]:
				block(hull,.255*sign_,1.333,0,.093,.052,.091,RED,PI*.25)
				block(spin,.097*sign_,.066,.131,.069,.068,.135,CREAM)
			block(spin,0,.168,0,.107,.313,.10,SUN)
			block(spin,0,0,0,.386,.089,.329,HIDE)
			for i in info.cost.size():block(spin,(i-1)*.103,-.045,0,.061,.06,.254,CREAM)
		"drum","shaft","traction","saw":
			center=Vector3(0,1.006,.075)
			block(hull,0,.942,-.216,.403,.346,.134,IRON)
			for i in 8:
				var angle=i*PI*.25
				block(spin,sin(angle)*.181,cos(angle)*.181,0,.079,.084,.434,tint if i%2 else CREAM)
				block(spin,sin(angle)*.183,cos(angle)*.183,.228,.092,.092,.08,SUN)
			block(spin,0,0,.189,.247,.252,.084,HIDE)
			block(spin,0,0,.257,.154,.159,.071,SUN)
		"bell","pump","sensor","sower":
			_octagon(hull,0,.921,0,.221,.277,glass)
			_octagon(hull,0,1.071,0,.245,.077,SUN)
			for side in [-1,1]:
				block(hull,.229*side,.938,0,.051,.264,.064,HIDE)
				block(hull,.078*side,.956,.211,.035,.137,.026,CREAM)
			center.y=1.152
			block(spin,.064,.035,0,.39,.059,.061,timber)
			block(spin,.211,.071,0,.096,.091,.088,SUN,PI*.25)
			block(spin,0,.078,0,.128,.166,.124,tint,PI*.25)
		"wind","water","junction","elbow":
			center.y=1.019
			block(hull,0,.897,0,.155,.266,.161,HIDE)
			for i in 4:
				var a=PI*.5*i
				block(spin,.177*sin(a),0,.177*cos(a),.061,.068,.389,SUN,a)
				block(spin,.257*sin(a),.024,.257*cos(a),.14,.089,.222,CREAM,a,-.492)
				block(spin,.346*sin(a),.081,.346*cos(a),.153,.068,.057,tint,a)
			block(spin,0,.139,0,.131,.203,.136,RED,PI*.25)
		_:
			center.y=.874
			_gearwheel(spin,.312,8+info.tech*2,SUN if motif!="mill" else CREAM)
			if info.tech>=1:
				block(spin,0,.163,0,.133,.191,.13,IRON)
				block(spin,0,.272,0,.219,.084,.222,glass,PI*.25)
	if info.tech>=2:
		block(hull,-.334,.801,-.321,.04,.928,.039,SUN)
		block(hull,-.237,1.178,-.321,.167,.118,.04,RED if info.tech==3 else tint)
		block(hull,-.334,1.288,-.32,.078,.074,.079,CREAM,PI*.25)
	return center

# Four destination workshops display a moving maquette on the turntable.
func _showpiece(hull,spin,id):
	_octagon(hull,0,.856,0,.265,.077,SUN)
	_octagon(hull,0,.911,0,.189,.064,NAVY)
	block(spin,0,-.092,0,.095,.243,.105,HIDE)
	if id=="forge_globe":
		for i in 5:
			var radius=[.148,.242,.277,.242,.148][i]
			_octagon(spin,0,.251+(i-2)*.098,0,radius,.102,JADE if i!=2 else SKY)
		for i in 12:
			var a=i*TAU/12.
			block(spin,.342*sin(a),.261,.342*cos(a),.192,.043,.033,SUN,a)
		block(spin,0,.531,0,.083,.113,.083,SUN,PI*.25)
	elif id=="forge_horse":
		_octagon(spin,0,.012,0,.378,.084,SUN)
		_octagon(spin,0,.352,0,.381,.054,CREAM)
		for i in 6:
			var a=i*TAU/6
			block(spin,.181*sin(a),.427,.181*cos(a),.178,.047,.318,RED if i%2 else CREAM,a,.43)
			block(spin,.273*sin(a),.188,.273*cos(a),.035,.297,.035,HIDE,a)
			block(spin,.273*sin(a),.141,.273*cos(a),.161,.069,.073,CREAM if i%2 else RED,a)
		block(spin,0,.559,0,.09,.114,.091,SUN)
	else:
		block(spin,0,.037,0,.492,.115,.207,HIDE)
		block(spin,0,.096,0,.578,.049,.242,SUN)
		for i in 3:block(spin,(i-1)*.128,.039,.108,.054,.046,.034,SKY)
		if id=="forge_airship":
			for side in [-1,1]:
				block(spin,.173*side,.18,0,.033,.214,.043,HIDE)
				block(spin,.218*side,.357,0,.156,.221,.245,RED)
				block(spin,.303*side,.357,0,.056,.137,.158,SUN)
			block(spin,0,.354,0,.341,.267,.273,CREAM)
			for i in 3:block(spin,(i-1)*.137,.355,0,.037,.279,.282,SUN)
			for side in [-1,1]:block(spin,-.345,.356,.097*side,.145,.058,.165,JADE,.474*side)
		else:
			block(spin,0,.309,0,.041,.482,.043,HIDE)
			for i in 4:block(spin,.044,.201+i*.082,0,.347-i*.062,.087,.044,CREAM if i!=1 else RED)
			block(spin,.081,.573,0,.155,.089,.034,RED)
