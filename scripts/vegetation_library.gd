extends RefCounted
## Shared meshes, one surface per species, no individual nodes or collision shapes.
const SHADER = preload("res://resources/vegetation.gdshader")
const PROFILE_PATH = "res://resources/vegetation_profiles.json"
var meshes: Dictionary = {}
var distant_meshes: Dictionary = {}
var near_overrides: Dictionary = {}
var near_cost: Dictionary = {}
var triangle_cost: Dictionary = {}
var distant_cost: Dictionary = {}
var species: Dictionary = {}
var settings: Dictionary = {}
var profile_hash: String = ""
var ok: bool = false

func setup() -> bool:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(PROFILE_PATH))
	if not raw is Dictionary:
		push_error("Vegetacao: perfis invalidos")
		return false
	profile_hash = FileAccess.get_sha256(PROFILE_PATH)
	species = raw["species"]
	settings = raw["runtime"].duplicate()
	var runtime_override: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://resources/vegetation_runtime.json"))
	if runtime_override is Dictionary:
		settings.merge(runtime_override,true)
	var models: Array[String] = []
	for key: String in species:
		models.append(key)
		if FileAccess.file_exists("res://assets/vegetation/"+key+"_distant.json"):
			models.append(key+"_distant")
	for model: String in models:
		var key: String = model.trim_suffix("_distant")
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/vegetation/"+model+".json"))
		if not data is Dictionary:
			push_error("Vegetacao: modelo ausente " + key)
			return false
		var vs: Array = data["vertices"]
		var ns: Array = data["normals"]
		var cs: Array = data["colors"]
		if vs.is_empty() or vs.size()%9!=0 or vs.size()!=ns.size() or vs.size()!=cs.size():
			push_error("Vegetacao: modelo invalido " + key)
			return false
		var verts: PackedVector3Array = PackedVector3Array()
		var norms: PackedVector3Array = PackedVector3Array()
		var colors: PackedColorArray = PackedColorArray()
		for i in range(0,vs.size(),3):
			verts.append(Vector3(float(vs[i]),float(vs[i+1]),float(vs[i+2])))
			norms.append(Vector3(float(ns[i]),float(ns[i+1]),float(ns[i+2])).normalized())
			colors.append(Color(float(cs[i]),float(cs[i+1]),float(cs[i+2])).srgb_to_linear())
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = norms
		arrays[Mesh.ARRAY_COLOR] = colors
		var mesh: ArrayMesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("wind_strength",float(species[key]["wind"]))
		mat.set_shader_parameter("material_roughness",.42 if key=="crystal" else .9)
		mat.set_shader_parameter("foliage",0.0 if key in ["crystal","rock","log","dead_tree","mushroom"] else 1.0)
		mesh.surface_set_material(0,mat)
		if model.ends_with("_distant"):
			distant_meshes[key] = mesh
			distant_cost[key] = int(verts.size()/3.0)
		else:
			meshes[key] = mesh
			triangle_cost[key] = int(verts.size()/3.0)
	# A separate high-definition rock model; retain the old asset and all instance positions.
	var rock: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/detail/rock_near.json"))
	if rock is Dictionary:
		var rv: Array = rock["vertices"]
		var rn: Array = rock["normals"]
		var rc: Array = rock["colors"]
		if not rv.is_empty() and rv.size()%9==0 and rv.size()==rn.size() and rv.size()==rc.size():
			var vp: PackedVector3Array = PackedVector3Array()
			var np: PackedVector3Array = PackedVector3Array()
			var cp: PackedColorArray = PackedColorArray()
			for i in range(0,rv.size(),3):
				vp.append(Vector3(float(rv[i]),float(rv[i+1]),float(rv[i+2])))
				np.append(Vector3(float(rn[i]),float(rn[i+1]),float(rn[i+2])).normalized())
				cp.append(Color(float(rc[i]),float(rc[i+1]),float(rc[i+2])).srgb_to_linear())
			var ar: Array = []
			ar.resize(Mesh.ARRAY_MAX)
			ar[Mesh.ARRAY_VERTEX]=vp
			ar[Mesh.ARRAY_NORMAL]=np
			ar[Mesh.ARRAY_COLOR]=cp
			var rm: ArrayMesh = ArrayMesh.new()
			rm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
			rm.surface_set_material(0,meshes["rock"].surface_get_material(0))
			near_overrides["rock"]=rm
			near_cost["rock"]=int(vp.size()/3.0)
	ok = true
	return true

func make_batch(key: String, records: PackedFloat32Array, start: int, count: int, near: bool) -> MultiMeshInstance3D:
	if not meshes.has(key) or count<=0 or start<0 or (start+count)*7>records.size():
		return null
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = near_overrides.get(key,meshes[key]) if near else distant_meshes.get(key,meshes[key])
	multi.instance_count = count
	for i in range(count):
		var a: int = (start+i)*7
		var pos: Vector3 = Vector3(records[a],records[a+1],records[a+2])
		var scale_value: float = records[a+4]
		var up: Vector3 = Vector3.UP
		# Ground cover follows the supporting triangle; trees remain upright.
		if key not in ["pine","conifer","oak","ancient","palm","bamboo","dead_tree"]:
			var nx: float = records[a+5]
			var nz: float = records[a+6]
			up = Vector3(nx,sqrt(maxf(0.0,1.0-nx*nx-nz*nz)),nz).normalized()
		var right: Vector3 = (Vector3.RIGHT-up*up.dot(Vector3.RIGHT)).normalized()
		var orient: Basis = Basis(right,up,right.cross(up)) * Basis(Vector3.UP,records[a+3])
		# The old taller ground cover remains, but no longer dominates the 2–6 cm carpet.
		var height_factor: float = .42 if key=="grass" else (.55 if key=="tuft" else 1.0)
		var basis: Basis = orient.scaled_local(Vector3(scale_value,scale_value*height_factor,scale_value))
		pos -= up*(.035*scale_value*height_factor)
		multi.set_instance_transform(i,Transform3D(basis,pos))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.name = key
	node.multimesh = multi
	# Only large near plants cast shadows; grass and far vegetation never do.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if near and key in ["pine","conifer","oak","ancient","palm","dead_tree","bamboo"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 2.0
	return node

func triangles_for(key: String, count: int, near: bool) -> int:
	var tris: int = int(near_cost.get(key,triangle_cost.get(key,0))) if near else int(distant_cost.get(key,triangle_cost.get(key,0)))
	return tris*count
