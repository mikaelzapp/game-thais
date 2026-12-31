@tool
extends RefCounted
## Only drawing resources and spatial indexes. Never starts Inspection or gameplay.
const Store=preload("res://addons/thais_world_editor/store.gd")
const Meadow=preload("res://scripts/nomade/meadow_017.gd")
var base=preload("res://scripts/nomade/assets.gd").new()
var bank=preload("res://scripts/nomade/bank_017.gd").new()
var forest=preload("res://scripts/nomade/forest_bank.gd").new()
var eco=preload("res://scripts/nomade/graphics/ecology.gd").new()
var water:=ShaderMaterial.new()
var items:Dictionary={}
var bins:Dictionary={}
var ready:=false
var grass:Node3D
var triangles:=0
var missing:=0
var env:=Environment.new()
var original:Environment
var settings:Dictionary
var quality:=1
var last_state:=""

func add(id:String,model:String,p:Vector3,angle:float,size:float,h:float) -> void:
	var cell:=Vector2i(floori(p.x/32.),floori(p.z/32.))
	if not bins.has(cell):bins[cell]=[]
	bins[cell].append(id)
	items[id]={"asset":model,"p":[p.x,p.y,p.z],"yaw":angle,"scale":size,"height":h,"pos":p}

func open(panel) -> bool:
	if not ready:
		if not base.setup(panel.terrain.sea) or not bank.setup(base) or not forest.open_forest() or not eco.open():return false
		water.shader=preload("res://resources/nomade/graphics/lake.gdshader")
		water.set_shader_parameter("waves18",eco.waves)
		var mat:ShaderMaterial=base.terrain_mat
		mat.set_shader_parameter("reborn",true)
		mat.set_shader_parameter("zones_017",bank.zones)
		mat.set_shader_parameter("leafy_017",bank.surfaces["leafy_grass_color"])
		mat.set_shader_parameter("leafy_nra_017",bank.surfaces["leafy_grass_nra"])
		var markers:=PackedVector4Array()
		for m:Dictionary in panel.current.markers:markers.append(Vector4(m.x,m.y,m.z,m.radius))
		mat.set_shader_parameter("clearings_017",markers)
		for i in bank.records.size():
			var r:Array=bank.records[i]
			var h:float=r[7]
			var sink:=minf(.26,h*.026) if i<1271 else (h*.23 if i<3114 else minf(.046,h*.068))
			add("b"+str(i),r[0]+":"+str(int(r[1])),Vector3(r[2],r[3]-sink,r[4]),r[5],r[6],h)
		for r:Array in forest.flora:
			var h:float=r[6]
			add("f"+r[8],"forest/"+r[0],Vector3(r[1],r[2]-(.19*h if r[9]=="log" else minf(.28,h*.018)),r[3]),r[4],r[5],h)
		var more:Array=Store.read_json(forest.DIR+"details.json")
		for i in more.size():
			var r:Array=more[i]
			add("d"+str(i),r[0]+":0",Vector3(r[1],r[2]-minf(.04,r[6]*.063),r[3]),r[4],r[5],r[6])
		original=panel.scene_root.get_child(0).environment
		env=original.duplicate()
		env.background_mode=Environment.BG_SKY
		env.sky=Sky.new()
		env.sky.sky_material=ProceduralSkyMaterial.new()
		env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy=.47
		env.tonemap_exposure=.85
		env.adjustment_enabled=true
		env.adjustment_contrast=1.08
		env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
		env.fog_light_color=Color("c1d4da")
		ready=true
	panel.catalog.attach(base,bank,forest)
	panel.scene_root.get_child(0).environment=env
	for n:MeshInstance3D in panel.terrain_root.get_children():
		n.material_override=base.terrain_mat if n.get_index()<panel.terrain.chunks.size() else water
	grass=Meadow.new()
	panel.base_root.add_child(grass)
	if not grass.setup(bank.landscape,bank.zones):return false
	last_state=""
	return true

func detach(panel) -> void:
	panel.catalog.shared=false
	if not original:return
	panel.scene_root.get_child(0).environment=original
	var sun:DirectionalLight3D=panel.scene_root.get_child(1)
	sun.light_energy=1.1
	sun.shadow_enabled=true
	sun.shadow_opacity=1.
	sun.directional_shadow_max_distance=100.

func configure(panel) -> void:
	var layer:Dictionary=panel.data.get("nomade018",{})
	quality=layer.get("quality",1)
	settings=layer.get("settings",{})
	eco.sync(panel.data.records,layer.get("hidden",{}),panel.catalog.entries)
	var state:=str(hash(settings),quality,base.official.crowns.size())
	if last_state==state:return
	last_state=state
	grass.density_scale=[.51,.85,.93,.985,1.][quality]
	var sun:DirectionalLight3D=panel.scene_root.get_child(1)
	sun.light_energy=1.58*settings.get("sun",1.)
	sun.shadow_enabled=settings.get("shadow",1.)>0
	sun.shadow_opacity=clampf(.84*settings.get("shadow",1.),0.,1.)
	sun.directional_shadow_max_distance=[65.,115.,155.,195.,235.][quality]
	env.fog_enabled=settings.get("fog",1.)>0
	env.fog_density=.00046*settings.get("fog",1.)
	env.ssao_enabled=quality>0
	base.quality=mini(quality,3)
	base.update_quality()
	water.set_shader_parameter("radiance18",sun.light_energy)
	water.set_shader_parameter("sun18",sun.global_basis.z)
	var materials:Array=[base.terrain_mat,water,grass.grass_mat]
	materials.append_array(base.official.crowns+bank.crowns+forest.crowns)
	for mat in bank.materials.values():
		if mat is ShaderMaterial and mat.shader==bank.ROCK:materials.append(mat)
	for mat:ShaderMaterial in materials:
		eco.bind(mat)
		mat.set_shader_parameter("origin18",Vector2.ZERO)
		mat.set_shader_parameter("active18",true)
		mat.set_shader_parameter("tier18",quality)
		for k:String in Store.CONTROLS:mat.set_shader_parameter(k,settings.get(k,1.))
	water.set_shader_parameter("tier18",clampi(roundi(quality*settings.get("water",1.)),0,4))

func near_ids(p:Vector3,r:float) -> Array:
	var result:Array=[]
	for x in range(floori((p.x-r)/32.),floori((p.x+r)/32.)+1):
		for z in range(floori((p.z-r)/32.),floori((p.z+r)/32.)+1):
			for id:String in bins.get(Vector2i(x,z),[]):
				var q:Vector3=items[id].pos
				if Vector2(p.x-q.x,p.z-q.z).length_squared()<=r*r:result.append(id)
	return result

func draw(panel) -> void:
	var eye:Vector3=panel.camera.position
	var hidden:Dictionary=panel.data.get("nomade018",{}).get("hidden",{})
	var groups:Dictionary={}
	var force_level:int=panel.lod.selected-1
	var count:=0
	var reach:float=[.72,1.,1.16,1.34,1.52][quality]
	for child in panel.base_root.get_children():
		if child!=grass:child.free()
	for cell:Vector2i in bins:
		for id:String in bins[cell]:
			if hidden.has(id):continue
			var r:Dictionary=items[id]
			var h:float=r.height
			var d:float=eye.distance_to(r.pos)/reach
			if d>maxf(38.+h*10.,panel.distance*1.6 if h>4. or id.begins_with("b") and id.substr(1).to_int()<3114 else 0.) and h<12.:continue
			var l:=0 if d<9.+h else (1 if d<18.+1.6*h else (2 if d<31.+h*3. else 3))
			if quality==0:l=maxi(l,1)
			if force_level>=0 and (force_level>=2 or d<55.+h):l=force_level
			var k:=Vector3i(floori(cell.x/3.),floori(cell.y/3.),l)
			if not groups.has(k):groups[k]=[]
			groups[k].append(r)
			count+=1
	missing=0
	for k:Vector3i in groups:missing+=panel.catalog.make_batches(panel.base_root,groups[k],k.z)
	panel.loaded_base_count=count-missing
	grass.refresh(eye,mini(quality,2),true,true,[])
	var limit:=31.+quality*5.
	grass.jobs=grass.jobs.filter(func(j:Array)->bool:return j[2]<=limit)
	for i in grass.active.keys():
		var r:Array=grass.cells[i]
		if eye.distance_to(Vector3(r[0],r[1],r[2]))>limit*1.3:grass.remove_cell(i)
	while not grass.jobs.is_empty():grass.process_cells()
	configure(panel)

func estimate(panel) -> int:
	triangles=0
	for root in [panel.edit_root,panel.terrain_root,panel.base_root]:
		if not root.visible:continue
		for n in root.get_children():
			if n is MultiMeshInstance3D:
				triangles+=base.official.mesh_triangles(n.multimesh.mesh)*n.multimesh.instance_count
			elif n is MeshInstance3D:triangles+=base.official.mesh_triangles(n.mesh)
	if panel.base_root.visible:triangles+=grass.triangles
	return triangles
