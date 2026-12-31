extends SceneTree
const Store=preload("res://addons/thais_world_editor/store.gd")
var failed:=false
func check(value:bool,msg:String) -> void:
	if value:print("PASS ",msg)
	else:
		failed=true
		push_error(msg)

func exercise(p) -> void:
	var preview=p.preview18
	var count:=0
	for key:String in p.catalog.entries:
		if key.begins_with("forest/"):
			count+=1
			for l in 4:
				var pieces:Array=p.catalog.parts(key,l)
				if pieces.is_empty() or preview.base.official.mesh_triangles(pieces[0].mesh)<=0:
					check(false,"Invalid "+key+" LOD "+str(l))
					return
	check(count==65 and preview.missing==0,"65 approved models x 4 levels + procedural batches")
	check(preview.triangles>0 and preview.grass.total>=0 and p.terrain_root.get_child(0).material_override==preview.base.terrain_mat,"real materials and counter")
	p.data=Store.blank(p.info)
	p.data["note"]="preserve"
	p.search.text="oak_03"
	p.fill_models()
	check(p.model_select.item_count==1 and p.thumb_model.get_child_count()>0,"search and miniature")
	var old:PackedByteArray=preview.eco.image.get_data()
	var hit:Vector3
	for x in range(-140,141,3):
		for z in range(-120,120,3):
			var s:Dictionary=p.terrain.ground(x,z)
			if s.is_empty() or s.slope>=30 or not p.can_place(s.p,"forest/oak_03",1.25,[]):continue
			hit=s.p
			break
		if hit!=Vector3.ZERO:break
	p.angle_value.value=45
	p.paint(hit,true)
	check(p.current_records().size()==1 and preview.eco.last_regions in range(1,12) and old!=preview.eco.image.get_data(),"plant + regional mask")
	p.undo()
	check(p.current_records().is_empty() and old==preview.eco.image.get_data(),"undo + identical restored mask")
	p.redo()
	check(p.current_records().size()==1,"redo")
	if p.current_records().is_empty():return
	p.radius.value=3
	p.protect(hit,false)
	p.erase(hit)
	check(p.current_records().size()==1 and p.protected_at(hit),"area lock")
	p.protect(hit,true)
	p.select_nearest(hit)
	p.scale_value.value=1.
	p.rotate_value.value=80
	p.apply_transform()
	check(is_equal_approx(p.current_records()[0].yaw,deg_to_rad(80)),"manual rotation")
	p.search.text=""
	p.category.select(1)
	p.fill_models()
	p.radius.value=1
	p.drop_base(preview.items["fancestral"].pos)
	check(p.layer18().hidden.has("fancestral") and preview.eco.excluded.has("fancestral"),"procedural exclusion")
	p.change_setting(.45,"pine18")
	p.change_setting(2,"quality")
	var tmp:="user://test018_"+Store.uid()+".json"
	var err:=Store.save_data(p.data,p.info,tmp)
	var saved:=Store.load_data(p.info,p.catalog.entries,tmp)
	check(err=="" and saved.get("note")=="preserve" and saved.records.size()==1 and saved.nomade018.quality==2 and saved.nomade018.settings.pine18==.45 and saved.nomade018.hidden.has("fancestral"),"write + reload in temporary directory")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	check(not Store.valid_layer({"settings":{"fog":INF}}) and not Store.valid_layer({"protected":[[4,2,-1]]}),"invalid inputs rejected")
	p.category.select(2)
	p.fill_models()
	p.radius.value=7.
	p.stroke=true
	p.stroke_saved=false
	var n:int=p.history.size()
	p.paint(hit,false)
	p.paint(hit+Vector3.RIGHT*5.,false)
	p.stroke=false
	check(p.history.size()==mini(n+1,20) and p.current_records().size()>1,"grass brush stroke")
	p.undo()
	check(p.current_records().size()==1,"undo entire stroke")
	p.focus=hit
	p.distance=9.
	p.update_camera()
	p.lod.select(1)
	p.rebuild()
	check(preview.grass.total>0 and preview.missing==0,"close grass + forced LOD0")
	p.change_island(1)
	check(not p.catalog.shared and p.lod.disabled and p.current.id!="nomade","other island retains original preview")

func _initialize() -> void:call_deferred("run")
func run() -> void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1920,1080)
	var panel=load("res://addons/thais_world_editor/editor_panel.gd").new()
	root.add_child(panel)
	await process_frame
	panel.initialize()
	for i in panel.island_select.item_count:
		if panel.island_select.get_item_metadata(i)["id"]=="nomade" and panel.current.id!="nomade":panel.change_island(i)
	panel.focus=Vector3(39,25,-56)
	panel.distance=112.
	panel.pitch=.53
	panel.update_camera()
	panel.rebuild()
	await create_timer(2.6).timeout
	for i in 5:await RenderingServer.frame_post_draw
	if OS.get_cmdline_user_args().is_empty() or OS.get_cmdline_user_args()[0]!="after":
		panel.queue_free()
		quit(1)
		return
	var dir:="res://docs/screenshots/01_8/after"
	DirAccess.make_dir_recursive_absolute(dir)
	var result:=root.get_texture().get_image().save_png(dir+"/16.png")
	print("EDITOR ready=",panel.ready_to_edit," objects=",panel.loaded_base_count," save=",result)
	var ok:bool=panel.ready_to_edit and result==OK
	if ok:exercise(panel)
	print("EDITOR END failed=",failed)
	panel.queue_free()
	await process_frame
	quit(0 if ok and not failed else 1)
