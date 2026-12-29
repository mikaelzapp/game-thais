extends SceneTree
const World = preload("res://scripts/world.gd")
const Island = preload("res://scripts/island.gd")
var failures: int = 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)
func run() -> void:
	var scene: PackedScene = load("res://scenes/inspection.tscn") as PackedScene
	if scene==null:
		quit(1)
		return
	var world: World = scene.instantiate() as World
	root.add_child(world)
	await process_frame
	world.set_process(false)
	if not world.ready_ok or not world.micrograss.ok:
		push_error("Mundo ou micrograma indisponivel")
		quit(1)
		return
	world.micrograss.clear()
	check(world.micrograss.models.size()==3,"Tres LODs de micrograma obrigatorios")
	var rays: int = 0
	var islands_ok: int = 0
	var expected_enabled: int = 0
	for island: Island in world.islands:
		var iid: String = str(island.data["id"])
		var p: Dictionary = world.micrograss.profile(island)
		if float(p.get("density",0))<=0:
			check(world.micrograss.source(island).is_empty(),"Micrograma em ilha proibida: "+iid)
			continue
		expected_enabled += 1
		var src: Dictionary = world.micrograss.source(island)
		check(not src.is_empty(),"Indice micrograma invalido: "+iid)
		if src.is_empty():
			continue
		var tile: Dictionary = {}
		var entry: Array = []
		var samples: Dictionary = {}
		var idx: Dictionary = src["index"]
		for t: Dictionary in island.tiles:
			for e: Array in idx.get("%d_%d" % [t["x"],t["z"]],[]):
				var rec: Dictionary = world.micrograss.sample_patch(island,t,e,2.0,1.0,0,src)
				if rec["grass"].size()>=10:
					tile=t
					entry=e
					samples=rec
					break
			if not tile.is_empty():
				break
		check(not tile.is_empty(),"Sem amostra seca: "+iid)
		if tile.is_empty():
			continue
		var again: Dictionary = world.micrograss.sample_patch(island,tile,entry,2.0,1.0,0,src)
		check(samples["grass"]==again["grass"] and samples["flowers"]==again["flowers"],"Determinismo local: "+iid)
		island.set_tile(tile,0,true)
		island.proxy.hide()
		var node: MeshInstance3D = tile["node"] as MeshInstance3D
		node.show()
		await physics_frame
		await physics_frame
		for i in range(10):
			var tr: Transform3D = samples["grass"][i]
			var local: Vector3 = tr.origin+tr.basis.y.normalized()*.015
			check(world.micrograss.allowed_root(island,local),"Raiz dentro de reserva: "+iid)
			check(world.micrograss.eligible_point(island,local),"Raiz fora de triangulo seco: "+iid)
			var root_world: Vector3 = island.to_global(local)
			var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(root_world+Vector3.UP*2,root_world-Vector3.UP*2,1)
			var hit: Dictionary = island.get_world_3d().direct_space_state.intersect_ray(ray)
			check(not hit.is_empty(),"Raycast micrograma sem solo: "+iid)
			if not hit.is_empty():
				var h: Vector3 = hit["position"]
				check(absf(h.y-root_world.y)<.08,"Raiz suspensa: "+iid)
				rays += 1
		# In-memory brush validation; never changes the user's brush file.
		var first: Transform3D = samples["grass"][0]
		var c: Vector3 = first.origin
		var saved: Array = world.micrograss.brushes.duplicate()
		world.micrograss.brushes.append({"island":iid,"x":c.x,"z":c.z,"radius":40.0,"mode":"erase"})
		var erased: Dictionary = world.micrograss.sample_patch(island,tile,entry,2.0,1.0,0,src)
		check(erased["grass"].size()<samples["grass"].size(),"Pincel de limpeza ignorado: "+iid)
		world.micrograss.brushes.append({"island":iid,"x":c.x,"z":c.z,"radius":40.0,"mode":"add"})
		var restored: Dictionary = world.micrograss.sample_patch(island,tile,entry,2.0,1.8,0,src)
		check(restored["grass"].size()>erased["grass"].size(),"Pincel de reforco ignorado: "+iid)
		world.micrograss.brushes=saved
		var key: String = "test/"+iid
		var a: AABB = AABB(Vector3(float(entry[3]),float(entry[4]),float(entry[5])),Vector3(float(entry[6])-float(entry[3]),float(entry[7])-float(entry[4]),float(entry[8])-float(entry[5])))
		world.micrograss.build_patch({"key":key,"island":island,"tile":tile,"entry":entry,"bounds":a,"level":0,"density":2.0,"boost":1.0})
		var group: Node = node.get_node_or_null("Micrograma_%s" % int(entry[0]))
		check(group!=null,"Grupo de micrograma ausente: "+iid)
		if group!=null:
			for child: Node in group.get_children():
				check(child is MultiMeshInstance3D and child.get_child_count()==0,"Colisao/instanciamento indevido: "+iid)
		island.set_tile(tile,1,false)
		check(node.get_node_or_null("Micrograma_%s" % int(entry[0]))==null,"Micrograma antigo retido apos LOD: "+iid)
		world.micrograss.recount()
		check(not world.micrograss.active.has(key),"Registro antigo retido: "+iid)
		island.unload(tile)
		world.micrograss.sources.erase(iid)
		islands_ok += 1
		await process_frame
		print("PASS amostra micrograma: ",iid," / ",samples["grass"].size()," tufos")
	check(islands_ok==expected_enabled,"Ilhas de micrograma incompletas")
	world.micrograss.clear()
	world.queue_free()
	await process_frame
	print("Ilhas de micrograma: ",islands_ok," / Raycasts: ",rays," / Falhas micrograma: ",failures)
	quit(0 if failures==0 else 1)
