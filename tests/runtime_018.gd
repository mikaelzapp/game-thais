extends "res://tests/validate_nomade_017.gd"
const Store=preload("res://addons/thais_world_editor/store.gd")
const Catalog=preload("res://addons/thais_world_editor/catalog.gd")
const HERO=Vector3(-86.5,35.99647,-73.5)

func run() -> void:
	if DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!="forward_plus":
		quit(1)
		return
	world=load("res://scenes/inspection.tscn").instantiate()
	root.add_child(world)
	world.set_process(false)
	explorer=world.get_node("Explorer")
	explorer.set_physics_process(false)
	explorer.set_process_unhandled_input(false)
	var rb=world.reborn
	var f=rb.forest
	var fx=rb.graphics
	var island=world.nomade
	for t:Dictionary in island.tiles:island.set_tile(t,0,true)
	island.proxy.hide()
	island.region_active=true
	explorer.global_position=island.to_global(HERO)
	rb.refresh(HERO)
	await settle()
	var original:PackedByteArray=fx.ecology.image.get_data()
	var fixture:Dictionary=Store.blank(Store.world_info())
	var shape:CollisionShape3D=rb.rock_body.get_child(0)
	var removed:Dictionary={"fancestral":true,"b0":true}
	removed[shape.get_meta("owner_id")]=true
	var tree:CollisionShape3D=rb.trunk_body.get_child(0)
	var root_total:=0
	for c:Array in f.solid.cells:
		if c[2]:root_total+=c[1].size()
	fixture.nomade018={"quality":2,"settings":{"pine18":.56,"wind18":.33},"hidden":removed}
	fixture.records=[{"id":"plant","island":"nomade","asset":"forest/oak_03","p":[HERO.x,HERO.y,HERO.z],"yaw":.1,"scale":.7}]
	var path:="user://test018_"+Store.uid()+".json"
	var manual=world.get_node("ThaisManualObjects")
	if manual.running:
		# Keep any real file and its live layer intact. Use an isolated test layer.
		manual=preload("res://addons/thais_world_editor/runtime.gd").new()
		world.add_child(manual)
	check(Store.save_data(fixture,Store.world_info(),path)=="","temporary fixture")
	manual.initialize(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	rb.refresh(HERO)
	await settle()
	check(manual.running and manual.loaded.size()==1,"manual streaming")
	check(fx.profile==2 and is_equal_approx(rb.base.terrain_mat.get_shader_parameter("pine18"),.56),"profile application")
	check(shape.disabled and tree.disabled and fx.ecology.image.get_data()!=original,"base exclusions")
	var roots:=0
	var trunks:=0
	for c:Array in f.solid.cells:
		if c[2]:roots+=c[1].size()
		else:
			for row:Array in c[1]:
				if row[7]=="ancestral":trunks+=1
	check(roots<root_total and trunks==0 and f.excluded.has("ancestral"),"root/trunk removal")
	var owner:Array=fx.ecology.read(fx.G+"root_owners.json").fancestral
	var region:=int(owner[0])
	check(f.root_nodes.has(region),"root region loaded")
	if f.root_nodes.has(region):
		var vertices:PackedVector3Array=f.root_nodes[region].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		check(vertices[int(owner[1])]==vertices[int(owner[1])+int(owner[2])-1],"root geometry collapsed")
	for key in manual.loaded:
		var node=manual.loaded[key]
		var body:StaticBody3D=node.get_child(-1)
		check(body.get_child_count()==1 and node.get_child(0) is MultiMeshInstance3D,"manual mesh and physics")
	print("EDIT18 hidden roots=",root_total-roots," manual=",manual.loaded.size()," profiles=",world.atmosphere.profiles.size())
	fx.apply_edits(Store.blank(Store.world_info()),manual.catalog.entries)
	rb.refresh(HERO)
	await settle()
	check(not shape.disabled and not tree.disabled and f.masked_roots.is_empty() and fx.ecology.image.get_data()==original,"exclusion rollback")
	var env=fx.lighting.original
	var sun:Dictionary=fx.lighting.memo.duplicate()
	world.atmosphere.apply(4)
	await process_frame
	press(KEY_F12)
	rb.refresh(HERO)
	await settle()
	await create_timer(.24).timeout
	check(not fx.live and explorer.camera.environment==env and not fx.air.active_count and rb.lake==fx.legacy_water and world.atmosphere.profiles.size()==4,"F12 off")
	press(KEY_F12)
	rb.refresh(HERO)
	await settle()
	check(fx.live and explorer.camera.environment==fx.lighting.env,"F12 on")
	for i in 5:
		var last:int=fx.profile
		press(KEY_Y)
		rb.refresh(HERO)
		await process_frame
		check(fx.profile==(last+1)%5,"Y next profile")
	for other in world.islands:
		if other==island:continue
		explorer.global_position=other.to_global(Vector3.UP*50)
		rb.refresh(island.to_local(explorer.global_position))
		await process_frame
		await process_frame
		check(not fx.live and not fx.lighting.local and explorer.camera.environment==env and not fx.lake.running and world.atmosphere.profiles.size()==4,"regional restoration")
		for k in sun:
			check(is_equal_approx(float(world.atmosphere.sunlight.get(k)),float(sun[k])),"sun rollback "+k)
	print("GRAPHICS 15 controls + 5 profiles + F12 failures=",failures)
	world.queue_free()
	await process_frame
	quit(1 if failures else 0)
