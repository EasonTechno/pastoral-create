extends SceneTree
const Farm=preload("res://src/farm.gd")
const D=preload("res://src/decor_core.gd")
const Notes=preload("res://src/decor_notes.gd")
const Shapes=preload("res://src/decor_shapes.gd")
const Kiln=preload("res://src/decor_mesh.gd")
var failed=0
var f=Farm.new()

func check(ok,note):
	if not ok:
		failed+=1
		if failed<20:push_error(note)

func cmd(op,id,p,dir=0):
	return D.execute(f,[op,id,p.x,p.y,dir,f.s.planet,D.state(f.s).rev,int(f.s.day)%1000000])

func _initialize():
	f.start()
	f.expand_farm()
	var s=f.s
	check(f.validate(s),"base save")
	var names={}
	var entries={}
	check(Notes.PLACE.size()==D.FORMS and Notes.SIGN.size()==D.CROWNS,"All workshop and rig notes")
	for section in Notes.FLOWER+[Notes.PLACE,Notes.SIGN]:
		for note in section:
			check(not entries.has(note) and note.length()>8,"Distinct journal entry")
			entries[note]=true
	check(entries.size()==D.FLOWERS+D.FORMS+D.CROWNS,"All journal entries")
	var silhouette={}
	var rewards={}
	var maker=Shapes.new()
	var kiln=Kiln.new()
	var max_triangles=0
	var pieces=0
	var missing={}
	var nursery={}
	for day in range(1,D.FLOWERS+1):
		nursery[D.commission({"day":day})]=true
		check(f.items.has(D.workshop({"day":day})),"Daily industry ingredient")
	check(nursery.size()==D.FLOWERS,"Daily requests visit every species")
	var crops={}
	for crop in f.crops.values():crops[crop.name]=true
	for id in range(D.TOTAL):
		var title=D.title(id)
		check(title!="" and not names.has(title),"Duplicate or missing name "+title)
		names[title]=true
		if D.flower(id):check(not crops.has(title),"Duplicate crop name "+title)
		var geometry=[]
		for part in maker.build(id):
			check(part[0].is_finite() and abs(part[0].basis.determinant())>0.,"Invalid solid "+title)
			# Exclude all colour and material tags when comparing the designs.
			geometry.append([part[0],part[2],part[3]])
		var signature=hash(geometry)
		check(not silhouette.has(signature),"Duplicate geometry "+title)
		silhouette[signature]=true
		pieces+=geometry.size()
		if not D.flower(id):
			for good in [D.produce(id),D.BONUS[D.form(id)]]+D.requirement(id).keys():
				if not f.items.has(good):missing[good]=1
			var pair=[D.produce(id),D.BONUS[D.form(id)]]
			check(not rewards.has(pair),"Duplicate production "+title)
			rewards[pair]=true
		if D.flower(id) or D.form(id)==0 or D.crown(id)==9 or OS.get_environment("DECOR_ALL_MESHES"):
			var mesh=kiln.shape(id)
			check(mesh.get_surface_count()==1 and mesh.get_aabb().size.y>.27,"Bake "+title)
			max_triangles=maxi(max_triangles,mesh.surface_get_array_index_len(0)/3)
			var live=kiln.live(id)
			var triangles=live.mesh.surface_get_array_index_len(0)
			for joint in live.joints:
				triangles+=joint[2].surface_get_array_index_len(0)
			check(triangles==mesh.surface_get_array_index_len(0),"Animation removed faces "+title)
	check(missing.is_empty(),"Missing inventory definitions "+str(missing.keys()))
	print("Buildings ",D.BUILDINGS,", species ",D.FLOWERS,", shapes ",silhouette.size(),", production pairs ",rewards.size(),", authored solids ",pieces,", biggest bake ",max_triangles," tri")
	var center=Vector2i(-1,2)
	for p in [center,center+Vector2i.UP,center+Vector2i.DOWN,center+Vector2i.RIGHT]:
		check(D.site(s,p)=="","Expected build site "+str(p)+" "+D.site(s,p))
	check(D.site(s,Vector2i(-2,1))!="","Block occupied farm")
	var money=s.money
	var wood=s.inv.wood
	cmd("put",0,center)
	check(D.busy(s,center.x,center.y) and s.money==money-D.cost(0) and s.inv.wood==wood-1,"Place and pay")
	check(Farm.World.solid(s,center.x,center.y),"Building has collision")
	D.execute(f,["rotate",0,-1,2,0,0,0,1])
	check(D.state(s).rev==1,"Reject stale command")
	cmd("pick",0,center)
	check(D.state(s).rev==1,"No neighbouring blossoms")
	var p=center+Vector2i.UP
	var bloom=D.BUILDINGS+20
	cmd("put",bloom,p)
	cmd("pick",bloom,p)
	check(D.state(s).stamps==0,"Bud")
	cmd("water",bloom,p)
	cmd("pick",bloom,p)
	cmd("pick",bloom,p)
	check(D.state(s).stamps==1,"Once a day")
	bloom=D.BUILDINGS+2
	for delta in [Vector2i.DOWN,Vector2i.RIGHT]:
		bloom+=1
		cmd("put",bloom,center+delta)
		cmd("water",bloom,center+delta)
		cmd("pick",bloom,center+delta)
	cmd("pick",0,center)
	check(s.inv.get("flour",0)==2 and s.inv.get("wheat",0)==1,"Three species and preferred family")
	cmd("rotate",0,center)
	check(D.cells(s).get("-1,2",{}).get("dir")==1,"Rotate")
	cmd("mail",0,center)
	cmd("mail",0,center)
	check(D.state(s).stamps==0 and D.state(s).sent==1,"Daily post")
	check(s.inv.get(D.workshop(s),0)==1,"Named daily flower earns an industry material")
	check(f.validate(JSON.parse_string(JSON.stringify(s))),"First garden survives roundtrip")
	cmd("erase",0,center)
	check(s.inv.wood==wood and not D.busy(s,center.x,center.y),"Reclaimed materials")
	cmd("put",D.BUILDINGS+50,center)
	s.hour+=2.
	D.tick(f)
	check(s.plots["-2,2"].wet>0,"Water garden")
	cmd("erase",D.BUILDINGS+50,center)
	s.money=1000000
	for item in D.COST:s.inv[item]=10000
	for id in D.TOTAL:
		cmd("put",id,center)
		check(D.cells(s).get("-1,2",{}).get("id")==id,"Place "+D.title(id))
		if not D.flower(id) and not missing:cmd("pick",id,center)
		cmd("erase",id,center)
	check(D.album(s)==[D.BUILDINGS,D.FLOWERS],"Complete collection")
	check(f.validate(JSON.parse_string(JSON.stringify(s))),"Complete garden survives roundtrip")
	if s.has("decor"):
		s.decor.maps["0"]["bad"]={}
		check(not D.valid(s),"Reject malformed map")
	print("Decor failures ",failed)
	quit(int(failed>0))
