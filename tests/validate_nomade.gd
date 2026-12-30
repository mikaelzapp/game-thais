extends SceneTree
## Run in graphical Godot Forward+ (not headless). Existing validators test physical baseline.
const World=preload("res://scripts/world.gd")
const Island=preload("res://scripts/island.gd")
const Controller=preload("res://scripts/controller.gd")
var failures: int=0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool,message: String) -> void:
	if not ok:
		failures+=1
		push_error(message)
func run() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("VALIDAR_NOMADE requer renderizador grafico Forward+.")
		quit(1)
		return
	var scene: PackedScene=load("res://scenes/inspection.tscn") as PackedScene
	var world: World=scene.instantiate() as World
	root.add_child(world)
	# This validator exercises the 01.6.1 control. Reborn has its own physical tests.
	if world.reborn:world.reborn.set_enabled(false)
	await process_frame
	world.set_process(false)
	if not world.ready_ok or world.nomade==null or not world.nomade_assets.ok:
		push_error("01.6 nao inicializou; fallback original deve permanecer disponivel.")
		quit(1)
		return
	if "--ambientcg-required" in OS.get_cmdline_user_args():
		check(world.nomade_assets.ambientcg_active,"ambientCG não ativo; fallback não é aprovação PBR")
		if world.nomade_assets.ambientcg_active:
			var acg_ah: Texture2DArray=world.nomade_assets.terrain_mat.get_shader_parameter("albedo_height") as Texture2DArray
			var acg_nr: Texture2DArray=world.nomade_assets.terrain_mat.get_shader_parameter("normal_rough_ao") as Texture2DArray
			check(acg_ah!=null and acg_nr!=null and acg_ah.get_width()==world.nomade_assets.ambientcg_size and acg_nr.get_width()==world.nomade_assets.ambientcg_size and acg_ah.get_layers()==13 and acg_nr.get_layers()==13,"Arrays PBR ambientCG inválidos")
	if "--official-required" in OS.get_cmdline_user_args():
		check(world.nomade_assets.official.ready,"Biblioteca oficial incompleta; fallback nao e aprovacao")
		if world.nomade_assets.official.ready:
			for id: String in world.nomade_assets.official.IDS:
				for l in range(4):
					check(world.nomade_assets.official.get_mesh(id,l)!=null,"GLB/LOD invalido: "+id+"/"+str(l))
	var explorer: Controller=world.get_node("Explorer") as Controller
	explorer.set_process_unhandled_input(false)
	explorer.set_physics_process(false)
	var island: Island=world.nomade
	var original: Material=island.original_surface
	var others: Dictionary={}
	var light: String=world.atmosphere.title()
	var saved_micro: Array=world.micrograss.user_brushes.duplicate(true)
	var saved_carpet: Array=world.carpet.user_brushes.duplicate(true)
	for other: Island in world.islands:
		if other!=island:
			others[other.data["id"]]=[other.surface_material,other.proxy.material_override,other.nomade_assets]
	check(others.size()==15,"15 ilhas de controle")
	check(island.tiles.size()==6 and island.markers.get_child_count()==4,"Chunks/marcadores alterados")
	check(island.surface_material==world.nomade_assets.terrain_mat and island.surface_material!=original,"Shader local nao aplicado")
	for mark: int in range(4):
		check(float(island.reserved[mark].w)==[35.0,25.0,25.0,15.0][mark],"Reserva alterada")
	for key: String in world.nomade_assets.meshes:
		var mesh: ArrayMesh=world.nomade_assets.meshes[key]
		check(mesh.get_surface_count()==1 and mesh.surface_get_array_len(0)==int(world.nomade_assets.counts[key])*3,"Malha local invalida "+key)
	# Build exact six chunks, all four terrain LODs. Keep final LOD0 and its collision.
	for tile: Dictionary in island.tiles:
		for level: int in [3,2,1,0]:
			island.set_tile(tile,level,level==0)
			var mesh: Mesh=tile["node"].mesh
			check(mesh!=null and mesh.get_surface_count()>0 and island.ensure_visual(tile),"Superficie vazia LOD "+str(level))
			world.apply_debug(tile["node"],tile)
		check(is_instance_valid(tile["body"]),"Colisao ausente")
		check(tile["node"].material_override==world.nomade_assets.terrain_mat,"Material de chunk local incorreto")
	island.proxy.hide()
	island.region_active=true
	# Exercise the actual LOD0 resources of all 15 controls. No writes to brushes or geography.
	var controls: Array[Dictionary]=[]
	for other: Island in world.islands:
		if other==island:
			continue
		var tile: Dictionary=other.tiles[0]
		other.set_tile(tile,0,false)
		world.apply_debug(tile["node"],tile)
		other.build_vegetation(tile,true)
		var mi: MeshInstance3D=tile["node"]
		check(mi.mesh.get_surface_count()>0 and mi.material_override==other.surface_material and other.nomade_assets==null,"Control material")
		check(world.carpet.official_mesh(other,0)==null,"Bermuda escaped to "+str(other.data["id"]))
		controls.append({"tile":tile,"node":mi,"group":mi.get_node_or_null("Vegetacao"),"mat":mi.material_override})
	var bank=world.nomade_assets
	var official=bank.official
	var required: bool="--official-required" in OS.get_cmdline_user_args()
	var lookup: Dictionary={}
	for key: String in official.cache:
		lookup[official.cache[key]]=key.get_slice("/",0)
	if required and official.ready:
		for q in range(4):
			bank.quality=q
			bank.focus_key=""
			var planned: int=bank.plan_forest(island.tiles,island.vegetation_index,island.vegetation_data,Vector3(82,26,-34))
			check(planned<=int(bank.cfg["official_tree_triangle_cap"][q]) and bank.tree_levels.size()==354,"Tree cap or missing anchors")
			print("quality=",q," reserved=",planned," count=",bank.tree_levels.size())
		bank.quality=1
		bank.plan_forest(island.tiles,island.vegetation_index,island.vegetation_data,Vector3(82,26,-34))
	var physical: Array=[]
	for tile: Dictionary in island.tiles:
		physical.append(tile["body"])
		tile["nomade_tree_lod"]=0
		island.build_vegetation(tile,true)
	await physics_frame
	await physics_frame
	var new_trees: int=0
	var touched: Dictionary={}
	var ray_count: int=0
	var used: int=0
	for tile: Dictionary in island.tiles:
		var group: Node=tile["node"].get_node_or_null("Vegetacao")
		if group==null:
			continue
		for child: MultiMeshInstance3D in group.get_children():
			var mm: MultiMesh=child.multimesh
			var id: String=lookup.get(mm.mesh,"")
			if not id.is_empty():
				touched[id]=int(touched.get(id,0))+mm.instance_count
			if id in ["pine_tree_01","fir_tree_01","pine_sapling_medium"]:
				used+=mm.instance_count*official.mesh_triangles(mm.mesh)
				new_trees+=mm.instance_count
				for idx in range(mm.instance_count):
					var tr: Transform3D=mm.get_instance_transform(idx)
					var anchor: Vector3=tr.origin+Vector3.UP*.085*tr.basis.y.length()/1.08
					check(contact(island,anchor,.015),"Tree off support "+str(anchor))
					ray_count+=1
			elif not required and (str(child.name).begins_with("Nomade_pine_") or str(child.name).begins_with("Nomade_oak_")):
				new_trees+=mm.instance_count
	if required:
		check(new_trees==354,"Missing tree anchors")
		check(used<=int(bank.cfg["official_tree_triangle_cap"][1]),"Active tree cost")
		print("PASS tree anchors tested=",ray_count," active triangles=",used," tree cap=",bank.cfg["official_tree_triangle_cap"][1])
	else:
		check(new_trees>0,"Nenhuma arvore 01.6 instanciada")
	# Sample the new grass using a real dry triangle patch; no user:// write.
	var src: Dictionary=world.micrograss.source(island)
	check(not src.is_empty(),"Indice seco ausente")
	var tested: bool=false
	var grass_group: Node3D=Node3D.new()
	island.add_child(grass_group)
	for tile: Dictionary in island.tiles:
		for e: Array in src.get("index",{}).get("%d_%d" % [tile["x"],tile["z"]],[]):
			var records: Dictionary=world.micrograss.sample_patch(island,tile,e,.5,1.0,0,src)
			if records["grass"].size()<3:
				continue
			var repeat: Dictionary=world.micrograss.sample_patch(island,tile,e,.5,1.0,0,src)
			check(records["grass"]==repeat["grass"],"Distribuicao nao deterministica")
			var stat: Vector2i=world.micrograss.build_nomade_patch(grass_group,island,records["grass"],records["grass_colors"],{"nomade_lod":0,"nomade_limit":200000},0)
			if stat.x==0:
				continue
			check(stat.y<=200000,"Orcamento local ultrapassado")
			tested=true
			break
		if tested:
			break
	check(tested,"Nenhuma graminea 01.6 amostrada")
	check(world.carpet.material(island)==world.nomade_assets.carpet_mat,"Tapete local nao ativo")
	# Render in the actual scene. No FPS claim; inspect logs for shader compilation errors.
	explorer.inspect_nomade()
	await physics_frame
	await physics_frame
	var hit: Dictionary=explorer.ray_down(100)
	check(not hit.is_empty(),"Raycast do Nomade falhou")
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if "--ambientcg-capture" in OS.get_cmdline_user_args():
		var capture_dir: String=ProjectSettings.globalize_path("res://docs/screenshots/01_6_ambientcg")
		var capture_name: String="ambientcg" if world.nomade_assets.ambientcg_active else "procedural_01_6"
		check(DirAccess.make_dir_recursive_absolute(capture_dir)==OK,"Pasta de captura indisponível")
		var capture: Image=root.get_texture().get_image()
		check(capture!=null and not capture.is_empty() and capture.save_png(capture_dir+"/"+capture_name+".png")==OK,"Falha ao salvar captura gráfica real")
	if required and official.ready:
		for child: MultiMeshInstance3D in grass_group.get_children():
			var mm: MultiMesh=child.multimesh
			for i in range(mini(mm.instance_count,24)):
				check(contact(island,mm.get_instance_transform(i).origin,.03),"Micrograss support")
				ray_count+=1
		var close: Vector3=island.to_global(Vector3(56.25,23.3,-7.8125))
		world.carpet.force_refresh=true
		world.carpet.refresh(world.islands,close,1,true)
		var checked: int=0
		for item: Dictionary in world.carpet.jobs:
			if item["island"]!=island:
				continue
			var job: Dictionary=world.carpet.begin(item)
			while not world.carpet.step_work(job,400,Time.get_ticks_usec()+100000):
				pass
			if job["count"]==0:
				continue
			world.carpet.finish(job)
			var patch: Dictionary=world.carpet.active[item["key"]]
			var mm: MultiMesh=patch["node"].multimesh
			check(lookup.get(mm.mesh)=="grass_bermuda_01","Wrong carpet model")
			touched["grass_bermuda_01"]=mm.instance_count
			var buffer: PackedFloat32Array=mm.buffer
			for i in range(mm.instance_count):
				var p: Vector3=Vector3(buffer[i*16+3],buffer[i*16+7],buffer[i*16+11])
				check(contact(island,p,.014) and world.micrograss.allowed_root(island,p),"Bermuda outside dry support")
				checked+=1
			break
		check(checked>0,"No official dry patch")
		for id: String in official.IDS:
			check(touched.has(id),"Missing official instance "+id)
		print("Official instances in test ",JSON.stringify(touched)," samples=",ray_count+checked)
		bank.foliage=false
		bank.update_quality()
		check(official.crowns.size()==12,"Canopy materials")
		for crown: ShaderMaterial in official.crowns:
			check(not crown.get_shader_parameter("show_foliage"),"Foliage toggle")
		bank.foliage=true
		bank.update_quality()
		official.ready=false
		world.refresh_nomade_visual()
		check(world.carpet.official_mesh(island,0)==null and island.surface_material==bank.terrain_mat,"F8 rollback")
		official.ready=true
		world.refresh_nomade_visual()
		check(world.carpet.official_mesh(island,0)!=null,"F8 restore")
	grass_group.queue_free()
	world.nomade_assets.baseline=true
	world.refresh_nomade_visual()
	check(island.surface_material==original and island.proxy.material_override==original,"Rollback visual falhou")
	check(world.carpet.material(island)!=world.nomade_assets.carpet_mat,"Tapete original nao restaurado")
	for i: int in range(island.tiles.size()):
		check(island.tiles[i]["body"]==physical[i],"Rollback modificou colisao")
	for other: Island in world.islands:
		if other!=island:
			var refs: Array=others[other.data["id"]]
			check(other.surface_material==refs[0] and other.proxy.material_override==refs[1] and other.nomade_assets==refs[2],"Alteracao fora do Nomade")
	for c: Dictionary in controls:
		check(c["tile"]["node"]==c["node"] and c["node"].get_node_or_null("Vegetacao")==c["group"] and c["node"].material_override==c["mat"],"Grupo de outra ilha invalidado")
	check(controls.size()==15,"Controles insuficientes")
	print("Runtime controls=",controls.size()," terrain LODs=24 markers=",island.markers.get_child_count())
	check(world.atmosphere.title()==light,"Iluminacao global alterada")
	check(world.micrograss.user_brushes==saved_micro and world.carpet.user_brushes==saved_carpet,"Pinturas alteradas")
	world.nomade_assets.baseline=false
	world.refresh_nomade_visual()
	check(island.surface_material==world.nomade_assets.terrain_mat,"Retorno a 01.6 falhou")
	await RenderingServer.frame_post_draw
	print("Arvores 01.6 instanciadas no teste: ",new_trees,"; grama amostrada: ",tested)
	print("Falhas nomade: ",failures)
	world.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)

func contact(island: Island,p: Vector3,tolerance: float) -> bool:
	var world_point: Vector3=island.to_global(p)
	var query: PhysicsRayQueryParameters3D=PhysicsRayQueryParameters3D.create(world_point+Vector3.UP,world_point-Vector3.UP,1)
	var hit: Dictionary=island.get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and absf(hit["position"].y-world_point.y)<=tolerance
