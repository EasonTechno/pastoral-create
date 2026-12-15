extends RefCounted
## Orchard cutouts. Each hand-inked plant is rasterised once per species.
## Rotating the plan always exposes the painted face and never a thin edge.
const SHADER = preload("res://assets/sheaves.gdshader")
const HEAD = '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><g stroke-linecap="round" stroke-linejoin="round">'
const TAIL = '</g></svg>'
const SOIL = '<ellipse cx="65" cy="100" rx="49" ry="16" fill="#6f382d"/>'
const Botany=preload("res://src/seasons_botany.gd")
const GardenArt=preload("res://src/garden_art.gd")
static var EXTRA=Botany.EXTRA+GardenArt.Catalog.IDS
const PLANTS = ["wheat","rice","pumpkin","potato","carrot","beet","berry","tomato","grape","corn","melon","cotton"]
var sheets = {}
var sun = 1.
var mist = 0.
var phase = 0.

func light(_v,day,clouds,time):
	sun=day
	mist=clouds
	phase=time
	for mesh in sheets.values():
		if mesh:_weather(mesh.material)

func _weather(m):
	m.set_shader_parameter("clock",phase)
	m.set_shader_parameter("daylight",sun)
	m.set_shader_parameter("overcast",mist)

func plant(_v,g,id:String,p:Vector3,t:float,line:=-1)->bool:
	if id not in PLANTS and id not in EXTRA:return false
	var key=id if line<0 else id+str(line)
	if not sheets.has(key):
		sheets[key]=_make(id,line)
	if not sheets[key]:return false
	var o=MeshInstance3D.new()
	o.mesh=sheets[key]
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.extra_cull_margin=1.
	o.position=p
	o.scale=Vector3.ONE*(.979+t*.046)
	g.add_child(o)
	return true

func _svg(id):
	if id in GardenArt.Catalog.ART:return GardenArt.art(id)
	if id in EXTRA:return Botany.art(id)
	var svg=""
	match id:
		"wheat","rice":svg=_grain(id)
		"pumpkin":svg=_pumpkin()
		"potato","carrot","beet":svg=_roots(id)
		"berry","tomato","cotton","grape":svg=_orchard(id)
		"melon":svg=_melon()
		"corn":svg=_corn()
		_:return ""
	return svg

func _make(id,line:=-1):
	var svg=_svg(id)
	if not svg:return null
	if line>=0:svg=GardenArt.cultivar(svg,id,line)
	var image=Image.new()
	if not image.has_method("load_svg_from_string") or image.load_svg_from_string(HEAD+SOIL+svg+TAIL,1.5)!=OK:
		return null
	image.fix_alpha_edges()
	image.generate_mipmaps()
	var mat=ShaderMaterial.new()
	mat.shader=SHADER
	mat.set_shader_parameter("sheet",ImageTexture.create_from_image(image))
	var grain=id in ["rice","wheat"]
	mat.set_shader_parameter("flutter",.059 if grain else .024)
	_weather(mat)
	var mesh=QuadMesh.new()
	mesh.material=mat
	mesh.size=Vector2(1.135,1.185) if grain else Vector2(1.05,1.03)
	return mesh

func _grain(id):
	var svg="""
	<path stroke="#6b4626" stroke-width="5" fill="#cc701b" d="M29 93Q15 66 9 56L33 64 35 46 49 64 59 36 77 60 99 46 96 72 120 60Q100 76 99 100L76 108 49 108Z"/>
	<path fill="#f1ad24" d="M34 98L8 55 46 75 30 38 57 61 86 44 80 83 116 60 97 97 74 94 61 109Z"/>
	<path fill="#ffe359" d="M26 80L9 54 40 75 43 94ZM71 73L113 60 75 93Z"/>
	"""
	var ear="""
	<path stroke="#75441f" stroke-width="10" fill="none" d="M0 0L0 -57"/>
	<path stroke="#ffc632" stroke-width="5" fill="none" d="M0 0L0 -57"/>
	<path fill="#f0a51d" stroke="#91501a" stroke-width="4" d="M0 -29Q-13 -33 -13 -48L-9 -47Q-17 -57 -13 -67L-6 -64Q-7 -76 0 -85Q8 -74 7 -64L14 -67Q16 -54 10 -47L14 -48Q13 -35 0 -29Z"/>
	<path fill="#ffdd41" d="M1 -78Q13 -65 0 -56Q-10 -65 1 -78ZM-12 -63Q-2 -59 -1 -45Q-13 -49 -12 -63ZM12 -62Q2 -58 2 -45Q13 -50 12 -62ZM-11 -46Q-1 -43 0 -33Q-11 -37 -11 -46Z"/>
	<path fill="#fff49b" d="M0 -79Q5 -74 0 -66Q-5 -71 0 -79ZM-10 -62Q-3 -59 -3 -51Q-9 -54 -10 -62Z"/>
	"""
	for stalk in [[46,93,-19,.91],[86,94,15,.91],[65,92,-5,1.02],[45,106,-22,.70],[76,106,12,.75]]:
		svg+='<g transform="translate(%d %d) rotate(%d) scale(%.2f)">'%stalk+ear+"</g>"
	svg+="""
	<path stroke="#98551f" stroke-width="3" fill="#e5961a" d="M37 103Q28 86 14 78Q47 81 54 97Q65 76 70 76L65 96Q82 89 101 84L84 104 63 112Z"/>
	<path fill="#ffdc37" d="M56 106Q47 91 19 81Q48 82 56 96Q66 79 70 75L63 102Q75 93 99 85Q84 97 73 105Z"/>
	"""
	if id=="wheat":
		svg=svg.replace("#91501a","#a05b1a").replace("#f0a51d","#fbb92b").replace("#ffdd41","#ffe959")
		svg=svg.replace("#fff49b","#ffffc5").replace("#e5961a","#fda827").replace("#98551f","#bc6715")
	if id=="rice":
		svg=svg.replace("#f0a51d","#a38a2e").replace("#ffdd41","#fff9b0").replace("#fff49b","#ffffe5")
		svg=svg.replace("#f1ad24","#a8bb3a").replace("#e5961a","#609439").replace("#ffdc37","#daeb59").replace("#98551f","#466332")
	return svg

func _leaves():
	var svg=""
	for spot in [[40,74,-113,.94],[62,72,-79,1.08],[73,71,-36,1.03],[72,82,-12,1.06],[44,84,195,.90],[51,83,116,.70],[79,87,47,.67]]:
		svg+='<g transform="translate(%d %d) rotate(%d) scale(%.2f)">'%spot+"""
		<path stroke="#20502c" stroke-width="4" fill="#408341" d="M0 1Q8 -19 24 -17L28 -12Q34 -15 48 -9Q50 7 38 15L32 11Q22 22 14 14Q4 10 0 1Z"/>
		<path fill="#82c13b" d="M4 0Q10 -18 24 -15L27 -9Q37 -14 46 -8L32 -2 32 -7 23 0Z"/>
		<path fill="#c8e750" d="M11 -7Q14 -12 23 -13L25 -9Z"/>
		<path fill="#b0db54" d="M1 1L42 -7 21 1 24 10 15 3Z"/>
		</g>"""
	return svg

func _pumpkin():
	return _leaves()+"""
	<path fill="#e76616" stroke="#70301d" stroke-width="5" d="M65 36Q86 29 91 42Q113 40 114 66Q116 95 97 96Q88 108 76 101Q64 112 52 103Q32 104 30 96Q9 92 13 66Q14 44 35 42Q43 28 65 36Z"/>
	<path fill="#ad3c1f" d="M37 42Q19 63 33 96Q26 64 45 44L53 43Q31 67 52 103Q42 66 60 44L73 45Q90 74 75 103Q97 75 82 46L89 47Q104 75 94 98Q115 75 93 41Z"/>
	<path fill="#ff9822" d="M40 43Q24 57 23 79Q15 72 18 60Q21 43 40 43ZM57 39Q38 58 38 84Q30 74 33 61Q38 41 57 39ZM65 44Q48 64 55 88Q66 102 77 87Q89 65 65 44ZM77 41Q93 47 96 63Q99 81 88 87Q93 64 77 41ZM94 46Q110 47 112 61Q113 73 104 79Q105 56 94 46Z"/>
	<path fill="#ffdd52" d="M31 50Q22 53 22 61L26 61ZM48 48Q38 56 37 64L42 67ZM65 50Q55 57 57 70L66 67Z"/>
	<path fill="#718628" stroke="#48512c" stroke-width="4" d="M47 43L60 37Q58 28 71 19L80 23Q69 31 70 37L83 44 69 43 65 50 58 43Z"/>
	<path fill="#bedb48" d="M61 37Q62 28 73 21L67 36 74 41 63 40 55 41Z"/>
	<path fill="#478e34" stroke="#21572d" stroke-width="3" d="M66 35Q52 11 29 26Q33 49 66 35Z"/>
	<path fill="#a4df50" d="M64 34L30 26Q45 19 64 34Z"/>
	"""

func _roots(id):
	var svg=_leaves()
	if id=="potato":
		for spot in [[35,47,-20,.76],[72,41,2,1.],[95,58,27,.76]]:
			svg+='<g transform="translate(%d %d) rotate(%d) scale(%.2f)">'%spot+"""
			<path fill="#fff6dc" stroke="#733a44" stroke-width="3" d="M-7 0C-25 -7 -9 -20 -2 -10C-2 -22 18 -16 9 -5C27 -5 17 14 5 6C1 23 -13 17 -11 5Q-18 2 -7 0"/>
			<circle cx="1" cy="0" r="6" fill="#ffb222"/></g>"""
		for spot in [[42,82,-28,.94],[88,80,18,.84],[66,95,2,.74]]:
			svg+='<g transform="translate(%d %d) rotate(%d) scale(%.2f)">'%spot+"""
			<path fill="#c47a3e" stroke="#6a3c24" stroke-width="4" d="M-22 -13Q-9 -29 12 -19Q37 -5 22 14Q11 26 -15 17Q-36 7 -22 -13Z"/>
			<path fill="#efb359" d="M-23 -4Q-14 -25 9 -18Q27 -11 25 3Q15 14 -12 11Q-25 9 -23 -4"/>
			<path fill="#ffdf8a" d="M-20 -8Q-15 -19 2 -19L4 -14L-17 -3Z"/>
			<path fill="#a76137" d="M-12 1L-7 0 -8 5 -12 4ZM8 -11L11 -12 13 -7 9 -8Z"/>
			</g>"""
		return svg
	var plant="""
	<path fill="#59a032" stroke="#21522f" stroke-width="4" d="M2 -6Q-19 -17 -23 -29L-12 -26Q-21 -43 -15 -53L-5 -39Q-6 -57 1 -61Q9 -52 7 -37L21 -50Q27 -42 16 -26L25 -29Q27 -19 2 -6Z"/>
	<path fill="#b5da3d" d="M2 -11L-16 -26 -5 -21 -13 -48 0 -33 1 -54 5 -29 20 -45 8 -18Z"/>
	"""
	if id=="beet":
		plant+="""
		<path fill="#9f244b" stroke="#661d40" stroke-width="4" d="M0 -11Q27 -12 24 10Q23 20 6 27L2 35 -4 27Q-26 19 -24 3Q-21 -13 0 -11Z"/>
		<path fill="#ea4269" d="M-21 4Q-20 -12 0 -9Q20 -11 21 2Q20 15 0 18Q-16 18 -21 4Z"/>
		<path fill="#ffb19b" d="M-17 1Q-12 -7 -6 -4L-11 5Z"/>"""
	else:
		plant+="""
		<path fill="#de541a" stroke="#7d341a" stroke-width="4" d="M-20 -4Q-11 -17 8 -10Q26 -6 15 12L0 36Q-16 30 -20 -4Z"/>
		<path fill="#ff8c19" d="M-17 -4Q-6 -13 8 -8Q17 -5 11 14L-1 31 -10 16Z"/>
		<path fill="#ffda56" d="M-13 -3Q-6 -9 -2 -6L-8 16Z"/>
		<path fill="#c94a18" d="M-20 8L-7 11 -17 14ZM16 1L2 4 14 7Z"/>"""
	for c in [[37,71,-27,.90],[88,71,20,.90],[63,81,8,.94]]:
		svg+='<g transform="translate(%d %d) rotate(%d) scale(%.2f)">'%c+plant+"</g>"
	return svg

func _orchard(id):
	var svg=_leaves()
	var top=_leaves()
	svg+='<g transform="translate(10 -10) scale(.83)">'+top+"</g>"
	var fruit=""
	match id:
		"cotton":
			fruit="""
			<path fill="#d5bcce" stroke="#544043" stroke-width="4" d="M-19 16Q-35 2 -20 -12Q-20 -27 -5 -24Q7 -33 17 -20Q32 -17 26 -3Q35 11 18 16Q9 32 -5 21Q-13 27 -19 16Z"/>
			<path fill="#fff8e8" d="M-19 11Q-29 2 -16 -11Q-20 -24 -3 -22Q9 -28 15 -17Q29 -15 22 -3Q26 9 12 11Q9 22 -4 15Q-20 22 -19 11Z"/>
			<path fill="#e5ccc0" d="M-19 1Q-8 2 -4 -8Q-4 4 -19 1ZM4 10Q4 -2 14 -3Q3 -6 4 10Z"/>"""
		"grape":
			for bead in [[0,21],[-7,9],[7,10],[-13,-3],[13,-4],[1,-4],[-5,-16],[8,-15]]:
				fruit+='<g transform="translate(%d %d)">'%bead+"""
				<circle cx="0" cy="0" r="10" fill="#703989" stroke="#4a2459" stroke-width="2"/>
				<circle cx="0" cy="-3" r="7" fill="#a75aaf"/>
				<circle cx="-1" cy="-5" r="3" fill="#ecbfdc"/></g>"""
		"berry":
			fruit="""
			<path fill="#c3265b" stroke="#722445" stroke-width="4" d="M-2 -13Q23 -25 24 -1Q23 18 3 27Q-21 20 -24 0Q-24 -19 -2 -13Z"/>
			<path fill="#ff4f67" d="M-4 -11Q20 -21 20 1Q16 13 2 21Q-20 14 -21 -1Q-19 -15 -4 -11Z"/>
			<path fill="#fffaba" d="M-14 -4L-10 -6 -10 1 -14 3ZM7 -4L12 -4 10 3 6 2ZM-2 7L2 6 1 14 -2 13Z"/>"""
		_:
			fruit="""
			<path fill="#cc301d" stroke="#70261d" stroke-width="4" d="M1 -15Q28 -17 25 7Q22 29 -6 24Q-29 21 -24 0Q-20 -17 1 -15Z"/>
			<path fill="#fc4e2a" d="M-20 1Q-17 -16 1 -13Q24 -14 22 6Q13 19 -6 17Q-22 13 -20 1"/>
			<path fill="#ffb470" d="M-17 3Q-16 -6 -9 -5L-10 4 -16 7Z"/>"""
	if id in ["tomato","berry"]:
		fruit+="""
		<path stroke="#285a26" stroke-width="2" fill="#82c532" d="M-16 -18L-4 -16 -4 -26 3 -26 5 -15 19 -18 9 -9 13 -5 1 -9 -8 -5 -6 -12Z"/>"""
	var spots=[[40,49,-21,.92],[77,42,12,.94],[89,79,27,1.],[48,82,-9,1.03]]
	if id=="grape":spots=[[39,60,-20,1.],[86,52,25,1.11],[67,82,-9,1.06]]
	for c in spots:
		svg+='<g transform="translate(%d %d) rotate(%d) scale(%.2f)">'%c+fruit+"</g>"
	return svg

func _melon():
	return _leaves()+"""
	<ellipse cx="64" cy="70" rx="44" ry="39" stroke="#204634" stroke-width="5" fill="#34843a"/>
	<ellipse cx="61" cy="64" rx="38" ry="32" fill="#a4d138"/>
	<path fill="#2b9539" d="M58 33Q36 36 27 70L27 84 35 89Q29 52 58 33ZM61 34Q38 41 42 76L48 95 54 95Q39 62 61 34ZM68 35Q82 57 73 94L82 88Q91 51 68 35ZM76 37Q96 48 91 82L100 73Q104 51 76 37Z"/>
	<path fill="#e3ec76" d="M36 49Q49 34 60 36Q48 42 44 53Z"/>
	<path stroke="#275633" stroke-width="5" fill="none" d="M65 35Q79 32 65 23Q52 14 50 24Q51 29 57 24"/>
	"""

func _corn():
	var stalk="""
	<path fill="#549136" stroke="#29512b" stroke-width="4" d="M-20 24Q-36 -11 -19 -40L-5 -20 13 -37Q33 -12 20 22Q7 38 2 50Z"/>
	<path fill="#f8aa21" stroke="#784320" stroke-width="4" d="M1 28Q-28 21 -17 -35Q-14 -51 0 -54Q18 -49 18 -20Q24 20 1 28Z"/>
	<path fill="#ffdb36" d="M-8 18Q-21 6 -15 -33Q-9 -55 3 -51Q14 -41 11 -5Q10 15 -8 18Z"/>
	<path stroke="#da8022" fill="none" stroke-width="3" d="M-5 -47V9M7 -44V7M-12 -34H12M-16 -22H16M-16 -10H16M-16 1H16"/>
	<path stroke="#fffa8b" fill="none" stroke-width="4" d="M-9 -29V-27M1 -41V-39M-10 -17V-15M1 -29V-28"/>
	<path fill="#86be2b" stroke="#31632b" stroke-width="3" d="M-28 -22Q0 -15 4 26Q16 -4 28 -8L17 24 0 45Q-26 21 -28 -22Z"/>
	<path fill="#d3eb43" d="M-24 -17Q-5 -9 0 22L-14 5ZM7 29Q21 -7 25 -4L18 13Z"/>
	"""
	return _leaves()+'<g transform="translate(76 64) rotate(18)">'+stalk+'</g><g transform="translate(45 71) rotate(-22) scale(.88)">'+stalk+'</g>'

# The eight seasonal species share the survey cutout and illustrated seed bags.
# Close camera mode uses a solid, wind-responsive mesh at every growth stage.
var seasonal_meshes={}
func crest(v,g,p,line):
	var flag_key="crest"+str(line)
	if not seasonal_meshes.has(flag_key):
		seasonal_meshes[flag_key]=Botany.new().crest(line,v.palette.cereal)
	var flag=MeshInstance3D.new()
	flag.mesh=seasonal_meshes[flag_key]
	flag.position=p+Vector3(.31,0,-.26)
	g.add_child(flag)

func extra(v,g,bed,p,t):
	var line=int(bed.get("cultivar",-1))
	if v.survey and line>=0 and bed.growth>=1. and plant(v,g,bed.id,p,t,line):return true
	if line>=0:crest(v,g,p,line)
	if bed.id not in EXTRA:return false
	if v.survey and bed.growth>=1. and plant(v,g,bed.id,p,t):return true
	var step=clampi(floori(bed.growth*3.),0,3)
	var key=bed.id+str(step)
	if not seasonal_meshes.has(key):
		seasonal_meshes[key]=Botany.new().shape(bed.id,step,v.palette.cereal)
	var plant_mesh=MeshInstance3D.new()
	plant_mesh.mesh=seasonal_meshes[key]
	plant_mesh.position=p
	plant_mesh.rotation.y=t*TAU
	plant_mesh.scale=Vector3.ONE*(.941+t*.109)
	g.add_child(plant_mesh)
	return true

func icon(id,line:=-1):
	var svg=_svg(id)
	if line>=0:svg=GardenArt.cultivar(svg,id,line)
	if not svg:return null
	var image=Image.new()
	if image.load_svg_from_string(HEAD+svg+TAIL,1.)!=OK:return null
	image.fix_alpha_edges()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
