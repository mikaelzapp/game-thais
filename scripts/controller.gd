extends CharacterBody3D
const World = preload("res://scripts/world.gd")
const Island = preload("res://scripts/island.gd")
@export var flight_speed: float = 85.0
@export var walk_speed: float = 7.0
@export var sensitivity: float = .0023
@export var boost: float = 6.0
var physical: bool = false
var pending_drop: bool = false
var camera: Camera3D
var hud: Label
var controls: Label
var menu: PanelContainer
var map_panel: PanelContainer
var world: World
var pitch: float = -.25
var status: String = "Voo livre"
var hit_text: String = "Sem teste"
var on_ground: bool = false
var diagnostics: bool = false
var hud_panel: PanelContainer
var ui_layer: CanvasLayer
var ambient_hint: Label
var hud_timer: float = 0.0
var last_safe: Vector3 = Vector3.ZERO
var grass_brush_pending: int = 0
var brush_tall: bool = false
var grass_notice: String = ""
var grass_notice_time: int = 0
var bench_started: int = 0
var bench_frames: PackedFloat32Array = PackedFloat32Array()
var bench_context: Dictionary = {}
var nomade_inspection: int = -1
var nomade_capture_busy: bool = false

func _ready() -> void:
	world = get_parent() as World
	collision_layer = 0
	collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = .42
	capsule.height = 1.8
	shape.shape = capsule
	add_child(shape)
	camera = Camera3D.new()
	camera.position.y = .65
	camera.rotation.x = pitch
	camera.near = .1
	camera.far = 55000
	camera.current = true
	add_child(camera)
	_make_ui()

func teleport(index: int) -> void:
	if not world.ready_ok or index < 0 or index >= world.islands.size():
		return
	leave_physics()
	global_position = world.islands[index].spawn_position()
	last_safe = global_position
	rotation.y = 0
	pitch = -.25
	camera.rotation.x = pitch
	world.time_left = 0
	menu.hide()
	status = "Voo — " + str(world.islands[index].data["name"])

func leave_physics() -> void:
	physical = false
	pending_drop = false
	velocity = Vector3.ZERO
	collision_mask = 0
	collision_layer = 0
	on_ground = false
	status = "Voo livre"

func toggle_physics() -> void:
	if physical or pending_drop:
		leave_physics()
		return
	pending_drop = true
	velocity = Vector3.ZERO
	world.time_left = 0
	status = "Aguardando colisões locais (F2 cancela)"

func _physics_process(delta: float) -> void:
	if not world.ready_ok:
		return
	if physical:
		collision_mask=5 if world.reborn and world.reborn.active and world.nearest_island(global_position)==world.nomade else 1
	if grass_brush_pending != 0:
		paint_grass(grass_brush_pending < 0)
		grass_brush_pending = 0
	if hud_timer <= .04:
		var ground_hit: Dictionary = ray_down(220.0)
		if ground_hit.is_empty():
			hit_text = "Sem superfície física a 220 m"
		else:
			var hit_position: Vector3 = ground_hit["position"]
			hit_text = "Raycast: %.1f m abaixo" % (global_position.y-hit_position.y)
	if pending_drop:
		# Only switch when the actual PhysicsServer recognizes a solid surface below.
		var hit: Dictionary = ray_down(220.0)
		if not hit.is_empty():
			pending_drop = false
			physical = true
			collision_mask = 5 if world.reborn and world.reborn.active and world.nearest_island(global_position)==world.nomade else 1
			collision_layer = 2
			status = "Modo físico — gravidade ativa"
			last_safe = global_position
		else:
			return
	if menu.visible or map_panel.visible:
		return
	var lr: float = float(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)))
	var fb: float = float(int(Input.is_physical_key_pressed(KEY_W))-int(Input.is_physical_key_pressed(KEY_S)))
	var direction: Vector3 = global_basis.x*lr-global_basis.z*fb
	if physical:
		# Never step into a chunk whose physics has not yet streamed in.
		var next: Vector3 = global_position+direction.normalized()*walk_speed*.45
		if not world.collision_ready(next):
			status = "Aguardando chunk físico — F2 retorna ao voo"
			velocity = Vector3.ZERO
			return
		status = "Modo físico — gravidade ativa"
		var speed: float = walk_speed*(1.65 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
		direction = direction.normalized()*speed
		velocity.x = direction.x
		velocity.z = direction.z
		if not is_on_floor():
			velocity.y -= 9.81*delta
		elif Input.is_physical_key_pressed(KEY_SPACE):
			velocity.y = 5.0
		move_and_slide()
		on_ground = is_on_floor()
		if on_ground:
			last_safe = global_position+Vector3.UP*3
		if global_position.y < -420:
			leave_physics()
			global_position = last_safe
			status = "Resgate: retornou ao voo"
	else:
		var up: float = float(int(Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_E))-int(Input.is_physical_key_pressed(KEY_CTRL) or Input.is_physical_key_pressed(KEY_Q)))
		var ahead: Vector3 = -camera.global_basis.z
		if absf(pitch)>1.5:
			ahead = -global_basis.z
		direction = global_basis.x*lr+ahead*fb+Vector3.UP*up
		global_position += direction.normalized()*flight_speed*(boost if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)*delta
		var limit: float = float(world.manifest["world_size"])/2+2000
		global_position = global_position.clamp(Vector3(-limit,-650,-limit),Vector3(limit,27000,limit))
	# Camera near clipping changes only at high altitude; local walking keeps 0.1 m.
	camera.near = clampf((global_position.y-4000)*.001,.1,20.0)

func ray_down(distance: float) -> Dictionary:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(global_position,global_position-Vector3.UP*distance,1)
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if event.pressed else Input.MOUSE_MODE_VISIBLE
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			flight_speed = minf(flight_speed*1.35,1400)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			flight_speed = maxf(flight_speed/1.35,2)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x*sensitivity)
		pitch = clampf(pitch-event.relative.y*sensitivity,-PI/2+.001,PI/2-.001)
		camera.rotation.x = pitch
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				menu.hide()
				map_panel.hide()
			KEY_F1: controls.visible = not controls.visible
			KEY_F2: toggle_physics()
			KEY_F3: diagnostics = not diagnostics; hud_panel.visible = diagnostics
			KEY_F4: world.show_biomes = not world.show_biomes; world.refresh_debug()
			KEY_F6: world.show_chunks = not world.show_chunks; world.show_lod = false; world.refresh_debug()
			KEY_F7: world.show_lod = not world.show_lod; world.show_chunks = false; world.refresh_debug()
			KEY_F10:
				if world.reborn and world.reborn.forest:
					world.nomade_assets.baseline=false
					world.nomade_assets.official.ready=true
					world.nomade_assets.mode=0
					world.reborn.set_enabled(true)
					world.reborn.forest.inspect(self)
			KEY_F11:
				if world.reborn and world.reborn.forest:
					world.reborn.forest.enabled=not world.reborn.forest.enabled
					world.time_left=0.
					grass_notice="Floresta 01.7A" if world.reborn.forest.enabled else "Nômade 01.7"
					grass_notice_time=Time.get_ticks_msec()+3000
			KEY_F9:
				if world.reborn:
					world.nomade_assets.baseline=false
					world.nomade_assets.official.ready=true
					world.reborn.set_enabled(not world.reborn.enabled)
					nomade_notice()
			KEY_F8:
				if world.nomade_assets.official.records.size()==14:
					world.nomade_assets.official.ready=not world.nomade_assets.official.ready
					world.nomade_assets.baseline=false
					world.refresh_nomade_visual()
					grass_notice="Nômade: biblioteca oficial "+("ON" if world.nomade_assets.official.ready else "OFF")
				else:
					grass_notice="Nômade: biblioteca oficial ainda não importada"
				grass_notice_time=Time.get_ticks_msec()+4500
			KEY_N:
				if world.nomade_assets.ok:
					world.nomade_assets.baseline=not world.nomade_assets.baseline
					world.refresh_nomade_visual()
					nomade_notice()
			KEY_C:
				if world.nomade_assets.ok:
					if event.shift_pressed:
						world.nomade_assets.foliage=not world.nomade_assets.foliage
					else:
						world.nomade_assets.mode=(world.nomade_assets.mode+1)%5
						world.nomade_assets.baseline=false
					world.refresh_nomade_visual()
					nomade_notice()
			KEY_F12:
				if world.reborn and world.reborn.graphics:
					var gfx=world.reborn.graphics
					gfx.enabled=not gfx.enabled
					world.refresh_nomade_visual()
					grass_notice="Nômade 01.8" if gfx.enabled else "Floresta 01.7A"
					grass_notice_time=Time.get_ticks_msec()+3000
			KEY_Y:
				if world.reborn and world.reborn.graphics and world.reborn.graphics.enabled:
					var gfx=world.reborn.graphics
					gfx.set_profile((gfx.profile+1)%5)
					world.refresh_nomade_visual()
					grass_notice="01.8 · "+gfx.NAMES[gfx.profile]
					grass_notice_time=Time.get_ticks_msec()+3500
				elif world.nomade_assets.ok:
					world.nomade_assets.quality=(world.nomade_assets.quality+1)%4
					world.refresh_nomade_visual()
					nomade_notice()
			KEY_I: inspect_nomade()
			KEY_R: capture_nomade()
			KEY_V: world.toggle_vegetation()
			KEY_G:
				world.micrograss.enabled = not world.micrograss.enabled
				if not world.micrograss.enabled:
					world.micrograss.clear()
				world.time_left = 0.0
			KEY_L:
				world.carpet.enabled = not world.carpet.enabled
				world.carpet.clear()
				world.time_left = 0.0
			KEY_O: world.toggle_refinement()
			KEY_U: start_benchmark()
			KEY_J:
				brush_tall = event.shift_pressed
				grass_brush_pending = 1
			KEY_K:
				brush_tall = event.shift_pressed
				grass_brush_pending = -1
			KEY_P: world.atmosphere.cycle()
			KEY_B: world.atmosphere.toggle_clouds()
			KEY_H:
				menu.hide(); map_panel.hide(); ui_layer.visible = not ui_layer.visible
			KEY_M: _toggle_map()
			KEY_T: _toggle_menu()
			KEY_0:
				leave_physics();global_position = Vector3(0,24200,0);rotation.y = 0;pitch = -PI/2+.001;camera.rotation.x = pitch;world.time_left = 0
			KEY_F: flight_speed = 18.0 if flight_speed>50 else 240.0
			KEY_1: teleport(0)
			KEY_2: teleport(1)
			KEY_3: teleport(2)
			KEY_4: teleport(5)
			KEY_5: teleport(10)
			_: return
		get_viewport().set_input_as_handled()

func paint_grass(erase: bool) -> void:
	# Raycast is executed in the physics step, not the input callback.
	var a: Vector3 = camera.global_position
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(a,a-camera.global_basis.z*90.0,1)
	ray.exclude = [get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	var painted: bool = false
	if not hit.is_empty() and float(hit["normal"].y)>.65:
		var body: Node = hit["collider"] as Node
		while body!=null and not body is Island:
			body = body.get_parent()
		if body is Island:
			painted = world.micrograss.paint(body as Island,hit["position"],erase) if brush_tall else world.carpet.paint(body as Island,hit["position"],erase,hit["normal"])
	var brush_name: String = "Micrograma alta" if brush_tall else "Grama-tapete"
	if painted:
		grass_notice = brush_name + (": pincel de limpeza salvo" if erase else ": reforço salvo")
		world.time_left = 0.0
	else:
		grass_notice = brush_name + ": mire em solo válido e próximo, fora das reservas"
	grass_notice_time = Time.get_ticks_msec()+3500

func benchmark_context() -> Dictionary:
	var size: Vector2 = get_viewport().get_visible_rect().size
	return {"forest":world.reborn.forest.metrics() if world.reborn and world.reborn.forest and world.reborn.forest.live else {},"reborn":world.reborn.metrics() if world.reborn and world.reborn.active else {},"revision":"01.8" if world.reborn and world.reborn.graphics and world.reborn.graphics.live else "01.7A" if world.reborn and world.reborn.forest and world.reborn.forest.live else "01.7" if world.nomade_assets.reborn_active else "01.6.1","official_assets":world.nomade_assets.official.ready,"quality":world.quality,"carpet":world.carpet.enabled and world.vegetation_enabled,"tufts":world.micrograss.enabled and world.vegetation_enabled,"vegetation":world.vegetation_enabled,"refinement":world.visual_refinement,"position":[global_position.x,global_position.y,global_position.z],"viewport":[size.x,size.y],"light":world.atmosphere.title(),"chunks":world.loaded_count,"carpet_blades":world.carpet.count,"terrain_triangles":world.triangle_count,"pending_terrain":world.queued.size(),"pending_carpet":world.carpet.jobs.size()+int(not world.carpet.work.is_empty()),"pending_micrograss":world.micrograss.jobs.size(),"pending_vegetation":world.vegetation_jobs.size(),"nomade_baseline":world.nomade_assets.baseline,"nomade_mode":world.nomade_assets.mode,"nomade_quality":world.nomade_assets.quality,"nomade_foliage":world.nomade_assets.foliage,"camera_rotation":[rotation.y,pitch],"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"rendered_primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"vram_bytes":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),"static_ram_bytes":Performance.get_monitor(Performance.MEMORY_STATIC)}

func start_benchmark() -> void:
	if bench_started!=0:
		return
	bench_context=benchmark_context()
	bench_frames.clear()
	bench_started=Time.get_ticks_usec()
	grass_notice="Benchmark de 10 s: permaneça parado (U)"
	grass_notice_time=Time.get_ticks_msec()+10000

func benchmark_tick(delta: float) -> void:
	if bench_started==0:
		return
	bench_frames.append(delta*1000.0)
	var elapsed: float=float(Time.get_ticks_usec()-bench_started)/1000000.0
	if elapsed<10.0:
		return
	bench_frames.sort()
	var total: int=bench_frames.size()
	var result: Dictionary={"timestamp":Time.get_datetime_string_from_system(),"duration_s":elapsed,"frames":total,"mean_fps":float(total)/elapsed,"median_ms":bench_frames[mini(total-1,floori(total*.5))],"p95_ms":bench_frames[mini(total-1,floori(total*.95))],"start":bench_context,"end":benchmark_context()}
	var bench_path:String="user://benchmark_nomade_017a.jsonl" if world.reborn and world.reborn.forest and world.reborn.forest.live else "user://benchmark_nomade_017.jsonl" if world.nomade_assets.reborn_active else "user://benchmark_nomade_016.jsonl"
	var file: FileAccess=FileAccess.open(bench_path,FileAccess.READ_WRITE)
	if file==null:
		file=FileAccess.open(bench_path,FileAccess.WRITE)
	if file!=null:
		file.seek_end()
		file.store_line(JSON.stringify(result))
		file.close()
		grass_notice="Benchmark: %.1f FPS médios | p95 %.2f ms | salvo em %s" % [result["mean_fps"],result["p95_ms"],bench_path]
	else:
		grass_notice="Benchmark: %.1f FPS médios | falha ao salvar" % result["mean_fps"]
	print("THAIS BENCH: ",JSON.stringify(result))
	grass_notice_time=Time.get_ticks_msec()+8000
	bench_started=0
	bench_frames.clear()

func _process(delta: float) -> void:
	if not world.ready_ok:
		return
	benchmark_tick(delta)
	hud_timer -= delta
	if hud_timer > 0:
		return
	hud_timer = .20
	var island: Island = world.nearest_island(global_position)
	var label: String = "Oceano"
	var biome: String = "Oceano profundo"
	var tile_label: String = "—"
	if island and island.distance_to_box(island.to_local(global_position),island.bounds)<200:
		label = str(island.data["name"])
		biome = str(island.biome_info["name"])
		var local: Vector3 = island.to_local(global_position)
		var best: float = INF
		for t: Dictionary in island.tiles:
			var d: float = island.distance_to_box(local,t["bounds"])
			if d < best:
				best = d
				tile_label = "%d,%d | LOD %d" % [t["x"],t["z"],t["level"]]
	ambient_hint.text = "%s  ·  P luz  ·  H foto  ·  L tapete  ·  G tufos  ·  F1 ajuda  ·  F3 dados" % world.atmosphere.title()
	if island==world.nomade and world.nomade_assets.ok:
		ambient_hint.text+="  ·  F10 floresta | F11 comparar | F9 Reborn | N original"
	if Time.get_ticks_msec()<grass_notice_time:
		ambient_hint.text = grass_notice
	var fps: float = Engine.get_frames_per_second()
	hud.text = "THAIS / GEOGRAFIA 01\n%s\nFPS %.0f | %.2f ms\nXYZ %.1f / %.1f / %.1f m\nIlha: %s\nBioma predominante: %s\nChunk: %s\nChunks ativos: %d | colisões: %d\nTriângulos dos chunks: %d\nVegetação: %d inst. / %d chunks / %d tris\nRAM estática Godot: %.1f MiB\nVoo: %.1f m/s | solo: %s\n%s\nSeed: %s | fila: %d" % [status,fps,1000.0/maxf(fps,1),global_position.x,global_position.y,global_position.z,label,biome,tile_label,world.loaded_count,world.collision_count,world.triangle_count,world.vegetation_count,world.vegetation_tiles,world.vegetation_triangles,Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0,flight_speed,"SIM" if on_ground else "NÃO",hit_text,str(world.manifest["seed"]),world.queued.size()]
	hud.text += "\nMicrograma: %d tufos / %d setores / %d tris | fila %d | %s" % [world.micrograss.count,world.micrograss.patch_count,world.micrograss.triangles,world.micrograss.jobs.size(),"ON" if world.micrograss.enabled and world.vegetation_enabled else "OFF"]

	hud.text += "\nTapete: %d lâminas / %d células / %d tris | fila %d | %s\nRefino geométrico: %s (O)" % [world.carpet.count,world.carpet.cell_count,world.carpet.triangles,world.carpet.jobs.size(),"ON" if world.carpet.enabled and world.vegetation_enabled else "OFF","ON" if world.visual_refinement else "OFF"]

	if world.reborn and world.reborn.active and island==world.nomade:
		var extra:Dictionary=world.reborn.metrics()
		hud.text+="\nReborn 01.7 · %d objetos / %d tris · %d tufos / %d tris · fila %d" % [extra["objects"],extra["object_triangles"],extra["meadow"],extra["blade_triangles"],extra["pending"]]

func _make_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	ui_layer = layer
	add_child(layer)
	var panel: PanelContainer = PanelContainer.new()
	hud_panel = panel
	panel.position = Vector2(12,12)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(panel)
	hud = Label.new()
	hud.add_theme_font_size_override("font_size",16)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(hud)
	panel.hide()
	controls = Label.new()
	controls.text = "WASD voo | Espaço/E sobe | Ctrl/Q desce | Shift acelera | scroll velocidade\nBotão direito + mouse: olhar | Esc libera | F1 ajuda | F2 físico | F3 HUD\nF4 biomas | F6 chunks | F7 LOD | V vegetação | M mapa | T teleporte | 0 visão geral | F modo de velocidade\nP alterna luz | B névoa celeste | H modo fotografia\nG tufos ON/OFF | L grama-tapete ON/OFF | O refino geométrico\nJ reforçar tapete | K limpar tapete | Shift+J/K pincéis de tufos | U benchmark 10s\nFloresta 01.7A: F10 visitar | F11 comparar | F12 gráficos 01.8\nNômade: F9 Reborn | F8 modelos oficiais | N antes/depois | C componente | Shift+C folhas | Y qualidade local | I inspeção | R captura"
	controls.position = Vector2(12,540)
	controls.add_theme_font_size_override("font_size",14)
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(controls)
	controls.hide()
	ambient_hint = Label.new()
	ambient_hint.position = Vector2(16,16)
	ambient_hint.add_theme_font_size_override("font_size",16)
	ambient_hint.add_theme_color_override("font_outline_color",Color(.06,.09,.1,.9))
	ambient_hint.add_theme_constant_override("outline_size",5)
	ambient_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ambient_hint)
	panel.position.y = 45
	menu = PanelContainer.new()
	menu.position = Vector2(360,30)
	menu.custom_minimum_size = Vector2(340,460)
	layer.add_child(menu)
	menu.hide()
	map_panel = PanelContainer.new()
	map_panel.position = Vector2(330,20)
	map_panel.custom_minimum_size = Vector2(640,640)
	layer.add_child(map_panel)
	map_panel.hide()

func _toggle_menu() -> void:
	if menu.visible:
		menu.hide()
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	map_panel.hide()
	if menu.get_child_count()==0:
		var box: VBoxContainer = VBoxContainer.new()
		menu.add_child(box)
		var title: Label = Label.new()
		title.text = "Teletransporte — 16 ilhas"
		box.add_child(title)
		var grid: GridContainer = GridContainer.new()
		grid.columns = 2
		box.add_child(grid)
		for i in range(world.islands.size()):
			var button: Button = Button.new()
			button.text = str(world.islands[i].data["name"])
			button.pressed.connect(teleport.bind(i))
			grid.add_child(button)
		var select: OptionButton = OptionButton.new()
		for s: String in ["Baixa","Média","Alta","Ultra","Inspeção"]:
			select.add_item(s)
		select.select(world.quality)
		select.item_selected.connect(world.set_quality)
		box.add_child(select)
		var close: Button = Button.new()
		close.text = "Fechar"
		close.pressed.connect(menu.hide)
		box.add_child(close)
	menu.show()

func _toggle_map() -> void:
	if map_panel.visible:
		map_panel.hide()
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.hide()
	if map_panel.get_child_count()==0:
		var img: Texture2D = ResourceLoader.load(world.active_path+"/maps/world.png") as Texture2D
		if img != null:
			var tex: TextureRect = TextureRect.new()
			tex.texture = img
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			map_panel.add_child(tex)
	map_panel.show()

func nomade_notice() -> void:
	var bank=world.nomade_assets
	grass_notice="Nômade: %s | %s | folhas %s" % ["01.5.1 original" if bank.baseline else ("01.7 " if bank.reborn_active else ("01.6.1 " if bank.official.ready else "01.6 "))+bank.mode_title(),bank.cfg["names"][bank.quality],"ON" if bank.foliage else "OFF"]
	grass_notice_time=Time.get_ticks_msec()+4500

func inspect_nomade() -> void:
	if world.nomade==null:
		return
	var rows: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://resources/nomade/inspection_points.json"))
	if not rows is Array or rows.is_empty():
		return
	nomade_inspection=(nomade_inspection+1)%rows.size()
	var row: Dictionary=rows[nomade_inspection]
	var a: Array=row["camera_local"]
	var b: Array=row["look_local"]
	var cp: Vector3=world.nomade.to_global(Vector3(float(a[0]),float(a[1]),float(a[2])))
	var target: Vector3=world.nomade.to_global(Vector3(float(b[0]),float(b[1]),float(b[2])))
	leave_physics()
	global_position=cp-Vector3.UP*camera.position.y
	last_safe=global_position
	var d: Vector3=(target-cp).normalized()
	rotation.y=atan2(-d.x,-d.z)
	pitch=atan2(d.y,Vector2(d.x,d.z).length())
	camera.rotation.x=pitch
	world.time_left=0.0
	grass_notice="Inspeção %d/%d — %s | N compara na mesma câmera" % [nomade_inspection+1,rows.size(),row["name"]]
	grass_notice_time=Time.get_ticks_msec()+5000

func capture_nomade() -> void:
	if nomade_capture_busy or world.nomade==null or world.nearest_island(global_position)!=world.nomade or DisplayServer.get_name()=="headless":
		return
	nomade_capture_busy=true
	var was_visible: bool=ui_layer.visible
	ui_layer.hide()
	await RenderingServer.frame_post_draw
	var image: Image=get_viewport().get_texture().get_image()
	var directory: String=ProjectSettings.globalize_path("res://docs/screenshots/01_7")
	var err: Error=DirAccess.make_dir_recursive_absolute(directory)
	if err!=OK and err!=ERR_ALREADY_EXISTS:
		directory=ProjectSettings.globalize_path("user://screenshots/01_7")
		DirAccess.make_dir_recursive_absolute(directory)
	var tag: String="reborn" if world.nomade_assets.reborn_active else "antes_0151" if world.nomade_assets.baseline else ("oficial_%d" if world.nomade_assets.official.ready else "base_016_%d") % world.nomade_assets.mode
	var path: String=directory+"/p%02d_%s_%d.png" % [nomade_inspection+1,tag,Time.get_ticks_msec()]
	var result: Error=image.save_png(path) if image!=null and not image.is_empty() else ERR_CANT_CREATE
	ui_layer.visible=was_visible
	nomade_capture_busy=false
	grass_notice="Captura: "+path if result==OK else "Falha na captura: "+str(result)
	grass_notice_time=Time.get_ticks_msec()+6000
