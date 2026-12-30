extends SceneTree
## Run in real Forward+. Force physical LOD0 only in this inspection scene.
const World=preload("res://scripts/world.gd")
const Island=preload("res://scripts/island.gd")
const Controller=preload("res://scripts/controller.gd")
var world:World
var explorer:Controller
var failures:int=0

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool,label:String) -> void:
	if not ok:
		if failures<12:push_error(label)
		failures+=1

func settle() -> void:
	for i in range(280):
		await process_frame
		if world.reborn.stable():break
	check(world.reborn.stable(),"Streaming did not complete")
	await physics_frame
	await physics_frame

func press(key:Key) -> void:
	var ev:=InputEventKey.new()
	ev.pressed=true
	ev.keycode=key
	ev.physical_keycode=key
	explorer._unhandled_input(ev)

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
	var island:=world.nomade
	var rb:=world.reborn
	if not world.ready_ok or not rb or not rb.active:
		push_error("01.7 required")
		quit(1)
		return
	var saved:Array=[world.micrograss.user_brushes.duplicate(true),world.carpet.user_brushes.duplicate(true)]
	var control:Array=[]
	for other in world.islands:
		if other==island:continue
		var t:Dictionary=other.tiles[0]
		other.set_tile(t,0,false)
		other.build_vegetation(t,true)
		check(other.nomade_assets==null and other.water_materials["fresh"]!=rb.lake,"Foreign library or lake")
		var node:MeshInstance3D=t["node"]
		control.append([t,node,node.material_override,node.get_node_or_null("Vegetacao"),other.water_materials["fresh"],other])
	check(control.size()==15,"15 controls")
	var terrain:Array=[]
	for t:Dictionary in island.tiles:
		for l in [3,2,1,0]:
			island.set_tile(t,l,l==0)
			world.apply_debug(t["node"],t)
			check(island.ensure_visual(t) and t["node"].mesh.get_surface_count()>0,"Invalid ground LOD")
		terrain.append(t["body"])
		t["nomade_tree_lod"]=0
		island.build_vegetation(t,true)
	island.proxy.hide()
	island.region_active=true
	check(island.water_materials["fresh"]==rb.lake and island.markers.get_child_count()==4,"Water or markers")
	var focus:=Vector3(56.25,23.33,-7.8125)
	explorer.global_position=island.to_global(focus)
	rb.refresh(focus)
	await settle()
	check(rb.grass.total>5000 and rb.count>1000,"Missing live groups")
	var space:=world.get_world_3d().direct_space_state
	var ground_count:=0
	for row:Array in rb.lib.records:
		var p:=island.to_global(Vector3(row[2],row[3],row[4]))
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.,p-Vector3.UP*2.,1))
		check(not hit.is_empty() and hit.position.distance_to(p)<.016,"Ground anchor "+str(row))
		ground_count+=1
	var blades:int=0
	for pair:Array in rb.grass.active.values():
		var mm:MultiMesh=pair[0].multimesh
		check(mm.mesh.get_surface_count()==1 and mm.instance_count>0,"Empty meadow")
		for n in range(mini(4,mm.instance_count)):
			var p:=island.to_global(mm.get_instance_transform(n).origin)+Vector3.UP*.008
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP,p-Vector3.UP,1))
			check(not hit.is_empty() and hit.position.distance_to(p)<.016,"Grass root")
			blades+=1
	print("Ground raycasts ",ground_count," objects and ",blades," grass roots, errors=",failures)
	var points:=PhysicsPointQueryParameters3D.new()
	points.collision_mask=4
	var classes:=[0,0,0]
	for body:StaticBody3D in [rb.trunk_body,rb.rock_body]:
		check(body.collision_layer==4,"Layer")
		for i in range(body.get_child_count()):
			var node:CollisionShape3D=body.get_child(i)
			var center:=Vector3.ZERO
			if node.shape is ConvexPolygonShape3D:
				var vertices:PackedVector3Array=node.shape.points
				for p in vertices:center+=p
				center/=vertices.size()
			else:
				var size:float=node.shape.height/.87
				classes[0 if size<3. else (1 if size<10. else 2)]+=1
			points.position=node.to_global(center)
			var found:=false
			for hit in space.intersect_point(points,24):
				if hit.collider==body and int(hit.shape)==i:found=true
			check(found,"Shape not recognized "+str(body.name)+" "+str(i))
	print("Physics point queries trees ",rb.tree_count," small/medium/large ",classes," rocks ",rb.rock_count," errors=",failures)
	check(classes.min()>0 and rb.tree_count==int(rb.lib.landscape["trees"]),"Tree sizes")
	var walked:=false
	for i in range(rb.trunk_body.get_child_count()):
		var shape:CollisionShape3D=rb.trunk_body.get_child(i)
		if shape.shape.height<7. or shape.position.distance_to(focus)>55.:continue
		var p:=shape.global_position
		var h:float=shape.shape.height
		p.y-=h*.5-1.6
		explorer.global_position=p+Vector3.RIGHT*1.7
		explorer.collision_mask=5
		var collision:=explorer.move_and_collide(Vector3.LEFT*2.6,true)
		if collision and collision.get_collider()==rb.trunk_body:
			walked=true
			break
	check(walked,"CharacterBody3D failed to collide with trunk")
	print("CharacterBody3D trunk sweep ",walked)
	explorer.leave_physics()
	explorer.global_position=island.to_global(focus)
	for q in [0,2,3,1]:
		world.nomade_assets.quality=q
		world.refresh_nomade_visual()
		await settle()
		check(rb.grass.total>5000 and rb.count>500 and rb.tree_count==rb.trunk_body.get_child_count(),"Profile")
		print("PROFILE ",q," ",rb.metrics())
	press(KEY_F9)
	await settle()
	check(not rb.active and rb.trunk_body.collision_layer==0 and rb.rock_body.collision_layer==0 and rb.grass.total==0,"F9 collision or grass leak")
	check(island.water_materials["fresh"]==rb.old_water,"F9 water rollback")
	press(KEY_F9)
	await settle()
	check(rb.grass.total>5000 and rb.active and rb.trunk_body.collision_layer==4,"F9 restore")
	press(KEY_F8)
	check(not rb.active and not world.nomade_assets.official.ready,"F8 rollback")
	press(KEY_F8)
	press(KEY_N)
	check(not rb.active and island.surface_material==island.original_surface,"N rollback")
	press(KEY_N)
	await settle()
	check(rb.active and island.water_materials["fresh"]==rb.lake,"N restore")
	for i in range(terrain.size()):
		check(island.tiles[i]["body"]==terrain[i],"Physical tile changed")
	for refs:Array in control:
		check(refs[0]["node"]==refs[1] and refs[1].material_override==refs[2] and refs[1].get_node_or_null("Vegetacao")==refs[3] and refs[4]==refs[5].water_materials["fresh"],"Control changed")
	check(saved[0]==world.micrograss.user_brushes and saved[1]==world.carpet.user_brushes,"Brush mutation")
	print("Controls ",control.size()," terrain LODs 24 reservations 4 toggles F9 F8 N")
	world.queue_free()
	await process_frame
	print("REBORN failures=",failures)
	quit(1 if failures else 0)
