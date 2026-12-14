extends RefCounted
## Build a tapered solid just once, then stamp that shape into flat shaded
## panels. One draw per model (plus outline on close-ups), even for a palace.
const Shapes=preload("res://src/decor_shapes.gd")
var builder=Shapes.new()
var rings={}
var designs={}
var clockworks={}
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var indices=PackedInt32Array()

func _unit(n:int,ratio:float):
	var key=Vector2(n,ratio)
	if rings.has(key):return rings[key]
	var bottom=PackedVector3Array()
	var top=PackedVector3Array()
	var verts=PackedVector3Array()
	var norms=PackedVector3Array()
	var idx=PackedInt32Array()
	for j in n:
		var t=PI*(2*j+1)/n
		var v=Vector3(cos(t),0,sin(t))*.5/cos(PI/n)
		bottom.append(v-Vector3.UP*.5)
		top.append(v*ratio+Vector3.UP*.5)
	verts.append_array(bottom)
	verts.append_array(top)
	for j in n:norms.append(Vector3.DOWN)
	for j in n:norms.append(Vector3.UP)
	for j in range(1,n-1):
		idx.append_array(PackedInt32Array([0,j+1,j,n,n+j,n+j+1]))
	for j in n:
		var next=(j+1)%n
		var v=verts.size()
		var norm=(top[j]-bottom[j]).cross(bottom[next]-bottom[j]).normalized()
		verts.append_array(PackedVector3Array([bottom[j],bottom[next],top[next],top[j]]))
		for i in 4:norms.append(norm)
		idx.append_array(PackedInt32Array([v,v+1,v+2,v,v+2,v+3]))
	rings[key]=[verts,norms,idx]
	return rings[key]

func _panel(part,pivot):
	var unit=_unit(part[2],part[3])
	var mat:Transform3D=part[0]
	mat.origin-=pivot
	var first=vertices.size()
	var tint:Color=part[1]
	vertices.append_array(mat*unit[0])
	var normal_matrix:Basis=mat.basis.inverse().transposed()
	var u:PackedVector3Array=unit[1]
	var shape:PackedInt32Array=unit[2]
	for j in u.size():
		normals.append((normal_matrix*u[j]).normalized())
		colors.append(tint)
	for i in shape:indices.append(i+first)

func _stamp(solids,pivot=Vector3.ZERO):
	vertices.clear()
	normals.clear()
	colors.clear()
	indices.clear()
	for part in solids:_panel(part,pivot)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func shape(id:int,bud=false)->ArrayMesh:
	var key=id if not bud else -id-1
	if designs.has(key):return designs[key]
	var mesh=_stamp(builder.build(id,bud))
	if designs.size()>=128:designs.erase(designs.keys()[0])
	designs[key]=mesh
	return mesh

func live(id:int):
	if clockworks.has(id):return clockworks[id]
	var solids=builder.build(id)
	var result={}
	if builder.motions.is_empty():
		result={"mesh":shape(id),"joints":[]}
	else:
		var still=[]
		var joints=[]
		var cursor=0
		for motion in builder.motions:
			still.append_array(solids.slice(cursor,motion[0]))
			var runs=solids.slice(motion[0],motion[1])
			var local=_stamp(runs,motion[2])
			joints.append([motion[3],motion[2],local])
			cursor=motion[1]
		still.append_array(solids.slice(cursor))
		result={"mesh":_stamp(still),"joints":joints}
	if clockworks.size()>=72:clockworks.erase(clockworks.keys()[0])
	clockworks[id]=result
	return result
