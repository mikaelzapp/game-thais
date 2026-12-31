extends Node3D
## Additive extension. The old bank, its collisions and the terrain are never replaced.
const Bank=preload("res://scripts/nomade/forest_bank.gd")
const Fruit=preload("res://scripts/nomade/forest_fruit.gd")
const Solid=preload("res://scripts/nomade/forest_physics.gd")
var bank:=Bank.new()
var solid:=Solid.new()
var owner_rb
var enabled:=true
var live:=false
var key:=""
var detail_cells:Dictionary={}
var orchard:Dictionary={}
var poses:Array[Transform3D]=[]
var trees:Array=[]
var details:Array=[]
var fruits:Array=[]
var cards:Array[Transform3D]=[]
var uv_data:Array[Color]=[]
var billboard:QuadMesh
var batches:Dictionary={}
var groups:Dictionary={}
var pending:Array=[]
var excluded:Dictionary={}
var masked_roots:Dictionary={}
var root_nodes:Dictionary={}
var root_queue:Array=[]
var root_mats:Dictionary={}
var fruit_meshes:Dictionary={}
var target:Vector3
var previous_lod:=PackedInt32Array()
var quality:int
var visible_count:=0
var triangles:=0
var submitted:=0
var worst_job_us:=0
var inspection:=-1
var toggled:=true
var ready_ok:=false

static func cell(x:float,z:float,size:float) -> Vector2i:
	return Vector2i(floori(x/size),floori(z/size))

func setup(rb) -> bool:
	owner_rb=rb
	if not bank.open_forest():return false
	add_child(solid)
	if not solid.setup(bank):return false
	var more:Variant=bank.read_json(Bank.DIR+"details.json")
	var sockets:Variant=bank.read_json(Bank.DIR+"fruit.json")
	if not more is Array or not sockets is Array:return false
	details=more
	fruits=sockets
	trees=bank.flora
	previous_lod.resize(trees.size())
	previous_lod.fill(-1)
	billboard=QuadMesh.new()
	billboard.size=Vector2.ONE
	billboard.material=bank.far_mat
	bank.far_mat.set_shader_parameter("batched",true)
	var wood:ShaderMaterial=bank.materials["oak_1"].duplicate()
	wood.set_shader_parameter("root",true)
	wood.set_shader_parameter("gain",.78)
	var litter:=StandardMaterial3D.new()
	litter.albedo_color=Color("996439")
	litter.roughness=1.
	litter.cull_mode=BaseMaterial3D.CULL_DISABLED
	root_mats={"wood":wood,"leaves":litter}
	for id:String in Fruit.TYPES:fruit_meshes[id]=Fruit.make(id)
	for row:Array in trees:
		var pos:=Vector3(row[1],row[2],row[3])
		var scale_tree:float=row[5]
		var h:float=row[6]
		pos.y-=minf(.28,h*.018) if row[9]!="log" else .19*h
		poses.append(Transform3D(Basis(Vector3.UP,row[4]).scaled_local(Vector3.ONE*scale_tree),pos))
		var cfg:Array=bank.scale_map[row[0]]
		var size:float=cfg[2]
		cards.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale_tree*size),pos))
		uv_data.append(Color(cfg[3],cfg[4],cfg[0]/size+.5,cfg[1]/size+.5))
	for i in details.size():
		var row:Array=details[i]
		var region:=cell(row[1],row[3],24.)
		if not detail_cells.has(region):detail_cells[region]=[]
		detail_cells[region].append(i)
		var pos:=Vector3(row[1],row[2],row[3])
		pos.y-=minf(.04,row[6]*.063)
		poses.append(Transform3D(Basis(Vector3.UP,row[4]).scaled_local(Vector3.ONE*float(row[5])),pos))
	for i in fruits.size():
		var row:Array=fruits[i]
		var uid:String=row[0].get_slice("-",0)
		if not orchard.has(uid):orchard[uid]=[]
		orchard[uid].append(i)
		poses.append(Fruit.pose(row))
	ready_ok=true
	print("FOREST 01.7A ready ",bank.approved.size()," approved, ",trees.size()," objects, ",fruits.size()," fruit anchors")
	return true

func apply_exclusions(hidden:Dictionary,owners:Dictionary) -> void:
	solid.refresh(Vector3.ZERO,false)
	solid.cells.clear()
	solid.setup(bank)
	for i in masked_roots:
		if root_nodes.has(i):
			root_nodes[i].queue_free()
			root_nodes.erase(i)
	masked_roots.clear()
	excluded.clear()
	var removed:Dictionary={}
	for id:String in hidden:
		if id.begins_with("f"):excluded[id.substr(1)]=true
		if id.begins_with("d"):excluded[id.substr(1).to_int()]=true
		if not owners.has(id):continue
		var span:Array=owners[id]
		var i:int=span[0]
		var region:Array=bank.root_regions[i]
		var center:=Vector2(region[0],region[2])
		if not masked_roots.has(i):
			masked_roots[i]=[]
			removed[center]={}
			if root_nodes.has(i):
				root_nodes[i].queue_free()
				root_nodes.erase(i)
		masked_roots[i].append(span)
		for index:int in span[3]:removed[center][index]=true
	for c:Array in solid.cells:
		if not c[2]:
			c[1]=c[1].filter(func(row:Array)->bool:return not excluded.has(row[7]))
		elif removed.has(c[0]):
			var keep:Array=[]
			for j in c[1].size():
				if not removed[c[0]].has(j):keep.append(c[1][j])
			c[1]=keep
	key=""

func refresh(pos:Vector3) -> void:
	if not ready_ok:return
	var rb=owner_rb
	var on:bool=enabled and rb.active and rb.trees
	var focus:=pos.snapped(Vector3.ONE*5.)
	var next_key:=str(on,focus if on else Vector3.ZERO,rb.base.quality,rb.base.foliage,rb.plants)
	if key==next_key:return
	key=next_key
	live=on
	visible=on
	if quality!=rb.base.quality:
		quality=rb.base.quality
		for k:Vector4i in batches:
			var node:MultiMeshInstance3D=batches[k]
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k.y<2 and quality>0 and node.get_meta("tree") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	target=focus
	solid.refresh(pos,on)
	for material:ShaderMaterial in bank.crowns:material.set_shader_parameter("enabled",rb.base.foliage)
	if not on:
		pending.clear()
		root_queue.clear()
		for item:MultiMeshInstance3D in batches.values():item.hide()
		for node:MeshInstance3D in root_nodes.values():node.hide()
		return
	plan()

func add(id:String,l:int,region:Vector2i,i:int,dist:float) -> void:
	var k:=Vector4i(id.hash(),l,region.x,region.y)
	if not groups.has(k):groups[k]=[id,l,[],dist]
	groups[k][2].append(i)

func plan() -> void:
	var reach:float=[.72,1.,1.18,1.36][quality]
	var look=owner_rb.graphics
	var tuned:bool=look!=null and look.live
	if tuned and look.profile==4:reach=1.53
	groups.clear()
	for i in trees.size():
		var p:=poses[i].origin
		var row:Array=trees[i]
		if excluded.has(row[8]):continue
		var d:=p.distance_to(target)/reach
		var h:float=row[6]
		var span:=clampf(h,1.6,56.)
		var end:=minf(680.,26.+span*17.)
		if row[9]=="log":end=43.
		if d>end:continue
		var l:=0 if d<10.+span*1.09 else (1 if d<19.+span*1.69 else (2 if d<32.+span*2.86 else 3))
		if tuned:
			var prev:=previous_lod[i]
			if prev>=0 and absi(prev-l)==1:
				var border:float=[10.+span*1.09,19.+span*1.69,32.+span*2.86][mini(prev,l)]
				if absf(d-border)<minf(border*.09,5.):l=prev
			if quality==0:l=maxi(l,1)
			previous_lod[i]=l
		if l==3 and not owner_rb.base.foliage:l=2 if d<120. else 3
		var sector:=cell(p.x,p.z,96.)
		if l==3:add("portrait",3,sector,i,d)
		else:add(row[0],l,sector,i,d)
		if l==0 and d<19. and orchard.has(row[8]) and owner_rb.base.foliage:
			for f:int in orchard[row[8]]:
				add("fruit_"+row[0],0,sector,trees.size()+details.size()+f,d)
	if owner_rb.plants:
		var center:=cell(target.x,target.z,24.)
		var radius:=ceili(46.*reach/24.)
		for x in range(-radius,radius+1):
			for z in range(-radius,radius+1):
				var region:=center+Vector2i(x,z)
				for j:int in detail_cells.get(region,[]):
					if excluded.has(j):continue
					var i:int=trees.size()+j
					var d:=poses[i].origin.distance_to(target)/reach
					if d>42.:continue
					var l:=0 if d<6.5 else (1 if d<14. else (2 if d<24. else 3))
					add(details[j][0],l,cell(poses[i].origin.x,poses[i].origin.z,72.),i,d)
	pending.clear()
	for k:Vector4i in batches:
		if not groups.has(k):batches[k].hide()
	for k:Vector4i in groups:
		if batches.has(k) and batches[k].get_meta("ids")==groups[k][2]:
			batches[k].show()
		else:pending.append(k)
	pending.sort_custom(func(a:Vector4i,b:Vector4i)->bool:return groups[a][3]>groups[b][3])
	root_queue.clear()
	for i in bank.root_regions.size():
		var region:Array=bank.root_regions[i]
		var d:=target.distance_to(Vector3(region[0],region[1],region[2]))
		if d>(63.*reach+25.):
			if root_nodes.has(i):root_nodes[i].hide()
		elif root_nodes.has(i):root_nodes[i].show()
		else:root_queue.append([i,d])
	root_queue.sort_custom(func(a:Array,b:Array)->bool:return a[1]>b[1])

func grow_region(i:int) -> void:
	var data:Array=bank.root_regions[i]
	var span:Array=data[5]
	var begin:int=span[0]
	var bytes:=bank.root_data.slice(begin,begin+int(span[1])).decompress(int(span[2]),FileAccess.COMPRESSION_DEFLATE)
	# Collapse only triangles belonging to removed trees, in the decompressed copy.
	for span18:Array in masked_roots.get(i,[]):
		var p:=int(span18[1])*12
		var anchor:=bytes.slice(p,p+12)
		for v in range(p+12,p+int(span18[2])*12,12):
			for b in 12:bytes[v+b]=anchor[b]
	var mesh:=Bank.stream_mesh(bytes,data[3],root_mats)
	if not mesh:
		push_error("Invalid root surface")
		return
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_nodes[i]=node
	add_child(node)

func submit(k:Vector4i) -> void:
	var group:Array=groups[k]
	var id:String=group[0]
	var l:int=group[1]
	var indices:Array=group[2]
	var far:=id=="portrait"
	var node:MultiMeshInstance3D=batches.get(k)
	if not node:
		var mesh:Mesh
		if far:mesh=billboard
		elif id.begins_with("fruit_"):mesh=fruit_meshes[id.trim_prefix("fruit_")]
		elif bank.trees.has(id):mesh=bank.mesh_at(id,l)
		else:mesh=owner_rb.base.official.get_mesh(id,l)
		if not mesh or mesh.get_surface_count()==0:
			push_error("Missing forest mesh "+id)
			return
		node=MultiMeshInstance3D.new()
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=far
		mm.mesh=mesh
		node.multimesh=mm
		node.extra_cull_margin=55. if far else .36
		node.set_meta("cost",owner_rb.base.official.mesh_triangles(mesh) if mesh is ArrayMesh else (2 if far else 80))
		node.set_meta("tree",bank.trees.has(id))
		batches[k]=node
		add_child(node)
	node.set_meta("ids",indices)
	var mm:=node.multimesh
	if mm.instance_count!=indices.size():mm.instance_count=indices.size()
	for j in indices.size():
		var i:int=indices[j]
		if far:
			mm.set_instance_transform(j,cards[i])
			mm.set_instance_custom_data(j,uv_data[i])
		else:mm.set_instance_transform(j,poses[i])
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if l<2 and quality>0 and bank.trees.has(id) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.show()
	submitted+=1

func _process(_delta:float) -> void:
	if not live:return
	var start:=Time.get_ticks_usec()
	solid.fill()
	if not root_queue.is_empty():grow_region(root_queue.pop_back()[0])
	while not pending.is_empty() and Time.get_ticks_usec()-start<2300:
		submit(pending.pop_back())
	worst_job_us=maxi(worst_job_us,Time.get_ticks_usec()-start)

func stable() -> bool:
	return pending.is_empty() and solid.jobs.is_empty() and root_queue.is_empty()

func metrics() -> Dictionary:
	var total:=0
	var tris:=0
	var levels:=[0,0,0,0]
	if live:
		for k:Vector4i in batches:
			var node:MultiMeshInstance3D=batches[k]
			if not node.visible:continue
			var n:=node.multimesh.instance_count
			total+=n
			levels[k.y]+=n
			tris+=n*int(node.get_meta("cost"))
		for node:MeshInstance3D in root_nodes.values():
			if node.visible:tris+=owner_rb.base.official.mesh_triangles(node.mesh)
	return {"active":live,"submitted_instances":total,"lods":levels,"triangles":tris,"pending":pending.size()+root_queue.size()+solid.jobs.size(),"collision_shapes":solid.touched,"pool_reuse":solid.recycled,"max_job_us":worst_job_us}

func inspect(player) -> void:
	if not enabled:enabled=true
	var names:=bank.instructions.keys()
	inspection=(inspection+1)%names.size()
	var a:Array=bank.instructions[names[inspection]]
	player.leave_physics()
	player.global_position=owner_rb.island.to_global(Vector3(a[0],a[1],a[2]))-Vector3.UP*player.camera.position.y
	var d:Vector3=(Vector3(a[3],a[4],a[5])-Vector3(a[0],a[1],a[2])).normalized()
	player.rotation.y=atan2(-d.x,-d.z)
	player.pitch=asin(d.y)
	player.camera.rotation.x=player.pitch
	player.last_safe=player.global_position
	player.grass_notice=str(names[inspection]," · F10 próxima vista · F11 comparar floresta")
	player.grass_notice_time=Time.get_ticks_msec()+4000
	owner_rb.world.time_left=0.
