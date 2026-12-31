extends "res://tests/nomade_017.gd"
const Scale=preload("res://scripts/nomade/forest_scale.gd")
const DEST="res://docs/01_7a/"
var forest
var human:Node3D
func snap(i:int) -> void:
	var title:String=forest.bank.instructions.keys()[i]
	var a:Array=forest.bank.instructions[title]
	var loc:=Vector3(a[0],a[1],a[2])
	explorer.global_position=world.nomade.to_global(loc)-Vector3.UP*explorer.camera.position.y
	explorer.camera.look_at(world.nomade.to_global(Vector3(a[3],a[4],a[5])))
	human.visible=i==14
	if i==14:
		var point:=world.nomade.to_global(Vector3(-85,40,-66.5))
		var hit:=world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*5.,point-Vector3.UP*10.,1))
		if not hit.is_empty():human.global_position=hit.position
	await stabilize()
	for n in range(950):
		await process_frame
		if forest.stable() and world.reborn.stable() and settled():break
	await create_timer(.23).timeout
	await wait_for_planners()
	await RenderingServer.frame_post_draw
	await wait_for_planners()
	if not settled() or not world.reborn.stable() or (series!="before" and not forest.live):fail("World queues")
	var row:=explorer.benchmark_context()
	row["camera"]=str(explorer.camera.global_transform)
	row["view"]=i
	row["name"]=title
	row["stable"]=settled() and world.reborn.stable()
	var im:=root.get_texture().get_image()
	if im.get_size()!=Vector2i(1920,1080) or im.save_png(folder+"/%02d.png"%i)!=OK:fail("PNG")
	if "--measure" in args and i in [0,1,10,12,13]:
		await create_timer(.42).timeout
		var dt:PackedFloat64Array=[]
		var start:=Time.get_ticks_usec()
		var t:=start
		while t-start<5000000:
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
		if not settled() or not world.reborn.stable() or str(explorer.camera.global_transform)!=row["camera"]:fail("Unstable frame sample")
	results.store_line(JSON.stringify(row))
	results.flush()
	print("CAP ",i," ",title," ",row.get("fps","-")," ",row["rendered_primitives"])

func run() -> void:
	args=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!="forward_plus" or args.is_empty():
		quit(1)
		return
	series=args[0]
	if not series.is_valid_identifier():
		quit(1)
		return
	folder=ProjectSettings.globalize_path("res://docs/screenshots/01_7a/"+series)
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
	forest.enabled=series!="before"
	results=FileAccess.open(DEST+series+".jsonl",FileAccess.WRITE)
	human=Scale.new()
	world.add_child(human)
	var views:Array=range(forest.bank.instructions.size())
	if "--preview" in args:views=[0,1,3,6,7,9,10,12,14]
	for i:int in views:
		await snap(i)
		if failed:break
	results.close()
	world.queue_free()
	await process_frame
	print("FINISH ",series," failed=",failed)
	quit(1 if failed else 0)
