@tool
extends HBoxContainer

const Store = preload("res://addons/thais_world_editor/store.gd")
const Catalog = preload("res://addons/thais_world_editor/catalog.gd")
const Terrain = preload("res://addons/thais_world_editor/terrain.gd")
var catalog = Catalog.new()
var terrain = Terrain.new()
var info: Dictionary = {}
var data: Dictionary = {}
var current: Dictionary = {}
var history: Array = []
var redo_history: Array = []
var dirty: bool = false
var initialized: bool = false
var ready_to_edit: bool = false
var side: VBoxContainer
var island_select: OptionButton
var model_select: OptionButton
var mode: OptionButton
var radius: SpinBox
var density: SpinBox
var min_scale: SpinBox
var max_scale: SpinBox
var slope: SpinBox
var seed_value: SpinBox
var status: Label
var selection_label: Label
var view: SubViewportContainer
var viewport: SubViewport
var scene_root: Node3D
var terrain_root: Node3D
var base_root: Node3D
var edit_root: Node3D
var cursor: MeshInstance3D
var camera: Camera3D
var focus: Vector3 = Vector3.ZERO
var yaw: float = 0.0
var pitch: float = 0.9
var distance: float = 300.0
var selected_id: String = ""
var loaded_base_count: int = 0
var save_button: Button
var preview_toggle: CheckButton
var rotate_value: SpinBox
var scale_value: SpinBox

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = 320
	add_child(scroll)
	side = VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(side)
	label("THAIS WORLD EDITOR · 0.1 ALPHA")
	label("Ilha / bioma (snapshot ativo)")
	island_select = OptionButton.new()
	side.add_child(island_select)
	island_select.item_selected.connect(change_island)
	label("Biblioteca de modelos otimizados")
	model_select = OptionButton.new()
	model_select.clip_text = true
	side.add_child(model_select)
	label("Ferramenta · clique esquerdo")
	mode = OptionButton.new()
	for text: String in ["Pincel de objetos", "Objeto individual", "Borracha manual", "Selecionar manual", "Mover selecionado"]:
		mode.add_item(text)
	side.add_child(mode)
	radius = spin("Raio do pincel (m)", 1, 80, 1, 12)
	density = spin("Tentativas por clique", 1, 150, 1, 15)
	min_scale = spin("Escala mínima", 0.05, 10, 0.05, 0.85)
	max_scale = spin("Escala máxima", 0.05, 10, 0.05, 1.15)
	slope = spin("Inclinação máxima (graus)", 0, 60, 1, 35)
	seed_value = spin("Semente do pincel", 0, 2147483647, 1, 12001)
	button("Gerar no círculo central", generate_center)
	preview_toggle = CheckButton.new()
	preview_toggle.text = "Mostrar base procedural (prévia)"
	preview_toggle.button_pressed = true
	preview_toggle.toggled.connect(func(value: bool):
		if is_instance_valid(base_root):
			base_root.visible = value)
	side.add_child(preview_toggle)
	label("Objeto manual selecionado")
	selection_label = label("Nenhum")
	rotate_value = spin("Rotação Y (graus)", -360, 360, 1, 0)
	scale_value = spin("Escala selecionada", 0.05, 10, 0.05, 1)
	button("Aplicar rotação e escala", apply_transform)
	button("Remover selecionado", delete_selected)
	button("Desfazer edição", undo)
	button("Refazer edição", redo)
	save_button = button("Salvar alterações para o jogo", save)
	button("Recarregar biblioteca e ilha", reload_assets)
	button("Enquadrar ilha", frame_island)
	status = label("Preparando editor…")
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label("Botão direito: orbitar | botão do meio: mover câmera | roda: zoom.")
	label("Prévia de trabalho: não é a iluminação final. Áreas narrativas e água são protegidas. A borracha atua apenas na camada manual.")
	view = SubViewportContainer.new()
	view.stretch = true
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(view)
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	viewport.size = Vector2i(800, 600)
	view.add_child(viewport)
	view.gui_input.connect(on_input)
	scene_root = Node3D.new()
	viewport.add_child(scene_root)
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("7296ad")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c6d5ed")
	env.ambient_light_energy = 0.65
	env_node.environment = env
	scene_root.add_child(env_node)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52,-35,0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	scene_root.add_child(sun)
	camera = Camera3D.new()
	camera.far = 100000.0
	scene_root.add_child(camera)
	camera.current = true
	update_camera()
	cursor = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.985
	ring.outer_radius = 1.0
	cursor.mesh = ring
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("c4ff66")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cursor.material_override = mat
	cursor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene_root.add_child(cursor)
	cursor.hide()
	save_button.disabled = true
	call_deferred("initialize")

func label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(l)
	return l

func button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(callback)
	side.add_child(b)
	return b

func spin(text: String, lo: float, hi: float, step: float, value: float) -> SpinBox:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var s := SpinBox.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = value
	s.custom_minimum_size.x = 105
	row.add_child(s)
	side.add_child(row)
	return s

func initialize() -> void:
	if initialized or not is_node_ready():
		return
	ready_to_edit = false
	save_button.disabled = true
	status.text = "Carregando ilhas e modelos..."
	info = Store.world_info()
	if info.is_empty():
		status.text = "Snapshot invalido. Confira generated/active.json e manifest.json."
		push_warning("Thais World: snapshot invalido")
		return
	catalog.load_catalog()
	fill_models()
	data = Store.load_data(info,catalog.entries)
	if data.has("error"):
		status.text = str(data["error"])
		push_warning("Thais World: " + status.text)
		return
	island_select.clear()
	for d: Dictionary in info["manifest"]["islands"]:
		island_select.add_item(str(d.get("name",d["id"])) + " · " + str(d["biome"]))
		island_select.set_item_metadata(island_select.item_count-1,d)
	if island_select.item_count == 0 or model_select.item_count == 0:
		status.text = "Nenhuma ilha ou modelo importado. Recarregue apos importar os recursos."
		push_warning("Thais World: " + status.text)
		return
	island_select.select(0)
	change_island(0)
	initialized = ready_to_edit
	print("THAIS WORLD UI: ilhas=", island_select.item_count, " modelos=", model_select.item_count, " terreno=", ready_to_edit)

func fill_models() -> void:
	model_select.clear()
	var keys: Array = catalog.entries.keys()
	keys.sort()
	for key: String in keys:
		if catalog.available(key):
			model_select.add_item(str(catalog.entries[key]["category"]) + " · " + key)
			model_select.set_item_metadata(model_select.item_count-1,key)
	if model_select.item_count > 0:
		model_select.select(0)

func clear_root(node: Node3D) -> void:
	if is_instance_valid(node):
		node.free()

func change_island(index: int) -> void:
	if data.has("error") or index < 0 or index >= island_select.item_count:
		return
	ready_to_edit = false
	save_button.disabled = true
	selected_id = ""
	selection_label.text = "Nenhum"
	current = island_select.get_item_metadata(index)
	clear_root(terrain_root)
	clear_root(base_root)
	clear_root(edit_root)
	terrain_root = Node3D.new()
	scene_root.add_child(terrain_root)
	base_root = Node3D.new()
	scene_root.add_child(base_root)
	edit_root = Node3D.new()
	scene_root.add_child(edit_root)
	terrain = Terrain.new()
	if not terrain.load_island(info,current,terrain_root):
		status.text = terrain.error
		return
	ready_to_edit = true
	save_button.disabled = false
	frame_island()
	build_base_preview()
	refresh_edits()

func build_base_preview() -> void:
	# Nômade Reborn: real existing positions, simplified models. Other islands: coarse LOD0 proxies.
	loaded_base_count = 0
	if current["id"] == "nomade" and info["snapshot"] == "snapshots/v001":
		var records: Variant = Store.read_json("res://assets/nomade/reborn/objects.json")
		if records is Array:
			var preview: Array = []
			for row: Array in records:
				if row.size()!=8:
					continue
				var key: String = str(row[0])+":"+str(int(row[1]))
				if not catalog.entries.has(key) or str(catalog.entries[key]["category"]) not in ["tree","rock"]:
					continue
				preview.append({"asset":key,"p":[row[2],row[3],row[4]],"yaw":row[5],"scale":row[6]})
			loaded_base_count = preview.size()-catalog.make_batches(base_root,preview,3)
			base_root.visible = preview_toggle.button_pressed
			return
	var path: String = "res://generated/vegetation/"+str(info["snapshot"]).get_file()+"/"+str(current["id"])
	var idx: Variant = Store.read_json(path+"/index.json")
	if not idx is Dictionary:
		return
	var values: PackedFloat32Array = FileAccess.get_file_as_bytes(path+"/instances.bin").to_float32_array()
	var groups: Dictionary = {"tree":[],"rock":[],"plant":[]}
	for k: String in idx.get("index",{}):
		if not k.ends_with("_0_coarse"):
			continue
		for species: String in idx["index"][k]:
			var span: Array = idx["index"][k][species]
			var kind: String = "rock" if species in ["rock","crystal"] else ("plant" if species in ["bush","log"] else "tree")
			for j in range(int(span[0]),int(span[0])+int(span[1])):
				var at: int = j*7
				if at < 0 or at+6 >= values.size():
					continue
				var height: float = 5.0 if kind=="tree" else (0.8 if kind=="rock" else 0.6)
				groups[kind].append(Vector3(values[at],values[at+1]+height*0.5,values[at+2]))
	for kind: String in groups:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var mesh := SphereMesh.new()
		mesh.radius = 1.1 if kind=="tree" else 0.5
		mesh.height = 5.0 if kind=="tree" else 0.8
		mesh.radial_segments = 6
		mesh.rings = 3
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("344c31") if kind=="tree" else (Color("777b7b") if kind=="rock" else Color("769a4b"))
		mesh.material = mat
		mm.mesh = mesh
		mm.instance_count = groups[kind].size()
		for i in range(mm.instance_count):
			mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,groups[kind][i]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		base_root.add_child(mi)
		loaded_base_count += mm.instance_count
	base_root.visible = preview_toggle.button_pressed

func frame_island() -> void:
	if current.is_empty():
		return
	focus = Vector3(0,float(current["max_y"])*0.8,0)
	distance = maxf(float(current["width"]),float(current["depth"]))*0.85
	yaw = 0.0
	pitch = 1.05
	update_camera()

func update_camera() -> void:
	if not is_instance_valid(camera):
		return
	var offset := Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*distance
	if offset.length_squared() > 0.001:
		camera.look_at_from_position(focus+offset,focus,Vector3.UP)

func on_input(event: InputEvent) -> void:
	if not ready_to_edit:
		return
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			yaw -= event.relative.x*0.008
			pitch = clampf(pitch-event.relative.y*0.008,0.12,1.52)
			update_camera()
			view.accept_event()
		elif event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			var right: Vector3 = camera.global_transform.basis.x
			var forward := Vector3(-sin(yaw),0,-cos(yaw))
			focus -= right*event.relative.x*distance*0.0015
			focus += forward*event.relative.y*distance*0.0015
			update_camera()
			view.accept_event()
		# Raycast only on click: avoid scanning the full terrain on every mouse event.
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = clampf(distance*(0.84 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.19),5,30000)
			update_camera()
			view.accept_event()
		elif event.button_index == MOUSE_BUTTON_LEFT and view.size.x > 0 and view.size.y > 0:
			var p: Vector2 = event.position / view.size * Vector2(viewport.size)
			var hit: Variant = terrain.pick(camera.project_ray_origin(p),camera.project_ray_normal(p))
			if hit != null:
				var point: Vector3 = hit
				cursor.position = point+Vector3.UP*0.25
				cursor.scale = Vector3(radius.value,1,radius.value)
				cursor.show()
				edit_at(point)
			view.accept_event()

func remember() -> void:
	history.append(data["records"].duplicate(true))
	if history.size()>20:
		history.pop_front()
	redo_history.clear()
	dirty = true

func undo() -> void:
	if history.is_empty() or data.has("error"):
		return
	redo_history.append(data["records"].duplicate(true))
	data["records"] = history.pop_back()
	dirty = true
	selected_id = ""
	refresh_edits()

func redo() -> void:
	if redo_history.is_empty() or data.has("error"):
		return
	history.append(data["records"].duplicate(true))
	data["records"] = redo_history.pop_back()
	dirty = true
	selected_id = ""
	refresh_edits()

func current_records() -> Array:
	var result: Array = []
	for r: Dictionary in data.get("records",[]):
		if r["island"]==current.get("id"):
			result.append(r)
	return result

func refresh_edits() -> void:
	if not ready_to_edit:
		return
	clear_root(edit_root)
	edit_root = Node3D.new()
	scene_root.add_child(edit_root)
	var records: Array = current_records()
	var missing: int = catalog.make_batches(edit_root,records,1)
	selection_label.text = selected_id if not selected_id.is_empty() else "Nenhum"
	status.text = "%s | %d objetos manuais | %d base (prévia) | %d modelos ausentes | %s" % [current["id"],records.size(),loaded_base_count,missing,"não salvo" if dirty else "salvo"]

func spacing(key: String) -> float:
	var category: String = str(catalog.entries[key]["category"])
	return 2.8 if category=="tree" else (0.85 if category=="rock" else 0.2)

func can_place(p: Vector3,key: String,scale: float,records: Array,ignore: String="") -> bool:
	var gap: float = spacing(key)*scale
	for r: Dictionary in records:
		if r["id"]==ignore:
			continue
		var old: Vector3 = Store.vec(r)
		if Vector2(old.x,old.z).distance_squared_to(Vector2(p.x,p.z)) < pow(maxf(gap,spacing(r["asset"])*float(r["scale"])),2):
			return false
	return true

func generate_center() -> void:
	if ready_to_edit:
		paint(focus,false)

func edit_at(point: Vector3) -> void:
	match mode.selected:
		0: paint(point,false)
		1: paint(point,true)
		2: erase(point)
		3: select_nearest(point)
		4: move_selected(point)

func paint(point: Vector3,single: bool) -> void:
	if model_select.selected<0 or not ready_to_edit:
		return
	var key: String = model_select.get_item_metadata(model_select.selected)
	if catalog.parts(key,1).is_empty():
		status.text = "Modelo não importado ou inválido."
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed_value.value) ^ hash(Vector2(roundf(point.x*10),roundf(point.z*10)))
	var existing: Array = current_records()
	var added: Array = []
	for i in range(1 if single else int(density.value)):
		if data["records"].size()+added.size()>=Store.LIMIT:
			break
		var angle: float = rng.randf_range(0,TAU)
		var dist: float = 0.0 if single else sqrt(rng.randf())*radius.value
		var sample: Dictionary = terrain.ground(point.x+cos(angle)*dist,point.z+sin(angle)*dist)
		if sample.is_empty() or float(sample["slope"]) > slope.value:
			continue
		var p: Vector3 = sample["p"]
		var s: float = rng.randf_range(minf(min_scale.value,max_scale.value),maxf(min_scale.value,max_scale.value))
		if not can_place(p,key,s,existing):
			continue
		var r: Dictionary = {"id":Store.uid(),"island":current["id"],"asset":key,"p":[p.x,p.y,p.z],"yaw":rng.randf_range(0,TAU),"scale":s}
		added.append(r)
		existing.append(r)
	if added.is_empty():
		status.text = "Nenhum ponto elegível: água, reserva, inclinação, proximidade ou limite."
		return
	remember()
	data["records"].append_array(added)
	if single:
		selected_id = added[0]["id"]
		update_selected_controls(added[0])
	refresh_edits()

func erase(p: Vector3) -> void:
	var keep: Array = []
	for r: Dictionary in data["records"]:
		var q: Vector3 = Store.vec(r)
		if r["island"] != current["id"] or Vector2(p.x,p.z).distance_to(Vector2(q.x,q.z)) > radius.value:
			keep.append(r)
	if keep.size()==data["records"].size():
		return
	remember()
	data["records"] = keep
	selected_id = ""
	refresh_edits()

func selected_record() -> Dictionary:
	for r: Dictionary in current_records():
		if r["id"]==selected_id:
			return r
	return {}

func update_selected_controls(r: Dictionary) -> void:
	rotate_value.value = rad_to_deg(float(r["yaw"]))
	scale_value.value = float(r["scale"])

func select_nearest(p: Vector3) -> void:
	var nearest: float = radius.value
	selected_id = ""
	for r: Dictionary in current_records():
		var q: Vector3 = Store.vec(r)
		var d: float = Vector2(p.x,p.z).distance_to(Vector2(q.x,q.z))
		if d<=nearest:
			nearest = d
			selected_id = r["id"]
			update_selected_controls(r)
	selection_label.text = selected_id if not selected_id.is_empty() else "Nenhum"

func move_selected(p: Vector3) -> void:
	var r: Dictionary = selected_record()
	if r.is_empty():
		return
	var sample: Dictionary = terrain.ground(p.x,p.z)
	if sample.is_empty() or float(sample["slope"])>slope.value or not can_place(sample["p"],r["asset"],r["scale"],current_records(),selected_id):
		status.text = "Destino inválido."
		return
	remember()
	var q: Vector3 = sample["p"]
	r["p"] = [q.x,q.y,q.z]
	refresh_edits()

func apply_transform() -> void:
	var r: Dictionary = selected_record()
	if r.is_empty():
		return
	if not can_place(Store.vec(r),r["asset"],scale_value.value,current_records(),selected_id):
		status.text = "Escala sem espaço suficiente."
		return
	remember()
	r["yaw"] = deg_to_rad(rotate_value.value)
	r["scale"] = scale_value.value
	refresh_edits()

func delete_selected() -> void:
	var r: Dictionary = selected_record()
	if r.is_empty():
		return
	remember()
	data["records"].erase(r)
	selected_id = ""
	refresh_edits()

func save() -> void:
	if not ready_to_edit or data.has("error"):
		return
	var error: String = Store.save_data(data,info)
	if not error.is_empty():
		status.text = error
		return
	dirty = false
	refresh_edits()
	status.text += " | reinicie F5 para carregar"

func reload_assets() -> void:
	if not initialized:
		catalog.cache.clear()
		initialize()
		return
	if data.has("error"):
		status.text = "Reabra o projeto após recuperar o arquivo de edições."
		return
	catalog.cache.clear()
	catalog.load_catalog()
	fill_models()
	change_island(island_select.selected)
