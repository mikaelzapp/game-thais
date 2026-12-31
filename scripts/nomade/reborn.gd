extends Node3D
## Island-local coordinator. Owns water overrides, immutable placements and collision on layer 3.
const Library=preload("res://scripts/nomade/bank_017.gd")
const Meadow=preload("res://scripts/nomade/meadow_017.gd")
const WATER=preload("res://resources/nomade/reborn/lake.gdshader")
const DISTANCES=[
	[36.,93.,191.,660.], # Old growth
	[23.,58.,118.,380.], # Young fir
	[12.,36.,70.,138.], # Pine sapling
	[19.,46.,94.,210.], # Outcrop
	[9.,22.,43.,78.], # Smaller stones
	[9.,21.,42.,71.] # Understory
]
const Forest=preload("res://scripts/nomade/forest.gd")
var forest:Forest
const Graphics=preload("res://scripts/nomade/graphics/graphics.gd")
var graphics:Graphics
var lib:=Library.new()
var grass:=Meadow.new()
var enabled:=true
var active:=false
var ready_ok:=false
var island
var world
var base
var lake:=ShaderMaterial.new()
var old_water:Material
var current_water:Material
var trunk_body:=StaticBody3D.new()
var rock_body:=StaticBody3D.new()
var transforms:Array[Transform3D]=[]
var types:=PackedInt32Array()
var slots:=PackedInt32Array()
var models:Array[ArrayMesh]=[]
var tris:=PackedInt32Array()
var groups:Array[Array]=[]
var batches:Dictionary={}
var kind:Array[int]=[]
var version_key:String=""
var cursor:int=-1
var eye:Vector3
var detail:float=1.
var count:int=0
var triangles:int=0
var trees:bool
var rocks:bool
var plants:bool
var shapes:Dictionary={}
var previous_lods:=PackedInt32Array()
var excluded:Dictionary={}
var tree_count:int=0
var rock_count:int=0

func setup(owner_world) -> bool:
	add_child(grass)
	add_child(trunk_body)
	add_child(rock_body)
	world=owner_world
	island=world.nomade
	base=world.nomade_assets
	if not lib.setup(base):return false
	if not grass.setup(lib.landscape,lib.zones):return false
	for body:StaticBody3D in [trunk_body,rock_body]:
		body.collision_layer=0
		body.collision_mask=0
	trunk_body.name="Troncos"
	rock_body.name="Pedras"
	var ids:Dictionary={}
	for row:Array in lib.records:
		var id:String=row[0]
		var variant:int=row[1]
		var h:float=row[7]
		var scale_factor:float=row[6]
		var key:String=id+str(variant)
		var type:int=5
		if id=="pine_tree_01" or id=="fir_tree_01":type=0
		elif id=="fir_sapling_medium":type=1
		elif id=="pine_sapling_small":type=2
		elif id.begins_with("rock_"):type=3 if h>=.59 else 4
		if not ids.has(key):
			ids[key]=models.size()
			for level in range(4):
				var mesh:ArrayMesh=lib.meshes.get(Library.key(id,variant,level))
				if not mesh:mesh=base.official.get_mesh(id,level)
				if mesh==null or mesh.get_surface_count()<1:return false
				models.append(mesh)
				tris.append(base.official.mesh_triangles(mesh))
				groups.append([])
				kind.append(type)
		var slot:int=ids[key]
		var root:=Vector3(row[2],row[3],row[4])
		var sink:float=minf(.26,h*.026) if type<3 else (h*.23 if type<=4 else minf(.046,h*.068))
		var tr:=Transform3D(Basis(Vector3.UP,float(row[5])).scaled_local(Vector3.ONE*scale_factor),root-Vector3.UP*sink)
		transforms.append(tr)
		types.append(type)
		slots.append(slot)
		if type<3:
			var cylinder:=CylinderShape3D.new()
			cylinder.radius=clampf(h*(.019 if type==0 else .017),.064,.57)
			cylinder.height=h*.87
			var shape:=CollisionShape3D.new()
			shape.shape=cylinder
			shape.position=tr.origin+Vector3.UP*cylinder.height*.5
			shape.set_meta("owner_id","b"+str(transforms.size()-1))
			trunk_body.add_child(shape)
			tree_count+=1
		elif type<=4:
			var dims:Vector3=models[slot].get_aabb().size*scale_factor
			if h<.33 and maxf(dims.x,dims.z)<.80:continue
			if not shapes.has(slot):
				var convex:=ConvexPolygonShape3D.new()
				convex.points=models[slot+3].get_faces()
				shapes[slot]=convex
			var shape:=CollisionShape3D.new()
			shape.shape=shapes[slot]
			shape.transform=tr
			shape.set_meta("owner_id","b"+str(transforms.size()-1))
			rock_body.add_child(shape)
			rock_count+=1
	if tree_count!=int(lib.landscape["trees"]):return false
	previous_lods.resize(tree_count)
	previous_lods.fill(-1)
	lake.shader=WATER
	old_water=island.water_materials["fresh"]
	island.water_materials=island.water_materials.duplicate()
	var terrain:ShaderMaterial=base.terrain_mat
	terrain.set_shader_parameter("clearings_017",PackedVector4Array(island.reserved))
	terrain.set_shader_parameter("zones_017",lib.zones)
	terrain.set_shader_parameter("leafy_017",lib.surfaces["leafy_grass_color"])
	terrain.set_shader_parameter("leafy_nra_017",lib.surfaces["leafy_grass_nra"])
	var extension:=Forest.new()
	if extension.setup(self):
		forest=extension
		forest.name="FlorestaAncestral"
		add_child(forest)
		var look:=Graphics.new()
		if look.setup(self):
			graphics=look
			graphics.name="Graphics018"
			add_child(graphics)
		else:
			look.free()
			push_warning("01.8 unavailable, maintaining 01.7A")
	else:
		extension.free()
		push_warning("Floresta 01.7A indisponível, mantendo 01.7")
	ready_ok=true
	print("REBORN PASS 27 IDs, 29 variants, 116 GLBs. Collisions trees=",tree_count," rocks=",rock_count)
	return true

func set_enabled(value:bool) -> void:
	enabled=value
	version_key=""
	if ready_ok:
		configure()
		world.refresh_nomade_visual()

func configure() -> void:
	active=enabled and base.official.ready and not base.baseline
	base.reborn_active=active
	var local_soil:bool=active and base.uses("soil")
	base.terrain_mat.set_shader_parameter("reborn",local_soil)
	var mat:Material=lake if local_soil else old_water
	if mat!=current_water:
		current_water=mat
		island.water_materials["fresh"]=mat
		var nodes:Array=[island.proxy]
		for t:Dictionary in island.tiles:
			if is_instance_valid(t["node"]):nodes.append(t["node"])
		for node:MeshInstance3D in nodes:
			var water:=node.get_node_or_null("WaterSurfaces/fresh") as MeshInstance3D
			if water:water.material_override=mat
	for leaf in lib.crowns:leaf.set_shader_parameter("show_foliage",base.foliage)

func refresh(pos:Vector3) -> void:
	if not ready_ok:return
	configure()
	var near:bool=active and world.vegetation_enabled and not island.proxy.visible and island.distance_to_box(pos,island.bounds)<550.
	trees=near and base.uses("trees")
	rocks=near and base.uses("details")
	plants=near and (base.uses("grass") or rocks)
	if graphics:graphics.refresh(pos)
	if forest:forest.refresh(pos)
	var layer:int=4 if trees else 0
	if trunk_body.collision_layer!=layer:trunk_body.collision_layer=layer
	layer=4 if rocks else 0
	if rock_body.collision_layer!=layer:rock_body.collision_layer=layer
	grass.visible=near and base.uses("grass")
	var focus:Vector3=pos.snapped(Vector3.ONE*6.)
	var state:=str(near,trees,rocks,plants,base.mode,base.quality,focus if near else Vector3.ZERO)
	if state!=version_key:
		if not near or version_key=="" or cursor<0:
			version_key=state
			for group in groups:group.clear()
			eye=focus
			detail=1.49 if graphics and graphics.live and graphics.profile==4 else float([.72,1.,1.18,1.38][base.quality])
			cursor=0 if near else -1
			if not near:
				for b:MultiMeshInstance3D in batches.values():b.hide()
				count=0
				triangles=0
	grass.refresh(pos,base.quality,world.carpet.enabled,world.micrograss.enabled,world.carpet.user_brushes+world.micrograss.user_brushes)

func _process(_dt:float) -> void:
	if not ready_ok:return
	grass.process_cells()
	if cursor<0:return
	var end:=mini(cursor+2950,transforms.size())
	for i in range(cursor,end):
		if excluded.has(i):continue
		var typ:int=types[i]
		if (typ<3 and not trees) or (typ>=3 and typ<5 and not rocks) or (typ==5 and not plants):continue
		var tr:Transform3D=transforms[i]
		var limits:Array=DISTANCES[typ]
		var d:float=eye.distance_to(tr.origin)/detail
		if d>limits[3]:continue
		var lod:int=0 if d<limits[0] else (1 if d<limits[1] else (2 if d<limits[2] else 3))
		if typ<3 and i<previous_lods.size() and graphics and graphics.live:
			var prev:int=previous_lods[i]
			if prev>=0 and absi(prev-lod)==1:
				var border:float=limits[mini(prev,lod)]
				if absf(d-border)<minf(5.,border*.087):lod=prev
			if base.quality==0:lod=maxi(lod,1)
			previous_lods[i]=lod
		groups[slots[i]+lod].append(tr)
	cursor=end
	if cursor>=transforms.size():
		submit()
		cursor=-1

func submit() -> void:
	count=0
	triangles=0
	for i in range(groups.size()):
		var group:Array=groups[i]
		var node:MultiMeshInstance3D=batches.get(i)
		if group.is_empty():
			if node:node.hide()
			continue
		if not node:
			node=MultiMeshInstance3D.new()
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=models[i]
			node.multimesh=mm
			node.extra_cull_margin=.3
			add_child(node)
			batches[i]=node
		var mm:MultiMesh=node.multimesh
		if mm.instance_count!=group.size():mm.instance_count=group.size()
		for j in range(group.size()):mm.set_instance_transform(j,group[j])
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (i%4<2 and kind[i]<5 and base.quality>0) or (i%4==0 and kind[i]==5 and base.quality>=2) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.show()
		count+=group.size()
		triangles+=tris[i]*group.size()

func stable() -> bool:
	return ready_ok and cursor<0 and grass.jobs.is_empty() and (not forest or forest.stable())

func metrics() -> Dictionary:
	return {"active":active,"objects":count,"object_triangles":triangles,"meadow":grass.total,"blade_triangles":grass.triangles,"cells":grass.active.size(),"pending":grass.jobs.size(),"trees":tree_count,"rocks":rock_count}
