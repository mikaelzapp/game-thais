extends SceneTree
## Godot integration. Does not overwrite user brush data or benchmark results.
const World = preload("res://scripts/world.gd")
const Island = preload("res://scripts/island.gd")
const Carpet = preload("res://scripts/carpet_grass.gd")
const Refinement = preload("res://scripts/terrain_refinement.gd")
var failures: int = 0
func _initialize() -> void:
	call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value:
		failures+=1
		push_error(message)

func find_cell(world: World,island: Island) -> Dictionary:
	var src: Dictionary=world.micrograss.source(island)
	if src.is_empty():
		return {}
	var idx: Dictionary=src["index"]
	for tile: Dictionary in island.tiles:
		var entries: Array=idx.get("%d_%d" % [tile["x"],tile["z"]],[])
		if entries.is_empty():
			continue
		for entry: Array in entries:
			var near: Vector3=(Vector3(float(entry[3]),float(entry[4]),float(entry[5]))+Vector3(float(entry[6]),float(entry[7]),float(entry[8])))*.5
			if not world.micrograss.allowed_root(island,near):
				continue
			var cells: Dictionary={}
			# Populate cells from all neighbouring patches in the same original tile.
			for e: Array in entries:
				var lo: Vector3=Vector3(float(e[3]),float(e[4]),float(e[5]))
				var hi: Vector3=Vector3(float(e[6]),float(e[7]),float(e[8]))
				if island.distance_to_box(near,AABB(lo,hi-lo))<18.0:
					world.carpet.eligible_triangles(island,tile,e,src,near,8.0,cells)
			for item: Dictionary in cells.values():
				var cs: float=world.carpet.cell_size
				item["level"]=0
				item["box"]=AABB(Vector3(float(item["ix"])*cs,float(item["min_y"]),float(item["iz"])*cs),Vector3(cs,float(item["max_y"])-float(item["min_y"]),cs))
				var test: Dictionary=world.carpet.begin(item)
				while not world.carpet.step_work(test,4000,Time.get_ticks_usec()+10000000):
					pass
				if int(test["count"])>=10:
					return {"item":item,"job":test}
	return {}

func run() -> void:
	var scene: PackedScene=load("res://scenes/inspection.tscn") as PackedScene
	if scene==null:
		quit(1)
		return
	var world: World=scene.instantiate() as World
	root.add_child(world)
	await process_frame
	world.set_process(false)
	if not world.ready_ok or not world.carpet.ok:
		push_error("Mundo ou grama-tapete indisponivel")
		quit(1)
		return
	world.carpet.clear()
	check(Refinement.refine_arrays([],0)==null,"Refino aceitou array vazio")
	check(world.carpet.grids==[120,60,30],"Grades de densidade 01.5.1")
	check(world.carpet.models.size()==3,"Tres LODs de tapete")
	check(world.carpet.cost(0)==3 and world.carpet.cost(1)==1 and world.carpet.cost(2)==1,"Malhas de lamina divergentes")
	check(world.material_library.carpet_detail is Texture2D,"Textura de detalhe nao carregada")
	check(int(world.vegetation_library.near_cost.get("rock",0))==336,"Modelo de rocha refinado ausente")
	var rays: int=0
	var checked: int=0
	var eligible: int=0
	# Ensure deterministic testing independent of the user's manual edits.
	world.carpet.brushes=[]
	for island: Island in world.islands:
		var iid: String=str(island.data["id"])
		var tile: Dictionary=island.tiles[0]
		for level in [0,1,2,3]:
			island.set_tile(tile,level,level==0)
			var base: ArrayMesh=tile["base_mesh"] as ArrayMesh
			var node: MeshInstance3D=tile["node"] as MeshInstance3D
			if base==null or base.get_surface_count()==0 or node.mesh==null or node.mesh.get_surface_count()==0:
				check(false,"Malha vazia: "+iid+" LOD "+str(level))
				continue
			var original: int=base.surface_get_array_index_len(0)
			var visual: int=node.mesh.surface_get_array_index_len(0)
			var ratio: int=[3,2,1,1][level]
			check(visual==original*ratio,"Triangulacao divergente: "+iid+" LOD "+str(level))
			var base_arrays: Array=base.surface_get_arrays(0)
			var render_arrays: Array=node.mesh.surface_get_arrays(0)
			var va: PackedVector3Array=base_arrays[Mesh.ARRAY_VERTEX]
			var vb: PackedVector3Array=render_arrays[Mesh.ARRAY_VERTEX]
			check(vb.slice(0,va.size())==va,"Vertice original movido: "+iid)
			if level==0:
				var body: StaticBody3D=tile["body"] as StaticBody3D
				if not is_instance_valid(body):
					check(false,"Corpo fisico ausente: "+iid)
					continue
				var shape: CollisionShape3D=body.get_child(0) as CollisionShape3D
				var concave: ConcavePolygonShape3D=shape.shape as ConcavePolygonShape3D
				check(concave!=null and concave.get_faces().size()==base.get_faces().size(),"Colisao aumentada indevidamente: "+iid)
				# Reproduce the reported zero-surface mesh; the visual fallback must keep physics.
				node.mesh=ArrayMesh.new()
				check(island.ensure_visual(tile) and node.mesh==base and tile["body"]==body,"Recuperacao de malha vazia falhou: "+iid)
				island.detail_enabled=false
				island.set_tile(tile,0,true)
				check(tile["body"]==body and node.mesh==base,"Alternancia visual alterou corpo: "+iid)
				island.detail_enabled=true
				island.set_tile(tile,0,true)
				check(tile["body"]==body,"Alternancia visual recriou corpo: "+iid)
		island.unload(tile)
		await physics_frame
		checked+=1
		if float(world.carpet.profile(island).get("coverage",0))<=0:
			print("PASS geometria / tapete excluido: ",iid)
			continue
		var result: Dictionary=find_cell(world,island)
		check(not result.is_empty(),"Sem celula de amostra: "+iid)
		if result.is_empty():
			continue
		var item: Dictionary=result["item"]
		var sample: Dictionary=result["job"]
		var again: Dictionary=world.carpet.begin(item)
		while not world.carpet.step_work(again,4000,Time.get_ticks_usec()+10000000):
			pass
		check(sample["count"]==again["count"] and sample["buffer"]==again["buffer"],"Determinismo de celula: "+iid)
		tile=item["tile"]
		island.set_tile(tile,0,true)
		island.proxy.hide()
		var node: MeshInstance3D=tile["node"] as MeshInstance3D
		node.show()
		await physics_frame
		await physics_frame
		var data: PackedFloat32Array=sample["buffer"]
		for i in range(10):
			var at: int=i*16
			var up: Vector3=Vector3(data[at+1],data[at+5],data[at+9])
			var origin: Vector3=Vector3(data[at+3],data[at+7],data[at+11])
			var p: Vector3=origin+up.normalized()*.002
			check(up.length()*.04>=.01799 and up.length()*.04<=.04501,"Altura de lamina invalida: "+iid)
			check(world.micrograss.allowed_root(island,p) and world.micrograss.eligible_point(island,p),"Apoio ou reserva invalida: "+iid)
			var pos: Vector3=island.to_global(p)
			var ray: PhysicsRayQueryParameters3D=PhysicsRayQueryParameters3D.create(pos+Vector3.UP*2,pos-Vector3.UP*2,1)
			var hit: Dictionary=island.get_world_3d().direct_space_state.intersect_ray(ray)
			check(not hit.is_empty(),"Raycast do tapete falhou: "+iid)
			if not hit.is_empty():
				var h: Vector3=hit["position"]
				check(absf(h.y-pos.y)<.06,"Lamina fora do solo: "+iid)
				rays+=1
		var box: AABB=item["box"]
		var center: Vector3=box.get_center()
		world.carpet.brushes=[{"island":iid,"x":center.x,"z":center.z,"radius":40.0,"mode":"erase"}]
		var erased: Dictionary=world.carpet.begin(item)
		while not world.carpet.step_work(erased,4000,Time.get_ticks_usec()+10000000):
			pass
		check(int(erased["count"])==0,"Pincel de limpeza ignorado: "+iid)
		world.carpet.brushes.append({"island":iid,"x":center.x,"z":center.z,"radius":40.0,"mode":"add"})
		var added: Dictionary=world.carpet.begin(item)
		while not world.carpet.step_work(added,4000,Time.get_ticks_usec()+10000000):
			pass
		check(int(added["count"])>=int(sample["count"]),"Pincel de reforco ignorado: "+iid)
		world.carpet.brushes=[]
		var key: String=item["key"]
		world.carpet.desired[key]=item
		world.carpet.finish(sample)
		check(world.carpet.active.has(key),"MultiMesh de tapete nao criado: "+iid)
		if world.carpet.active.has(key):
			var batch: MultiMeshInstance3D=world.carpet.active[key]["node"] as MultiMeshInstance3D
			check(batch.multimesh.instance_count==int(sample["count"]) and batch.get_child_count()==0,"MultiMesh ou colisao decorativa divergente: "+iid)
		island.set_tile(tile,1,false)
		world.carpet.recount()
		check(not world.carpet.active.has(key),"Tapete retido apos mudanca de LOD: "+iid)
		island.unload(tile)
		world.carpet.clear()
		world.micrograss.sources.erase(iid)
		eligible+=1
		print("PASS geometria e tapete: ",iid," / ",sample["count"]," laminas")
		await process_frame
	check(checked==16,"Quantidade de ilhas geometricas")
	check(eligible==11,"Quantidade de ilhas com tapete")
	world.queue_free()
	await process_frame
	print("Ilhas geometricas: ",checked," / tapete: ",eligible," / raycasts: ",rays," / Falhas tapete: ",failures)
	quit(0 if failures==0 else 1)
