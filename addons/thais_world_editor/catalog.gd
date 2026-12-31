@tool
extends RefCounted
const Store = preload("res://addons/thais_world_editor/store.gd")
var entries: Dictionary = {}
var cache: Dictionary = {}
var official
var reborn
var forest
var shared:=false

func attach(base,bank,trees) -> void:
	official=base.official
	reborn=bank
	forest=trees
	shared=true

func load_catalog() -> void:
	entries.clear()
	var base: Variant = Store.read_json("res://resources/nomade/allowed_assets.json")
	if base is Dictionary:
		for a: Dictionary in base.get("assets", []):
			var lods: Array = a.get("lods", [])
			if lods.is_empty():
				continue
			var paths: Array = []
			for lod: Dictionary in lods:
				for p: String in a.get("processed_files", {}):
					if p.ends_with("/" + str(lod["file"])):
						paths.append("res://" + p)
						break
			if paths.size() == lods.size():
				entries[str(a["id"]) + ":0"] = {"id": a["id"], "category": a["category"], "paths": paths, "height": float(lods[0].get("height_m", 1.0))}
	var reborn: Variant = Store.read_json("res://resources/nomade/reborn/manifest_017.json")
	if reborn is Dictionary:
		for id: String in reborn.get("assets", {}):
			var a: Dictionary = reborn["assets"][id]
			var variants: Array = a.get("variants", [])
			for i in range(variants.size()):
				var paths: Array = []
				for lod: Dictionary in variants[i]["lods"]:
					paths.append("res://assets/nomade/reborn/" + id + "/" + str(lod["file"]))
				if not paths.is_empty():
					entries[id + ":" + str(i)] = {"id": id, "category": a["role"], "paths": paths, "height": float(variants[i].get("height_m", 1.0))}

	var meta=Store.read_json("res://resources/nomade/forest/manifest_017a.json")
	var approved=Store.read_json("res://resources/nomade/forest/forest_017a.json")
	if approved is Dictionary and meta is Dictionary:
		for id:String in approved.approved:
			var v:Dictionary=meta.variants[id]
			entries["forest/"+id]={"id":id,"category":v.kind,"height":v.height,"diam":v.diam,"conifer":id.begins_with("fir_")}

func available(key: String) -> bool:
	if key.begins_with("forest/"):return entries.has(key) and shared and forest!=null and key.substr(7) in forest.approved
	return entries.has(key) and ResourceLoader.exists(entries[key]["paths"][0], "PackedScene")

func parts(key: String, lod: int) -> Array:
	if not entries.has(key):
		return []
	if shared:
		var id:String=entries[key].id
		var model:ArrayMesh
		if key.begins_with("forest/"):
			if not available(key):return []
			model=forest.mesh_at(id,lod)
		else:
			model=reborn.meshes.get(reborn.key(id,key.get_slice(":",1).to_int(),lod))
			if not model:model=official.get_mesh(id,lod)
		if model and model.get_surface_count()>0:return [{"mesh":model,"transform":Transform3D.IDENTITY}]
	if key.begins_with("forest/"):return []
	var paths: Array = entries[key]["paths"]
	var path: String = paths[clampi(lod, 0, paths.size()-1)]
	if cache.has(path):
		return cache[path]
	if not ResourceLoader.exists(path, "PackedScene"):
		return []
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		return []
	var root: Node = scene.instantiate()
	var result: Array = []
	collect(root, Transform3D.IDENTITY, result)
	root.free()
	if not result.is_empty():
		cache[path] = result
	return result

func collect(node: Node, parent: Transform3D, result: Array) -> void:
	var local: Transform3D = parent
	if node is Node3D:
		local = parent * node.transform
	if node is MeshInstance3D and node.mesh != null and node.mesh.get_surface_count() > 0:
		var mesh: Mesh = node.mesh
		if node.material_override != null or node.get_surface_override_material_count() > 0:
			mesh = node.mesh.duplicate() as Mesh
			for i in range(mesh.get_surface_count()):
				var material: Material = node.material_override if node.material_override != null else node.get_surface_override_material(i)
				if material != null:
					mesh.surface_set_material(i, material)
		result.append({"mesh": mesh, "transform": local})
	for child: Node in node.get_children():
		collect(child, local, result)

func make_batches(parent: Node3D, records: Array, lod: int) -> int:
	var groups: Dictionary = {}
	for r: Dictionary in records:
		var key: String = str(r["asset"])
		if not groups.has(key):
			groups[key] = []
		groups[key].append(Store.record_transform(r))
	var missing: int = 0
	for key: String in groups:
		var meshes: Array = parts(key, lod)
		if meshes.is_empty():
			missing += groups[key].size()
			continue
		for part: Dictionary in meshes:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = part["mesh"]
			mm.instance_count = groups[key].size()
			for i in range(mm.instance_count):
				mm.set_instance_transform(i, groups[key][i] * part["transform"])
			var instance := MultiMeshInstance3D.new()
			instance.multimesh = mm
			parent.add_child(instance)
	return missing
