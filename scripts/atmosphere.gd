extends RefCounted
## Art-only layer; never touches terrain, water topology, collisions or vegetation positions.
const MaterialLibrary = preload("res://scripts/material_library.gd")
const SKY_SHADER = preload("res://resources/nordic_sky.gdshader")
const MIST_SHADER = preload("res://resources/celestial_mist.gdshader")
var profiles: Array = []
var index: int = 0
var environment: Environment
var sunlight: DirectionalLight3D
var sky_material: ShaderMaterial
var cloud_texture: Texture2D
var cloud_root: Node3D
var cloud_materials: Array[ShaderMaterial] = []
var waters: Dictionary = {}
var cloud_banks_enabled: bool = true
var quality: int = 1

func setup(parent: Node3D, water_materials: Dictionary) -> void:
	waters = water_materials
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://resources/atmosphere.json"))
	if raw is Dictionary:
		profiles = raw.get("presets", [])
		index = int(raw.get("default", 0))
	cloud_texture = MaterialLibrary.load_imported_texture("res://assets/atmosphere/cloud_field.png")
	environment = Environment.new()
	var sky: Sky = Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky_material = ShaderMaterial.new()
	sky_material.shader = SKY_SHADER
	sky_material.set_shader_parameter("cloud_field", cloud_texture)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_sky_contribution = .48
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 3.2
	environment.fog_enabled = true
	environment.fog_sky_affect = .18
	environment.fog_aerial_perspective = .30
	environment.ssao_radius = 2.0
	environment.ssao_intensity = 1.05
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.0
	environment.adjustment_contrast = 1.02
	var node: WorldEnvironment = WorldEnvironment.new()
	node.name = "NordicEnvironment"
	node.environment = environment
	parent.add_child(node)
	sunlight = DirectionalLight3D.new()
	sunlight.name = "NordicSun"
	sunlight.shadow_enabled = true
	sunlight.directional_shadow_max_distance = 620.0
	parent.add_child(sunlight)
	cloud_root = Node3D.new()
	cloud_root.name = "CelestialMist"
	parent.add_child(cloud_root)
	apply(index)
	set_quality(1)

func apply(value: int) -> void:
	if profiles.is_empty():
		return
	index = posmod(value, profiles.size())
	var p: Dictionary = profiles[index]
	var rotation: Array = p["sun_rotation"]
	sunlight.rotation_degrees = Vector3(float(rotation[0]),float(rotation[1]),float(rotation[2]))
	sunlight.light_color = Color(str(p["sun"]))
	sunlight.light_energy = float(p["sun_energy"])
	environment.ambient_light_color = Color(str(p["ambient"]))
	environment.ambient_light_energy = float(p["ambient_energy"])
	environment.fog_light_color = Color(str(p["haze"]))
	environment.fog_density = float(p["fog_density"])
	environment.tonemap_exposure = float(p["exposure"])
	environment.adjustment_saturation = float(p["saturation"])
	for key: String in ["zenith","horizon","cloud_light","cloud_shadow"]:
		sky_material.set_shader_parameter(key,Color(str(p[key])))
	sky_material.set_shader_parameter("sun_tint",Color(str(p["sun"])))
	sky_material.set_shader_parameter("sun_dir",sunlight.global_basis.z.normalized())
	sky_material.set_shader_parameter("coverage",float(p["cloud_coverage"]))
	for key: String in ["fresh","waterfall","ocean"]:
		if waters.has(key):
			var mat: ShaderMaterial = waters[key] as ShaderMaterial
			mat.set_shader_parameter("deep_tint",Color(str(p["water_deep"])))
			mat.set_shader_parameter("shallow_tint",Color(str(p["water_shallow"])))
			mat.set_shader_parameter("sky_tint",Color(str(p["horizon"])))
	for mat: ShaderMaterial in cloud_materials:
		mat.set_shader_parameter("mist_color",Color(str(p["haze"])))

func title() -> String:
	return str(profiles[index]["name"]) if not profiles.is_empty() else "Padrão"

func cycle() -> void:
	apply(index+1)

func set_quality(value: int) -> void:
	quality = clampi(value,0,4)
	if environment == null:
		return
	environment.ssao_enabled = quality in [1,2,3]
	sunlight.directional_shadow_max_distance = [300.0,620.0,850.0,1100.0,300.0][quality]
	cloud_root.visible = cloud_banks_enabled and quality != 4 and quality != 0

func toggle_clouds() -> void:
	cloud_banks_enabled = not cloud_banks_enabled
	set_quality(quality)

func add_celestial_banks(items: Array) -> void:
	if cloud_texture == null:
		return
	# Wisps around the lower rock slopes, not across walking surfaces.
	for d: Dictionary in items:
		if float(d["altitude"]) <= 0.0:
			continue
		for i in range(3):
			var angle: float = float(i)*TAU/3.0 + float(int(d["seed"])%17)*.27
			var bank: MeshInstance3D = MeshInstance3D.new()
			var plane: PlaneMesh = PlaneMesh.new()
			plane.size = Vector2(float(d["width"])*.92,float(d["depth"])*.65)
			bank.mesh = plane
			bank.position = Vector3(float(d["x"])+cos(angle)*float(d["width"])*.36,lerpf(float(d["min_y"]),float(d["altitude"]),.30)+float(i)*17.0,float(d["z"])+sin(angle)*float(d["depth"])*.36)
			bank.rotation_degrees = Vector3(9.0*sin(angle),rad_to_deg(angle),8.0*cos(angle))
			var material: ShaderMaterial = ShaderMaterial.new()
			material.shader = MIST_SHADER
			material.set_shader_parameter("cloud_field",cloud_texture)
			material.set_shader_parameter("phase",float(int(d["seed"])%47)*.19+float(i)*.23)
			material.set_shader_parameter("opacity",.48)
			if not profiles.is_empty():
				material.set_shader_parameter("mist_color",Color(str(profiles[index]["haze"])))
			bank.material_override = material
			bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cloud_root.add_child(bank)
			cloud_materials.append(material)
