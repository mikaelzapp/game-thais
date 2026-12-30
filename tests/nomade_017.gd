extends "res://tests/nomade_capture.gd"
## The same inspection scene, positions, wind, exposure and viewport in each run.
const OUT="res://docs/01_7/"
var series:String
var reborn:Node
var results:FileAccess

func position_view(i:int) -> void:
	explorer.camera.rotation=Vector3.ZERO
	explorer.nomade_inspection=mini(i,9)-1
	explorer.inspect_nomade()
	var extra:Dictionary={
		10:[Vector3(82,26.53,-34),Vector3(102.55,28.6,-40.21)],
		11:[Vector3(56.25,22.05,-7.8125),Vector3(57,22.62,-8.55)],
		12:[Vector3(71,32,-87),Vector3(30,25,-49)],
		13:[Vector3(-116,42,8),Vector3(-36,32,-26)]
	}
	if i in extra:
		explorer.global_position=world.nomade.to_global(extra[i][0])
		explorer.camera.look_at(world.nomade.to_global(extra[i][1]))
	await stabilize()
	if reborn:
		for f in range(650):
			await process_frame
			if reborn.call("stable"):
				break
		if not reborn.call("stable"):fail("Reborn streaming")
	await create_timer(.38).timeout
	await RenderingServer.frame_post_draw
	await wait_for_planners()

func wait_for_planners() -> void:
	# A regular local refresh can span the following two frames.
	for frame in range(4):
		if world.nomade_grass_phase==0:return
		await RenderingServer.frame_post_draw

func photo(i:int) -> void:
	var row:Dictionary=explorer.benchmark_context()
	row["camera"]=str(explorer.camera.global_transform)
	row["view"]=i
	row["stable"]=settled()
	if reborn:row["reborn"]=reborn.call("metrics")
	if not settled():fail("Queue restarted")
	var im:Image=root.get_texture().get_image()
	if im==null or im.get_size()!=Vector2i(1920,1080) or im.save_png(folder+"/%02d.png"%i)!=OK:
		fail("PNG "+str(i))
	if i in [4,9,10,7] and "--measure" in args:
		await create_timer(.75).timeout
		var dt:PackedFloat64Array=[]
		var t0:int=Time.get_ticks_usec()
		var t:int=t0
		while t-t0<5000000:
			await RenderingServer.frame_post_draw
			var a:int=Time.get_ticks_usec()
			dt.append(.001*(a-t))
			t=a
		dt.sort()
		row["duration"]=(t-t0)*1e-6
		row["frames"]=dt.size()
		row["fps"]=dt.size()*1000000.0/(t-t0)
		row["p95_ms"]=dt[ceili(.95*dt.size())-1]
		await wait_for_planners()
		if not settled() or row["camera"]!=str(explorer.camera.global_transform):fail("Unstable measurement")
	results.store_line(JSON.stringify(row))
	results.flush()
	print("VIEW ",i," FPS ",row.get("fps","-")," primitives ",row["rendered_primitives"]," ",row.get("reborn",{}))

func run() -> void:
	args=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!="forward_plus" or args.is_empty():
		quit(1)
		return
	series=args[0]
	if not series.is_valid_identifier():
		quit(1)
		return
	folder=ProjectSettings.globalize_path("res://docs/screenshots/01_7/"+series)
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
	explorer=world.get_node("Explorer") as Controller
	explorer.ui_layer.hide()
	explorer.set_process_unhandled_input(false)
	explorer.set_physics_process(false)
	reborn=world.nomade.get_node_or_null("Reborn")
	if reborn and world.reborn.forest:world.reborn.forest.enabled=false
	if series=="before" and reborn:
		reborn.call("set_enabled",false)
		reborn=null
	if not world.ready_ok or not world.nomade_assets.official.ready or not world.nomade_assets.ambientcg_active or (series!="before" and not reborn):
		fail("Bank missing")
		quit(1)
		return
	results=FileAccess.open(OUT+series+".jsonl",FileAccess.WRITE)
	var views:Array=[9,4,10,7,11,1,12] if "--preview" in args else range(14)
	for i:int in views:
		await position_view(i)
		await photo(i)
		if failed:break
	results.close()
	world.queue_free()
	await process_frame
	print("FINISH ",series," failed=",failed)
	quit(1 if failed else 0)
