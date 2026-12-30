extends SceneTree
const Bank=preload("res://scripts/nomade/forest_bank.gd")
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var bank:=Bank.new()
	if DisplayServer.get_name()=="headless" or not bank.open_forest(true):
		print("Invalid bank")
		quit(1)
		return
	var vp:=SubViewport.new()
	vp.size=Vector2i(320,320)
	vp.transparent_bg=true
	vp.own_world_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var cam:=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.near=.01
	cam.far=600
	vp.add_child(cam)
	var env:=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e6edf2")
	env.ambient_light_energy=.73
	cam.environment=env
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-40,-30,0)
	sun.light_energy=1.12
	vp.add_child(sun)
	var tree:=MeshInstance3D.new()
	vp.add_child(tree)
	var atlas:=Image.create(2880,2880,false,Image.FORMAT_RGBA8)
	var data:Dictionary={"_manifest":FileAccess.get_sha256(Bank.CFG+"manifest_017a.json")}
	for i in bank.labels.size():
		var id:String=bank.labels[i]
		var mesh:=bank.mesh_at(id,0)
		if not mesh:
			quit(1)
			return
		tree.mesh=mesh
		var a:=mesh.get_aabb()
		var c:=a.get_center()
		var s:=maxf(a.size.x,a.size.y)*1.09
		cam.size=s
		cam.position=c+Vector3.BACK*120.
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var im:=vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		if im.get_used_rect().size.y<10:
			print("Invalid portrait ",id)
			quit(1)
			return
		var x:=i%9
		var y:=floori(i/9.)
		data[id]=[c.x-.5*s,c.y-.5*s,s,x/9.,y/9.,1./9.]
		atlas.blit_rect(im,Rect2i(0,0,320,320),Vector2i(x,y)*320)
	if atlas.save_png(Bank.DIR+"portraits_leaf.png")!=OK:
		quit(1)
		return
	var f:=FileAccess.open(Bank.CFG+"portraits.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	print("PASS portraits ",bank.labels.size())
	quit(0)
