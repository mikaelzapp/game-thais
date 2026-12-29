extends SceneTree
## Structural headless checks. Run visually in Forward+ as a separate shader test.
const World = preload("res://scripts/world.gd")
var failures: int = 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)
func run() -> void:
	var scene: PackedScene = load("res://scenes/inspection.tscn") as PackedScene
	if scene == null:
		quit(1)
		return
	var world: World = scene.instantiate() as World
	root.add_child(world)
	await process_frame
	world.set_process(false)
	if not world.ready_ok:
		quit(1)
		return
	check(world.islands.size()==16,"Ilhas ausentes")
	check(world.atmosphere.profiles.size()==4,"Perfis de atmosfera ausentes")
	check(world.atmosphere.cloud_texture!=null,"Textura de nuvens ausente")
	check(world.atmosphere.cloud_root.get_child_count()==18,"Névoa celeste: 18 planos esperados")
	for i in range(4):
		world.atmosphere.apply(i)
		var p: Dictionary = world.atmosphere.profiles[i]
		check(world.atmosphere.title()==str(p["name"]),"Nome de preset divergente")
		check(is_equal_approx(world.atmosphere.environment.fog_density,float(p["fog_density"])),"Densidade divergente")
		for k: String in ["fresh","ocean","waterfall"]:
			var mat: ShaderMaterial = world.material_library.waters[k] as ShaderMaterial
			check(mat.get_shader_parameter("deep_tint") is Color,"Perfil de água não aplicado")
		print("PASS perfil: ",world.atmosphere.title())
	world.atmosphere.cycle()
	check(world.atmosphere.index==0,"Ciclo de perfil incorreto")
	world.set_quality(0)
	check(not world.atmosphere.cloud_root.visible and not world.atmosphere.environment.ssao_enabled,"Baixa qualidade não desativou efeitos")
	world.set_quality(1)
	check(world.atmosphere.cloud_root.visible,"Névoa não restaurada")
	world.atmosphere.toggle_clouds()
	check(not world.atmosphere.cloud_root.visible,"Alternância de nuvens falhou")
	world.atmosphere.toggle_clouds()
	check(world.atmosphere.cloud_root.visible,"Restauração de nuvens falhou")
	for island in world.islands:
		check(island.surface_material is ShaderMaterial,"Material ausente")
		check(island.hydrology_ok,"Hidrografia ausente")
		check(island.vegetation_ok,"Vegetação ausente")
	print("Falhas estruturais de atmosfera: ",failures,". Shader visual / FPS exigem Forward+.")
	world.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
