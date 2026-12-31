extends Node
## One shared-world camera. The lake uses an exclusive layer absent from its mirror.
const WATER_LAYER:=1<<18
const LEVEL:=25.26027
const WATER=preload("res://resources/nomade/graphics/lake.gdshader")
var viewport:SubViewport
var reflected:Camera3D
var surface:=ShaderMaterial.new()
var count:=0
var last:=Transform3D.IDENTITY
var elapsed:=10.
var age:=5.
var center:=Vector2.ZERO
var running:=false
var strength:=0.
var last_point:=Vector2.ZERO

func setup(eco) -> void:
	surface.shader=WATER
	surface.set_shader_parameter("waves18",eco.waves)
	eco.bind(surface)

func allocate() -> void:
	viewport=SubViewport.new()
	viewport.name="EspelhoDoLago"
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	viewport.positional_shadow_atlas_size=0
	viewport.size=Vector2i(640,360)
	add_child(viewport)
	reflected=Camera3D.new()
	reflected.cull_mask=0xfffff & ~WATER_LAYER
	reflected.far=215.
	reflected.near=.07
	viewport.add_child(reflected)
	reflected.current=true
	surface.set_shader_parameter("reflection18",viewport.get_texture())

func splash(point:Vector2) -> void:
	center=point
	age=0.

func update(dt:float,eye:Camera3D,world,quality:int,water:float,active:bool) -> void:
	age+=dt
	if age<3.:surface.set_shader_parameter("ripple18",Vector3(center.x,center.y,age))
	var p:=eye.global_position
	var lake:Vector3=world.nomade.to_global(Vector3(37.5,LEVEL,-55.))
	var d:=p.distance_to(lake)
	running=active and quality>0 and (quality>1 or water>1.1) and water>.1 and d<minf(165.,65.+quality*21.) and p.y>LEVEL+.03 and (d<39. or eye.is_position_in_frustum(lake))
	if not running:
		if strength>0.:surface.set_shader_parameter("reflected",0.)
		strength=0.
		elapsed=1.
		return
	if not viewport:allocate()
	elapsed+=dt
	var interval:float=[1.,.14,.082,.052,.033][quality]*(1.+smoothstep(45.,110.,d))
	if elapsed<interval:return
	elapsed=0.
	var target:=eye.global_transform
	if target.is_equal_approx(last) and strength==1. and count%5!=0 and dt<.04:
		# Keep moving canopies in the reflection at reduced cadence.
		elapsed=-.13
	last=target
	var width:int=clampi(roundi(float([0,384,576,768,1024][quality])*clampf(water,.5,1.5)/16.)*16,256,1536)
	var size:=Vector2i(width,width*9/16)
	if size!=viewport.size:viewport.size=size
	var mirror:=p
	mirror.y=2.*LEVEL-p.y
	var up:=target.basis.y
	up.y=-up.y
	var dir:=-target.basis.z
	dir.y=-dir.y
	reflected.global_transform=Transform3D(Basis.looking_at(dir,-up),mirror)
	reflected.fov=eye.fov
	var projection:=reflected.get_camera_projection()*Projection(reflected.global_transform.affine_inverse())
	surface.set_shader_parameter("mirror_clip",projection)
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	strength=1.-smoothstep(64.+quality*21.-17.,65.+quality*21.,d)
	surface.set_shader_parameter("reflected",strength)
	count+=1
