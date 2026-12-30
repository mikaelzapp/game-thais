@tool
extends RefCounted
## Same LOD0 topology as scripts/island.gd. Never writes to generated/.
const Topology = preload("res://scripts/terrain_lod.gd")
const Store = preload("res://addons/thais_world_editor/store.gd")
var island: Dictionary
var vertices: PackedVector3Array
var cells: Dictionary = {}
var water_cells: Dictionary = {}
var chunks: Array = []
var cols: int
var rows: int
var step_x: float
var step_z: float
var sea: float
var low: float
var high: float
var water_vertices: PackedVector3Array
var error: String = ""

func load_island(info: Dictionary, data: Dictionary, root: Node3D) -> bool:
	island = data
	cols = int(data["cols"])
	rows = int(data["rows"])
	var n: int = int(info["manifest"]["resolution"])
	if cols < 2 or rows < 2 or n < 2 or cols != int(data["nx"])*n+1 or rows != int(data["nz"])*n+1:
		error = "Grade incompatível."
		return false
	var path: String = "res://generated/" + str(info["snapshot"]) + "/" + str(data["id"])
	var top: PackedFloat32Array = FileAccess.get_file_as_bytes(path + "/top.bin").to_float32_array()
	if top.size() != cols*rows*3:
		error = "top.bin ausente ou incompleto (verifique Git LFS)."
		return false
	var hyd: String = "res://generated/hydrology/" + str(info["snapshot"]).get_file() + "/" + str(data["id"])
	var index: Variant = Store.read_json(hyd + "/index.json")
	if not index is Dictionary or index.get("version") != "hydro_v1" or index.get("terrain_sha256") != FileAccess.get_sha256(path + "/top.bin"):
		error = "Hidrografia ausente/incompatível; edição bloqueada."
		return false
	var water: PackedFloat32Array = FileAccess.get_file_as_bytes(hyd + "/water.bin").to_float32_array()
	if water.size() != int(index["vertex_count"])*3:
		error = "Dados de água incompletos."
		return false
	sea = float(info["manifest"]["sea_level"])
	low = float(data["min_y"])-10.0
	high = float(data["max_y"])+10.0
	step_x = float(data["width"])/(cols-1)
	step_z = float(data["depth"])/(rows-1)
	vertices.resize(cols*rows)
	for i in range(vertices.size()):
		vertices[i] = Vector3(top[i*3], top[i*3+1], top[i*3+2])
	var layout = Topology.new(n, 0)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for tz in range(int(data["nz"])):
		for tx in range(int(data["nx"])):
			var verts := PackedVector3Array()
			var normals := PackedVector3Array()
			var colors := PackedColorArray()
			var box := AABB(vertices[(tz*n)*cols+tx*n], Vector3.ZERO)
			for s: Vector2i in layout.samples:
				var gx: int = tx*n+s.x
				var gz: int = tz*n+s.y
				var p: Vector3 = vertices[gz*cols+gx]
				verts.append(p)
				box = box.expand(p)
				var dx: Vector3 = vertices[gz*cols+mini(gx+1,cols-1)]-vertices[gz*cols+maxi(gx-1,0)]
				var dz: Vector3 = vertices[mini(gz+1,rows-1)*cols+gx]-vertices[maxi(gz-1,0)*cols+gx]
				var normal: Vector3 = dz.cross(dx).normalized()
				normals.append(normal)
				var color := Color("607c49").lerp(Color("807d70"), clampf(1.0-normal.y,0,1))
				if float(data["altitude"]) <= 0.0:
					color = Color("c2b38b").lerp(color, smoothstep(sea+1.0,sea+13.0,p.y))
					if p.y < sea:
						color = Color("426571")
				colors.append(color)
			var indices: PackedInt32Array = layout.indices
			var faces := PackedVector3Array()
			for i in range(0, indices.size(), 3):
				var a: Vector3 = verts[indices[i]]
				var b: Vector3 = verts[indices[i+1]]
				var c: Vector3 = verts[indices[i+2]]
				faces.append(a)
				faces.append(b)
				faces.append(c)
				var cell: Vector2i = cell_at((a+b+c)/3.0)
				if not cells.has(cell):
					cells[cell] = []
				cells[cell].append([a,b,c])
			chunks.append({"box": box.grow(0.01), "faces": faces})
			var arrays: Array = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = verts
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_COLOR] = colors
			arrays[Mesh.ARRAY_INDEX] = indices
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = material
			root.add_child(mi)
	# Use freshwater LOD0 triangles from the real hydrology sidecar.
	for key: String in index["index"]:
		if not key.ends_with("_0"):
			continue
		var groups: Dictionary = index["index"][key]
		if not groups.has("fresh"):
			continue
		var span: Array = groups["fresh"]
		var start: int = int(span[0])*3
		var end: int = start + int(span[1])*3
		if start < 0 or end > water.size() or (end-start)%9 != 0:
			error = "Intervalo hídrico inválido."
			return false
		for i in range(start,end,9):
			var a := Vector3(water[i],water[i+1],water[i+2])
			var b := Vector3(water[i+3],water[i+4],water[i+5])
			var c := Vector3(water[i+6],water[i+7],water[i+8])
			water_vertices.append(a)
			water_vertices.append(b)
			water_vertices.append(c)
			var lo: Vector2i = cell_at(a.min(b).min(c))
			var hi: Vector2i = cell_at(a.max(b).max(c))
			for z in range(lo.y,hi.y+1):
				for x in range(lo.x,hi.x+1):
					var cell := Vector2i(x,z)
					if not water_cells.has(cell):
						water_cells[cell] = []
					water_cells[cell].append([a,b,c])
	if not water_vertices.is_empty():
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = water_vertices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("487e99")
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = mat
		root.add_child(mi)
	return true

func cell_at(p: Vector3) -> Vector2i:
	return Vector2i(clampi(floori((p.x+float(island["width"])*0.5)/step_x),0,cols-2),clampi(floori((p.z+float(island["depth"])*0.5)/step_z),0,rows-2))

func pick(origin: Vector3, direction: Vector3) -> Variant:
	var best: Variant = null
	var distance: float = INF
	for chunk: Dictionary in chunks:
		var box: AABB = chunk["box"]
		if box.intersects_ray(origin,direction) == null:
			continue
		var faces: PackedVector3Array = chunk["faces"]
		for i in range(0,faces.size(),3):
			var p: Variant = Geometry3D.ray_intersects_triangle(origin,direction,faces[i],faces[i+1],faces[i+2])
			if p != null and origin.distance_squared_to(p) < distance:
				distance = origin.distance_squared_to(p)
				best = p
	return best

func ground(x: float, z: float) -> Dictionary:
	if absf(x) >= float(island["width"])*0.5 or absf(z) >= float(island["depth"])*0.5:
		return {}
	var origin := Vector3(x, high, z)
	var cell: Vector2i = cell_at(origin)
	for tri: Array in cells.get(cell, []):
		var hit: Variant = Geometry3D.ray_intersects_triangle(origin, Vector3.DOWN, tri[0],tri[1],tri[2])
		if hit == null:
			continue
		var normal: Vector3 = (tri[2]-tri[0]).cross(tri[1]-tri[0]).normalized()
		var p: Vector3 = hit
		if float(island["altitude"]) <= 0.0 and p.y <= sea+0.5:
			return {}
		for water: Array in water_cells.get(cell, []):
			var wet: Variant = Geometry3D.ray_intersects_triangle(origin, Vector3.DOWN, water[0],water[1],water[2])
			if wet != null and wet.y >= p.y-0.15:
				return {}
		for mark: Dictionary in island.get("markers", []):
			if Vector2(x,z).distance_to(Vector2(float(mark["x"]),float(mark["z"]))) < float(mark["radius"]):
				return {}
		return {"p": p, "slope": rad_to_deg(acos(clampf(absf(normal.y),0.0,1.0)))}
	return {}
