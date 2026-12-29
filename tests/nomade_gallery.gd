extends SceneTree
const Gallery=preload("res://scripts/nomade/gallery.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene: Gallery=load("res://scenes/debug/nomade_asset_gallery.tscn").instantiate() as Gallery
	root.add_child(scene)
	await process_frame
	if not scene.bank.ready or DisplayServer.get_name()=="headless":
		push_error("Incomplete bank or no renderer")
		quit(1)
		return
	var dest: String=ProjectSettings.globalize_path("res://docs/screenshots/01_6_1/gallery/")
	DirAccess.make_dir_recursive_absolute(dest)
	var count: int=0
	for i in range(scene.entries.size()):
		scene.selected=i
		var n: int=1 if i<3 else 4
		var sheet: Image
		for lod in range(n):
			scene.lod=lod
			scene.show_asset()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var im: Image=root.get_texture().get_image()
			if scene.preview.mesh==null or im==null or im.is_empty():
				push_error("Gallery failed %d/%d" % [i,lod])
				quit(1)
				return
			if sheet==null:
				sheet=Image.create(im.get_width()*n,im.get_height(),false,im.get_format())
			sheet.blit_rect(im,Rect2i(Vector2i.ZERO,im.get_size()),Vector2i(lod*im.get_width(),0))
			count+=1
		var id: String=scene.entries[i]["id"]
		if sheet.save_png(dest+id+".png")!=OK:
			quit(1)
			return
		print("PASS ",id," views=",n)
	print("GALLERY PASS ",count)
	scene.queue_free()
	await process_frame
	quit(0)