extends Node3D
## Optional independent authoring layer. Never modifies baked terrain or base vegetation.
const Store = preload("res://addons/thais_world_editor/store.gd")
const Catalog = preload("res://addons/thais_world_editor/catalog.gd")
const TILE = 64.0
const LOAD_RADIUS = 210.0
const UNLOAD_RADIUS = 255.0
const MAX_BUILDS = 2
var catalog = Catalog.new()
var tiles: Dictionary = {}
var loaded: Dictionary = {}
var player: Node3D
var world: Node3D
var timer: float = 0.0
var running: bool = false

func _ready() -> void:
	set_process(false)
	call_deferred("initialize")

func initialize(path:String=Store.PATH) -> void:
	if running or not FileAccess.file_exists(path):
		return
	world = get_parent() as Node3D
	if world == null or not bool(world.get("ready_ok")):
		return
	player = world.get_node_or_null("Explorer") as Node3D
	if player == null:
		return
	var info: Dictionary = Store.world_info()
	catalog.load_catalog()
	var data: Dictionary = Store.load_data(info,catalog.entries,path)
	if data.has("error"):
		push_warning("Thais World Editor: " + str(data["error"]))
		return
	var rb=world.get("reborn")
	if rb and rb.graphics and rb.graphics.ready_ok:
		catalog.attach(rb.base,rb.lib,rb.forest.bank)
		rb.graphics.apply_edits(data,catalog.entries)
	var islands: Dictionary = {}
	for d: Dictionary in info["manifest"]["islands"]:
		islands[d["id"]] = d
	for original: Dictionary in data["records"]:
		var r: Dictionary = original.duplicate(true)
		var d: Dictionary = islands[r["island"]]
		var p: Vector3 = Store.vec(r)
		var ix: int = floori(p.x/TILE)
		var iz: int = floori(p.z/TILE)
		var key: String = "%s/%d/%d" % [r["island"],ix,iz]
		if not tiles.has(key):
			var origin := Vector3(float(d["x"]),0,float(d["z"]))
			tiles[key] = {"center":origin+Vector3((ix+0.5)*TILE,0,(iz+0.5)*TILE),"origin":origin,"records":[]}
		tiles[key]["records"].append(r)
	running = true
	set_process(true)
	print("THAIS WORLD EDITOR: %d manual objects in %d tiles" % [data["records"].size(),tiles.size()])

func _process(delta: float) -> void:
	if not running or not is_instance_valid(player):
		return
	timer -= delta
	if timer > 0.0:
		return
	timer = 0.18
	# World coordinates are local to the parent, not absolute island coordinates.
	var p: Vector3 = world.to_local(player.global_position)
	var jobs: Array = []
	for key: String in tiles:
		var c: Vector3 = tiles[key]["center"]
		var distance: float = Vector2(c.x,c.z).distance_to(Vector2(p.x,p.z))
		if loaded.has(key):
			if distance > UNLOAD_RADIUS:
				var node: Node3D = loaded[key]
				node.queue_free()
				loaded.erase(key)
		elif distance <= LOAD_RADIUS:
			jobs.append({"key":key,"distance":distance})
	jobs.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["distance"]) < float(b["distance"]))
	for i in range(mini(MAX_BUILDS,jobs.size())):
		load_tile(jobs[i]["key"])

func load_tile(key: String) -> void:
	var tile: Dictionary = tiles[key]
	var root := Node3D.new()
	root.position = tile["origin"]
	add_child(root)
	var records: Array = tile["records"]
	catalog.shared=key.begins_with("nomade/") and catalog.forest!=null
	var missing: int = catalog.make_batches(root,records,1)
	if missing > 0:
		push_warning("Thais World Editor: %d objects missing in tile %s" % [missing,key])
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	for r: Dictionary in records:
		var asset: String = r["asset"]
		var entry: Dictionary = catalog.entries[asset]
		var category: String = entry["category"]
		if category not in ["tree","rock"] or catalog.parts(asset,1).is_empty():
			continue
		var h: float = float(entry["height"])*float(r["scale"])
		if category == "rock" and h < 0.33:
			continue
		var shape := CollisionShape3D.new()
		var p: Vector3 = Store.vec(r)
		if category == "tree":
			var cylinder := CylinderShape3D.new()
			cylinder.height = maxf(0.1,h*0.8)
			cylinder.radius = maxf(.06,float(entry.diam)*r.scale*.46) if entry.has("diam") else clampf(h*0.03,0.06,0.8)
			shape.shape = cylinder
			shape.position = p+Vector3.UP*cylinder.height*0.5
		else:
			var box := BoxShape3D.new()
			box.size = Vector3(h*0.9,h*0.75,h*0.9)
			shape.shape = box
			shape.position = p+Vector3.UP*box.size.y*0.5
		shape.rotation.y = float(r["yaw"])
		body.add_child(shape)
	loaded[key] = root
