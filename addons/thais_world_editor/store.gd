@tool
extends RefCounted
## Authoring data is deliberately separate from the baked world and from user:// saves.
const PATH = "res://resources/world_editor/placements.json"
const LIMIT = 20000

static func read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))

static func world_info() -> Dictionary:
	var active: Variant = read_json("res://generated/active.json")
	if not active is Dictionary:
		return {}
	var snapshot: String = str(active.get("snapshot", ""))
	if not snapshot.begins_with("snapshots/") or ".." in snapshot or "\\" in snapshot:
		return {}
	var path: String = "res://generated/" + snapshot + "/manifest.json"
	var manifest: Variant = read_json(path)
	if not manifest is Dictionary or not manifest.get("islands") is Array:
		return {}
	return {"snapshot": snapshot, "hash": FileAccess.get_sha256(path), "manifest": manifest}

static func blank(info: Dictionary) -> Dictionary:
	return {"schema": 1, "snapshot": info["snapshot"], "manifest_sha256": info["hash"], "records": []}

static func load_data(info: Dictionary, catalog: Dictionary) -> Dictionary:
	if info.is_empty():
		return {"error": "Snapshot inválido."}
	if not FileAccess.file_exists(PATH):
		return blank(info)
	var data: Variant = read_json(PATH)
	if not data is Dictionary or int(data.get("schema", -1)) != 1 or data.get("snapshot") != info["snapshot"] or data.get("manifest_sha256") != info["hash"]:
		return {"error": "Arquivo inválido ou snapshot mudou. Preserve o arquivo e migre as edições explicitamente."}
	if not data.get("records") is Array or data["records"].size() > LIMIT:
		return {"error": "Lista de edições inválida ou acima do limite."}
	var ids: Dictionary = {}
	var islands: Dictionary = {}
	for island: Dictionary in info["manifest"]["islands"]:
		islands[str(island["id"])] = island
	for r: Variant in data["records"]:
		if not r is Dictionary or not r.get("id") is String or not r.get("island") is String or not r.get("asset") is String or not r.get("p") is Array:
			return {"error": "Registro inválido."}
		if r["id"].is_empty() or ids.has(r["id"]) or not islands.has(r["island"]) or not catalog.has(r["asset"]) or r["p"].size() != 3:
			return {"error": "ID duplicado, ilha/modelo ausente ou posição inválida."}
		for v: Variant in r["p"] + [r.get("yaw"), r.get("scale")]:
			if not (v is int or v is float) or not is_finite(float(v)):
				return {"error": "Transformação inválida."}
		var d: Dictionary = islands[r["island"]]
		if absf(float(r["p"][0])) > float(d["width"])*0.5 or absf(float(r["p"][2])) > float(d["depth"])*0.5 or float(r["p"][1]) < float(d["min_y"])-1.0 or float(r["p"][1]) > float(d["max_y"])+1.0 or float(r["scale"]) < 0.05 or float(r["scale"]) > 10.0:
			return {"error": "Transformação fora dos limites."}
		ids[r["id"]] = true
	return data

static func save_data(data: Dictionary, info: Dictionary) -> String:
	var now: Dictionary = world_info()
	if now.is_empty() or now["hash"] != info["hash"] or now["snapshot"] != info["snapshot"]:
		return "Snapshot mudou; gravação bloqueada."
	var target: String = ProjectSettings.globalize_path(PATH)
	var error: Error = DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	if error != OK:
		return "Não foi possível criar a pasta: %s" % error
	var temp: String = target + ".tmp"
	var f: FileAccess = FileAccess.open(temp, FileAccess.WRITE)
	if f == null:
		return "Não foi possível gravar o temporário."
	f.store_string(JSON.stringify(data, "\t") + "\n")
	f.flush()
	error = f.get_error()
	f.close()
	if error != OK:
		return "Falha de escrita: %s" % error
	if FileAccess.file_exists(target):
		error = DirAccess.copy_absolute(target, target + ".bak")
		if error != OK:
			return "Backup não criado; gravação cancelada."
	error = DirAccess.rename_absolute(temp, target)
	if error != OK:
		return "Não foi possível substituir o arquivo. Backup/temporário preservados: %s" % error
	return ""

static func vec(r: Dictionary) -> Vector3:
	return Vector3(float(r["p"][0]), float(r["p"][1]), float(r["p"][2]))

static func record_transform(r: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, float(r["yaw"])).scaled_local(Vector3.ONE * float(r["scale"])), vec(r))

static func uid() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()
