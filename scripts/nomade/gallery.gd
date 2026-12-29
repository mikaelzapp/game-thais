extends Node3D
const Bank=preload("res://scripts/nomade/official_assets.gd")
var bank: Bank=Bank.new()
var entries: Array=[]
var selected: int=0
var lod: int=0
var preview: MeshInstance3D
var camera: Camera3D
var info: Label
var turn: float=0.0
func _ready() -> void:
	var m: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://resources/nomade/allowed_assets.json"))
	if m is Dictionary:
		entries=m["assets"]
	bank.setup()
	var env: WorldEnvironment=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("465966")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("d6e4ed")
	env.environment.ambient_light_energy=.55
	add_child(env)
	var sun: DirectionalLight3D=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-43,-30,0)
	sun.light_color=Color("ffedce")
	sun.shadow_enabled=true
	add_child(sun)
	preview=MeshInstance3D.new()
	add_child(preview)
	camera=Camera3D.new()
	add_child(camera)
	camera.current=true
	camera.fov=40.0
	var canvas: CanvasLayer=CanvasLayer.new()
	add_child(canvas)
	info=Label.new()
	info.position=Vector2(24,24)
	canvas.add_child(info)
	show_asset()
func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or entries.is_empty():
		return
	match event.keycode:
		KEY_RIGHT: selected=(selected+1)%entries.size()
		KEY_LEFT: selected=posmod(selected-1,entries.size())
		KEY_UP: lod=mini(lod+1,3)
		KEY_DOWN: lod=maxi(lod-1,0)
		KEY_ESCAPE: get_tree().quit()
		_: return
	show_asset()
func show_asset() -> void:
	if entries.is_empty():
		info.text="Manifesto ausente."
		return
	var e: Dictionary=entries[selected]
	var id: String=e["id"]
	preview.mesh=null
	preview.material_override=null
	var count: int=0
	var materials: int=0
	if id in Bank.TERRAIN:
		var paths: Dictionary=e.get("processed_files",{})
		for p: String in paths:
			if p.ends_with("/preview.tres"):
				var material: Material=ResourceLoader.load("res://"+p) as Material
				if material!=null:
					var plane: PlaneMesh=PlaneMesh.new()
					plane.size=Vector2(2,2)
					preview.mesh=plane
					preview.material_override=material
					count=2
					materials=1
				break
	else:
		preview.mesh=bank.get_mesh(id,lod)
		if preview.mesh!=null:
			count=bank.mesh_triangles(preview.mesh as ArrayMesh)
			materials=preview.mesh.get_surface_count()
	var target: Vector3=Vector3.ZERO
	var radius: float=1.0
	if preview.mesh!=null:
		var box: AABB=preview.mesh.get_aabb()
		target=box.get_center()
		radius=maxf(maxf(box.size.x,box.size.z)*1.34,box.size.y)*1.12
	camera.position=target+Vector3(1.0,.65,1.35)*radius
	camera.near=maxf(.001,radius*.004)
	camera.look_at(target)
	info.text="Biblioteca oficial do Nômade — Powered by Poly Haven / ambientCG\n%d/17  %s | %s | LOD %d\n%d triângulos / %d superfícies\n← → asset   ↑ ↓ LOD   Esc sair%s" % [selected+1,id,e["status"],lod,count,materials,"\nPENDENTE: execute importação e processamento." if preview.mesh==null else ""]
