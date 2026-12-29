extends RefCounted
## Visual-only triangulation. Retains every original edge, water plane and collision face.
## A triangle is split at its centroid, on its original plane. No heightfield is invented.
static func refine_arrays(source: Array, level: int) -> ArrayMesh:
	if level<0 or level>1 or source.size()!=Mesh.ARRAY_MAX:
		return null
	# Submit only known CPU terrain channels; no stale optional attributes from GPU readback.
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	for channel: int in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_INDEX]:
		arrays[channel]=source[channel]
		if arrays[channel]==null:
			return null
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var masks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var old: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var original_count: int = v.size()
	if original_count==0 or normals.size()!=original_count or colors.size()!=original_count or masks.size()!=original_count or old.is_empty() or old.size()%3!=0:
		return null
	for index: int in old:
		if index<0 or index>=original_count:
			return null
	var faces: int = int(old.size()/3.0)
	var splits: int = faces if level==0 else ceili(float(faces)*.5)
	v.resize(original_count+splits)
	normals.resize(original_count+splits)
	colors.resize(original_count+splits)
	masks.resize(original_count+splits)
	var indices: PackedInt32Array = PackedInt32Array()
	indices.resize(old.size()+splits*6)
	var cursor: int = 0
	var next: int = original_count
	for face in range(faces):
		var a: int = old[face*3]
		var b: int = old[face*3+1]
		var c: int = old[face*3+2]
		if level==1 and face%2==1:
			indices[cursor]=a;indices[cursor+1]=b;indices[cursor+2]=c
			cursor+=3
			continue
		v[next]=(v[a]+v[b]+v[c])/3.0
		var smooth: Vector3 = normals[a]+normals[b]+normals[c]
		normals[next]=smooth.normalized() if smooth.length_squared()>.000001 else normals[a]
		colors[next]=(colors[a]+colors[b]+colors[c])/3.0
		masks[next]=(masks[a]+masks[b]+masks[c])/3.0
		indices[cursor]=a;indices[cursor+1]=b;indices[cursor+2]=next
		indices[cursor+3]=b;indices[cursor+4]=c;indices[cursor+5]=next
		indices[cursor+6]=c;indices[cursor+7]=a;indices[cursor+8]=next
		cursor+=9
		next+=1
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV2]=masks
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh if mesh.get_surface_count()>0 else null
