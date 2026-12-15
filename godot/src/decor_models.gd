extends Node3D
## Stream a ring around the orthographic lens. Limit cold bakes per frame
## when returning to a large collection or jumping between planets.
const D=preload("res://src/decor_core.gd")
const G=preload("res://src/world.gd")
const Kiln=preload("res://src/decor_mesh.gd")
var app
var kiln=Kiln.new()
var placed={}
var preview={}
var planet=-1
var revision=-1
var clock=0.
var wind=0.
var painted
var _map={}
var links=[]

func _ready():
	painted=app.world.palette.plain.duplicate()
	painted.next_pass=app.world.palette.figure.next_pass

func reset():
	clear_preview()
	for v in placed.values():v.node.queue_free()
	placed.clear()
	links.clear()
	revision=-1
	planet=-1
	_map={}

func clear_preview():
	if preview:
		preview.node.queue_free()
		preview={}

func ghost(p,id,dir):
	if not preview or preview.key!=id:
		clear_preview()
		preview=_spawn(id,p,id,not app.settings.reduced)
	_place(preview,p,dir,painted)

func _place(assembly,p,dir,paint):
	assembly.node.position=Vector3(p.x,G.height(app.farm.s,p.x,p.y),p.y)
	assembly.node.rotation.y=-dir*PI*.5
	assembly.node.material_override=paint
	for joint in assembly.joints:joint[0].material_override=paint

func _spawn(id,p,key,moving):
	var root=MeshInstance3D.new()
	var joints=[]
	var height=0.
	add_child(root)
	if moving:
		var layout=kiln.live(id)
		root.mesh=layout.mesh
		for joint in layout.joints:
			var moving_part=MeshInstance3D.new()
			moving_part.position=joint[1]
			moving_part.mesh=joint[2]
			root.add_child(moving_part)
			height=maxf(height,joint[1].y+joint[2].get_aabb().end.y)
			joints.append([moving_part,joint[0],joint[1],p.x*1.321+p.y*2.47])
	else:root.mesh=kiln.shape(id,key<0)
	height=maxf(height,root.mesh.get_aabb().end.y)
	return {"node":root,"key":key,"moving":moving,"joints":joints,"height":height}

func _animate(joint):
	var part=joint[0]
	var shift=joint[3]
	match joint[1]:
		"sail":part.rotation.z=wind*1.217+shift
		"mill":part.rotation.z=-wind*.652+shift
		"orbit":part.rotation.y=wind*.539+shift
		"vane":part.rotation.y=.368*sin(wind*1.168+shift)+.19*sin(wind*2.76)
		"chime":part.rotation.z=.24*sin(wind*3.742+shift)
		"float":part.position.y=joint[2].y+.031*sin(wind*2.176+shift)
		"breeze":part.rotation.z=.036*sin(wind*2.315+shift)+.023*sin(wind*3.429)

func _process(dt):
	if not app or not app.playing:
		if revision!=-1 or preview:reset()
		return
	if not preview and not app.farm.s.has("decor"):
		if revision!=-1:reset()
		return
	var scene=app.world
	for name_ in ["daylight","overcast","dusk","clock"]:
		painted.set_shader_parameter(name_,scene.palette.plain.get_shader_parameter(name_))
	if not app.settings.reduced:
		wind+=dt
		for joint in links:_animate(joint)
		if preview:
			for joint in preview.joints:_animate(joint)
	var s=app.farm.s
	var d=D.state(s)
	var map=D.cells(s)
	clock-=dt
	if clock>0. and planet==s.planet and d.rev==revision and is_same(_map,map):return
	clock=.215
	_map=map
	planet=int(s.planet)
	revision=int(d.rev)
	var center=scene.survey_center if scene.survey else Vector2(s.player.x,s.player.z)
	var radius=minf(46.,scene.survey_size*1.65+4.) if scene.survey else 32.
	var samples=0
	var near={}
	var animate_radius_sq=56. if scene.detail>0 else 21.
	links.clear()
	for k in map:
		var p=D.point(k)
		var dist=Vector2(p).distance_squared_to(center)
		if dist>radius*radius:continue
		var c=map[k]
		var bud=D.flower(c.id) and not D.mature(s,c)
		var key=int(c.id) if not bud else -int(c.id)-1
		var moving=not bud and not app.settings.reduced and dist<animate_radius_sq
		var assembly=placed.get(k)
		if not assembly or assembly.key!=key or assembly.moving!=moving:
			var warm=kiln.clockworks.has(key) if moving else kiln.designs.has(key)
			if not warm and samples>=3:
				clock=0.
				if not assembly or assembly.key!=key:continue
			else:
				if not warm:samples+=1
				assembly=_spawn(int(c.id),p,key,moving)
		_place(assembly,p,int(c.dir),painted if dist<animate_radius_sq else scene.palette.plain)
		links.append_array(assembly.joints)
		near[k]=assembly
	for k in placed:
		if not near.has(k) or near[k].node!=placed[k].node:placed[k].node.queue_free()
	placed=near
