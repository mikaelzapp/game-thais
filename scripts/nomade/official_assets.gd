@tool
extends RefCounted
## Validate the complete bank before the first tile can select an official model.
const FOLIAGE=preload("res://resources/nomade/official_foliage.gdshader")
const IDS = ["pine_tree_01","fir_tree_01","pine_sapling_medium","grass_bermuda_01","grass_medium_01","grass_medium_02","moss_01","dandelion_01","flower_heliophila","flower_empodium","fern_02","shrub_01","pine_roots","tree_stump_01"]
const TERRAIN = ["Grass004","Ground078","Ground110"]
var ready: bool = false
var records: Dictionary = {}
var cache: Dictionary = {}
var crowns: Array[ShaderMaterial] = []

func setup() -> bool:
	ready=false
	cache.clear()
	records.clear()
	crowns.clear()
	var data: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://resources/nomade/allowed_assets.json"))
	if not data is Dictionary or str(data.get("island",""))!="nomade" or not data.get("assets",[]) is Array or data["assets"].size()!=17:
		return false
	var seen: Dictionary={}
	var verified: Dictionary={}
	for e: Dictionary in data["assets"]:
		var id: String=str(e.get("id",""))
		if seen.has(id) or (id not in IDS and id not in TERRAIN) or str(e.get("license",""))!="CC0-1.0":
			return false
		seen[id]=true
		if id in TERRAIN:
			if str(e.get("status",""))!="imported":
				return false
			continue
		if str(e.get("status",""))!="processed" or not e.get("lods",[]) is Array or e["lods"].size()!=4:
			return false
		var files: Dictionary=e.get("processed_files",{})
		if files.size()!=4+3*int(e.get("materials",0)):
			return false
		for p: String in files:
			if p.get_base_dir()!="assets/nomade/processed/models/"+id or p.get_extension() not in ["glb","png"]:
				return false
			if str(files[p]).length()!=64 or FileAccess.get_sha256("res://"+p)!=str(files[p]):
				push_warning("Nômade: hash divergente em "+p)
				return false
		for l in range(4):
			var path: String="assets/nomade/processed/models/%s/lod%d.glb" % [id,l]
			var record: Dictionary=e["lods"][l]
			if int(record.get("lod",-1))!=l or int(record.get("triangles",0))<=0 or str(record.get("file",""))!="lod%d.glb" % l:
				return false
			if not files.has(path) or not ResourceLoader.exists("res://"+path,"PackedScene"):
				return false
		verified[id]=e
	records=verified
	ready=true
	for id: String in IDS:
		for lod: int in range(4):
			var mesh: ArrayMesh=get_mesh(id,lod)
			if mesh==null or mesh.get_surface_count()!=int(records[id]["lods"][lod]["materials"]):
				push_warning("Nômade: falha na importação de %s LOD%d, banco desativado" % [id,lod])
				ready=false
				records.clear()
				cache.clear()
				crowns.clear()
				return false
	return true

func triangles(id: String,lod: int) -> int:
	return int(records[id]["lods"][clampi(lod,0,3)]["triangles"]) if ready and records.has(id) else 0

func mesh_triangles(mesh: ArrayMesh) -> int:
	var total: int=0
	if mesh==null:
		return 0
	for i in range(mesh.get_surface_count()):
		if mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:
			return 0
		var n: int=mesh.surface_get_array_index_len(i)
		if mesh.surface_get_array_len(i)<3 or n%3!=0:
			return 0
		total+=int((n if n>0 else mesh.surface_get_array_len(i))/3.0)
	return total

func get_mesh(id: String,lod: int) -> ArrayMesh:
	if not ready or not records.has(id):
		return null
	lod=clampi(lod,0,3)
	var key: String="%s/%d" % [id,lod]
	if cache.has(key):
		return cache[key] as ArrayMesh
	var res: PackedScene=ResourceLoader.load("res://assets/nomade/processed/models/%s/lod%d.glb" % [id,lod],"PackedScene") as PackedScene
	if res==null:
		return null
	var root: Node=res.instantiate()
	var instances: Array[Node]=root.find_children("*","MeshInstance3D",true,false)
	if root is MeshInstance3D:
		instances.push_front(root)
	var mesh: ArrayMesh
	if instances.size()==1:
		var node: MeshInstance3D=instances[0] as MeshInstance3D
		# Blender exports one joined, pivot-normalized mesh with identity transform.
		var transform: Transform3D=node.transform
		var parent: Node=node.get_parent()
		while parent is Node3D:
			transform=(parent as Node3D).transform*transform
			parent=parent.get_parent()
		if transform.is_equal_approx(Transform3D.IDENTITY) and node.mesh is ArrayMesh:
			mesh=node.mesh.duplicate() as ArrayMesh
	root.free()
	if mesh==null or mesh_triangles(mesh)!=triangles(id,lod):
		push_warning("Nomade: GLB inválido ou triângulos divergentes: "+key)
		return null
	for s in range(mesh.get_surface_count()):
		var material: Material=mesh.surface_get_material(s)
		if not material is StandardMaterial3D:
			return null
		if material is StandardMaterial3D:
			var mat: StandardMaterial3D=material.duplicate() as StandardMaterial3D
			if mat.albedo_texture==null or mat.normal_texture==null or mat.roughness_texture==null:
				push_warning("Nômade: material PBR incompleto "+key)
				return null
			mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED and mat.albedo_texture!=null:
				var leaf: ShaderMaterial=ShaderMaterial.new()
				leaf.shader=FOLIAGE
				leaf.set_shader_parameter("grass",id.begins_with("grass_"))
				leaf.set_shader_parameter("color_map",mat.albedo_texture)
				leaf.set_shader_parameter("tint",mat.albedo_color)
				leaf.set_shader_parameter("roughness_value",mat.roughness)
				leaf.set_shader_parameter("normal_strength",mat.normal_scale)
				leaf.set_shader_parameter("has_normal",mat.normal_enabled and mat.normal_texture!=null)
				if mat.normal_texture!=null:
					leaf.set_shader_parameter("normal_map",mat.normal_texture)
				if mat.roughness_texture!=null:
					leaf.set_shader_parameter("rough_map",mat.roughness_texture)
					leaf.set_shader_parameter("rough_channel",channel_mask(mat.roughness_texture_channel))
				if mat.ao_enabled and mat.ao_texture!=null:
					leaf.set_shader_parameter("ao_map",mat.ao_texture)
					leaf.set_shader_parameter("ao_channel",channel_mask(mat.ao_texture_channel))
				var height: float=maxf(mesh.get_aabb().size.y,.01)
				leaf.set_shader_parameter("plant_height",height)
				leaf.set_shader_parameter("wind_strength",minf(.045,height*.15))
				if id in ["pine_tree_01","fir_tree_01","pine_sapling_medium"]:
					crowns.append(leaf)
					leaf.set_shader_parameter("canopy",true)
				leaf.set_shader_parameter("alpha_cut",mat.alpha_scissor_threshold if mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else .42)
				mesh.surface_set_material(s,leaf)
			else:
				mesh.surface_set_material(s,mat)
	cache[key]=mesh
	return mesh

func channel_mask(channel: int) -> Vector4:
	match channel:
		0: return Vector4(1,0,0,0)
		1: return Vector4(0,1,0,0)
		2: return Vector4(0,0,1,0)
		3: return Vector4(0,0,0,1)
		_: return Vector4(.333333,.333333,.333334,0)
