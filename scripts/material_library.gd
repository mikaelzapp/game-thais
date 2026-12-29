extends RefCounted
## Shared original textures and one material per island, never per terrain chunk.
const TERRAIN_SHADER = preload("res://resources/terrain_surface.gdshader")
const WATER_SHADER = preload("res://resources/surface_water.gdshader")
var profiles: Dictionary = {}
var textures: Dictionary = {}
var waters: Dictionary = {}
var detail_textures: Dictionary = {}
var carpet_detail: Texture2D
var carpet_profiles: Dictionary = {}

func setup() -> bool:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://resources/terrain_materials.json"))
	if not raw is Dictionary:
		push_error("Perfis de materiais ausentes ou inválidos")
		return false
	profiles = raw
	for key: String in ["grass","dirt","sand","rock","purple_rock","basalt","ash","snow","ice","mud","crystal","corrupted","moss","tropical","fresh_water","ocean_water","lava"]:
		var tex: Texture2D = load_imported_texture("res://assets/terrain/textures/" + key + ".png")
		if tex == null:
			push_error("Textura ausente: " + key)
			return false
		textures[key] = tex
	for key: String in ["grass","dirt","sand","rock","purple_rock","basalt","ash","snow","ice","mud","crystal","corrupted","moss","tropical"]:
		var tex: Texture2D = load_imported_texture("res://assets/terrain/textures/" + key + "_nr.png")
		if tex == null:
			push_error("Mapa NR ausente: " + key)
			return false
		detail_textures[key] = tex
	carpet_detail = load_imported_texture("res://assets/terrain/textures/carpet_detail.png")
	if carpet_detail == null:
		return false
	var carpet_cfg: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://resources/carpet_grass.json"))
	if carpet_cfg is Dictionary:
		carpet_profiles = carpet_cfg.get("islands",{})
	waters["fresh"] = make_water("fresh_water",0.0)
	waters["lava"] = make_water("lava",1.0)
	waters["waterfall"] = make_water("fresh_water",2.0)
	waters["ocean"] = make_water("ocean_water",3.0)
	return true

static func load_imported_texture(path: String) -> Texture2D:
	# ResourceLoader follows the imported resource remap, including in exported PCKs.
	if not ResourceLoader.exists(path):
		push_error("Textura não importada: " + path + ". Abra o editor ou execute Godot --headless --editor --import.")
		return null
	var tex: Texture2D = ResourceLoader.load(path) as Texture2D
	if tex == null:
		return null
	# Explicit mipmaps for textures whose custom shader didn't trigger 3D import detection.
	if DisplayServer.get_name()=="headless":
		return tex
	var image: Image = tex.get_image()
	if image != null and not image.is_empty() and not image.has_mipmaps():
		if image.is_compressed():
			if image.decompress()!=OK:
				return tex
		if image.generate_mipmaps()==OK:
			return ImageTexture.create_from_image(image)
	return tex

func terrain(d: Dictionary, sea: float) -> ShaderMaterial:
	var p: Dictionary = profiles["default"].duplicate()
	var overrides: Dictionary = profiles["islands"].get(str(d["id"]),{})
	p.merge(overrides,true)
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = TERRAIN_SHADER
	for slot: String in ["ground","soil","rock","accent"]:
		mat.set_shader_parameter(slot+"_tex",textures.get(str(p[slot]),textures["rock"]))
		mat.set_shader_parameter(slot+"_nr",detail_textures.get(str(p[slot]),detail_textures["rock"]))
	mat.set_shader_parameter("sand_tex",textures["sand"])
	mat.set_shader_parameter("snow_tex",textures["snow"])
	mat.set_shader_parameter("sand_nr",detail_textures["sand"])
	mat.set_shader_parameter("snow_nr",detail_textures["snow"])
	for k: String in ["humidity","beach_height","snow_line","snow_strength","accent_strength","wet_strength","rock_scale","ground_scale"]:
		mat.set_shader_parameter(k,float(p[k]))
	mat.set_shader_parameter("living_ground",1.0 if str(p["ground"]) in ["grass","moss","tropical"] else 0.0)
	mat.set_shader_parameter("carpet_detail",carpet_detail)
	var cp: Dictionary = carpet_profiles.get(str(d["id"]),{})
	mat.set_shader_parameter("carpet_strength",float(cp.get("coverage",0)))
	mat.set_shader_parameter("sea_level",sea)
	mat.set_shader_parameter("airborne",1.0 if float(d["altitude"])>0 else 0.0)
	mat.set_shader_parameter("variation_seed",float(int(d["seed"])%997)*.017)
	return mat

func make_water(texture_key: String, kind: float) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WATER_SHADER
	mat.set_shader_parameter("water_tex",textures[texture_key])
	mat.set_shader_parameter("kind",kind)
	return mat
