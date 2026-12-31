extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!="forward_plus":
		quit(1)
		return
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1920,1080)
	var gallery=load("res://scenes/debug/forest_gallery.tscn").instantiate()
	root.add_child(gallery)
	if not gallery.active or gallery.bank.approved.size()!=65:
		quit(1)
		return
	var folder:="res://docs/screenshots/01_7a/gallery"
	DirAccess.make_dir_recursive_absolute(folder)
	var failures:=0
	var surfaces:=0
	for i in gallery.bank.approved.size():
		gallery.index=i
		var id:String=gallery.bank.approved[i]
		for l in 4:
			gallery.lod=l
			gallery.volumes.visible=false
			gallery.exhibit()
			await RenderingServer.frame_post_draw
			var mesh:Mesh=gallery.preview.mesh
			if not mesh or mesh.get_surface_count()<1 or mesh!=gallery.bank.mesh_at(id,l):
				failures+=1
				continue
			for s in mesh.get_surface_count():
				if mesh.surface_get_material(s)==null:failures+=1
				surfaces+=1
			if l==0 or id=="ancient":
				await RenderingServer.frame_post_draw
				var im:=root.get_texture().get_image()
				if im.get_size()!=Vector2i(1920,1080) or im.save_png(folder+"/%s_%d.png"%[id,l])!=OK:failures+=1
			if l==0 and id in ["ancient","cave","grove_3","birch_2"]:
				gallery.volumes.show()
				gallery.view=1
				gallery.aim()
				await RenderingServer.frame_post_draw
				if not gallery.volumes.mesh or root.get_texture().get_image().save_png(folder+"/"+id+"_volumes.png")!=OK:failures+=1
				gallery.view=0
	print("GALLERY exhibits=",gallery.bank.approved.size()," LODs=4 surfaces=",surfaces," failures=",failures)
	gallery.queue_free()
	await process_frame
	quit(1 if failures else 0)
