extends SceneTree
## Headless integration: shaders must still be checked in actual Forward+ rendering.
const World = preload("res://scripts/world.gd")
const Island = preload("res://scripts/island.gd")
var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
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
	if not world.ready_ok:
		quit(1)
		return
	world.set_process(false)
	check(world.islands.size()==16,"Quantidade de ilhas incorreta")
	check(world.material_library.textures.size()==17,"Quantidade de texturas incorreta")
	check(world.material_library.detail_textures.size()==14,"Quantidade de mapas NR incorreta")
	var ray_count: int = 0
	for island: Island in world.islands:
		var iid: String = str(island.data["id"])
		check(island.hydrology_ok,"Hidrografia ausente/invalida: "+iid)
		check(island.surface_material is ShaderMaterial,"Material de terreno ausente: "+iid)
		var mat: ShaderMaterial = island.surface_material as ShaderMaterial
		if mat != null:
			for param: String in ["ground_tex","soil_tex","rock_tex","sand_tex","accent_tex","snow_tex","ground_nr","soil_nr","rock_nr","sand_nr","accent_nr","snow_nr"]:
				check(mat.get_shader_parameter(param) is Texture2D,"Textura sem atribuicao: "+iid+"/"+param)
		var tested: int = 0
		for tile: Dictionary in island.tiles:
			var key: String = "%d_%d_0" % [int(tile["x"]),int(tile["z"])]
			if not island.water_index.has(key):
				continue
			var entries: Dictionary = island.water_index[key]
			var kind: String = "fresh" if entries.has("fresh") else "lava"
			if not entries.has(kind):
				continue
			# Verify that water swaps with the exact terrain LOD, never a collision body.
			for level in [3,2,1,0]:
				island.set_tile(tile,level,level==0)
				var node: MeshInstance3D = tile["node"] as MeshInstance3D
				var lk: String = "%d_%d_%d" % [int(tile["x"]),int(tile["z"]),level]
				var group: Node = node.get_node_or_null("WaterSurfaces")
				check((group!=null)==island.water_index.has(lk),"Agua/LOD divergente: "+iid+"/"+lk)
				if group!=null:
					for child: Node in group.get_children():
						check(child is MeshInstance3D and child.get_child_count()==0,"Colisao indevida em agua: "+iid)
			await physics_frame
			await physics_frame
			var span: Array = entries[kind]
			var offset: int = int(span[0])*3
			var a: Vector3 = Vector3(island.water_data[offset],island.water_data[offset+1],island.water_data[offset+2])
			var b: Vector3 = Vector3(island.water_data[offset+3],island.water_data[offset+4],island.water_data[offset+5])
			var c: Vector3 = Vector3(island.water_data[offset+6],island.water_data[offset+7],island.water_data[offset+8])
			var p: Vector3 = island.to_global((a+b+c)/3.0)
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(p+Vector3.UP*.3,p-Vector3.UP*31.0,1)
			var hit: Dictionary = island.get_world_3d().direct_space_state.intersect_ray(query)
			check(not hit.is_empty(),"Raycast sob agua falhou: "+iid)
			if not hit.is_empty():
				var pos: Vector3 = hit["position"]
				check(p.y-pos.y>=-.05 and p.y-pos.y<=30.0,"Profundidade fisica incoerente: "+iid)
				ray_count += 1
			island.unload(tile)
			await physics_frame
			tested += 1
			if tested>=3:
				break
		if iid!="ventos":
			check(tested>0,"Nenhuma amostra de agua encontrada: "+iid)
		print("Refinamento: ",iid," / amostras ",tested)
	print("Raycasts sob agua: ",ray_count," / Falhas: ",failures)
	world.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
