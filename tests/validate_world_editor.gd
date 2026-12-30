extends SceneTree

const Store = preload("res://addons/thais_world_editor/store.gd")
const Catalog = preload("res://addons/thais_world_editor/catalog.gd")
const Terrain = preload("res://addons/thais_world_editor/terrain.gd")
const EditorPanel = preload("res://addons/thais_world_editor/editor_panel.gd")
const RuntimeLayer = preload("res://addons/thais_world_editor/runtime.gd")
var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if ok:
		print("PASS: "+message)
	else:
		failures += 1
		push_error("FAIL: "+message)

func run() -> void:
	var info: Dictionary = Store.world_info()
	check(not info.is_empty(),"snapshot active")
	if info.is_empty():
		quit(1)
		return
	var catalog = Catalog.new()
	catalog.load_catalog()
	check(catalog.entries.has("pine_tree_01:0"),"base tree")
	check(catalog.entries.has("rock_moss_set_01:0"),"reborn rock")
	check(catalog.entries.has("grass_medium_01:0"),"grass model")
	for key: String in ["pine_tree_01:0","rock_moss_set_01:0","grass_medium_01:0"]:
		check(not catalog.parts(key,1).is_empty(),"optimized model: "+key)
	var saved: Dictionary = Store.load_data(info,catalog.entries)
	check(not saved.has("error"),"manual data readable or absent")
	var d: Dictionary = {}
	for island: Dictionary in info["manifest"]["islands"]:
		if island["id"]=="nomade":
			d=island
	if d.is_empty():
		check(false,"nomade found")
		quit(1)
		return
	var holder := Node3D.new()
	root.add_child(holder)
	var terrain = Terrain.new()
	var ok: bool = terrain.load_island(info,d,holder)
	check(ok,"nomade terrain and hydrology: "+terrain.error)
	if ok:
		for marker: Dictionary in d["markers"]:
			check(terrain.ground(marker["x"],marker["z"]).is_empty(),"narrative reserve: "+str(marker["name"]))
		var dry: Dictionary = {}
		for x in range(-280,281,8):
			for z in range(-230,231,8):
				var p: Dictionary = terrain.ground(x,z)
				if not p.is_empty() and p["slope"]<30:
					dry=p
					break
			if not dry.is_empty():
				break
		check(not dry.is_empty(),"eligible land exists")
		if not dry.is_empty():
			var p: Vector3 = dry["p"]
			var hit: Variant = terrain.pick(p+Vector3.UP*50,Vector3.DOWN)
			check(hit!=null and p.distance_to(hit)<0.01,"pick and vertical ground agree")
			var r: Dictionary = {"asset":"pine_tree_01:0","p":[p.x,p.y,p.z],"yaw":0.0,"scale":1.0}
			check(catalog.make_batches(holder,[r],1)==0,"manual MultiMesh batch")
		for lake: Dictionary in d.get("waters",[]):
			if lake.get("kind")=="lake":
				var c: Array = lake["center"]
				check(terrain.ground(c[0],c[2]).is_empty(),"lake center protected")
	holder.free()
	# Exercise the actual editor panel, not just its dependencies.
	var panel = EditorPanel.new()
	root.add_child(panel)
	panel.initialize()
	check(panel.island_select.item_count == info["manifest"]["islands"].size(),"UI island selector")
	check(panel.model_select.item_count > 0,"UI model selector")
	check(panel.ready_to_edit and panel.initialized,"UI terrain initialized")
	check(is_instance_valid(panel.terrain_root) and panel.terrain_root.get_child_count() > 0,"UI terrain nodes")
	panel.free()
	print("THAIS WORLD EDITOR FAILURES: ",failures)
	quit(0 if failures==0 else 1)
