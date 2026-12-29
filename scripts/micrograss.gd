extends RefCounted
## Independent close-range layer. Geometry and collision streaming are never modified.
const Island = preload("res://scripts/island.gd")
const NomadeAssets = preload("res://scripts/nomade/assets.gd")
const SHADER = preload("res://resources/micrograss.gdshader")
const CFG = "res://resources/micrograss.json"
const BRUSH_FILE = "user://micrograss_brushes.json"
var settings: Dictionary = {}
var models: Array[ArrayMesh] = []
var flower_mesh: ArrayMesh
var materials: Dictionary = {}
var sources: Dictionary = {}
var active: Dictionary = {}
var jobs: Array[Dictionary] = []
var brushes: Array = []
var ok: bool = false
var enabled: bool = true
var count: int = 0
var triangles: int = 0
var patch_count: int = 0
var snapshot_name: String = ""
var snapshot_key: String = ""
var user_brushes: Array = []
var world_seed: int = 0

func setup(path: String, seed_value: int) -> bool:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not raw is Dictionary or str(raw.get("version",""))!="micrograss_v1":
		push_warning("Micrograma: configuracao ausente ou invalida")
		return false
	settings = raw
	snapshot_name = path.get_file()
	snapshot_key = FileAccess.get_sha256(path+"/manifest.json")
	world_seed = seed_value
	for level in range(3):
		var mesh: ArrayMesh = load_model("grass_%d" % level)
		if mesh == null:
			return false
		models.append(mesh)
	flower_mesh = load_model("flower")
	if flower_mesh == null:
		return false
	var authored: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://resources/micrograss_brushes.json"))
	if authored is Dictionary and authored.get("brushes",[]) is Array:
		brushes = authored["brushes"].duplicate()
	if FileAccess.file_exists(BRUSH_FILE):
		var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(BRUSH_FILE))
		if saved is Dictionary and str(saved.get("snapshot_key",""))==snapshot_key and saved.get("brushes",[]) is Array:
			user_brushes = saved["brushes"].duplicate()
			brushes.append_array(user_brushes)
	ok = true
	return true

func load_model(model: String) -> ArrayMesh:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/micrograss/"+model+".json"))
	if not raw is Dictionary:
		return null
	var v: Array = raw["vertices"]
	var c: Array = raw["colors"]
	if v.is_empty() or v.size()%9!=0 or v.size()!=c.size():
		return null
	var verts: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	for i in range(0,v.size(),3):
		verts.append(Vector3(float(v[i]),float(v[i+1]),float(v[i+2])))
		normals.append(Vector3.UP)
		colors.append(Color(float(c[i]),float(c[i+1]),float(c[i+2])))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func profile(island: Island) -> Dictionary:
	var profiles: Dictionary = settings.get("islands",{})
	return profiles.get(str(island.data["id"]),{})

func source(island: Island) -> Dictionary:
	var id: String = str(island.data["id"])
	if sources.has(id):
		return sources[id]
	var empty: Dictionary = {}
	sources[id] = empty
	if not island.hydrology_ok:
		return empty
	var p: Dictionary = profile(island)
	if float(p.get("density",0.0))<=0.0:
		return empty
	var path: String = "res://generated/micrograss/"+snapshot_name+"/"+id
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path+"/index.json"))
	if not raw is Dictionary or str(raw.get("version",""))!="micrograss_v1":
		push_warning("Micrograma: indice ausente em "+id+". Execute ATUALIZAR_MICROGRAMA.bat.")
		return empty
	var hp: String = "res://generated/hydrology/"+snapshot_name+"/"+id
	if str(raw.get("terrain_sha256",""))!=FileAccess.get_sha256(island.root_path+"/top.bin") or str(raw.get("hydrology_sha256",""))!=FileAccess.get_sha256(hp+"/wetness.bin") or str(raw.get("wet_sha256",""))!=FileAccess.get_sha256(island.root_path+"/wet.bin") or not bool(raw.get("enabled",false)) or int(raw.get("patch_cells",0))!=int(settings["patch_cells"]):
		push_warning("Micrograma: indice desatualizado em "+id)
		return empty
	var gp: Dictionary = raw["profile_geometry"]
	for k: String in ["slope","min_height","max_height"]:
		if float(gp[k])!=float(p[k]):
			push_warning("Micrograma: perfil geometrico alterado em "+id+"; regenere apenas o indice.")
			return empty
	var tris: PackedInt32Array = FileAccess.get_file_as_bytes(path+"/triangles.bin").to_int32_array()
	if tris.size()!=int(raw["triangle_count"]):
		push_warning("Micrograma: indice binario incompleto em "+id)
		return empty
	var data: Dictionary = {"index":raw["index"],"triangles":tris}
	sources[id] = data
	return data

func mesh_cost(level: int) -> int:
	return int(models[level].surface_get_array_len(0)/3.0)

func mat_for(island: Island, flower: bool) -> ShaderMaterial:
	var key: String = str(island.data["id"])+str(flower)
	if not materials.has(key):
		var m: ShaderMaterial = ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("palette",Color(str(profile(island).get("color","#9ab577"))))
		m.set_shader_parameter("flower",1.0 if flower else 0.0)
		materials[key] = m
	return materials[key]

func remove_patch(key: String) -> void:
	if not active.has(key):
		return
	var rec: Dictionary = active[key]
	var node: Node3D = rec["node"] as Node3D
	if is_instance_valid(node):
		node.hide()
		if node.get_parent()!=null:
			node.get_parent().remove_child(node)
		node.queue_free()
	active.erase(key)

func clear() -> void:
	for key: String in active.keys():
		remove_patch(key)
	jobs.clear()
	count = 0
	triangles = 0
	patch_count = 0

func recount() -> void:
	count = 0
	triangles = 0
	patch_count = 0
	for key: String in active.keys():
		var rec: Dictionary = active[key]
		var node: Node3D = rec["node"] as Node3D
		var tile: Dictionary = rec["tile"]
		if not is_instance_valid(node) or not is_instance_valid(tile["node"]) or node.get_parent()!=tile["node"] or int(tile["level"])!=0:
			remove_patch(key)
			continue
		count += int(rec["count"])
		triangles += int(rec["triangles"])
		patch_count += 1

func brush_at(xz: Vector2, local_brushes: Array) -> float:
	var result: float = 1.0
	for b: Dictionary in local_brushes:
		var center: Vector2 = Vector2(float(b.get("x",0)),float(b.get("z",0)))
		var rad: float = clampf(float(b.get("radius",12)),1.0,40.0)
		var distance: float = xz.distance_to(center)
		if distance<rad:
			if str(b.get("mode","add"))=="erase":
				result = 0.0
			else:
				result = maxf(result,lerpf(1.0,1.8,1.0-smoothstep(rad*.65,rad,distance)))
	return result

func brushes_for(iid: String, a: AABB) -> Array:
	var result: Array = []
	for b: Variant in brushes:
		if not b is Dictionary or str(b.get("island",""))!=iid:
			continue
		var p: Vector2 = Vector2(float(b.get("x",0)),float(b.get("z",0)))
		var q: Vector2 = Vector2(clampf(p.x,a.position.x,a.end.x),clampf(p.y,a.position.z,a.end.z))
		if p.distance_to(q)<=clampf(float(b.get("radius",12)),1.0,40.0):
			result.append(b)
	return result

func intersects_brush(iid: String, a: AABB) -> bool:
	for b: Dictionary in brushes_for(iid,a):
		if str(b.get("mode","add"))=="add":
			return true
	return false

func paint(island: Island, global_point: Vector3, erase: bool) -> bool:
	if not ok or float(profile(island).get("density",0))<=0 or source(island).is_empty():
		return false
	var p: Vector3 = island.to_local(global_point)
	if not allowed_root(island,p) or not eligible_point(island,p):
		return false
	var b: Dictionary = {"island":str(island.data["id"]),"x":p.x,"z":p.z,"radius":clampf(float(settings.get("brush_radius",12)),1,40),"mode":"erase" if erase else "add"}
	if user_brushes.size()>=clampi(int(settings.get("max_brushes",256)),1,512):
		return false
	var updated: Array = user_brushes.duplicate()
	updated.append(b)
	var f: FileAccess = FileAccess.open(BRUSH_FILE,FileAccess.WRITE)
	if f==null:
		return false
	f.store_string(JSON.stringify({"snapshot_key":snapshot_key,"brushes":updated},"\t"))
	f.close()
	user_brushes = updated
	brushes.append(b)
	# Only intersecting existing patches are invalidated; the rest stay in place.
	for key: String in active.keys():
		var rec: Dictionary = active[key]
		if str(rec["island"])!=str(island.data["id"]):
			continue
		var a: AABB = rec["bounds"]
		var q: Vector2 = Vector2(clampf(p.x,a.position.x,a.end.x),clampf(p.z,a.position.z,a.end.z))
		if q.distance_to(Vector2(p.x,p.z))<=float(b["radius"]):
			remove_patch(key)
	jobs.clear()
	return true

func eligible_point(island: Island,p: Vector3) -> bool:
	var src: Dictionary = source(island)
	if src.is_empty():
		return false
	var layout = island.layouts[0]
	var tris: PackedInt32Array = src["triangles"]
	var index: Dictionary = src["index"]
	for tile: Dictionary in island.tiles:
		if island.distance_to_box(p,tile["bounds"])>1.0:
			continue
		for e: Array in index.get("%d_%d" % [tile["x"],tile["z"]],[]):
			if p.x<float(e[3])-.05 or p.x>float(e[6])+.05 or p.z<float(e[5])-.05 or p.z>float(e[8])+.05 or p.y<float(e[4])-.05 or p.y>float(e[7])+.05:
				continue
			var x0: int = int(tile["x"])*island.n
			var z0: int = int(tile["z"])*island.n
			for k in range(int(e[1]),int(e[1])+int(e[2])):
				var tri: int = tris[k]
				var i0: Vector2i = layout.samples[layout.indices[tri*3]]
				var i1: Vector2i = layout.samples[layout.indices[tri*3+1]]
				var i2: Vector2i = layout.samples[layout.indices[tri*3+2]]
				var a: Vector3 = island.point(island.top,x0+i0.x,z0+i0.y)
				var b: Vector3 = island.point(island.top,x0+i1.x,z0+i1.y)
				var c: Vector3 = island.point(island.top,x0+i2.x,z0+i2.y)
				var ab: Vector2 = Vector2(b.x-a.x,b.z-a.z)
				var ac: Vector2 = Vector2(c.x-a.x,c.z-a.z)
				var ap: Vector2 = Vector2(p.x-a.x,p.z-a.z)
				var det: float = ab.cross(ac)
				if absf(det)<.0001:
					continue
				var u: float = ap.cross(ac)/det
				var v: float = ab.cross(ap)/det
				if u>=-.0001 and v>=-.0001 and u+v<=1.0001 and absf(p.y-(a.y+(b.y-a.y)*u+(c.y-a.y)*v))<.08:
					return true
	return false

func refresh(islands: Array[Island], player: Vector3, quality: int, vegetation_on: bool) -> void:
	jobs.clear()
	if not ok or not enabled or not vegetation_on:
		clear()
		return
	recount()
	var mul: float = [0.68,1.0,1.14,1.26,0.7][clampi(quality,0,4)]
	var distances: Array = settings["distances"]
	var far: float = float(distances[2])*mul
	var candidates: Array[Dictionary] = []
	var keep_sources: Dictionary = {}
	for island: Island in islands:
		var local: Vector3 = island.to_local(player)
		var iid: String = str(island.data["id"])
		var distance: float = island.distance_to_box(local,island.bounds)
		if distance>maxf(far*2,260.0) or island.proxy.visible or not island.region_active:
			continue
		var p: Dictionary = profile(island)
		if float(p.get("density",0.0))<=0.0:
			continue
		keep_sources[iid] = true
		var src: Dictionary = source(island)
		if src.is_empty():
			continue
		var index: Dictionary = src["index"]
		for tile: Dictionary in island.tiles:
			if int(tile["level"])!=0 or not is_instance_valid(tile["node"]) or float(tile["distance"])>far+30:
				continue
			var patches: Array = index.get("%d_%d" % [tile["x"],tile["z"]],[])
			for e: Array in patches:
				var lo: Vector3 = Vector3(float(e[3]),float(e[4]),float(e[5]))
				var hi: Vector3 = Vector3(float(e[6]),float(e[7]),float(e[8]))
				var a: AABB = AABB(lo,hi-lo)
				var dist: float = island.distance_to_box(local,a)
				if dist>far*1.10:
					continue
				var key: String = "%s/%d/%d/%d" % [iid,tile["x"],tile["z"],int(e[0])]
				var previous: int = int(active[key]["level"]) if active.has(key) else -1
				var level: int = 0 if dist<float(distances[0])*mul*(1.10 if previous==0 else 1.0) else (1 if dist<float(distances[1])*mul*(1.10 if previous==1 else 1.0) else 2)
				var center: Vector3 = a.get_center()
				var phase: float = float(int(island.data["seed"])%997)*.13
				var macro: float = (sin(center.x/22.0+sin(center.z/36.0+phase)*1.5)+cos(center.z/27.0+phase)+2.0)*.25
				var factor: float = float(p["density"])*(.64+.36*macro)*(.9+.20*float(e[10]))
				if island.nomade_assets!=null and island.nomade_assets.official.ready and island.nomade_assets.uses("grass"):
					factor*=2.65 if level==0 else (1.38 if level==1 else 1.0)
				var boost: float = 1.8 if intersects_brush(iid,a) else 1.0
				candidates.append({"key":key,"island":island,"tile":tile,"entry":e,"bounds":a,"distance":dist,"level":level,"factor":factor,"boost":boost})
	for iid: String in sources.keys():
		if not keep_sources.has(iid):
			sources.erase(iid)
	candidates.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["distance"])<float(b["distance"]))
	var selected: Dictionary = {}
	var quota: int = clampi(int(float(settings["max_instances"])*mul),1000,90000)
	var tri_quota: int = clampi(int(float(settings["max_triangles"])*mul),50000,2200000)
	var max_patches: int = clampi(int(float(settings["max_patches"])*mul),1,280)
	var planned: int = 0
	var planned_tris: int = 0
	var local_extra: int = 0
	for item: Dictionary in candidates:
		if selected.size()>=max_patches:
			break
		var level: int = int(item["level"])
		var e: Array = item["entry"]
		var densities: Array = settings["density"]
		var density: float = 0.0
		var estimate: int = 0
		var cost: int = 0
		while level<=2:
			density = clampf(float(densities[level])*float(item["factor"]),0.0,minf(12.0,3400.0/maxf(float(e[9])*float(item["boost"]),1.0)))
			estimate = ceili(float(e[9])*density*float(item["boost"]))+int(e[2])+1
			# Conservative: every near instance could use the flower model.
			cost = estimate*maxi(mesh_cost(level),int(flower_mesh.surface_get_array_len(0)/3.0) if level==0 else 0)
			if planned+estimate<=quota and planned_tris+cost<=tri_quota:
				break
			level += 1
		if level>2:
			continue
		var key: String = str(item["key"])
		selected[key] = true
		planned += estimate
		planned_tris += cost
		item["level"] = level
		item["density"] = density
		item["estimate"] = estimate
		item["cost"] = cost
		var island: Island=item["island"]
		if island.nomade_assets!=null and (island.nomade_assets.uses("grass") or island.nomade_assets.uses("details")):
			var bank: NomadeAssets=island.nomade_assets
			var local_lod: int=mini(2,level+int(bank.cfg["grass_lod_bias"][bank.quality]))
			var local_limit: int=cost+maxi(0,int(bank.cfg["grass_extra_triangle_cap"][bank.quality])-local_extra)
			var local_cost: int=estimate*maxi(bank.cost("grass",local_lod),int(flower_mesh.surface_get_array_len(0)/3.0))
			while local_lod<(3 if bank.official.ready else 2) and local_cost>local_limit:
				local_lod+=1
				local_cost=estimate*maxi(bank.cost("grass",local_lod),int(flower_mesh.surface_get_array_len(0)/3.0))
			if not bank.uses("grass"):
				local_cost=cost
			item["nomade_lod"]=local_lod
			item["nomade_limit"]=mini(local_limit,local_cost)
			local_extra+=maxi(0,int(item["nomade_limit"])-cost)
		if active.has(key) and int(active[key]["level"])==level and absf(float(active[key]["density"])-density)<.0001 and active[key]["tile"]["node"]==item["tile"]["node"] and int(active[key].get("nomade_lod",-1))==int(item.get("nomade_lod",-1)) and int(active[key].get("nomade_limit",-1))==int(item.get("nomade_limit",-1)):
			continue
		remove_patch(key)
		jobs.append(item)
	for key: String in active.keys():
		if not selected.has(key):
			remove_patch(key)
	jobs.reverse()
	recount()

func allowed_root(island: Island, p: Vector3) -> bool:
	for m: Vector4 in island.reserved:
		if Vector2(p.x-m.x,p.z-m.z).length_squared()<pow(m.w+.55,2):
			return false
	return true

func sample_patch(island: Island,tile: Dictionary,e: Array,density: float,boost: float,level: int,src: Dictionary) -> Dictionary:
	var grass: Array[Transform3D] = []
	var grass_colors: PackedColorArray = PackedColorArray()
	var flowers: Array[Transform3D] = []
	var flower_colors: PackedColorArray = PackedColorArray()
	var tris: PackedInt32Array = src["triangles"]
	var layout = island.layouts[0]
	var iid: String = str(island.data["id"])
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var lo: Vector3 = Vector3(float(e[3]),float(e[4]),float(e[5]))
	var hi: Vector3 = Vector3(float(e[6]),float(e[7]),float(e[8]))
	var local_brushes: Array = brushes_for(iid,AABB(lo,hi-lo))
	var local_reserves: Array[Vector4] = []
	for m: Vector4 in island.reserved:
		var q: Vector2 = Vector2(clampf(m.x,lo.x,hi.x),clampf(m.z,lo.z,hi.z))
		if q.distance_to(Vector2(m.x,m.z))<=m.w+.55:
			local_reserves.append(m)
	var offset: int = int(e[1])
	var amount: int = int(e[2])
	if offset<0 or amount<=0 or offset+amount>tris.size():
		return {"grass":grass,"grass_colors":grass_colors,"flowers":flowers,"flower_colors":flower_colors}
	for k in range(offset,offset+amount):
		var tri: int = tris[k]
		if tri<0 or tri*3+2>=layout.indices.size():
			continue
		var ids: Array[Vector2i] = []
		for j in range(3):
			ids.append(layout.samples[layout.indices[tri*3+j]])
		var x0: int = int(tile["x"])*island.n
		var z0: int = int(tile["z"])*island.n
		var a: Vector3 = island.point(island.top,x0+ids[0].x,z0+ids[0].y)
		var b: Vector3 = island.point(island.top,x0+ids[1].x,z0+ids[1].y)
		var c: Vector3 = island.point(island.top,x0+ids[2].x,z0+ids[2].y)
		var cross: Vector3 = (b-a).cross(c-a)
		var area: float = absf(cross.y)*.5
		if area<=.001:
			continue
		var up: Vector3 = cross.normalized()
		if up.y<0:
			up = -up
		var axis: Vector3 = (Vector3.RIGHT-up*up.dot(Vector3.RIGHT)).normalized()
		var orient: Basis = Basis(axis,up,axis.cross(up))
		var seed_value: int = world_seed+int(island.data["seed"])*104729+int(tile["x"])*73856093+int(tile["z"])*19349663+tri*83492791
		rng.seed = seed_value
		var n: int = ceili(area*density*boost)
		# Bounded, deterministic barycentric points. Prefix stable when grass LOD changes.
		for j in range(n):
			var u: float = sqrt(rng.randf())
			var v: float = rng.randf()
			var root: Vector3 = a*(1.0-u)+b*(u*(1.0-v))+c*(u*v)
			var random_accept: float = rng.randf()
			var angle: float = rng.randf_range(0,TAU)
			var width: float = rng.randf_range(.80,1.55)
			var height: float = rng.randf_range(.65,1.60)
			var hue: float = rng.randf()
			var tint: float = rng.randf()
			var flower_draw: float = rng.randf()
			var paint_multiplier: float = brush_at(Vector2(root.x,root.z),local_brushes)
			if random_accept>=clampf(paint_multiplier/boost,0.0,1.0):
				continue
			var reserved: bool = false
			for m: Vector4 in local_reserves:
				if Vector2(root.x-m.x,root.z-m.z).length_squared()<(m.w+.55)*(m.w+.55):
					reserved = true
					break
			if reserved:
				continue
			var basis: Basis = (orient*Basis(Vector3.UP,angle)).scaled_local(Vector3(width,height,width))
			var tr: Transform3D = Transform3D(basis,root-up*.015)
			var custom: Color = Color(hue,tint,0.0,1.0)
			if level==0 and flower_draw<.014 and iid in ["nomade","reino","planicies","jardim","ruinas","ventos"]:
				flowers.append(tr)
				flower_colors.append(custom)
			else:
				grass.append(tr)
				grass_colors.append(custom)
	return {"grass":grass,"grass_colors":grass_colors,"flowers":flowers,"flower_colors":flower_colors}

func batch(mesh: ArrayMesh, mat: ShaderMaterial, transforms: Array, colors: PackedColorArray) -> MultiMeshInstance3D:
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for i in range(transforms.size()):
		multi.set_instance_transform(i,transforms[i])
		multi.set_instance_custom_data(i,colors[i])
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = .8
	return node

func build_patch(item: Dictionary) -> void:
	var island: Island = item["island"]
	var tile: Dictionary = item["tile"]
	var parent: MeshInstance3D = tile["node"] as MeshInstance3D
	if not is_instance_valid(parent) or int(tile["level"])!=0 or island.proxy.visible:
		return
	var src: Dictionary = source(island)
	if src.is_empty():
		return
	var level: int = int(item["level"])
	var key: String = str(item["key"])
	var records: Dictionary = sample_patch(island,tile,item["entry"],float(item["density"]),float(item["boost"]),level,src)
	var grass: Array = records["grass"]
	var flowers: Array = records["flowers"]
	var group: Node3D = Node3D.new()
	group.name = "Micrograma_%s" % int(item["entry"][0])
	# Keep the complete legacy path byte-for-byte in behaviour for every other island and baseline.
	if not item.has("nomade_lod") or island.nomade_assets==null:
		if not grass.is_empty():
			group.add_child(batch(models[level],mat_for(island,false),grass,records["grass_colors"]))
		if not flowers.is_empty():
			group.add_child(batch(flower_mesh,mat_for(island,true),flowers,records["flower_colors"]))
		parent.add_child(group)
		active[key] = {"node":group,"tile":tile,"island":str(island.data["id"]),"bounds":item["bounds"],"level":level,"density":item["density"],"count":grass.size()+flowers.size(),"triangles":grass.size()*mesh_cost(level)+flowers.size()*int(flower_mesh.surface_get_array_len(0)/3.0)}
		return
	var used: int=0
	var actual_count: int=0
	if item.has("nomade_lod") and island.nomade_assets!=null:
		var samples: PackedColorArray=records["grass_colors"]
		if island.nomade_assets.official.ready and island.nomade_assets.uses("details"):
			# Mark flower anchors in the same stream, so they share the patch budget.
			for idx in range(flowers.size()):
				var tint: Color=records["flower_colors"][idx]
				tint.b=1.0
				grass.append(flowers[idx])
				samples.append(tint)
			flowers.clear()
		var result: Vector2i=build_nomade_patch(group,island,grass,samples,item,level)
		used=result.y
		actual_count=result.x
	elif not grass.is_empty():
		group.add_child(batch(models[level],mat_for(island,false),grass,records["grass_colors"]))
		used=grass.size()*mesh_cost(level)
		actual_count=grass.size()
	if not flowers.is_empty():
		var fc: int=int(flower_mesh.surface_get_array_len(0)/3.0)
		var limit: int=int(item.get("nomade_limit",2147483647))
		var amount: int=mini(flowers.size(),maxi(0,int(float(limit-used)/maxi(fc,1))))
		if amount>0:
			group.add_child(batch(flower_mesh,mat_for(island,true),flowers.slice(0,amount),records["flower_colors"].slice(0,amount)))
			used+=amount*fc
			actual_count+=amount
	parent.add_child(group)
	active[key] = {"node":group,"tile":tile,"island":str(island.data["id"]),"bounds":item["bounds"],"level":level,"density":item["density"],"count":actual_count,"triangles":used,"nomade_lod":item["nomade_lod"],"nomade_limit":item["nomade_limit"]}

func process_jobs(started: int) -> void:
	if not ok or not enabled:
		return
	for i in range(clampi(int(settings.get("builds_per_frame",1)),1,2)):
		if jobs.is_empty() or Time.get_ticks_usec()-started>8500:
			break
		build_patch(jobs.pop_back())

# Reuse the proven dry-triangle roots and user brushes, but replace their visual model.
func build_nomade_patch(group: Node3D,island: Island,grass: Array,colors: PackedColorArray,item: Dictionary,old_lod: int) -> Vector2i:
	var bank: NomadeAssets=island.nomade_assets
	var local_lod: int=int(item["nomade_lod"])
	var limit: int=int(item["nomade_limit"])
	var spent: int=0
	var amount: int=0
	var buckets: Dictionary={}
	var tints: Dictionary={}
	for i in range(grass.size()):
		var tr: Transform3D=grass[i]
		var up: Vector3=tr.basis.y.normalized()
		var root: Vector3=tr.origin+up*.015
		var eco: Color=bank.eco_at(root)
		var pick: float=colors[i].r
		var region: float=.5+.5*sin(root.x*.041+sin(root.z*.038)*1.7)
		var use_grass: bool=bank.uses("grass")
		var use_detail: bool=bank.uses("details") and old_lod==0 and eco.r>.17 and pick<float(bank.vegetation_cfg["detail_probability"])
		if use_grass and (eco.a>float(bank.vegetation_cfg["rock_mask_max"]) or colors[i].g>clampf(float(bank.cfg["grass_density_factor"][bank.quality])*(1.04-eco.r*float(bank.vegetation_cfg["forest_density_reduction"])),.35,1.0)):
			continue
		var model: String="old"
		var stretch: float=1.0
		if bank.official.ready and colors[i].b>.5:
			model="official/"+["flower_heliophila","flower_empodium","dandelion_01"][mini(2,int(pick*3))]
		elif use_detail:
			model="detail_%d" % posmod(hash(Vector2i(roundi(root.x*20),roundi(root.z*20))),3)
		elif use_grass:
			var variant: int=mini(2,floori(pick*3.0))
			if eco.g<.15 and root.y>7.0 and pick>float(bank.vegetation_cfg["medium_probability_threshold"]) and region>.35:
				variant=3+mini(2,floori(colors[i].g*3.0))
			if eco.g<.05 and root.y>6.0 and eco.b>float(bank.vegetation_cfg["high_min_moisture"]) and region>.55 and pick>float(bank.vegetation_cfg["high_probability_threshold"]):
				variant=6+int(colors[i].g>.5)
			if bank.official.ready:
				# Three distinct heights above the Bermuda layer, with a moist tall fringe.
				model="official/"+("grass_medium_01" if variant<3 else "grass_medium_02")
				stretch=(.44+.29*colors[i].g) if variant<3 else ((.71+.31*colors[i].g) if variant<6 else (1.35+.5*colors[i].g))
			else:
				model="grass_%d_%d" % [variant,local_lod]
		if bank.official.ready and model!="old":
			if model.begins_with("detail_"):
				model="official/"+("fern_02" if colors[i].g<.48 else "moss_01")
		var mesh: ArrayMesh=bank.official.get_mesh(model.trim_prefix("official/"),local_lod) if model.begins_with("official/") else (models[old_lod] if model=="old" else bank.meshes[model])
		if mesh==null:
			continue
		var tri_cost: int=bank.official.mesh_triangles(mesh) if model.begins_with("official/") else int(mesh.surface_get_array_len(0)/3.0)
		if spent+tri_cost>limit:
			continue
		if model!="old":
			var factor: float=.88+.22*colors[i].g
			var width: float=factor*(1.54 if model.begins_with("official/grass_") else 1.0)
			tr=Transform3D(tr.basis.orthonormalized().scaled_local(Vector3(width,factor*stretch,width)),root-up*.004)
		if not buckets.has(model):
			buckets[model]=[]
			tints[model]=PackedColorArray()
		buckets[model].append(tr)
		var cc: PackedColorArray=tints[model]
		cc.append(colors[i])
		tints[model]=cc
		amount+=1
		spent+=tri_cost
	for model: String in buckets:
		var mesh: ArrayMesh=bank.official.get_mesh(model.trim_prefix("official/"),local_lod) if model.begins_with("official/") else (models[old_lod] if model=="old" else bank.meshes[model])
		if mesh==null:
			continue
		var material: ShaderMaterial=null if model.begins_with("official/") else (mat_for(island,false) if model=="old" else bank.materials[model.get_slice("_",0)])
		var node: MultiMeshInstance3D=batch(mesh,material,buckets[model],tints[model])
		node.name="Nomade_"+model.replace("/","_")
		group.add_child(node)
	return Vector2i(amount,spent)
