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
var clock=0.
var revision=-1
var planet=-1
var _map={}
var _notes={}

func reset():
	for v in visible_parts.values():v.node.queue_free()
	visible_parts.clear()
	frames.clear()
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
	var rail=id in ["belt","split","sort"]
	var shaft=id in W.LINK or id=="junction"
	var color=RED if id in ["oven","kiln","steam","chef","water"] else JADE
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
	if id in ["wind","water"]:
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
		if id!="arm":
			block(hull,0,.43,0,.62,.18,.63,JADE if id!="reaper" else RED)
			block(hull,0,.312,0,.57,.083,.566,SUN)
		if id=="reaper":
			for i in 6:block(hull,.382,.3,i*.116-.283,.238,.049,.065,CREAM)
		elif id=="pump":
			block(hull,0,.816,0,.122,.32,.122,SKY)
			center.y=1.
			block(spin,0,0,0,.89,.085,.085,CREAM)
			for side in [-1,1]:block(spin,side*.413,-.092,0,.079,.136,.079,"65e5ff")
		elif id in ["fork","palm"]:
			for side in [-1,1]:
				block(hull,.204,.23,side*.237,.432,.139,.074,CREAM if id=="fork" else RED)
				block(hull,.45,.284,side*.237,.06,.166,.082,SUN)
		elif id=="sower":
			for i in 4:block(hull,.25,.366,i*.14-.2,.236,.179,.076,CREAM)
	elif rail:
		for sign_ in [-1,1]:block(hull,0,.415,.315*sign_,1.,.17,.081,RED if id=="sort" else JADE)
		for i in 5:block(hull,i*.197-.39,.41,0,.16,.147,.54,IRON if i%2 else NAVY)
		for side in [-1,1]:block(hull,.116,.492,side*.084,.27,.038,.063,SUN,side*.697)
		if id in ["sort","split"]:block(hull,-.22,.509,0,.067,.128,.46,SKY if id=="sort" else RED,.36)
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
		if id!="feed":
			block(hull,0,.81,0,.734,.09,.734,"bc6939" if id=="bin" else SKY)
			for side in [-1,1]:block(hull,side*.233,.838,0,.08,.09,.735,CREAM)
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
	var goods=null
	if t.id in ["belt","sort","split"]:
		if not cache.has("parcel"):
			var box=[]
			block(box,0,0,0,.28,.233,.276,HIDE)
			block(box,0,0,0,.075,.256,.297,SUN)
			cache.parcel=_bake(box)
		goods=_piece(node,cache.parcel)
	var p=W.pos(k)
	return {"node":node,"rotor":rotor,"goods":goods,"angle":float(t.phase)/2560.,"id":t.id,"p":Vector2(p),"height":0.,"cell":t}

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
			var groups=W.bind_bodies(cells)
			for k in groups:
				if groups[k].jam:continue
				for child in groups[k].units:frames[child]=k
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
			if v and v.id!=t.id:v=null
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
			p=W.body_point(b.p,p,b.cell,b.angle)
			h=b.height+.384
			rot=W.body_rotation(b.cell,b.angle)
		v.node.position=Vector3(p.x,h,p.y)
		v.node.rotation.y=-int(t.d)*PI*.5-rot
		var a=v.angle*TAU*8.
		if v.rotor:
			if t.id in ["wind","water"]:v.rotor.rotation.z=a
			elif t.id=="press":v.rotor.position.y=.838+.097*(sin(a)+1.)
			else:v.rotor.rotation.y=-a
		if v.goods:
			v.goods.visible=bool(not t.out.is_empty())
			v.goods.position=Vector3(fposmod(v.angle*16.,1.)*.74-.37,.646,0)
