extends "res://tests/validate_nomade_017.gd"
const HERO=Vector3(-86.5,35.99647,-73.5)

func walk(solid,space:PhysicsDirectSpaceState3D) -> bool:
	var island:=world.nomade
	explorer.collision_mask=5
	for i:int in solid.active:
		if not solid.cells[i][2]:continue
		for node:CollisionShape3D in solid.active[i]:
			if node.shape.radius<.42 or node.position.distance_to(HERO)>15. or node.position.distance_to(HERO)<5.:continue
			var dir:Vector3=node.basis.y
			if absf(dir.y)>.35:continue
			dir.y=0.
			var p:=node.global_position
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.8,p-Vector3.UP,5))
			if hit.is_empty() or hit.collider!=node.get_parent() or hit.normal.y<.86 or int(hit.shape)!=node.get_index():continue
			explorer.global_position=hit.position+Vector3.UP*.905
			var start:=explorer.global_position
			var contact:=0
			for n in 24:
				await physics_frame
				explorer.velocity=dir.normalized()*1.25+Vector3.DOWN*2.
				explorer.move_and_slide()
				if explorer.is_on_floor():
					for j in explorer.get_slide_collision_count():
						if explorer.get_slide_collision(j).get_collider() in solid.bodies:
							contact+=1
							break
			var displacement:=explorer.global_position-start
			var distance:=Vector2(displacement.x,displacement.z).length()
			if distance>.18 and contact>=18:
				print("ROOT walk steps=",contact,"/24 horizontal_m=",distance," radius=",node.shape.radius," at=",island.to_local(start))
				return true
	return false

func grid_check(solid,space:PhysicsDirectSpaceState3D) -> void:
	var q:=PhysicsPointQueryParameters3D.new()
	q.collision_mask=4
	var visited:Dictionary={}
	var checked:=[0,0]
	var uids:Dictionary={}
	for cell:Array in solid.cells:
		if visited.size()==solid.cells.size():break
		var center:Vector2=cell[0]
		solid.refresh(Vector3(center.x,20,center.y),true)
		solid.fill(30000)
		await physics_frame
		await physics_frame
		for k:int in solid.active:
			if visited.has(k):continue
			visited[k]=true
			var r:bool=solid.cells[k][2]
			var shapes:Array=solid.active[k]
			check(shapes.size()==solid.cells[k][1].size(),"Cell incomplete")
			for j in shapes.size():
				var node:CollisionShape3D=shapes[j]
				q.position=node.global_position
				var found:=false
				for hit in space.intersect_point(q,64):
					if hit.collider==node.get_parent() and int(hit.shape)==node.get_index():
						found=true
						break
				check(found and not node.disabled,"Physics miss "+str(k)+"/"+str(j))
				checked[int(r)]+=1
				if not r:uids[solid.cells[k][1][j][7]]=true
	check(visited.size()==solid.cells.size() and solid.recycled>0,"Collision streaming")
	for row:Array in world.reborn.forest.trees:
		if row[9]=="tree":check(uids.has(row[8]),"Missing trunk "+row[8])
	print("PHYSICS cells=",visited.size()," trunk/log shapes=",checked[0]," root shapes=",checked[1]," distinct IDs=",uids.size()," peak=",solid.high_water," reused=",solid.recycled)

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
	if not world.ready_ok or not rb or not rb.active or not rb.forest:
		push_error("Forest setup failed")
		quit(1)
		return
	var f=rb.forest
	for t:Dictionary in island.tiles:island.set_tile(t,0,true)
	island.proxy.hide()
	island.region_active=true
	explorer.global_position=island.to_global(HERO)
	rb.refresh(HERO)
	await settle()
	var space:=world.get_world_3d().direct_space_state
	var solid=f.solid
	check(f.live and solid.touched>0 and f.bank.approved.size()==65,"Activation")
	for rows:Array in [f.trees,f.details]:
		for row:Array in rows:
			var p:=island.to_global(Vector3(row[1],row[2],row[3]))
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.,p-Vector3.UP*2.,1))
			check(not hit.is_empty() and hit.position.distance_to(p)<.016,"Ground "+str(row))
	print("RAYS tree/log/shrub=",f.trees.size()," flowers/understory=",f.details.size()," errors=",failures)
	var by_uid:Dictionary={}
	for i in f.trees.size():by_uid[f.trees[i][8]]=i
	for i in f.fruits.size():
		var row:Array=f.fruits[i]
		var tree_index:int=by_uid[row[0].get_slice("-",0)]
		var joint:Array=f.bank.trees[row[1]]["sockets"][int(row[5])]
		var expected:Vector3=f.poses[tree_index]*Vector3(joint[0],joint[1],joint[2])
		var anchor:Transform3D=f.poses[f.trees.size()+f.details.size()+i]
		check(anchor.origin.distance_to(expected)<.001,"Fruit socket "+row[0])
	var orchard_position:Vector3=f.poses[by_uid["pomar"]].origin
	rb.refresh(orchard_position)
	await settle()
	var fruit_count:=0
	for group:Array in f.groups.values():
		if group[0].begins_with("fruit_"):
			var mesh:ArrayMesh=f.fruit_meshes[group[0].trim_prefix("fruit_")]
			check(mesh.get_surface_count()>0 and mesh.get_aabb().size.y<.12,"Procedural fruit")
			fruit_count+=group[2].size()
	check(fruit_count>0,"Orchard batch")
	print("FRUIT joints=",f.fruits.size()," nearby instances=",fruit_count)
	rb.refresh(HERO)
	await settle()
	var swept:=false
	explorer.collision_mask=4
	for k:int in solid.active:
		if solid.cells[k][2]:continue
		for j in solid.active[k].size():
			if solid.cells[k][1][j][7]!="ancestral":continue
			var node:CollisionShape3D=solid.active[k][j]
			var p:=node.global_position
			explorer.global_position=p+Vector3.RIGHT*(node.shape.radius+1.2)
			var hit:=explorer.move_and_collide(Vector3.LEFT*(node.shape.radius+1.2),true)
			if hit and hit.get_collider() in solid.bodies and absf(hit.get_normal().y)<.6:
				swept=true
				break
	check(swept,"Lateral sweep")
	print("Lateral contact ancient=",swept)
	var walked:=await walk(solid,space)
	check(walked,"Root walk")
	explorer.leave_physics()
	explorer.global_position=island.to_global(HERO)
	var count:int=solid.touched
	var recycled:int=solid.recycled
	for q in [0,2,3,1]:
		world.nomade_assets.quality=q
		rb.refresh(HERO)
		await settle()
		var metrics:Dictionary=f.metrics()
		check(metrics["lods"].min()>0 and count==solid.touched and recycled==solid.recycled and solid.bodies.all(func(page):return page.collision_layer==4),"LOD changed collisions")
		print("QUALITY ",q," ",metrics["lods"]," fixed shapes=",solid.touched)
	press(KEY_F11)
	rb.refresh(HERO)
	await settle()
	check(not f.live and solid.bodies.all(func(page):return page.collision_layer==0) and solid.active.is_empty() and rb.active and rb.trunk_body.collision_layer==4,"F11 rollback")
	press(KEY_F10)
	rb.refresh(HERO)
	await settle()
	check(f.live and f.inspection==0 and solid.bodies.all(func(page):return page.collision_layer==4),"F10 restoration")
	await grid_check(solid,space)
	world.queue_free()
	await process_frame
	print("FOREST failures=",failures)
	quit(1 if failures else 0)
