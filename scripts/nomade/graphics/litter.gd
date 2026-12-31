@tool
extends Node3D
## Every position is bound to the immutable LOD0 surface and to its source tree.
var cells:Dictionary={}
var pools:Array[MultiMeshInstance3D]=[]
var shapes:Array[Mesh]=[]
var last:=""
var submitted:=0
var triangles:=0
func create_piece(kind:int) -> Mesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings:Array=[
		[[.001,0],[.021,.012],[.029,.032],[.034,.051],[.029,.077],[.021,.093],[.009,.112],[.001,.114]],
		[[.001,0],[.057,.004],[.047,.029],[.027,.045],[.001,.048]],
		[[.001,0],[.009,.003],[.008,.13],[.004,.23],[.001,.24]],
		[[.001,0],[.015,.004],[.01,.067],[.047,.062],[.065,.069],[.058,.087],[.032,.107],[.001,.112]]
	][kind]
	var n:int=[13,7,5,12][kind]
	for j in rings.size():
		for i in n:
			var phase:=TAU*i/n
			var wobble:=sin(i*52.+j*.5)
			var scale:=1.+.16*wobble
			if kind==0:scale+=.23*sin(i*3.1+j*2.92)
			var r:float=rings[j][0]*scale
			var p:=Vector3(cos(phase)*r,rings[j][1],sin(phase)*r)
			if kind==0:p=Vector3(p.x,p.z+.021,p.y-.057)
			if kind==2:p=Vector3(p.x+.011*sin(j*2.),p.z+.006,p.y-.116)
			if kind==3:p.x+=.009*sin(float(j)*.5)
			if kind==1:p.x*=1.43
			var c:=Color(["834825","77726a","664633","d3b78a"][kind])
			if kind==3 and j>=4:c=Color("b85422")
			st.set_color(c.darkened(clampf(.18-.18*wobble+.14*float(j==0),0.,.5)))
			st.add_vertex(p)
			if j>0:
				var a:=(j-1)*n+i
				var b:=(j-1)*n+(i+1)%n
				for index:int in [a,b,a+n,b,b+n,a+n]:st.add_index(index)
	st.generate_normals()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.87
	st.set_material(mat)
	return st.commit()

func setup(rows:Array) -> void:
	for kind in 4:shapes.append(create_piece(kind))
	for q:Array in rows:
		var k:=Vector2i(floori(q[2]/16.),floori(q[4]/16.))
		if not cells.has(k):cells[k]=[]
		cells[k].append(q)

func update(pos:Vector3,quality:int,density:float,hidden:Dictionary,forest:bool) -> void:
	var focus:=Vector2i(floori(pos.x/8.),floori(pos.z/8.))
	var next:=str(focus,quality,density,forest,hash(hidden),pos.y>75.)
	if next==last:return
	last=next
	var groups:Dictionary={}
	var reach:float=[11.,21.,27.,33.,39.][quality]
	for k:Vector2i in cells:
		var center:=Vector2(k)*16.+Vector2.ONE*8.
		if center.distance_to(Vector2(pos.x,pos.z))>reach+12.:continue
		for q:Array in cells[k]:
			if hidden.has(q[0]) or (not forest and q[0].begins_with("f")):continue
			var p:=Vector3(q[2],q[3],q[4])
			if p.distance_to(pos)>reach or float(hash(p)%100)/100.>density:continue
			var t:=Vector3i(k.x,k.y,int(q[1]))
			if not groups.has(t):groups[t]=[]
			var b:=Basis(Quaternion(Vector3.UP,Vector3(-float(q[7]),1.,-float(q[8])).normalized()))*Basis(Vector3.UP,q[5])
			groups[t].append(Transform3D(b.scaled(Vector3.ONE*float(q[6])),p-Vector3.UP*.003))
	submitted=0
	triangles=0
	var i:=0
	for t:Vector3i in groups:
		if i==pools.size():
			var node:=MultiMeshInstance3D.new()
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
			pools.append(node)
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=shapes[t.z]
		mm.instance_count=groups[t].size()
		for j in mm.instance_count:mm.set_instance_transform(j,groups[t][j])
		pools[i].multimesh=mm
		pools[i].show()
		i+=1
		submitted+=mm.instance_count
		triangles+=mm.mesh.surface_get_array_index_len(0)/3*mm.instance_count
	for j in range(i,pools.size()):pools[j].hide()
