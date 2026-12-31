extends "res://tests/nomade_017.gd"
const Scale=preload("res://scripts/nomade/forest_scale.gd")
const DEST="res://docs/01_8/"
var views:Dictionary
var forest

func wait_for_scene() -> void:
	# Wait across two regular 220 ms refresh cycles. Counting consecutive idle
	# frames is impossible if a cycle has fewer frames than the idle threshold.
	world.refresh()
	var start:=Time.get_ticks_msec()
	var idle_since:=-1
	while Time.get_ticks_msec()-start<60000:
		await RenderingServer.frame_post_draw
		if not world.queued.is_empty() or not world.vegetation_jobs.is_empty() or not world.carpet.jobs.is_empty() or not world.carpet.work.is_empty() or not world.micrograss.jobs.is_empty() or not world.reborn.stable():
			idle_since=-1
			continue
		if not settled():continue
		if idle_since<0:idle_since=Time.get_ticks_msec()
		if Time.get_ticks_msec()-idle_since>=460:return
	fail("Unsettled scene "+JSON.stringify(explorer.benchmark_context()))

func snap(i:int) -> void:
	var title:String=views.keys()[i]
	var a:Array=views[title]
	var loc:=Vector3(a[0],a[1],a[2])
	explorer.global_position=world.nomade.to_global(loc)-Vector3.UP*explorer.camera.position.y
	explorer.camera.look_at(world.nomade.to_global(Vector3(a[3],a[4],a[5])))
	world.atmosphere.apply(int(a[6]))
	await wait_for_scene()
	await create_timer(3.9 if i in [12,14,20] else .8).timeout
	await wait_for_planners()
	await RenderingServer.frame_post_draw
	await wait_for_planners()
	if not settled() or not world.reborn.stable() or (series!="before" and not forest.live):fail("World queues")
	var row:=explorer.benchmark_context()
	row["camera"]=str(explorer.camera.global_transform)
	row["view"]=i
	row["graphics"]=world.reborn.graphics.profile
	row["enabled"]=world.reborn.graphics.live
	var lake=world.reborn.graphics.lake
	row["reflection_frames"]=lake.count
	row["particles"]=world.reborn.graphics.air.active_count
	row["floor_triangles"]=world.reborn.graphics.litter.triangles
	row["fx_nodes"]=world.reborn.graphics.air.emitters.size()
	row["emitters"]=[]
	for node in world.reborn.graphics.air.emitters:
		if node.visible:row.emitters.append(node.get_index()-1)
	row["gi"]=world.reborn.graphics.lighting.env.sdfgi_enabled if world.reborn.graphics.live else false
	row["reflection_active"]=lake.running
	if i==8 and row.graphics>=2 and not lake.running:fail("Planar reflection missing")
	if i==14 and not 4 in row.emitters:fail("Leaf emitter inactive")
	if row["particles"]>440:fail("Particle budget")
	if i==8 and lake.running:
		if lake.reflected.cull_mask & lake.WATER_LAYER or not lake.count:fail("Recursive or missing reflection")
		lake.viewport.get_texture().get_image().save_png(folder+"/mirror.png")
	row["sun"]=str(world.atmosphere.sunlight.rotation_degrees)
	row["name"]=title
	row["stable"]=settled() and world.reborn.stable()
	var im:=root.get_texture().get_image()
	if im.get_size()!=Vector2i(1920,1080) or im.save_png(folder+"/%02d.png"%i)!=OK:fail("PNG")
	if "--measure" in args and i in [0,3,5,8,15]:
		await create_timer(.42).timeout
		var dt:PackedFloat64Array=[]
		var start:=Time.get_ticks_usec()
		var t:=start
		while t-start<3000000:
			await RenderingServer.frame_post_draw
			var end:=Time.get_ticks_usec()
			dt.append((end-t)*.001)
			t=end
		dt.sort()
		row["frames"]=dt.size()
		row["duration"]=(t-start)*.000001
		row["fps"]=dt.size()/float(row["duration"])
		row["p95"]=dt[ceili(.95*dt.size())-1]
		row["p99"]=dt[ceili(.99*dt.size())-1]
		row["peak"]=dt[-1]
		# Fixed 3 s measurement above. Synchronize only the postcondition with
		# the regularly scheduled two-frame grass planner, outside the timer.
		await wait_for_planners()
		if not settled() or not world.reborn.stable() or str(explorer.camera.global_transform)!=row["camera"]:
			fail("Unstable frame sample "+JSON.stringify(explorer.benchmark_context()))
	results.store_line(JSON.stringify(row))
	results.flush()
	print("CAP ",i," ",title," ",row.get("fps","-")," ",row["rendered_primitives"])

func run() -> void:
	args=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!="forward_plus" or args.is_empty():
		quit(1)
		return
	series=args[0]
	if not series.is_valid_identifier() or series=="before":
		quit(1)
		return
	folder=ProjectSettings.globalize_path("res://docs/screenshots/01_8/"+series)
	DirAccess.make_dir_recursive_absolute(folder)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.borderless=true
	root.size=Vector2i(1920,1080)
	await process_frame
	await RenderingServer.frame_post_draw
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	world=load("res://scenes/inspection.tscn").instantiate() as World
	root.add_child(world)
	await process_frame
	explorer=world.get_node("Explorer")
	explorer.ui_layer.hide()
	explorer.set_process_unhandled_input(false)
	explorer.set_physics_process(false)
	forest=world.reborn.forest
	if not forest:
		fail("01.7A unavailable")
		quit(1)
		return
	forest.enabled=true
	var fx=world.reborn.get("graphics")
	if fx==null:
		fail("No 01.8")
		quit(1)
		return
	fx.enabled=not "--legacy" in args
	for arg in args:
		if arg.begins_with("tier="):fx.set_profile(int(arg.substr(5)))
	results=FileAccess.open(DEST+series+".jsonl",FileAccess.WRITE)
	views=JSON.parse_string(FileAccess.get_file_as_string("res://resources/nomade/graphics/views.json"))
	if world.atmosphere.profiles.size()==4:world.atmosphere.profiles.append(JSON.parse_string(FileAccess.get_file_as_string("res://resources/nomade/graphics/night.json")))
	var ids:Array=range(views.size())
	if "--extras" in args:
		# 16 belongs to the editor pair.
		views["Editor"]=[]
		views["Luz matinal na Ancestral"]=[-80,38.28,-81,-94,46,-72,0]
		views["Feixes pelo bosque"]=[-116,37.837,8,-135,48.5,25,0]
		views["Camada de agulhas"]=[92.23,23.04,-84.38,92.45,22.48,-85.36,1]
		views["Bétulas ao entardecer"]=[129.56,19.59,35.55,133.1,23.55,37.13,2]
		views["O sol entre os abetos"]=[93.6,24.8,-83.7,79.2,32.3,-71.4,0]
		ids=[17,18,19,20,21]
	if "--preview" in args:ids=[0,3,5,8,12,13]
	for arg in args:
		if arg.begins_with("ids="):ids=Array(arg.substr(4).split_floats(",")).map(func(x):return int(x))
	if "--profiles" in args:
		var base_folder:=folder
		for level in 5:
			fx.set_profile(level)
			world.refresh_nomade_visual()
			folder=base_folder+"/"+str(level)
			DirAccess.make_dir_recursive_absolute(folder)
			for i:int in [0,5,8]:
				await snap(i)
				if failed:break
	else:
		for i:int in ids:
			await snap(i)
			if failed:break
	results.close()
	world.queue_free()
	await process_frame
	print("FINISH ",series," failed=",failed)
	quit(1 if failed else 0)
