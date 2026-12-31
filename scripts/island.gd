extends Node3D
## Source rasters, immutable for this session. Shared full-resolution edges at every LOD.
const Topology = preload("res://scripts/terrain_lod.gd")
const VisualRefinement = preload("res://scripts/terrain_refinement.gd")
var detail_enabled: bool = true
var data: Dictionary
var top: PackedFloat32Array
var bottom: PackedFloat32Array
var wet: PackedByteArray
var cols: int
var rows: int
var n: int
var sky: bool
var base_color: Color
var biome_info: Dictionary
var layouts: Array[Topology] = []
var tiles: Array[Dictionary] = []
var proxy: MeshInstance3D
var surface_material: Material
const NomadeAssets = preload("res://scripts/nomade/assets.gd")
var nomade_assets: NomadeAssets
var original_surface: Material
var water_data: PackedFloat32Array
var water_index: Dictionary = {}
var wetness: PackedByteArray
var water_materials: Dictionary = {}
var hydrology_ok: bool = false
var root_path: String
var sea: float
var markers: Node3D
const VegetationLibrary = preload("res://scripts/vegetation_library.gd")
var vegetation_library: VegetationLibrary
var vegetation_data: PackedFloat32Array
var vegetation_index: Dictionary = {}
var vegetation_ok: bool = false
var region_active: bool = false
var bounds: AABB
var reserved: Array[Vector4] = []
var volcanic_spawn_cached: bool = false
var volcanic_spawn_local: Vector3 = Vector3.ZERO

func setup(d: Dictionary, path: String, cfg: Dictionary, biome: Dictionary, shared: Array[Topology], material: Material, hydrology_path: String, water_mats: Dictionary) -> bool:
	data = d
	root_path = path
	n = int(cfg["resolution"])
	sea = float(cfg["sea_level"])
	cols = int(d["cols"])
	rows = int(d["rows"])
	sky = float(d["altitude"]) > 0
	base_color = Color(str(biome["color"]))
	biome_info = biome
	layouts = shared
	surface_material = material
	original_surface = material
	water_materials = water_mats
	name = str(d["id"])
	position = Vector3(float(d["x"]), 0, float(d["z"]))
	top = FileAccess.get_file_as_bytes(path + "/top.bin").to_float32_array()
	wet = FileAccess.get_file_as_bytes(path + "/wet.bin")
	if sky:
		bottom = FileAccess.get_file_as_bytes(path + "/bottom.bin").to_float32_array()
	if top.size() != cols * rows * 3 or wet.size() != cols * rows or (sky and bottom.size() != top.size()):
		push_error("Dados inválidos: " + path)
		return false
	_load_hydrology(hydrology_path)
	bounds = AABB(Vector3(-float(d["width"])/2, float(d["min_y"]), -float(d["depth"])/2), Vector3(float(d["width"]), float(d["max_y"])-float(d["min_y"]),float(d["depth"])))
	for tz in range(int(d["nz"])):
		for tx in range(int(d["nx"])):
			var a: AABB = AABB(point(top, tx*n,tz*n),Vector3.ZERO)
			for z in range(tz*n,(tz+1)*n+1,4):
				for x in range(tx*n,(tx+1)*n+1,4):
					a = a.expand(point(top,x,z))
					if sky:
						a = a.expand(point(bottom,x,z))
			tiles.append({"x":tx,"z":tz,"bounds":a.grow(15.0),"node":null,"body":null,"level":-1,"distance":INF,"decor_key":"","decor_count":0,"base_mesh":null,"refined":false,"refinement_requested":false})
	proxy = MeshInstance3D.new()
	proxy.name = "Horizonte"
	proxy.mesh = build_mesh(0,0,cols-1,rows-1,3,true)
	proxy.material_override = material
	add_child(proxy)
	_add_water_meshes(proxy,"proxy")
	markers = Node3D.new()
	markers.name = "ReservasNarrativas"
	add_child(markers)
	for mark: Dictionary in d["markers"]:
		var m: Marker3D = Marker3D.new()
		m.name = str(mark["name"]).replace("/","_").replace(":","_")
		m.position = Vector3(float(mark["x"]),float(mark["y"]),float(mark["z"]))
		m.set_meta("radius",float(mark["radius"]))
		markers.add_child(m)
		reserved.append(Vector4(m.position.x,m.position.y,m.position.z,float(mark["radius"])))
	return true

func point(source: PackedFloat32Array, x: int, z: int) -> Vector3:
	var i: int = (z*cols+x)*3
	return Vector3(source[i],source[i+1],source[i+2])

func normal_at(source: PackedFloat32Array, x: int, z: int, underside: bool) -> Vector3:
	var dx: Vector3 = point(source,mini(x+1,cols-1),z)-point(source,maxi(x-1,0),z)
	var dz: Vector3 = point(source,x,mini(z+1,rows-1))-point(source,x,maxi(z-1,0))
	var norm: Vector3 = dz.cross(dx).normalized()
	return -norm if underside else norm

func tint(p: Vector3, normal: Vector3, underneath: bool) -> Color:
	if underneath:
		return Color("54545a").lerp(Color("83817c"),clampf(absf(normal.y)*0.45,0,1))
	if not sky and p.y < sea:
		return Color("354c54").lerp(Color("758c83"),smoothstep(sea-100,sea,p.y))
	var c: Color = base_color
	if not sky:
		c = Color("b3ab92").lerp(c,smoothstep(sea+1,sea+18,p.y))
	var slope: float = 1.0 - absf(normal.y)
	c = c.lerp(Color("77736d"),smoothstep(.16,.62,slope))
	if str(data["style"]) == "ice":
		c = Color("758586").lerp(Color("d9e1e3"),smoothstep(float(data["altitude"])+30,float(data["max_y"])*.70,p.y))
	return c

func build_mesh(x0: int,z0: int,span_x: int,span_z: int,level: int,overview: bool = false, refine_visual: bool = false) -> ArrayMesh:
	var layout: Topology = layouts[level]
	if overview:
		# Low-resolution entire-island proxy; replaced by seam-compatible tiles nearby.
		layout = layouts[0]
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	var masks: PackedVector2Array = PackedVector2Array()
	var indices: PackedInt32Array = layout.indices.duplicate()
	var count: int = layout.samples.size()
	for side in range(2 if sky else 1):
		var source: PackedFloat32Array = top if side == 0 else bottom
		for s: Vector2i in layout.samples:
			var gx: int = x0+roundi(float(s.x)*span_x/n)
			var gz: int = z0+roundi(float(s.y)*span_z/n)
			var p: Vector3 = point(source,gx,gz)
			var norm: Vector3 = normal_at(source,gx,gz,side == 1)
			vertices.append(p)
			normals.append(norm)
			colors.append(tint(p,norm,side == 1))
			var moisture: float = float(wetness[gz*cols+gx])/255.0 if side == 0 and wetness.size() == cols*rows else 0.0
			masks.append(Vector2(moisture,1.0 if side == 1 else 0.0))
		if side == 1:
			for k in range(0,layout.indices.size(),3):
				indices.append(layout.indices[k]+count)
				indices.append(layout.indices[k+2]+count)
				indices.append(layout.indices[k+1]+count)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV2] = masks
	arrays[Mesh.ARRAY_INDEX] = indices
	if refine_visual:
		return VisualRefinement.refine_arrays(arrays,level)
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func distance_to_box(p: Vector3, a: AABB) -> float:
	return p.distance_to(p.clamp(a.position,a.end))

func wants_refinement(level: int) -> bool:
	return detail_enabled and level>=0 and level<=1

func update_visual(tile: Dictionary,level: int) -> void:
	var node: MeshInstance3D = tile["node"] as MeshInstance3D
	var base: ArrayMesh = tile["base_mesh"] as ArrayMesh
	if not is_instance_valid(node) or base==null or base.get_surface_count()==0:
		return
	var requested: bool = wants_refinement(level)
	tile["refinement_requested"] = requested
	# Commit only a valid replacement; preserve the original if refinement fails.
	var candidate: ArrayMesh = base
	if requested:
		var refined_mesh: ArrayMesh = build_mesh(int(tile["x"])*n,int(tile["z"])*n,n,n,level,false,true)
		if refined_mesh!=null and refined_mesh.get_surface_count()>0:
			candidate=refined_mesh
		else:
			push_warning("Refino indisponivel; malha base preservada: %s/%d/%d LOD%d" % [data["id"],tile["x"],tile["z"],level])
	node.mesh=candidate
	tile["refined"]=candidate!=base

# Called before counting or showing a chunk. Never index surface 0 of an empty mesh.
func ensure_visual(tile: Dictionary) -> bool:
	var node: MeshInstance3D = tile["node"] as MeshInstance3D
	if not is_instance_valid(node):
		return false
	if node.mesh!=null and node.mesh.get_surface_count()>0:
		return true
	var base: ArrayMesh = tile["base_mesh"] as ArrayMesh
	if base==null or base.get_surface_count()==0:
		return false
	node.mesh=base
	tile["refined"]=false
	push_warning("Visual vazio recuperado pela malha base: %s/%d/%d" % [data["id"],tile["x"],tile["z"]])
	return true

func set_tile(tile: Dictionary,level: int,collide: bool) -> void:
	var node: MeshInstance3D = tile["node"] as MeshInstance3D
	if not is_instance_valid(node):
		node = MeshInstance3D.new()
		node.name = "Chunk_%d_%d" % [tile["x"],tile["z"]]
		node.material_override = surface_material
		add_child(node)
		tile["node"] = node
	if int(tile["level"]) != level or not ensure_visual(tile):
		var new_base: ArrayMesh = build_mesh(int(tile["x"])*n,int(tile["z"])*n,n,n,level)
		if new_base==null or new_base.get_surface_count()==0:
			push_error("Malha base vazia: %s/%d/%d LOD%d" % [data["id"],tile["x"],tile["z"],level])
			return
		clear_micrograss(tile)
		clear_vegetation(tile)
		remove_collision(tile)
		tile["base_mesh"] = new_base
		update_visual(tile,level)
		_add_water_meshes(node,"%d_%d_%d" % [int(tile["x"]),int(tile["z"]),level])
		tile["level"] = level
		if collide and level == 0:
			add_collision(tile)
	else:
		if bool(tile["refinement_requested"])!=wants_refinement(level):
			update_visual(tile,level)
		if collide and level == 0 and not is_instance_valid(tile["body"]):
			add_collision(tile)
		elif not collide:
			remove_collision(tile)

func add_collision(tile: Dictionary) -> void:
	var node: MeshInstance3D = tile["node"] as MeshInstance3D
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Solo"
	var shape: CollisionShape3D = CollisionShape3D.new()
	var base: ArrayMesh = tile["base_mesh"] as ArrayMesh
	shape.shape = base.create_trimesh_shape()
	body.add_child(shape)
	node.add_child(body)
	tile["body"] = body

func remove_collision(tile: Dictionary) -> void:
	var body: StaticBody3D = tile["body"] as StaticBody3D
	if is_instance_valid(body):
		body.collision_layer = 0
		body.queue_free()
	tile["body"] = null

func unload(tile: Dictionary) -> void:
	clear_micrograss(tile)
	clear_vegetation(tile)
	remove_collision(tile)
	var node: MeshInstance3D = tile["node"] as MeshInstance3D
	if is_instance_valid(node):
		node.hide()
		node.queue_free()
	tile["node"] = null
	tile["level"] = -1
	tile["base_mesh"] = null
	tile["refined"] = false
	tile["refinement_requested"] = false

func _volcanic_landing(marker: Vector4) -> Vector3:
	if volcanic_spawn_cached:
		return volcanic_spawn_local
	# Find a dry 5x5 neighbourhood with gently sloped normals near the narrative marker.
	# Maritime top grids are regular in X/Z. Do not alter the underlying terrain.
	var best_squared: float = 700.0 * 700.0
	var best: Vector3 = Vector3(marker.x, marker.y, marker.z)
	var found: bool = false
	var min_normal_y: float = cos(deg_to_rad(30.0))
	for z in range(3, rows - 3):
		for x in range(3, cols - 3):
			var p: Vector3 = point(top, x, z)
			var dist_squared: float = Vector2(p.x - marker.x, p.z - marker.z).length_squared()
			if dist_squared >= best_squared or p.y <= sea + 5.0 or wet[z * cols + x] != 0:
				continue
			var suitable: bool = true
			for dz in range(-2, 3):
				for dx in range(-2, 3):
					if wet[(z + dz) * cols + x + dx] != 0 or point(top, x + dx, z + dz).y <= sea + 5.0 or normal_at(top, x + dx, z + dz, false).y < min_normal_y:
						suitable = false
						break
				if not suitable:
					break
			if suitable:
				best = p
				best_squared = dist_squared
				found = true
	if not found:
		push_warning("Vulcanica: sem pouso seco com inclinacao adequada em 700 m; marcador original mantido.")
	volcanic_spawn_cached = true
	volcanic_spawn_local = best + Vector3.UP * 25.0
	return volcanic_spawn_local

func spawn_position() -> Vector3:
	if str(data["id"]) == "vulcanica" and not reserved.is_empty():
		return to_global(_volcanic_landing(reserved[0]))
	# Prefer dry narrative reservations, otherwise a dry, reasonably flat vertex.
	for m: Vector4 in reserved:
		if sky or m.y > sea+2:
			return to_global(Vector3(m.x,m.y+25,m.z))
	return to_global(Vector3(0,float(data["max_y"])+25,0))

func _load_hydrology(path: String) -> void:
	# An absent/invalid sidecar never falls back to the old floating discs.
	if not FileAccess.file_exists(path+"/index.json"):
		push_warning("Hidrografia refinada ausente: " + str(data["id"]) + ". Execute ATUALIZAR_HIDROGRAFIA.bat")
		return
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path+"/index.json"))
	if not raw is Dictionary or str(raw.get("version","")) != "hydro_v1":
		push_warning("Indice de hidrografia invalido: " + str(data["id"]))
		return
	if FileAccess.get_sha256(root_path+"/top.bin") != str(raw.get("terrain_sha256","")):
		push_warning("Hidrografia desatualizada: " + str(data["id"]) + ". Execute ATUALIZAR_HIDROGRAFIA.bat")
		return
	water_data = FileAccess.get_file_as_bytes(path+"/water.bin").to_float32_array()
	wetness = FileAccess.get_file_as_bytes(path+"/wetness.bin")
	if water_data.size() != int(raw["vertex_count"])*3 or wetness.size() != cols*rows:
		push_warning("Hidrografia incompleta: " + str(data["id"]))
		water_data.clear()
		wetness.clear()
		return
	water_index = raw["index"]
	hydrology_ok = true

func _add_water_meshes(parent_mesh: MeshInstance3D, key: String) -> void:
	# Water follows exactly the same chunk LOD and visibility as its terrain.
	# It never participates in terrain collision generation.
	var old: Node = parent_mesh.get_node_or_null("WaterSurfaces")
	if old != null:
		parent_mesh.remove_child(old)
		old.queue_free()
	if not water_index.has(key):
		return
	var group: Node3D = Node3D.new()
	group.name = "WaterSurfaces"
	parent_mesh.add_child(group)
	var entries: Dictionary = water_index[key]
	for kind: String in entries:
		var span: Array = entries[kind]
		var offset: int = int(span[0])
		var amount: int = int(span[1])
		if offset < 0 or amount <= 0 or amount % 3 != 0 or (offset+amount)*3 > water_data.size():
			push_error("Intervalo de agua invalido: " + str(data["id"]) + "/" + key)
			continue
		var verts: PackedVector3Array = PackedVector3Array()
		var normals: PackedVector3Array = PackedVector3Array()
		verts.resize(amount)
		normals.resize(amount)
		for i in range(amount):
			var at: int = (offset+i)*3
			verts[i] = Vector3(water_data[at],water_data[at+1],water_data[at+2])
		for i in range(0,amount,3):
			var normal: Vector3 = (verts[i+2]-verts[i]).cross(verts[i+1]-verts[i]).normalized()
			if kind != "waterfall" and normal.y < 0.0:
				normal = -normal
			for j in range(3):
				normals[i+j] = normal
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		var mesh: ArrayMesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var instance: MeshInstance3D = MeshInstance3D.new()
		instance.name = kind
		instance.mesh = mesh
		instance.material_override = water_materials.get(kind) as Material
		if name=="nomade" and kind=="fresh":instance.layers=1<<18
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.add_child(instance)

func setup_vegetation(library: VegetationLibrary, path: String, hydrology_path: String) -> void:
	vegetation_library = library
	if not library.ok or not hydrology_ok:
		return
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path+"/index.json"))
	if not raw is Dictionary:
		push_warning("Vegetacao ausente: " + str(data["id"]) + ". Execute ATUALIZAR_VEGETACAO.bat")
		return
	if str(raw.get("version",""))!="vegetation_v1" or str(raw.get("terrain_sha256",""))!=FileAccess.get_sha256(root_path+"/top.bin") or str(raw.get("hydrology_sha256",""))!=FileAccess.get_sha256(hydrology_path+"/wetness.bin") or str(raw.get("config_sha256",""))!=library.profile_hash:
		push_warning("Vegetacao desatualizada: " + str(data["id"]) + ". Execute ATUALIZAR_VEGETACAO.bat")
		return
	vegetation_data = FileAccess.get_file_as_bytes(path+"/instances.bin").to_float32_array()
	if int(raw.get("record_width",0))!=7 or vegetation_data.size()!=int(raw["records"])*7:
		push_warning("Dados de vegetacao incompletos: " + str(data["id"]))
		vegetation_data.clear()
		return
	vegetation_index = raw["index"]
	vegetation_ok = true

func clear_vegetation(tile: Dictionary) -> void:
	var node: MeshInstance3D = tile["node"] as MeshInstance3D
	if is_instance_valid(node):
		var group: Node = node.get_node_or_null("Vegetacao")
		if group != null:
			node.remove_child(group)
			group.queue_free()
	tile["decor_key"] = ""
	tile["decor_count"] = 0

func vegetation_count(tile: Dictionary, detail: bool) -> int:
	if not vegetation_ok or int(tile["level"])<0 or int(tile["level"])>2:
		return 0
	var count: int = 0
	var base: String = "%d_%d_%d_" % [tile["x"],tile["z"],tile["level"]]
	for tier: String in (["coarse","fine"] if detail and int(tile["level"])==0 else ["coarse"]):
		var entries: Dictionary = vegetation_index.get(base+tier,{})
		for key: String in entries:
			var span: Array = entries[key]
			count += int(span[1])
	return count

func vegetation_key(tile: Dictionary, detail: bool) -> String:
	var key: String = "%d_%d" % [int(tile["level"]),int(detail and int(tile["level"])==0)]
	if nomade_assets!=null and nomade_assets.uses("trees"):
		key="nomade_%d_%s" % [int(tile.get("forest_signature",0)) if nomade_assets.official.ready else int(tile.get("nomade_tree_lod",-1)),key]
	return key

func build_vegetation(tile: Dictionary, detail: bool) -> int:
	var node: MeshInstance3D = tile["node"] as MeshInstance3D
	if not vegetation_ok or not is_instance_valid(node) or int(tile["level"])<0 or int(tile["level"])>2:
		return 0
	var key: String = vegetation_key(tile,detail)
	if str(tile["decor_key"])==key:
		return int(tile["decor_count"])
	clear_vegetation(tile)
	var group: Node3D = Node3D.new()
	group.name = "Vegetacao"
	var base: String = "%d_%d_%d_" % [tile["x"],tile["z"],tile["level"]]
	var count: int = 0
	for tier: String in (["coarse","fine"] if detail and int(tile["level"])==0 else ["coarse"]):
		var entries: Dictionary = vegetation_index.get(base+tier,{})
		for species: String in entries:
			var span: Array = entries[species]
			var near: bool=detail and int(tile["level"])==0
			var local_lod: int=int(tile.get("nomade_tree_lod",-1))
			if nomade_assets!=null and nomade_assets.reborn_active:
				if species in ["pine","oak"] and nomade_assets.uses("trees"):continue
				if species=="rock" and nomade_assets.uses("details"):continue
			if nomade_assets!=null and nomade_assets.uses("trees") and species in ["pine","oak"] and local_lod>=0:
				for replacement: MultiMeshInstance3D in nomade_assets.tree_batches(species,vegetation_data,int(span[0]),int(span[1]),local_lod):
					group.add_child(replacement)
					count+=replacement.multimesh.instance_count
			elif nomade_assets!=null and nomade_assets.official.ready and ((nomade_assets.uses("grass") and species in ["grass","tuft","coastal"]) or (nomade_assets.uses("details") and species in ["fern","flower","bush","log","mushroom"])):
				var local_budget: int=int(span[1])*int(nomade_assets.cfg["official_ground_triangles_per_anchor"][nomade_assets.quality])
				for replacement: MultiMeshInstance3D in nomade_assets.official_ground_batches(species,vegetation_data,int(span[0]),int(span[1]),0 if near else 2,local_budget):
					group.add_child(replacement)
					count+=replacement.multimesh.instance_count
			elif nomade_assets!=null and ((nomade_assets.uses("grass") and species in ["grass","tuft","coastal"]) or (nomade_assets.uses("details") and species=="rock")):
				for replacement: MultiMeshInstance3D in nomade_assets.ground_batches(species,vegetation_data,int(span[0]),int(span[1]),near):
					group.add_child(replacement)
					count+=replacement.multimesh.instance_count
			elif nomade_assets!=null and nomade_assets.official.ready and nomade_assets.uses("trees") and species in ["pine","oak"]:
				continue
			else:
				var batch: MultiMeshInstance3D = vegetation_library.make_batch(species,vegetation_data,int(span[0]),int(span[1]),near)
				if batch != null:
					group.add_child(batch)
					count += int(span[1])
	if nomade_assets!=null:
		var actual: int=0
		for child: MultiMeshInstance3D in group.get_children():
			actual+=nomade_assets.official.mesh_triangles(child.multimesh.mesh as ArrayMesh)*child.multimesh.instance_count
		tile["local_triangles"]=actual
	if count>0:
		node.add_child(group)
	else:
		group.free()
	tile["decor_key"] = key
	tile["decor_count"] = count
	return count

func vegetation_triangles(tile: Dictionary, detail: bool) -> int:
	if not vegetation_ok or int(tile["level"])<0 or int(tile["level"])>2:
		return 0
	var count: int = 0
	var near: bool = detail and int(tile["level"])==0
	var base: String = "%d_%d_%d_" % [tile["x"],tile["z"],tile["level"]]
	for tier: String in (["coarse","fine"] if near else ["coarse"]):
		var entries: Dictionary = vegetation_index.get(base+tier,{})
		for key: String in entries:
			var span: Array = entries[key]
			count += vegetation_library.triangles_for(key,int(span[1]),near)
	return count

func clear_micrograss(tile: Dictionary) -> void:
	var node: MeshInstance3D = tile["node"] as MeshInstance3D
	if not is_instance_valid(node):
		return
	for child: Node in node.get_children():
		if str(child.name).begins_with("Micrograma_") or str(child.name).begins_with("Tapete_"):
			node.remove_child(child)
			child.queue_free()

# Planning retains original global quotas; this island can consume only its own extra budget.
func nomade_tree_extra(tile: Dictionary,detail: bool,lod: int) -> int:
	if nomade_assets==null or lod<0:
		return 0
	var extra: int=0
	var base: String="%d_%d_%d_coarse" % [tile["x"],tile["z"],tile["level"]]
	var entries: Dictionary=vegetation_index.get(base,{})
	for kind: String in ["pine","oak"]:
		if entries.has(kind):
			var count: int=int(entries[kind][1])
			extra+=maxi(0,nomade_assets.cost(kind,lod)*count-vegetation_library.triangles_for(kind,count,detail and int(tile["level"])==0))
	return extra
