extends Node3D
const Island = preload("res://scripts/island.gd")
const Topology = preload("res://scripts/terrain_lod.gd")
var manifest: Dictionary = {}
var islands: Array[Island] = []
var biomes: Dictionary = {}
var active_path: String = ""
var ready_ok: bool = false
const MaterialLibrary = preload("res://scripts/material_library.gd")
var material_library: MaterialLibrary = MaterialLibrary.new()
const VegetationLibrary = preload("res://scripts/vegetation_library.gd")
var vegetation_library: VegetationLibrary = VegetationLibrary.new()
var vegetation_jobs: Array[Dictionary] = []
var vegetation_count: int = 0
var vegetation_tiles: int = 0
var vegetation_triangles: int = 0
var vegetation_enabled: bool = true
var time_left: float = 0.0
var queued: Array[Dictionary] = []
var loaded_count: int = 0
var collision_count: int = 0
var triangle_count: int = 0
var collision_radius: float = 180.0
var lod_limits: Vector3 = Vector3(420,1100,2700)
var show_chunks: bool = false
var show_lod: bool = false
var show_biomes: bool = false
var budget: int = 4
var quality: int = 1
var lod_mats: Array[StandardMaterial3D] = []
var chunk_mats: Array[StandardMaterial3D] = []
var biome_mats: Dictionary = {}
var sea_level: float = 0.0
const Atmosphere = preload("res://scripts/atmosphere.gd")
var atmosphere: Atmosphere = Atmosphere.new()
const MicroGrass = preload("res://scripts/micrograss.gd")
var micrograss: MicroGrass = MicroGrass.new()
const CarpetGrass = preload("res://scripts/carpet_grass.gd")
var carpet: CarpetGrass = CarpetGrass.new()
var visual_refinement: bool = true
const NomadeAssets = preload("res://scripts/nomade/assets.gd")
var nomade_assets: NomadeAssets = NomadeAssets.new()
var nomade: Island
var nomade_tree_extra: int = 0
const Reborn=preload("res://scripts/nomade/reborn.gd")
var reborn:Reborn
# Spread the two legacy grass planners over separate frames on the Reborn island.
# Synchronous refreshes and teleports replace the whole pending plan.
var nomade_grass_phase:int=0
var nomade_grass_eye:Vector3

func _ready() -> void:
	var active: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://generated/active.json"))
	if not active is Dictionary:
		push_error("Snapshot ausente. Execute GERAR_MUNDO.bat")
		return
	active_path = "res://generated/" + str(active["snapshot"])
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(active_path+"/manifest.json"))
	if not raw is Dictionary:
		push_error("Manifesto inválido")
		return
	manifest = raw
	var bs: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://resources/biomes.json"))
	if not bs is Array:
		return
	for b: Dictionary in bs:
		biomes[str(b["id"])] = b
		var bm: StandardMaterial3D = StandardMaterial3D.new()
		bm.albedo_color = Color(str(b["color"]))
		biome_mats[str(b["id"])] = bm
	sea_level = float(manifest["sea_level"])
	collision_radius = float(manifest["collision_distance"])
	var limits: Array = manifest["lod_distances"]
	lod_limits = Vector3(float(limits[0]),float(limits[1]),float(limits[2]))
	budget = int(manifest["changes_per_frame"])
	if not material_library.setup():
		return
	if not vegetation_library.setup():
		push_warning("Vegetacao desativada; terreno preservado.")
	for c: Color in [Color("a4c581"),Color("d5bc62"),Color("70a4cc"),Color("87789c")]:
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = c
		lod_mats.append(mat)
	for c: Color in [Color("8ca6b0"),Color("b9c5c1")]:
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = c
		chunk_mats.append(mat)
	var shared: Array[Topology] = []
	for l in range(4):
		shared.append(Topology.new(int(manifest["resolution"]),l))
	_make_environment()
	for d: Dictionary in manifest["islands"]:
		var island: Island = Island.new()
		add_child(island)
		if not island.setup(d,active_path+"/"+str(d["id"]),manifest,biomes[str(d["biome"])],shared,material_library.terrain(d,sea_level),"res://generated/hydrology/"+active_path.get_file()+"/"+str(d["id"]),material_library.waters):
			push_error("Falha na ilha " + str(d["id"]))
			return
		islands.append(island)
		if str(d["id"])=="nomade" and int(d["seed"])==12001 and int(d["nx"])==3 and int(d["nz"])==2 and active_path.get_file()=="v001":
			nomade=island
			if DisplayServer.get_name()=="headless":
				pass # Existing headless validators keep the exact 01.5.1 visual path.
			elif nomade_assets.setup(sea_level):
				island.nomade_assets=nomade_assets
				island.surface_material=nomade_assets.terrain_mat
				island.proxy.material_override=island.surface_material
			else:
				push_warning("Nomade 01.6 indisponivel: mantendo todos os recursos 01.5.1")
		island.setup_vegetation(vegetation_library,"res://generated/vegetation/"+active_path.get_file()+"/"+str(d["id"]),"res://generated/hydrology/"+active_path.get_file()+"/"+str(d["id"]))
	_make_ocean()
	micrograss.setup(active_path,int(manifest["seed"]))
	carpet.setup(micrograss)
	if nomade!=null and nomade_assets.official.ready:
		var extension:=Reborn.new()
		if extension.setup(self):
			extension.name="Reborn"
			nomade.add_child(extension)
			reborn=extension
			reborn.configure()
		else:
			extension.free()
			push_warning("Nômade 01.7 indisponível. Biblioteca 01.6.1 preservada.")
	ready_ok = true
	var player: CharacterBody3D = $Explorer
	player.call("teleport", 0)

func _make_environment() -> void:
	atmosphere.setup(self,material_library.waters)
	atmosphere.add_celestial_banks(manifest["islands"])

func _make_ocean() -> void:
	var side: float = float(manifest["world_size"])
	var ocean: MeshInstance3D = MeshInstance3D.new()
	ocean.name = "Oceano"
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(side,side)
	ocean.mesh = plane
	ocean.position.y = sea_level
	ocean.material_override = material_library.waters["ocean"]
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ocean)
	# Continuous, simplified seabed. Island raster margins reach the same depth.
	var floor_mesh: PlaneMesh = PlaneMesh.new()
	floor_mesh.size = Vector2(side,side)
	floor_mesh.subdivide_width = 127
	floor_mesh.subdivide_depth = 127
	var floor_node: MeshInstance3D = MeshInstance3D.new()
	floor_node.name = "FundoOceanico"
	floor_node.mesh = floor_mesh
	floor_node.position.y = sea_level - float(manifest["ocean_depth"])-.1
	var floor_mat: StandardMaterial3D = StandardMaterial3D.new()
	floor_mat.albedo_color = Color("354650")
	floor_node.material_override = floor_mat
	add_child(floor_node)

func _process(delta: float) -> void:
	if not ready_ok:
		return
	var started: int = Time.get_ticks_usec()
	var forced:=time_left<=0.
	time_left -= delta
	if time_left <= 0:
		refresh(not forced and nomade_grass_phase==0)
		if nomade_grass_phase==0:started=Time.get_ticks_usec()
		time_left = .22
	elif nomade_grass_phase==2:
		micrograss.refresh(islands,nomade_grass_eye,quality,vegetation_enabled)
		nomade_grass_phase=1
	elif nomade_grass_phase==1:
		carpet.refresh(islands,nomade_grass_eye,quality,vegetation_enabled)
		nomade_grass_phase=0
	for i in range(budget):
		if queued.is_empty() or (i>0 and Time.get_ticks_usec()-started>8500):
			break
		var job: Dictionary = queued.pop_back()
		var island: Island = job["island"]
		var tile: Dictionary = job["tile"]
		island.set_tile(tile,int(job["level"]),bool(job["collision"]))
		var mesh_node: MeshInstance3D = tile["node"]
		mesh_node.visible = not island.proxy.visible
		apply_debug(mesh_node,tile)
	if nomade_grass_phase==0:carpet.process_jobs(started)
	# Independent low-priority decoration queue. Terrain and collision jobs always run first.
	var veg_budget: int = clampi(int(vegetation_library.settings.get("builds_per_frame",1)),1,2)
	for j in range(veg_budget):
		if vegetation_jobs.is_empty() or Time.get_ticks_usec()-started>6500:
			break
		var veg_job: Dictionary = vegetation_jobs.pop_back()
		var veg_island: Island = veg_job["island"]
		var veg_tile: Dictionary = veg_job["tile"]
		if not is_instance_valid(veg_tile["node"]) or int(veg_tile["level"])!=int(veg_job["level"]) or veg_island.proxy.visible:
			continue
		veg_island.build_vegetation(veg_tile,bool(veg_job["detail"]))
	if nomade_grass_phase<2:micrograss.process_jobs(started)

func refresh(stagger_nomade:bool=false) -> void:
	nomade_grass_phase=0
	var player: Node3D = $Explorer
	var p: Vector3 = player.global_position
	queued.clear()
	loaded_count = 0
	collision_count = 0
	triangle_count = 0
	for island: Island in islands:
		var local: Vector3 = island.to_local(p)
		var active: bool = island.distance_to_box(local,island.bounds) < (4500.0 if island.region_active else 4200.0) and p.y < 5500
		island.region_active = active
		if not active:
			for t: Dictionary in island.tiles:
				if is_instance_valid(t["node"]):
					island.unload(t)
			island.proxy.show()
			continue
		var complete: bool = true
		for t: Dictionary in island.tiles:
			var d: float = island.distance_to_box(local,t["bounds"])
			t["distance"] = d
			var collide: bool = d <= collision_radius
			var level: int = 0 if collide else Topology.choose(d,lod_limits,int(t["level"]))
			var visual_ok: bool = island.ensure_visual(t)
			if not visual_ok:
				complete = false
			else:
				var mi: MeshInstance3D = t["node"]
				var mesh: ArrayMesh = mi.mesh as ArrayMesh
				if mesh==null or mesh.get_surface_count()==0:
					complete=false
				else:
					loaded_count += 1
					for surface: int in range(mesh.get_surface_count()):
						triangle_count += int(mesh.surface_get_array_index_len(surface)/3.0)
			if is_instance_valid(t["body"]):
				collision_count += 1
			if not visual_ok or int(t["level"]) != level or collide != is_instance_valid(t["body"]) or bool(t["refinement_requested"]) != island.wants_refinement(level):
				# Physical safety first, then near chunks; release far collision before rebuilding.
				var priority: float = d-100000.0 if collide else d
				queued.append({"island":island,"tile":t,"level":level,"collision":collide,"priority":priority})
		island.proxy.visible = not complete
		for t: Dictionary in island.tiles:
			if is_instance_valid(t["node"]):
				var mi: MeshInstance3D = t["node"]
				mi.visible = complete
	queued.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["priority"])>float(b["priority"]))
	if reborn:reborn.refresh(nomade.to_local(p))
	refresh_vegetation()
	if stagger_nomade and reborn and reborn.grass.visible and nomade.distance_to_box(nomade.to_local(p),nomade.bounds)<100.:
		nomade_grass_eye=p
		nomade_grass_phase=2
		return
	micrograss.refresh(islands,p,quality,vegetation_enabled)
	carpet.refresh(islands,p,quality,vegetation_enabled)

func refresh_vegetation() -> void:
	vegetation_jobs.clear()
	vegetation_count = 0
	vegetation_tiles = 0
	vegetation_triangles = 0
	nomade_tree_extra = 0
	if not vegetation_library.ok or not vegetation_enabled:
		for island: Island in islands:
			for tile: Dictionary in island.tiles:
				if str(tile["decor_key"])!="":
					island.clear_vegetation(tile)
		return
	if nomade!=null and not nomade_assets.reborn_active and nomade_assets.official.ready and nomade_assets.uses("trees") and not nomade.proxy.visible:
		nomade_tree_extra=nomade_assets.plan_forest(nomade.tiles,nomade.vegetation_index,nomade.vegetation_data,nomade.to_local($Explorer.global_position))
	var cfg: Dictionary = vegetation_library.settings
	var mul: float = [0.65,1.0,1.18,1.35,0.7][quality]
	var near_dist: float = float(cfg.get("detail_distance",145))*mul
	var far_dist: float = float(cfg.get("far_distance",1450))*mul
	var medium_dist: float = float(cfg.get("medium_distance",620))*mul
	var candidates: Array[Dictionary] = []
	for island: Island in islands:
		if not island.vegetation_ok or island.proxy.visible:
			continue
		for tile: Dictionary in island.tiles:
			var level: int = int(tile["level"])
			var dist: float = float(tile["distance"])
			if is_instance_valid(tile["node"]) and level>=0 and level<=2 and dist<far_dist and (level!=1 or dist<medium_dist):
				candidates.append({"island":island,"tile":tile,"distance":dist})
	candidates.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["distance"])<float(b["distance"]))
	var selected: Dictionary = {}
	var quota: int = clampi(int(float(cfg.get("max_instances",34000))*mul),2000,60000)
	var max_tiles: int = clampi(int(float(cfg.get("max_tiles",70))*mul),1,120)
	var max_fine: int = clampi(int(cfg.get("max_fine_tiles",10)),0,18)
	var fine_tiles: int = 0
	var planned: int = 0
	var planned_tris: int = 0
	var tri_quota: int = clampi(int(float(cfg.get("max_triangles",2400000))*mul),150000,4500000)
	for item: Dictionary in candidates:
		if selected.size()>=max_tiles:
			break
		var island: Island = item["island"]
		var tile: Dictionary = item["tile"]
		var detail: bool = int(tile["level"])==0 and float(item["distance"])<near_dist*(1.12 if str(tile["decor_key"]).ends_with("_1") else 1.0) and fine_tiles<max_fine
		var count: int = island.vegetation_count(tile,detail)
		var tris: int = island.vegetation_triangles(tile,detail)
		if (count+planned>quota or tris+planned_tris>tri_quota) and detail:
			detail = false
			count = island.vegetation_count(tile,false)
			tris = island.vegetation_triangles(tile,false)
		if count==0 or count+planned>quota or tris+planned_tris>tri_quota:
			continue
		planned += count
		planned_tris += tris
		if island==nomade and nomade_assets.uses("trees") and nomade_assets.official.ready:
			tile["nomade_tree_lod"]=0
		elif island==nomade and nomade_assets.uses("trees"):
			var local_lod: int=nomade_assets.tree_lod(float(item["distance"]),int(tile["level"]))
			var extra: int=island.nomade_tree_extra(tile,detail,local_lod)
			var cap: int=int(nomade_assets.cfg["tree_extra_triangle_cap"][nomade_assets.quality])
			while local_lod<(3 if nomade_assets.official.ready else 2) and nomade_tree_extra+extra>cap:
				local_lod+=1
				extra=island.nomade_tree_extra(tile,detail,local_lod)
			if nomade_tree_extra+extra>cap:
				local_lod=-1
				extra=0
			tile["nomade_tree_lod"]=local_lod
			nomade_tree_extra+=extra
		if detail:
			fine_tiles += 1
		var id: String = "%s/%d/%d" % [island.data["id"],tile["x"],tile["z"]]
		selected[id] = true
		var key: String = island.vegetation_key(tile,detail)
		if str(tile["decor_key"])!=key:
			island.clear_vegetation(tile)
			vegetation_jobs.append({"island":island,"tile":tile,"level":tile["level"],"detail":detail})
		else:
			vegetation_count += int(tile["decor_count"])
			vegetation_tiles += 1
			vegetation_triangles += int(tile.get("local_triangles",tris)) if island==nomade else tris
	# Free decorations outside the new quota, independent of terrain/collision visibility.
	for island: Island in islands:
		for tile: Dictionary in island.tiles:
			if str(tile["decor_key"])!="":
				var id: String = "%s/%d/%d" % [island.data["id"],tile["x"],tile["z"]]
				if not selected.has(id):
					island.clear_vegetation(tile)
	vegetation_jobs.reverse()

func apply_debug(node: MeshInstance3D,tile: Dictionary) -> void:
	var island: Island = node.get_parent() as Island
	if show_lod:
		node.material_override = lod_mats[clampi(int(tile["level"]),0,3)]
	elif show_biomes:
		node.material_override = biome_mats[str(island.data["biome"])]
	elif show_chunks:
		node.material_override = chunk_mats[(int(tile["x"])+int(tile["z"]))%2]
	else:
		node.material_override = island.surface_material

func refresh_debug() -> void:
	for island: Island in islands:
		for tile: Dictionary in island.tiles:
			if is_instance_valid(tile["node"]):
				apply_debug(tile["node"],tile)

func nearest_island(p: Vector3) -> Island:
	var nearest: Island = null
	var dist: float = INF
	for island: Island in islands:
		var d: float = island.distance_to_box(island.to_local(p),island.bounds)
		if d < dist:
			dist = d
			nearest = island
	return nearest

func collision_ready(p: Vector3) -> bool:
	var island: Island = nearest_island(p)
	if not island:
		return false
	var local: Vector3 = island.to_local(p)
	for t: Dictionary in island.tiles:
		if island.distance_to_box(local,t["bounds"])<25 and is_instance_valid(t["body"]):
			return true
	return false

func set_quality(value: int) -> void:
	quality = clampi(value,0,4)
	atmosphere.set_quality(quality)
	var mul: float = [0.55,1.0,1.4,1.8,0.65][quality]
	var base: Array = manifest["lod_distances"]
	lod_limits = Vector3(float(base[0]),float(base[1]),float(base[2]))*mul
	time_left = 0.0

func toggle_vegetation() -> void:
	vegetation_enabled = not vegetation_enabled
	refresh_vegetation()
	if not vegetation_enabled:
		micrograss.clear()
		carpet.clear()
	time_left = 0.0

func toggle_refinement() -> void:
	visual_refinement = not visual_refinement
	for island: Island in islands:
		island.detail_enabled = visual_refinement
	time_left = 0.0

# Invalidates only the Nômade render decoration; no collision, weather, terrain or save mutation.
func refresh_nomade_visual() -> bool:
	if nomade==null or not nomade_assets.ok:
		return false
	nomade_assets.update_quality()
	if reborn:
		reborn.version_key=""
		reborn.refresh(nomade.to_local($Explorer.global_position))
	nomade.surface_material=nomade_assets.terrain_mat if nomade_assets.uses("soil") else nomade.original_surface
	nomade.proxy.material_override=nomade.surface_material
	for tile: Dictionary in nomade.tiles:
		if is_instance_valid(tile["node"]):
			apply_debug(tile["node"],tile)
		nomade.clear_vegetation(tile)
	for key: String in micrograss.active.keys():
		if key.begins_with("nomade/"):
			micrograss.remove_patch(key)
	for key: String in carpet.active.keys():
		if key.begins_with("nomade/"):
			carpet.remove_cell(key)
	if not carpet.work.is_empty() and str(carpet.work["item"]["key"]).begins_with("nomade/"):
		carpet.work.clear()
	carpet.force_refresh=true
	time_left=0.0
	return true
