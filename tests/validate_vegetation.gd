extends SceneTree
## Actual integration test. Forward+ graphical validation is separate.
const World = preload("res://scripts/world.gd")
const Island = preload("res://scripts/island.gd")
var failures: int = 0
func _initialize() -> void:
	call_deferred("run")
func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
func run() -> void:
	var scene: PackedScene = load("res://scenes/inspection.tscn") as PackedScene
	if scene == null:
		quit(1)
		return
	var world: World = scene.instantiate() as World
	root.add_child(world)
	await process_frame
	world.set_process(false)
	if not world.ready_ok or not world.vegetation_library.ok:
		push_error("Mundo ou biblioteca de vegetacao indisponivel")
		quit(1)
		return
	check(world.vegetation_library.meshes.size()==18,"Biblioteca de especies incompleta")
	check(world.vegetation_library.distant_meshes.size()==8,"Modelos distantes incompletos")
	check(world.material_library.detail_textures.size()==14,"Mapas NR ausentes")
	var samples: int = 0
	for island: Island in world.islands:
		var iid: String = str(island.data["id"])
		check(island.vegetation_ok,"Sidecar invalido: "+iid)
		var material: ShaderMaterial = island.surface_material as ShaderMaterial
		check(material != null,"Material ausente: "+iid)
		if material != null:
			for param: String in ["ground_nr","soil_nr","rock_nr","accent_nr","sand_nr","snow_nr"]:
				check(material.get_shader_parameter(param) is Texture2D,"NR ausente: "+iid+"/"+param)
		var tile: Dictionary = {}
		var at: int = -1
		for t: Dictionary in island.tiles:
			var key: String = "%d_%d_0_coarse" % [t["x"],t["z"]]
			var entries: Dictionary = island.vegetation_index.get(key,{})
			if entries.is_empty():
				continue
			var spans: Array = entries.values()
			var span: Array = spans[0]
			at = int(span[0])*7
			tile = t
			break
		check(not tile.is_empty(),"Nenhum chunk decorado: "+iid)
		if tile.is_empty():
			continue
		island.set_tile(tile,0,true)
		var expected: int = island.vegetation_count(tile,true)
		check(expected>0 and island.build_vegetation(tile,true)==expected,"Contagem incorreta: "+iid)
		check(island.vegetation_triangles(tile,true)>0,"Triangulos decorativos ausentes: "+iid)
		var node: MeshInstance3D = tile["node"] as MeshInstance3D
		var group: Node = node.get_node_or_null("Vegetacao")
		check(group!=null,"Grupo decorativo ausente: "+iid)
		if group!=null:
			var counted: int = 0
			for child: Node in group.get_children():
				check(child is MultiMeshInstance3D and child.get_child_count()==0,"Colisao indevida: "+iid)
				if child is MultiMeshInstance3D:
					counted += child.multimesh.instance_count
			check(counted==expected,"Instancias MultiMesh divergentes: "+iid)
		await physics_frame
		await physics_frame
		var p: Vector3 = island.to_global(Vector3(island.vegetation_data[at],island.vegetation_data[at+1],island.vegetation_data[at+2]))
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(p+Vector3.UP*2,p-Vector3.UP*2,1)
		var hit: Dictionary = island.get_world_3d().direct_space_state.intersect_ray(ray)
		check(not hit.is_empty(),"Solo fisico sob raiz ausente: "+iid)
		if not hit.is_empty():
			var h: Vector3 = hit["position"]
			check(absf(h.y-p.y)<.06,"Altura fisica de raiz divergente: "+iid)
			samples+=1
		for level in [1,2,3]:
			island.set_tile(tile,level,false)
			check(node.get_node_or_null("Vegetacao")==null,"Decoracao antiga retida: "+iid)
			var target: int = island.vegetation_count(tile,false)
			check(island.build_vegetation(tile,false)==target,"Vegetacao LOD divergente: "+iid)
			if level==3:
				check(target==0,"Decoracao indevida LOD3: "+iid)
		island.unload(tile)
		check(tile["node"]==null and int(tile["decor_count"])==0 and str(tile["decor_key"])=="","Descarregamento incompleto: "+iid)
		await process_frame
		print("Vegetacao: ",iid," / instancias no chunk de amostra: ",expected)
	world.queue_free()
	await process_frame
	print("Raycasts: ",samples," / Falhas de vegetacao: ",failures)
	quit(0 if failures==0 else 1)
