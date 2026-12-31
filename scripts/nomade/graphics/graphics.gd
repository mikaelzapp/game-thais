extends Node3D
## Scoped by Reborn to nomade v001. Keep the original materials for comparison.
const Ecology=preload("res://scripts/nomade/graphics/ecology.gd")
const G="res://resources/nomade/graphics/"
const DEFAULTS={"pine18":1.,"litter18":1.,"grass18":1.,"rock_detail18":1.,"displacement18":1.,"fog":1.,"sun":1.,"shadow":1.,"emission":1.,"wind18":1.,"water":1.,"particles":1.}
const NAMES=["Baixo","Médio","Alto","Ultra","Cinemático"]
const Air=preload("res://scripts/nomade/graphics/air.gd")
var air:=Air.new()
const Lighting=preload("res://scripts/nomade/graphics/lighting.gd")
var lighting:=Lighting.new()
const Lake=preload("res://scripts/nomade/graphics/lake.gd")
var lake:=Lake.new()
var legacy_water:ShaderMaterial
const Litter=preload("res://scripts/nomade/graphics/litter.gd")
var litter:=Litter.new()
var ecology:=Ecology.new()
var rb
var world
var materials:Array[ShaderMaterial]=[]
var settings:=DEFAULTS.duplicate()
var profile:=1
var enabled:=true
var live:=false
var applied:=""
var hidden:Dictionary={}
var records:Array=[]
var catalog:Dictionary={}
var ready_ok:=false
var last_light:=-1
func _process(dt:float) -> void:
	if not ready_ok:return
	var player=world.get_node("Explorer")
	var local:bool=live and world.nearest_island(player.global_position)==rb.island
	if lighting.sync(local,profile,settings):last_light=-1
	lake.update(dt,player.camera,world,profile,settings.water,live and rb.active and rb.base.uses("soil"))
	air.update(dt,self,player)
	if not live:return
	var at=world.atmosphere
	if last_light!=at.index:
		last_light=at.index
		lake.surface.set_shader_parameter("sun18",at.sunlight.global_basis.z)
		lake.surface.set_shader_parameter("radiance18",at.sunlight.light_energy)
		lake.surface.set_shader_parameter("sky18",Color(at.profiles[at.index]["horizon"]))


func setup(owner_rb) -> bool:
	rb=owner_rb
	world=rb.world
	add_child(litter)
	add_child(lake)
	add_child(lighting)
	add_child(air)
	if not ecology.open():return false
	lighting.setup(world,ecology)
	air.setup(ecology)
	legacy_water=rb.lake
	lake.setup(ecology)
	materials.append(lake.surface)
	litter.setup(Ecology.read(Ecology.DIR+"litter.json"))
	materials.append(rb.base.terrain_mat)
	materials.append(rb.grass.grass_mat)
	for mat:ShaderMaterial in rb.lib.crowns+rb.base.official.crowns+rb.forest.bank.crowns:
		if mat.shader!=rb.forest.bank.FAR and not materials.has(mat):materials.append(mat)
	for mat:Material in rb.lib.materials.values():
		if mat is ShaderMaterial and mat.shader==rb.lib.ROCK:materials.append(mat)
	for mat in materials:ecology.bind(mat)
	ready_ok=true
	return true

func apply_edits(data:Dictionary,entries:Dictionary) -> void:
	var layer:Dictionary=data.get("nomade018",{})
	records=data.records
	catalog=entries
	var changed:bool=not hidden.is_empty() or not layer.get("hidden",{}).is_empty()
	hidden=layer.get("hidden",{}).duplicate()
	settings=DEFAULTS.duplicate()
	settings.merge(layer.get("settings",{}),true)
	set_profile(int(layer.get("quality",profile)))
	ecology.sync(records,hidden,catalog,rb.forest.enabled)
	if not changed:return
	rb.excluded.clear()
	for id:String in hidden:
		if id.begins_with("b"):rb.excluded[id.substr(1).to_int()]=true
	for body:StaticBody3D in [rb.trunk_body,rb.rock_body]:
		for node:CollisionShape3D in body.get_children():
			node.disabled=hidden.has(node.get_meta("owner_id"))
	rb.forest.apply_exclusions(hidden,Ecology.read(G+"root_owners.json"))
	rb.cursor=-1

func set_profile(value:int) -> void:
	profile=clampi(value,0,4)
	rb.base.quality=mini(profile,3)
	rb.base.update_quality()
	applied=""
	rb.version_key=""
	rb.forest.key=""
	rb.grass.last_key=""
	world.time_left=0.

func refresh(pos:Vector3) -> void:
	if not ready_ok:return
	if mini(profile,3)!=rb.base.quality:profile=rb.base.quality
	rb.grass.grass_mat.set_shader_parameter("actor18",world.get_node("Explorer").global_position)
	var on:bool=enabled and rb.active and rb.island.distance_to_box(pos,rb.island.bounds)<420. and world.nearest_island(rb.island.to_global(pos))==rb.island
	var with_forest:bool=rb.forest.enabled
	litter.visible=on and rb.plants
	if litter.visible:litter.update(pos,profile,settings["litter18"],hidden,with_forest)
	var state:=str(on,profile,with_forest,hash(settings))
	if state==applied:return
	applied=state
	live=on
	rb.grass.density_scale=[.51,.85,.93,.985,1.][profile] if live else 1.
	rb.lake=lake.surface if live else legacy_water
	rb.configure()
	if ecology.forest_on!=with_forest:ecology.sync(records,hidden,catalog,with_forest)
	for mat in materials:
		mat.set_shader_parameter("active18",live)
		mat.set_shader_parameter("tier18",profile)
		for key:String in settings:mat.set_shader_parameter(key,settings[key])
