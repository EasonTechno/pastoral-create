extends "res://src/harvest_art.gd"
const EXTRA=["pea","flax","sunflower","pepper","buckwheat","soy","kale","radish"]

static func art(id):
	var svg=""
	for leaf in [[55,101,-72,.93],[80,91,62,.97],[60,90,-30,1.23],[68,93,25,1.08],[61,108,73,.81],[49,107,-60,.72]]:
		svg+='<g transform="translate(%d %d) rotate(%d) scale(%.2f)">'%leaf+"""
		<path fill="#448a48" stroke="#174838" stroke-width="3.4" d="M0 0Q-27 -25 -4 -49Q23 -40 18 -18Q15 -8 0 0Z"/>
		<path fill="#9ecf45" d="M0 -3Q-16 -23 -4 -47Q-24 -20 0 -3Z M0 -3Q-2 -30 -4 -47Q24 -29 0 -3Z"/>
		<path fill="none" stroke="#c7ed66" stroke-width="2" d="M0 -3L-3 -40M-2 -21L9 -30M-2 -13L-11 -22"/></g>"""
	match id:
		"pea","soy":svg+=_beans(id)
		"flax","buckwheat","sunflower":svg+=_flowers(id)
		"pepper","radish":svg+=_vegetable(id)
		"kale":svg=_kale()
	return svg

static func _beans(id):
	var out=""
	var pod="""
	<path fill="none" stroke="#346c32" stroke-width="4" d="M-11 -26Q-25 -40 -11 -45Q3 -44 -2 -38Q-5 -35 -9 -40"/>
	<path fill="#45952f" stroke="#17492b" stroke-width="4" d="M-11 -34Q25 -29 22 2Q16 27 -12 43Q-1 15 -16 -12Q-22 -20 -11 -34Z"/>
	<path fill="#bbdd46" d="M-10 -31Q24 -24 19 0Q15 23 -8 37Q7 11 -10 -31Z"/>
	<path fill="#275b29" d="M-8 -26Q12 -27 14 -5Q17 16 1 21L-2 11Q8 1 -14 -17Z"/>
	"""
	for pos in [[-4,-15],[5,-1],[4,14]]:
		pod+='<g transform="translate(%d %d)">'%pos+"""
		<circle r="8.5" fill="#89c72e" stroke="#357629" stroke-width="1.8"/>
		<circle cy="-2" r="6.3" fill="#c2e841"/><circle cx="-1" cy="-5" r="2.6" fill="#ffffb3"/></g>"""
	for spot in [[40,56,28,.94],[94,59,-8,.84],[67,78,15,.89]]:
		out+='<g transform="translate(%d %d) rotate(%d) scale(%.2f)">'%spot+pod+"</g>"
	if id=="soy":
		for pair in [["45952f","af6d20"],["bbdd46","eeb23d"],["89c72e","f3a638"],["c2e841","ffe082"],["17492b","6e3a1c"],["357629","8e4923"],["275b29","864b20"]]:
			out=out.replace(pair[0],pair[1])
	return out

static func _flowers(id):
	var out=""
	var spots=[[36,41,-8,.86],[77,32,17,.92],[89,74,7,1.11],[44,83,-11,1.13]]
	var shade="#37549a"
	var mid="#7997ff"
	var light="#cbeaff"
	var count=5
	if id=="buckwheat":
		spots=[[33,44,8,.55],[57,24,37,.63],[87,35,63,.69],[61,48,7,.55],[33,75,14,.68],[65,88,18,.81],[94,68,17,.73]]
		shade="#a7545d"
		mid="#ffb0a8"
		light="#fffee3"
	if id=="sunflower":
		spots=[[65,52,7,1.65],[32,84,-20,.77]]
		shade="#994320"
		mid="#ff9b16"
		light="#ffea45"
		count=13
	var bloom=""
	for i in count:
		var petal='<g transform="rotate(%.3f) scale(%.2f 1)">'%[360.*i/count,.63 if id=="sunflower" else 1.]
		petal+='<path stroke="%s" stroke-width="2.8" fill="%s" d="M0 -3Q-26 -23 -5 -29Q4 -33 9 -24Q13 -15 0 -3Z"/>'%[shade,mid]
		petal+='<path fill="%s" d="M-2 -7Q-15 -21 -6 -26Q4 -31 7 -21L-1 -13Z"/>'%light
		bloom+=petal+"</g>"
	if id=="sunflower":
		bloom+='<circle r="15" fill="#86401d" stroke="#5b331c" stroke-width="2.3"/><circle cy="-1" r="11" fill="#a65a22"/>'
		for i in 25:
			var q=Vector2.from_angle(i*2.39996)*sqrt(i/25.)*13.
			bloom+='<circle cx="%.2f" cy="%.2f" r="1.3" fill="#ffc448"/>'%[q.x,q.y]
	else:bloom+='<circle r="7" fill="#ffb628" stroke="#9c551e" stroke-width="2"/><circle cy="-2" r="4" fill="#fffca8"/>'
	for p in spots:
		out+='<path stroke="#356a31" stroke-width="5" d="M62 103L%d %d"/>'%[p[0],p[1]]
	for p in spots:out+='<g transform="translate(%d %d) rotate(%d) scale(%.2f)">'%p+bloom+"</g>"
	return out

static func _vegetable(id):
	var out=""
	var fruit="""
	<path fill="#d7391c" stroke="#6c2727" stroke-width="3.8" d="M1 -17Q16 -30 23 -15L23 13Q17 34 10 27Q-4 40 -12 28Q-25 30 -23 5Q-35 -20 -13 -22Z"/>
	<path fill="#ff6724" d="M-5 -14Q15 -24 10 12Q8 25 0 28Q-15 28 -12 0Z M-16 -17Q-26 -11 -18 17ZM13 -14Q23 -27 20 9Z"/>
	<path fill="#ffcca1" d="M-9 1Q-10 -13 -3 -13L-5 4Z"/>
	<path fill="#79ad36" stroke="#275532" stroke-width="3" d="M-10 -30L-5 -33L2 -23L14 -20L4 -17L0 -10L-7 -17L-16 -18L-4 -22Z"/>"""
	if id=="radish":
		fruit="""
		<path fill="#e0dee4" stroke="#54395a" stroke-width="4" d="M0 -15Q33 -17 15 14Q6 33 -8 36L-2 28Q-30 14 -23 -5Q-19 -19 0 -15Z"/>
		<path fill="#fffde9" d="M-20 0Q-13 -22 11 -10Q21 2 -2 28Q-20 15 -20 0Z"/>
		<path fill="#cd91ae" d="M-21 1Q-19 -17 0 -14Q18 -16 19 0Q10 -7 -7 2Z"/>
		<path stroke="#b6a9ad" stroke-width="2.5" d="M-16 8L-10 9M11 9L3 9M-8 16L-1 16"/>
		<path fill="#88b928" stroke="#285937" stroke-width="3.5" d="M0 -12Q-30 -20 -25 -38L-11 -31Q-15 -51 -4 -52L4 -32Q13 -48 23 -37L14 -22Z"/>
		<path fill="#dae34d" d="M-19 -31L-3 -15L-6 -45L2 -21L17 -34L6 -16Z"/>"""
	for p in [[32,58,-25,.9],[88,59,26,.93],[55,83,13,1.08]]:
		out+='<g transform="translate(%d %d) rotate(%d) scale(%.2f)">'%p+fruit+"</g>"
	return out

static func _kale():
	var out=""
	for p in [[65,60,13,1.03],[65,61,65,1.],[65,62,-57,.94],[67,66,132,1.06],[65,64,-120,1.06],[64,74,-29,.92],[63,80,30,.89],[65,80,199,.66]]:
		out+='<g transform="translate(%d %d) rotate(%d) scale(%.2f)">'%p+"""
		<path stroke="#18433c" stroke-width="3.5" fill="#288961" d="M0 0Q-26 0 -18 -14Q-35 -23 -19 -31Q-29 -42 -10 -41Q-3 -59 11 -44Q25 -47 20 -30Q33 -24 18 -14Q22 -2 0 0Z"/>
		<path fill="#87c657" d="M0 0L-7 -14Q-19 -14 -16 -27L-7 -22Q-17 -34 -6 -37Q2 -53 12 -37Q20 -30 8 -28Q18 -26 12 -19L5 -18Z"/>
		<path fill="none" stroke="#dee882" stroke-width="2.5" d="M0 0L1 -39M0 -25L11 -33M0 -16L-13 -29"/></g>"""
	return out

func shape(id,stage,material):
	# Folded leaves and clusters use one indexed-by-species mesh in the valley.
	var h=[.14,.27,.44,.60][stage]
	var base=Vector3.UP*.05
	var radius=[.15,.24,.34,.43][stage]
	for i in (5+stage*2):
		var d=_rad(i*2.4)
		var rise=h*(.46+.31*absf(sin(i*3.702)))
		_blade(base,d,radius,rise,radius*(.35 if id=="kale" else .23),rise*.32,"1c633c","79bd3d")
	if stage>0:
		var n=1 if id=="sunflower" else 4
		for i in n:
			var d=_rad(i*2.39996)
			var stem=base+d*(.23 if n>1 else 0.)
			var tip=stem+UP*h*(1.15 if n==1 else .8+cos(i*5.6)*.18)
			if id in ["kale","radish"]:tip.y*=.47
			_band(_ring(stem,.026,4),_ring(tip,.016,4),"638838")
			_blade(stem.lerp(tip,.52),d,.18,h*.36,.075,.03,"347439","acd63a")
			if stage<2:continue
			if stage==2:
				_oval(tip,.05,.08,"aed13d","ebeb6d")
				continue
			match id:
				"flax","sunflower","buckwheat":
					var sunflower=id=="sunflower"
					var count=15 if sunflower else 6
					var size=.31 if sunflower else .154
					var petals=["eb7a21","ffda31"] if sunflower else (["466bc5","8bc2ff"] if id=="flax" else ["df7677","fff1df"])
					for j in count:
						var ray=_rad(TAU*j/count)
						_blade(tip,ray,size,.053,size*(.19 if sunflower else .35),-.019,petals[0],petals[1])
					_oval(tip+UP*.055,size*.45,size*.26,"743f23" if sunflower else "fc9c27","9f5829" if sunflower else "ffe368")
				"pea","soy":
					for j in 4:
						var bean=tip+d*(.054+sin(j)*.06)-UP*.061*j
						_oval(bean,.061,.057,"368534" if id=="pea" else "b77529","bade39" if id=="pea" else "ffda5a")
				"pepper":
					for j in 3:_oval(tip+_rad(j*2.094)*.045-UP*.1,.077,.139,"ed3424","ff8825")
				"radish":
					_oval(tip-UP*.069,.122,.176,"fff8da","e596c8")
					for j in 4:_blade(tip+UP*.07,_rad(j*1.57),.088,.22,.066,.03,"6aa63e","c2d94c")
				"kale":
					for j in 7:
						_blade(tip-UP*.08,_rad(j*.897),.169,.2-.04*sin(j),.112,.034,"1d7a54","76c777")
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	var uvs=PackedVector2Array()
	uvs.resize(points.size())
	uvs.fill(Vector2(0.,1.25))
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	var result=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	result.surface_set_material(0,material)
	return result

func _oval(p,r,h,c1,c2):
	var a=_ring(p-UP*h,.18*r,7)
	var b=_ring(p-UP*h*.5,.81*r,7)
	var c=_ring(p+UP*h*.44,r,7)
	_band(a,b,c1)
	_band(b,c,c1)
	_cap(c,p+UP*h,c2)
