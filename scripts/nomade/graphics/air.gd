extends Node3D
## Bounded GPU emitters. Positions are local to the island and retained while culled.
const AIR=preload("res://resources/nomade/graphics/air.gdshader")
const FIRE=Vector3(-62.5,42.96,23.4375)
const LIMIT=440
var emitters:Array[GPUParticles3D]=[]
var totals:Array[int]=[]
var active_count:=0
var timer:=0.
var glow:=OmniLight3D.new()
var field:Image
var previous:=Vector3.ZERO
var last_splash:=-20.
var clock:=0.
var wood:=Node3D.new()
var last_key:=""
var bursts:=0

func setup(eco) -> void:
	field=eco.field.get_image()
	add_child(wood)
	wood.position=FIRE
	glow.position=Vector3.UP*.62
	glow.light_color=Color("ff882d")
	glow.omni_range=6.
	glow.shadow_enabled=false
	wood.add_child(glow)
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("4b3324")
	mat.roughness=.95
	for j in 7:
		var log_node:=MeshInstance3D.new()
		var cyl:=CylinderMesh.new()
		cyl.material=mat
		cyl.top_radius=.051
		cyl.bottom_radius=.078
		cyl.height=.68
		cyl.radial_segments=10
		log_node.mesh=cyl
		log_node.position=Vector3(cos(j*.898)*.16,.18,sin(j*.898)*.16)
		log_node.rotation=Vector3(.74,-j*.898+PI*.5,0.)
		wood.add_child(log_node)
	for i in 9:
		var particles:=GPUParticles3D.new()
		var material:=ParticleProcessMaterial.new()
		var shader:=ShaderMaterial.new()
		shader.shader=AIR
		shader.set_shader_parameter("flow",eco.noise)
		shader.set_shader_parameter("kind",i)
		var shape:=QuadMesh.new()
		shape.material=shader
		shape.size=[Vector2(.74,.92),Vector2(.023,.039),Vector2(.25,.48),Vector2(.084,.084),Vector2(.124,.142),Vector2(.033,.041),Vector2(.017,.02),Vector2(.024,.024),Vector2(.031,.038)][i]
		var amount:int=[29,37,27,92,57,24,26,88,44][i]
		totals.append(amount)
		particles.amount=amount
		particles.lifetime=[3.6,1.96,.73,5.6,5.1,.65,3.6,5.,4.][i]
		particles.local_coords=false
		particles.draw_pass_1=shape
		particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		particles.visibility_aabb=AABB(Vector3(-19,-13,-19),Vector3(38,28,38))
		particles.fixed_fps=30
		particles.use_fixed_seed=true
		particles.seed=120018+i
		if i==5:
			particles.one_shot=true
			particles.explosiveness=.82
		else:particles.preprocess=particles.lifetime*.78
		material.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
		material.emission_box_extents=[Vector3(.14,.02,.14),Vector3(.17,.03,.17),Vector3(.143,.04,.143),Vector3(7.,1.35,6.),Vector3(5.,.84,4.),Vector3(.15,.025,.15),Vector3(4.,.92,3.),Vector3(7.,2.,7.),Vector3(3.,.18,3.)][i]
		material.direction=Vector3.UP if i!=4 else Vector3.DOWN
		material.spread=[10.,21.,13.,74.,26.,53.,81.,83.,29.][i]
		material.initial_velocity_min=[.43,.77,.3,.03,.74,1.44,.12,.024,.07][i]
		material.initial_velocity_max=[.79,2.2,.72,.27,1.55,2.88,.43,.21,.16][i]
		material.angular_velocity_min=-117. if i==4 else -21.
		material.angular_velocity_max=146. if i==4 else 21.
		material.scale_min=.6
		material.scale_max=1.42
		material.turbulence_enabled=i in [0,1,3,4,6]
		material.turbulence_noise_strength=.45
		material.turbulence_influence_min=.04
		material.turbulence_influence_max=.23
		particles.process_material=material
		particles.emitting=false
		particles.hide()
		emitters.append(particles)
		add_child(particles)

func apply(quality:int,settings:Dictionary) -> void:
	var state:=str(quality,hash(settings))
	if state==last_key:return
	last_key=state
	var mix_factor:float=clampf([.32,.58,.77,.93,1.][quality]*settings.particles,0.,1.)
	for i in emitters.size():
		var node:=emitters[i]
		node.amount_ratio=mix_factor
		node.draw_pass_1.material.set_shader_parameter("emission",settings.emission)
		node.process_material.gravity=Vector3([.23,.11,.04,.013,.15,.0,.01,.024,.08][i]*settings.wind18,[.12,-.86,.25,0.,-.09,-7.,0.,-.04,-.12][i],.015)

func update(dt:float,fx,player) -> void:
	clock+=dt
	timer-=dt
	if timer>0.:return
	timer=.105
	var eye:Vector3=fx.rb.island.to_local(player.global_position)
	var hour:int=fx.world.atmosphere.index
	var settings:Dictionary=fx.settings
	apply(fx.profile,settings)
	var on:bool=fx.live and settings.particles>0. and fx.world.nearest_island(player.global_position)==fx.rb.island
	var here:=Vector2(eye.x,eye.z)
	var water:=Vector2(37.5,-55.)
	var lake_dist:=here.distance_to(water)
	var lamp:bool=on and eye.distance_to(FIRE)<56.
	var night:bool=hour==2 or hour==4
	wood.visible=lamp
	glow.light_energy=(1.35+.23*sin(clock*10.)+.14*sin(clock*16.))*settings.emission
	var uv:=(Vector2i(here)+Vector2i(300,250)).clamp(Vector2i.ZERO,Vector2i(599,499))
	var wet:=field.get_pixelv(uv).r
	var canopy:Color=fx.ecology.image.get_pixelv(uv)
	var surface:=lake_dist<38. and absf(eye.y-.88-25.26)<.46 and field.get_pixelv(uv).a>.5
	if on and surface and clock-last_splash>.35 and previous.distance_to(eye)>.061 and previous.distance_to(eye)<4.:
		last_splash=clock
		emitters[5].position=Vector3(eye.x,25.3,eye.z)
		emitters[5].restart()
		emitters[5].emitting=true
		fx.lake.splash(here)
		bursts+=1
	previous=eye
	var basin:=Vector3(eye.x,26.43,eye.z)
	var factor:=Vector3(eye.x,eye.y,eye.z)
	var flags:=[lamp,lamp,lamp,night and lake_dist<47. and eye.y<34.,canopy.g>.07 and eye.y<53. and fx.rb.trees,clock-last_splash<.83,wet>.47 and not night and eye.y<41.,not night and eye.y<52.,canopy.b>.08 and eye.y<48.]
	active_count=0
	for i in emitters.size():
		var node:=emitters[i]
		var wanted:bool=on and flags[i]
		if i<3:node.position=FIRE+Vector3.UP*(.5 if i==0 else .27)
		elif i==3:node.position=basin
		elif i!=5:node.position=factor+Vector3.UP*(5.3 if i==4 else .48)
		if wanted and not node.visible and i!=5:node.restart()
		node.visible=wanted
		if i!=5 and node.emitting!=wanted:node.emitting=wanted
		if wanted:active_count+=ceili(node.amount*node.amount_ratio)
