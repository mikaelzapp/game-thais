extends "res://tests/nomade_017.gd"
## Identical timed flythrough with live streaming in the two modes of the installed build.
const ROUTE=[Vector3(71,31,-87),Vector3(75,29,-65),Vector3(79,29,-44),Vector3(78,26,-24),Vector3(56,25,-8),Vector3(53,22,13),Vector3(46,19,35),Vector3(37,16,56)]
const SEGMENT_US=2100000

func place_on_route(elapsed:int) -> void:
	var u:=minf(float(elapsed)/SEGMENT_US,ROUTE.size()-1)
	var i:=mini(floori(u),ROUTE.size()-2)
	var start:Vector3=ROUTE[i]
	var local:Vector3=start.lerp(ROUTE[i+1],u-i)
	explorer.global_position=world.nomade.to_global(local)
	explorer.camera.look_at(world.nomade.to_global(local+Vector3(-14,0,20)))

func travel(active:bool) -> void:
	reborn.call("set_enabled",active)
	place_on_route(0)
	await stabilize()
	for i in range(600):
		await process_frame
		if reborn.call("stable"):break
	if not reborn.call("stable") or world.nomade_assets.reborn_active!=active:
		fail("Route initialization")
		return
	await create_timer(.9).timeout
	await RenderingServer.frame_post_draw
	var samples:=PackedFloat64Array()
	var slow:int=0
	var max_queue:int=0
	var start:=Time.get_ticks_usec()
	var now:=start
	while now-start<SEGMENT_US*(ROUTE.size()-1):
		place_on_route(now-start)
		await RenderingServer.frame_post_draw
		var end:=Time.get_ticks_usec()
		samples.append((end-now)*.001)
		if end-now>33333:slow+=1
		now=end
		max_queue=maxi(max_queue,reborn.grass.jobs.size())
	samples.sort()
	var n:=samples.size()
	var row:Dictionary={"reborn":active,"seconds":(now-start)*1.e-6,"fps":n*1.e6/(now-start),"frames":n,"p95_ms":samples[ceili(.95*n)-1],"p99_ms":samples[ceili(.99*n)-1],"max_ms":samples[-1],"above_33ms":slow,"max_meadow_queue":max_queue,"quality":world.nomade_assets.quality,"resolution":str(root.size)}
	print(JSON.stringify(row))
	results.store_line(JSON.stringify(row))
	results.flush()
	await stabilize()
	for i in range(600):
		await process_frame
		if reborn.call("stable"):break
	await wait_for_planners()
	if not reborn.call("stable") or not settled():fail("Queue did not drain after flight")

func run() -> void:
	if DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!="forward_plus":
		quit(1)
		return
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
	if not world.ready_ok or not reborn or root.get_texture().get_size()!=Vector2(1920,1080):
		quit(1)
		return
	if world.reborn.forest:world.reborn.forest.enabled=false
	results=FileAccess.open(OUT+"route.jsonl",FileAccess.WRITE)
	await travel(false)
	await travel(true)
	results.close()
	world.queue_free()
	await process_frame
	print("ROUTE failed=",failed)
	quit(1 if failed else 0)
