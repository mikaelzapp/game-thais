extends "res://tests/nomade_route_017.gd"
## Continuous exploration and real CharacterBody3D steps. Capped to limit heat, not a throughput benchmark.
var walking:=false
var steps:=0
var distance:=0.
var turn:=1.
var spawned:=false
var last_time:=0.

func physics_step() -> void:
	if not walking:return
	var before:=explorer.global_position
	explorer.velocity=Vector3(1.55*turn,-3.,.21*turn)
	explorer.move_and_slide()
	if explorer.is_on_floor():
		steps+=1
		distance+=before.distance_to(explorer.global_position)

func run() -> void:
	if DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!="forward_plus":
		quit(1)
		return
	var argv:=OS.get_cmdline_user_args()
	var seconds:=float(argv[0]) if argv.size() else 900.
	var tier:=int(argv[1]) if argv.size()>1 else 1
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1920,1080)
	Engine.max_fps=45 if tier==2 else 60
	print("EXPLORATION CAP ",Engine.max_fps," FPS")
	world=load("res://scenes/inspection.tscn").instantiate()
	root.add_child(world)
	await process_frame
	explorer=world.get_node("Explorer")
	explorer.ui_layer.hide()
	explorer.set_physics_process(false)
	explorer.set_process_unhandled_input(false)
	var fx=world.reborn.graphics
	fx.set_profile(tier)
	place_on_route(0)
	await stabilize()
	await create_timer(.7).timeout
	physics_frame.connect(physics_step)
	var start:=Time.get_ticks_usec()
	var now:=start
	var samples:=PackedFloat64Array()
	var last_report:=-1
	var last_phase:=-1
	var elapsed:=0.
	var peak_nodes:=0
	var maximum_particles:=0
	results=FileAccess.open("res://docs/01_8/session_"+str(tier)+".jsonl",FileAccess.WRITE)
	while elapsed<seconds and not failed:
		var phase:=floori(elapsed/60.)
		var t:=fmod(elapsed,60.)
		if phase!=last_phase:
			last_phase=phase
			world.atmosphere.apply(phase%5)
		if t<44.:
			walking=false
			explorer.collision_mask=0
			place_on_route(int(absf(fmod(t+14.7,29.4)-14.7)*1000000.))
		elif t<48.:
			explorer.global_position=world.nomade.to_global(Vector3(40.+(t-44.)*.86,26.16,-58.))
			explorer.camera.look_at(world.nomade.to_global(Vector3(30,26,-45)))
		elif t<50.:
			explorer.global_position=world.nomade.to_global(Vector3(-62.5,44.06,28))
			explorer.camera.look_at(world.nomade.to_global(Vector3(-62.5,43.3,23.5)))
		else:
			turn=1. if t<55. else -1.
			explorer.collision_mask=5
			walking=true
			if world.nomade.to_local(explorer.global_position).y<38.:fail("Walk below surface")
		await RenderingServer.frame_post_draw
		var current:=Time.get_ticks_usec()
		if current-now>2000000:fail("More than 2 s without a frame")
		samples.append((current-now)*.001)
		now=current
		elapsed=(now-start)*1.e-6
		peak_nodes=maxi(peak_nodes,get_node_count())
		maximum_particles=maxi(maximum_particles,fx.air.active_count)
		if fx.air.active_count>fx.air.LIMIT or not fx.live or not world.reborn.active:fail("Lost layer or exceeded budget")
		var interval:=floori(elapsed/30.)
		if interval!=last_report or elapsed>=seconds:
			last_report=interval
			var row:=explorer.benchmark_context()
			row.merge({"seconds":elapsed,"frames":samples.size(),"tier":tier,"steps":steps,"walked_m":distance,"splashes":fx.air.bursts,"reflection":fx.lake.count,"max_particles":maximum_particles,"max_nodes":peak_nodes})
			results.store_line(JSON.stringify(row))
			results.flush()
			print("SESSION elapsed=",elapsed," steps=",steps," vram=",row.vram_bytes," RAM=",row.static_ram_bytes)
	walking=false
	results.close()
	samples.sort()
	if seconds>=60. and (steps<100 or distance<2. or fx.air.bursts==0):fail("Missing physics or interaction")
	if seconds>=60. and tier>=2 and (not fx.lake.count or fx.lake.reflected.cull_mask & fx.lake.WATER_LAYER):fail("Mirror disabled or recursive")
	if fx.air.emitters.size()!=9:fail("Particle pool changed")
	print("EXPLORATION tier=",tier," seconds=",elapsed," frames=",samples.size()," p95_ms=",samples[floori(.95*samples.size())]," p99_ms=",samples[floori(.99*samples.size())]," worst_ms=",samples[-1]," steps=",steps," distance=",distance," splash=",fx.air.bursts," max_particles=",maximum_particles," failed=",failed)
	world.queue_free()
	await process_frame
	quit(1 if failed else 0)
