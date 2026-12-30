extends SceneTree
const Bank=preload("res://scripts/nomade/bank_017.gd")
const Base=preload("res://scripts/nomade/assets.gd")
const Gallery=preload("res://scripts/nomade/gallery.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var dest:=ProjectSettings.globalize_path("res://docs/screenshots/01_7/gallery/")
	DirAccess.make_dir_recursive_absolute(dest)
	var scene:Gallery=load("res://scenes/debug/nomade_asset_gallery.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var bank:=Bank.new()
	var base:=Base.new()
	if RenderingServer.get_current_rendering_method()!="forward_plus" or not base.setup(0.) or not bank.setup(base):
		quit(1)
		return
	var count:=0
	for id:String in bank.manifest:
		var variants:Array=bank.manifest[id]["variants"]
		for index in range(maxi(variants.size(),1)):
			var image:Image
			var n:=4 if not variants.is_empty() else 1
			var label:String=id if n==1 else variants[index]["name"]
			var radius:=1.
			var target:=Vector3.ZERO
			for l in range(n):
				var mesh:Mesh
				if n==1:
					mesh=PlaneMesh.new()
					var mat:=StandardMaterial3D.new()
					mat.albedo_texture=bank.surfaces[id+"_color"]
					mesh.surface_set_material(0,mat)
				else:mesh=bank.meshes[Bank.key(id,index,l)]
				var box:=mesh.get_aabb()
				if l==0:
					target=box.get_center()
					radius=maxf(maxf(box.size.x,box.size.z)*1.12,box.size.y)
				scene.camera.position=target+Vector3(.88,.68 if n==4 else 1.95,1.27)*radius
				scene.camera.near=maxf(.0002,radius*.003)
				scene.camera.look_at(target)
				scene.preview.mesh=mesh
				scene.preview.material_override=null
				scene.info.text=label+" · "+("LOD"+str(l) if n==4 else "2K")
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var im:=root.get_texture().get_image()
				if not image:image=Image.create(im.get_width()*n,im.get_height(),false,im.get_format())
				if mesh.get_surface_count()==0 or im.is_empty():
					quit(1)
					return
				image.blit_rect(im,Rect2i(Vector2i.ZERO,im.get_size()),Vector2i(l*im.get_width(),0))
				count+=1
			if image.save_png(dest+label+".png")!=OK:
				quit(1)
				return
			print("PASS ",label," ",n)
	print("GALLERY PASS ",count)
	scene.queue_free()
	await process_frame
	quit(0 if count==119 else 1)
