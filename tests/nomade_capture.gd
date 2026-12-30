extends SceneTree
## Forward+ only. Use the live inspection scene and normal streaming, with a fixed camera.
const World=preload("res://scripts/world.gd")
const Controller=preload("res://scripts/controller.gd")
var world: World
var explorer: Controller
var folder: String
var args: PackedStringArray
var failed: bool=false
var stats: FileAccess

func _initialize() -> void:
	call_deferred("run")

func fail(reason: String) -> void:
	failed=true
	push_error(reason)

func settled() -> bool:
	return world.nomade_grass_phase==0 and world.queued.is_empty() and world.vegetation_jobs.is_empty() and world.micrograss.jobs.is_empty() and world.carpet.jobs.is_empty() and world.carpet.work.is_empty() and not world.nomade.proxy.visible

func stabilize() -> void:
	world.refresh()
	var stable: int=0
	var start: int=Time.get_ticks_msec()
	while Time.get_ticks_msec()-start<60000:
		await process_frame
		if not settled():
			stable=0
			continue
		if stable==0:
			world.refresh()
			if not settled():
				continue
		stable+=1
		if stable>=8:
			await RenderingServer.frame_post_draw
			return
	fail("Streaming timeout "+JSON.stringify(explorer.benchmark_context()))

func point(i: int) -> void:
	explorer.camera.rotation=Vector3.ZERO
	explorer.nomade_inspection=mini(i,9)-1
	explorer.inspect_nomade()
	if i==13:
		explorer.global_position=world.nomade.to_global(Vector3(56.25,22.05,-7.8125))
		explorer.camera.look_at(world.nomade.to_global(Vector3(57.0,22.62,-8.55)))
	elif i==10:
		# Trunk at the reference anchor east of the lake.
		explorer.global_position=world.nomade.to_global(Vector3(90.25,25.94,-42.0))
		explorer.camera.look_at(world.nomade.to_global(Vector3(92.084,25.73,-43.23)))
	elif i==11:
		explorer.global_position=world.nomade.to_global(Vector3(82,26.53,-34))
		explorer.camera.look_at(world.nomade.to_global(Vector3(102.55,28.6,-40.21)))
	elif i==12:
		explorer.nomade_inspection=2
		explorer.inspect_nomade()
		await stabilize()
		explorer.set_physics_process(true)
		explorer.toggle_physics()
		for frame in range(180):
			await physics_frame
			if explorer.physical and explorer.is_on_floor():
				break
		if not explorer.physical or not explorer.is_on_floor():
			fail("No physical landing")
		# Take real physics steps via move_and_slide before freezing the camera.
		explorer.set_physics_process(false)
		for step in range(20):
			await physics_frame
			explorer.velocity=-explorer.global_basis.z*3.0-Vector3.UP
			explorer.move_and_slide()
		if not explorer.is_on_floor():
			fail("Walk lost contact")
		print("PASS walk position=",explorer.global_position)
		explorer.leave_physics()
	await stabilize()

func snapshot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im: Image=root.get_texture().get_image()
	if im==null or im.is_empty() or im.save_png(folder+"/"+tag+".png")!=OK:
		fail("Failed to save "+tag)
	var row: Dictionary=explorer.benchmark_context()
	row["camera"]=str(explorer.camera.global_transform)
	row["tag"]=tag
	row["tuft_count"]=world.micrograss.count
	row["decor_count"]=world.vegetation_count
	row["decor_triangles"]=world.vegetation_triangles
	row["carpet_triangles"]=world.carpet.triangles
	row["tuft_triangles"]=world.micrograss.triangles
	row["settled"]=settled()
	if not settled():
		fail("Queue restarted at "+tag)
	stats.store_line(JSON.stringify(row))
	stats.flush()
	print(tag," grass=",world.carpet.count," tufts=",world.micrograss.count," objects=",world.vegetation_count," tris=",world.vegetation_triangles," frames/s=",Engine.get_frames_per_second())

func measure(i: int,profile: int) -> void:
	world.nomade_assets.official.ready=profile>=0
	world.nomade_assets.quality=1 if profile<0 else profile
	world.refresh_nomade_visual()
	await stabilize()
	await create_timer(1.0).timeout
	for trial in range(3):
		var camera_before: Transform3D=explorer.camera.global_transform
		var start: Dictionary=explorer.benchmark_context()
		var samples: PackedFloat64Array=[]
		var t0: int=Time.get_ticks_usec()
		var prev: int=t0
		while prev-t0<10000000:
			await RenderingServer.frame_post_draw
			var now: int=Time.get_ticks_usec()
			samples.append((now-prev)*.001)
			prev=now
		var elapsed: float=float(prev-t0)*.000001
		samples.sort()
		var n: int=samples.size()
		var end: Dictionary=explorer.benchmark_context()
		if not explorer.camera.global_transform.is_equal_approx(camera_before) or not settled() or start["position"]!=end["position"] or start["light"]!=end["light"]:
			fail("Unstable measurement")
		var row: Dictionary={"camera":str(camera_before),"point":i,"profile":profile,"trial":trial,"duration_s":elapsed,"frames":n,"mean_fps":n/elapsed,"median_ms":samples[n/2],"p95_ms":samples[ceili(n*.95)-1],"start":start,"end":end,"tufts":world.micrograss.count,"decor":world.vegetation_count,"decor_triangles":world.vegetation_triangles,"tuft_triangles":world.micrograss.triangles,"carpet_triangles":world.carpet.triangles}
		stats.store_line(JSON.stringify(row))
		stats.flush()
		print("BENCH point=",i," profile=",profile," trial=",trial," fps=",snappedf(n/elapsed,.1)," p95=",snappedf(row["p95_ms"],.01))

func run() -> void:
	args=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!="forward_plus":
		fail("Requires real Forward+")
		quit(1)
		return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.borderless=true
	root.size=Vector2i(1920,1080)
	await process_frame
	await RenderingServer.frame_post_draw
	print("PID ",OS.get_process_id()," size ",root.size," texture ",root.get_texture().get_size())
	if root.get_texture().get_size()!=Vector2(1920,1080):
		fail("1080p unavailable")
		quit(1)
		return
	var preview: bool="--preview" in args
	var bench: bool="--bench" in args
	var name: String="preview" if preview else ("benchmark" if bench else "captures")
	folder=ProjectSettings.globalize_path("res://docs/screenshots/01_6_1/"+name)
	DirAccess.make_dir_recursive_absolute(folder)
	stats=FileAccess.open("res://docs/01_6_1/"+name+".jsonl",FileAccess.WRITE)
	world=load("res://scenes/inspection.tscn").instantiate() as World
	root.add_child(world)
	if world.reborn:world.reborn.set_enabled(false)
	await process_frame
	if not world.ready_ok or not world.nomade_assets.official.ready or not world.nomade_assets.ambientcg_active or stats==null:
		fail("Official models and PBR must both be active")
		quit(1)
		return
	explorer=world.get_node("Explorer") as Controller
	explorer.ui_layer.hide()
	explorer.set_process_unhandled_input(false)
	explorer.set_physics_process(false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var points: Array=[9,11,10,8,4] if preview else ([11,1,4,7] if bench else range(14))
	for i: int in points:
		await point(i)
		if failed:break
		if bench:
			for profile: int in ([-1,0,1,2,3] if i==11 else [-1,1]):
				await measure(i,profile)
		else:
			var pose: Transform3D=explorer.camera.global_transform
			var light: String=world.atmosphere.title()
			for mode: String in (["oficial"] if preview else ["oficial","base016","original0151"]):
				world.nomade_assets.baseline=mode=="original0151"
				world.nomade_assets.official.ready=mode=="oficial"
				if mode!="oficial":
					world.refresh_nomade_visual()
					await stabilize()
				if not pose.is_equal_approx(explorer.camera.global_transform) or world.atmosphere.title()!=light:
					fail("Camera or light changed")
				await snapshot("%02d_%s" % [i,mode])
			world.nomade_assets.baseline=false
			world.nomade_assets.official.ready=true
			if not preview:world.refresh_nomade_visual()
	stats.close()
	world.queue_free()
	await process_frame
	print("FINISHED ",name," failed=",failed)
	quit(1 if failed else 0)
