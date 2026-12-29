extends SceneTree
## Run using Godot console: --headless --path . --script res://tests/validate_godot.gd
const World = preload("res://scripts/world.gd")
const Island = preload("res://scripts/island.gd")
const Controller = preload("res://scripts/controller.gd")
var failures: int = 0
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var scene: PackedScene = load("res://scenes/inspection.tscn") as PackedScene
	if not scene:
		quit(1)
		return
	var world: World = scene.instantiate() as World
	root.add_child(world)
	await process_frame
	if not world.ready_ok or world.islands.size()!=16 or world.biomes.size()!=20:
		push_error("Inicialização ou configuração falhou")
		quit(1)
		return
	var explorer: Controller = world.get_node("Explorer") as Controller
	for i in range(world.islands.size()):
		explorer.teleport(i)
		var island: Island = world.islands[i]
		var local: Vector3 = island.to_local(explorer.global_position)
		# Build collision directly around spawn; wait for physics to synchronize.
		for tile: Dictionary in island.tiles:
			if island.distance_to_box(local,tile["bounds"])<world.collision_radius:
				island.set_tile(tile,0,true)
		await physics_frame
		await physics_frame
		var result: Dictionary = explorer.ray_down(220)
		if result.is_empty():
			failures += 1
			push_error("Raycast falhou: " + str(island.data["id"]))
			continue
		var hit: Vector3 = result["position"]
		var normal: Vector3 = result["normal"]
		print("Raycast: ", island.data["id"], " / ", hit, " / inclinacao: ", rad_to_deg(normal.angle_to(Vector3.UP)), " graus")
		# Drop capsule from 2m; physical controller must reach is_on_floor.
		explorer.global_position = hit+Vector3.UP*3
		explorer.toggle_physics()
		for step in range(180):
			await physics_frame
			if explorer.is_on_floor():
				break
		if not explorer.is_on_floor():
			failures += 1
			push_error("Corpo não estabilizou: " + str(island.data["id"]) + " / posicao final: " + str(explorer.global_position) + " / fisico: " + str(explorer.physical) + " / parede: " + str(explorer.is_on_wall()))
		else:
			print("PASS física: ",island.data["id"]," / ",hit)
		explorer.leave_physics()
	print("Falhas físicas: ",failures)
	world.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
