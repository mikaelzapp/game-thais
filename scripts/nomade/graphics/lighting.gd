extends Node3D
## Camera-local environment. Restore all modified directional light parameters on departure.
const MIST=preload("res://resources/nomade/graphics/ground_mist.gdshader")
const SUN_PROPS=["directional_shadow_mode","directional_shadow_split_1","directional_shadow_split_2","directional_shadow_split_3","directional_shadow_blend_splits","directional_shadow_max_distance","shadow_bias","shadow_normal_bias","shadow_opacity","shadow_blur","light_angular_distance","light_volumetric_fog_energy","light_energy","light_indirect_energy"]
var at
var camera:Camera3D
var env:Environment
var original:Environment
var local:=false
var memo:Dictionary={}
var fog_materials:Array[ShaderMaterial]=[]
var key:=""
var night:Dictionary
var prev_idx:=0

func setup(world,eco) -> void:
	at=world.atmosphere
	camera=world.get_node("Explorer").camera
	night=eco.read(eco.RES+"night.json")
	for item:Array in [[38,26,-55,88,9,74],[-93,39,-75,121,28,102],[-135,32,16,123,25,134],[114,21,34,92,19,91],[24,23,57,90,11,51],[-172,23,-97,74,19,65]]:
		var volume:=FogVolume.new()
		volume.position=Vector3(item[0],item[1],item[2])
		volume.size=Vector3(item[3],item[4],item[5])
		volume.shape=RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		var mat:=ShaderMaterial.new()
		mat.shader=MIST
		mat.set_shader_parameter("veil",eco.noise)
		fog_materials.append(mat)
		volume.material=mat
		add_child(volume)
	hide()

func leave() -> void:
	if not local:return
	camera.environment=original
	for name in memo:at.sunlight.set(name,memo[name])
	if at.index==4:at.apply(prev_idx)
	elif at.index!=prev_idx:at.apply(at.index)
	if at.profiles.size()==5 and at.profiles[4]==night:at.profiles.pop_back()
	hide()
	key=""
	local=false

func sync(enable:bool,quality:int,settings:Dictionary) -> bool:
	if not enable:
		leave()
		return false
	if not local:
		prev_idx=at.index if at.index<4 else 0
		if at.profiles.size()==4:at.profiles.append(night)
		original=camera.environment
		for name in SUN_PROPS:memo[name]=at.sunlight.get(name)
		env=at.environment.duplicate(false)
		camera.environment=env
		local=true
	var state:=str(quality,at.index,at.quality,hash(settings))
	if key==state:return false
	key=state
	var sun:DirectionalLight3D=at.sunlight
	var p:Dictionary=at.profiles[at.index]
	sun.light_energy=p.sun_energy*settings.sun
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if quality==0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_split_1=.086
	sun.directional_shadow_split_2=.241
	sun.directional_shadow_split_3=.498
	sun.directional_shadow_blend_splits=true
	sun.directional_shadow_max_distance=[75.,127.,171.,223.,276.][quality]
	sun.shadow_normal_bias=1.35
	sun.shadow_bias=.044
	sun.shadow_blur=[.85,1.,1.13,1.25,1.38][quality]
	sun.shadow_opacity=clampf(.91*settings.shadow,0.,1.)
	sun.light_angular_distance=.38 if quality>=3 else 0.
	sun.light_indirect_energy=.93
	sun.light_volumetric_fog_energy=2.24 if at.index in [0,2] else 1.15
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color=Color(p.ambient)
	env.ambient_light_energy=p.ambient_energy*1.04
	env.ambient_light_sky_contribution=.61
	env.ssao_enabled=quality>0
	env.ssao_radius=[.74,1.18,1.4,1.58,1.8][quality]
	env.ssao_intensity=[.8,1.35,1.5,1.68,1.75][quality]
	env.ssao_detail=.54
	env.ssao_light_affect=.34
	env.ssil_enabled=quality>=3
	env.ssil_radius=2.15
	env.ssil_intensity=.55
	env.sdfgi_enabled=quality>=3 and "--nomade-sdfgi" in OS.get_cmdline_user_args()
	var factor:float=[1.,.43,.78,1.62,1.13][at.index]*settings.fog
	env.fog_enabled=factor>.001
	env.fog_density=p.fog_density*settings.fog
	env.fog_light_color=Color(p.haze)
	env.fog_height=16.
	env.fog_height_density=.016
	env.volumetric_fog_enabled=quality>0 and factor>.001
	env.volumetric_fog_density=.0016*factor
	env.volumetric_fog_length=[72.,85.,119.,146.,172.][quality]
	env.volumetric_fog_anisotropy=.72 if at.index==0 else .64
	env.volumetric_fog_albedo=Color(p.haze).lightened(.13)
	env.volumetric_fog_sky_affect=.14
	env.volumetric_fog_ambient_inject=.16
	env.volumetric_fog_temporal_reprojection_enabled=true
	env.volumetric_fog_temporal_reprojection_amount=.84
	visible=env.volumetric_fog_enabled
	for i in fog_materials.size():
		var mat:=fog_materials[i]
		mat.set_shader_parameter("weight",(.046 if i==0 else .029)*factor*(.57 if quality==1 else 1.))
		mat.set_shader_parameter("breeze",settings.wind18)
		mat.set_shader_parameter("tint",Color(p.haze).lightened(.24))
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_white=3.7
	env.tonemap_exposure=p.exposure*(.94 if at.index!=4 else .98)
	env.adjustment_enabled=true
	env.adjustment_contrast=1.066
	env.adjustment_saturation=p.saturation*1.046
	env.glow_enabled=quality>0 and settings.emission>0.
	env.glow_bloom=.035
	env.glow_intensity=.58
	env.glow_strength=.89
	env.glow_hdr_threshold=1.16
	env.glow_hdr_scale=1.47
	env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	return true
