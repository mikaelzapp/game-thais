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
var preview18=preload("res://addons/thais_world_editor/preview_018.gd").new()
var lod:OptionButton
var quality:OptionButton
var category:OptionButton
var search:LineEdit
var minimum:SpinBox
var angle_value:SpinBox
var perf:Label
var thumbnail:SubViewport
var thumb_model:Node3D
var thumb_eye:Camera3D
var debounce:Timer
var controls:Dictionary={}
var stroke:=false
var stroke_saved:=false
var previous_hit:=Vector3.INF
var last_drag:=0
var last_draw:=0
var last_meter:=0
var show_regions:Node3D
const FILTERS=["","tree","grass","rock","flower","plant","detail","log","shrub"]

func options(names:Array) -> OptionButton:
	var button18:=OptionButton.new()
	for title:String in names:button18.add_item(title)
	side.add_child(button18)
	return button18

func build_controls() -> void:
	perf=label("Preparando prévia")
	quality=options(["Baixo","Médio","Alto","Ultra","Cinemático"])
	quality.select(1)
	quality.item_selected.connect(func(i:int):change_setting(i,"quality"))
	lod=options(["LOD automático","LOD 0 · inspeção","LOD 1 · próximo","LOD 2 · médio","LOD 3 · distante"])
	lod.item_selected.connect(func(_i:int):rebuild())
	debounce=Timer.new()
	debounce.one_shot=true
	debounce.wait_time=.22
	debounce.timeout.connect(rebuild)
	add_child(debounce)
	search=LineEdit.new()
	search.placeholder_text="Pesquisar modelo…"
	search.text_changed.connect(func(_s:String):fill_models())
	side.add_child(search)
	category=options(["Todos os modelos","Árvores","Grama","Rochas","Flores","Plantas","Detalhes","Troncos","Arbustos"])
	category.item_selected.connect(func(_i:int):fill_models())
	var card:=SubViewportContainer.new()
	card.custom_minimum_size.y=126
	card.stretch=true
	card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	side.add_child(card)
	thumbnail=SubViewport.new()
	thumbnail.own_world_3d=true
	thumbnail.render_target_update_mode=SubViewport.UPDATE_DISABLED
	card.add_child(thumbnail)
	thumb_eye=Camera3D.new()
	thumb_eye.environment=Environment.new()
	thumb_eye.environment.background_mode=Environment.BG_COLOR
	thumb_eye.environment.background_color=Color("202c31")
	thumb_eye.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	thumb_eye.environment.ambient_light_color=Color.WHITE
	thumb_eye.environment.ambient_light_energy=.66
	thumb_eye.near=.008
	thumb_eye.fov=32
	thumbnail.add_child(thumb_eye)
	var lamp:=DirectionalLight3D.new()
	lamp.rotation_degrees=Vector3(-40,-22,0)
	lamp.light_energy=1.7
	thumbnail.add_child(lamp)

func miniature(i:int) -> void:
	clear_root(thumb_model)
	if i<0 or not ready_to_edit:return
	var key:String=model_select.get_item_metadata(i)
	thumb_model=Node3D.new()
	thumbnail.add_child(thumb_model)
	var bounds:=AABB()
	for part:Dictionary in catalog.parts(key,1):
		var mi:=MeshInstance3D.new()
		mi.mesh=part.mesh
		mi.transform=part.transform
		thumb_model.add_child(mi)
		var box:AABB=mi.transform*mi.mesh.get_aabb()
		bounds=box if mi.get_index()==0 else bounds.merge(box)
	var center:=bounds.get_center()
	thumb_eye.look_at_from_position(center+Vector3(.27,.17,1.)*maxf(.1,bounds.get_longest_axis_size()*2.2),center)
	thumbnail.render_target_update_mode=SubViewport.UPDATE_ONCE

func layer18() -> Dictionary:
	if not data.has("nomade018"):data.nomade018={}
	var layer:Dictionary=data.nomade018
	if not layer.has("settings"):layer.settings={}
	if not layer.has("hidden"):layer.hidden={}
	if not layer.has("protected"):layer.protected=[]
	return layer

func change_setting(v:float,k:String) -> void:
	if not ready_to_edit or not catalog.shared:return
	remember()
	var layer:=layer18()
	if k=="quality":
		layer.quality=int(v)
		rebuild()
	else:
		layer.settings[k]=v
		refresh_edits()

func rebuild() -> void:
	if not ready_to_edit or not catalog.shared:return
	debounce.stop()
	build_base_preview()
	refresh_edits()

func _process(_dt:float) -> void:
	if not ready_to_edit or not visible or Time.get_ticks_msec()-last_meter<500:return
	last_meter=Time.get_ticks_msec()
	perf.text="%d FPS  ·  %d objetos  ·  ≈ %d tri" % [Engine.get_frames_per_second(),current_records().size()+(loaded_base_count if base_root.visible else 0),preview18.triangles] if catalog.shared else "Prévia simplificada"

func protected_at(p:Vector3) -> bool:
	if not catalog.shared:return false
	for c:Array in data.get("nomade018",{}).get("protected",[]):
		if Vector2(p.x-c[0],p.z-c[1]).length_squared()<=c[2]*c[2]:return true
	return false

func protect(p:Vector3,remove:bool) -> void:
	if not catalog.shared or absf(p.x)>300 or absf(p.z)>250:return
	remember()
	var layer:=layer18()
	if remove:
		layer.protected=layer.protected.filter(func(c:Array)->bool:return Vector2(p.x-c[0],p.z-c[1]).length()>c[2])
	else:layer.protected.append([p.x,p.z,radius.value])
	refresh_edits()

func drop_base(p:Vector3) -> void:
	if not catalog.shared:return
	var erase_ids:Array=[]
	for id:String in preview18.near_ids(p,radius.value):
		var r:Dictionary=preview18.items[id]
		if category.selected>0 and catalog.entries[r.asset].category!=FILTERS[category.selected]:continue
		if not protected_at(r.pos) and not data.get("nomade018",{}).get("hidden",{}).has(id):erase_ids.append(id)
	if erase_ids.is_empty():return
	remember()
	var layer:=layer18()
	for id:String in erase_ids:layer.hidden[id]=true
	rebuild()

func draw_regions() -> void:
	clear_root(show_regions)
	show_regions=Node3D.new()
	scene_root.add_child(show_regions)
	if not catalog.shared:return
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("ffbe61")
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test=true
	for c:Array in data.get("nomade018",{}).get("protected",[]):
		var mi:=MeshInstance3D.new()
		mi.mesh=cursor.mesh
		mi.material_override=mat
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var g:Dictionary=terrain.ground(c[0],c[1])
		mi.position=Vector3(c[0],g.p.y+.08 if not g.is_empty() else 0.,c[1])
		mi.scale=Vector3(c[2],1.,c[2])
		show_regions.add_child(mi)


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
	label("THAIS WORLD  /  01.8")
	label("Ilha / bioma (snapshot ativo)")
	island_select = OptionButton.new()
	side.add_child(island_select)
	island_select.item_selected.connect(change_island)
	build_controls()
	model_select = OptionButton.new()
	model_select.clip_text = true
	side.add_child(model_select)
	model_select.item_selected.connect(miniature)
	label("Ferramenta · clique esquerdo")
	mode = OptionButton.new()
	for text: String in ["Pincel de objetos", "Objeto individual", "Borracha manual", "Selecionar manual", "Mover selecionado", "Excluir base por categoria", "Proteger círculo", "Desproteger círculo"]:
		mode.add_item(text)
	side.add_child(mode)
	radius = spin("Raio do pincel (m)", 1, 80, 1, 12)
	density = spin("Tentativas por clique", 1, 150, 1, 15)
	minimum = spin("Distância mínima (m)",0,40,.1,0)
	angle_value = spin("Rotação individual (°)",-360,360,1,0)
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
	label("Arraste para pintar. O filtro de categoria também limita a exclusão procedural. Água e reservas protegidas.")
	label("NÔMADE  /  ajustes para F5")
	for k:String in Store.CONTROLS:
		var s:=spin(Store.CONTROLS[k],0,2,.05,1)
		controls[k]=s
		s.value_changed.connect(change_setting.bind(k))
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
	if not Engine.is_editor_hint() or is_visible_in_tree():call_deferred("initialize")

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
		if not search.text.is_empty() and not key.to_lower().contains(search.text.to_lower()):continue
		if category.selected>0 and catalog.entries[key].category!=FILTERS[category.selected]:continue
		if catalog.available(key):
			model_select.add_item(str(catalog.entries[key]["category"]) + " · " + key)
			model_select.set_item_metadata(model_select.item_count-1,key)
	if model_select.item_count > 0:
		model_select.select(0)
	miniature(model_select.selected)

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
	preview18.detach(self)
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
	if current.id=="nomade" and info.snapshot=="snapshots/v001":
		if not preview18.open(self):
			status.text="Falha na biblioteca do Nômade. Verifique hashes e importação."
			return
	quality.disabled=not catalog.shared
	lod.disabled=not catalog.shared
	for k in controls:controls[k].editable=catalog.shared
	for i in range(5,8):mode.set_item_disabled(i,not catalog.shared)
	if not catalog.shared and mode.selected>4:mode.select(0)
	ready_to_edit = true
	save_button.disabled = false
	fill_models()
	frame_island()
	debounce.stop()
	build_base_preview()
	refresh_edits()

func build_base_preview() -> void:
	loaded_base_count = 0
	if catalog.shared:
		preview18.configure(self)
		preview18.draw(self)
		base_root.visible=preview_toggle.button_pressed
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
		if ready_to_edit and catalog.shared:debounce.start()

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
		elif stroke and event.button_mask & MOUSE_BUTTON_MASK_LEFT and Time.get_ticks_msec()-last_drag>66:
			stamp(event.position)
			view.accept_event()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		stroke=false
		stroke_saved=false
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = clampf(distance*(0.84 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.19),5,30000)
			update_camera()
			view.accept_event()
		elif event.button_index == MOUSE_BUTTON_LEFT and view.size.x > 0 and view.size.y > 0:
			stroke=mode.selected in [0,2,5]
			stroke_saved=false
			previous_hit=Vector3.INF
			stamp(event.position)
			view.accept_event()

func stamp(position2:Vector2) -> void:
	last_drag=Time.get_ticks_msec()
	var p:Vector2=position2/view.size*Vector2(viewport.size)
	var hit:Variant=terrain.pick(camera.project_ray_origin(p),camera.project_ray_normal(p))
	if hit==null or previous_hit.distance_to(hit)<maxf(.15,radius.value*.27):return
	previous_hit=hit
	cursor.position=hit+Vector3.UP*.25
	cursor.scale=Vector3(radius.value,1,radius.value)
	cursor.show()
	edit_at(hit)

func remember() -> void:
	if stroke and stroke_saved:return
	stroke_saved=stroke
	history.append(data.duplicate(true))
	if history.size()>20:
		history.pop_front()
	redo_history.clear()
	dirty = true

func undo() -> void:
	if history.is_empty() or data.has("error"):
		return
	redo_history.append(data.duplicate(true))
	data = history.pop_back()
	dirty = true
	selected_id = ""
	if catalog.shared:build_base_preview()
	refresh_edits()

func redo() -> void:
	if redo_history.is_empty() or data.has("error"):
		return
	history.append(data.duplicate(true))
	data = redo_history.pop_back()
	dirty = true
	selected_id = ""
	if catalog.shared:build_base_preview()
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
	var level:=1
	if catalog.shared:
		level=lod.selected-1 if lod.selected>0 else (0 if distance<30. else (1 if distance<95. else 2))
	var missing: int = catalog.make_batches(edit_root,records,level)
	if catalog.shared:
		var layer:Dictionary=data.get("nomade018",{})
		quality.select(layer.get("quality",1))
		for k:String in controls:controls[k].set_value_no_signal(layer.get("settings",{}).get(k,1.))
		preview18.configure(self)
		missing+=preview18.missing
		preview18.estimate(self)
	draw_regions()
	selection_label.text = selected_id if not selected_id.is_empty() else "Nenhum"
	status.text = "%s | %d objetos manuais | %d base (prévia) | %d modelos ausentes | %s" % [current["id"],records.size(),loaded_base_count,missing,"não salvo" if dirty else "salvo"]

func spacing(key: String) -> float:
	var category: String = str(catalog.entries[key]["category"])
	return 2.8 if category=="tree" else (0.85 if category=="rock" else 0.2)

func can_place(p: Vector3,key: String,scale: float,records: Array,ignore: String="") -> bool:
	if protected_at(p):return false
	var gap: float = maxf(minimum.value,spacing(key)*scale)
	if catalog.shared:
		var hidden:Dictionary=data.get("nomade018",{}).get("hidden",{})
		for id:String in preview18.near_ids(p,maxf(gap,4.)):
			if hidden.has(id):continue
			var base_item:Dictionary=preview18.items[id]
			var category18:String=catalog.entries[base_item.asset].category
			var clearance:=minimum.value
			if category18 in ["tree","rock"]:
				clearance=maxf(gap,minf(4.,base_item.height*(.06 if category18=="tree" else .8)))
			if Vector2(base_item.pos.x-p.x,base_item.pos.z-p.z).length()<clearance:return false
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
		5: drop_base(point)
		6: protect(point,false)
		7: protect(point,true)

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
		var r: Dictionary = {"id":Store.uid(),"island":current["id"],"asset":key,"p":[p.x,p.y,p.z],"yaw":deg_to_rad(angle_value.value) if single else rng.randf_range(0,TAU),"scale":s}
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
		if r["island"] != current["id"] or protected_at(q) or Vector2(p.x,p.z).distance_to(Vector2(q.x,q.z)) > radius.value:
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
	if r.is_empty() or protected_at(Store.vec(r)):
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
	if r.is_empty() or protected_at(Store.vec(r)):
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
	if r.is_empty() or protected_at(Store.vec(r)):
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
