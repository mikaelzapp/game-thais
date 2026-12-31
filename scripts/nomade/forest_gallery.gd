extends Node3D
## Individual, real-scale exhibits from the forest. Root positions come from the selected site.
const Fruit=preload("res://scripts/nomade/forest_fruit.gd")
var fruit:=MultiMeshInstance3D.new()
var sockets:Array=[]
const Bank=preload("res://scripts/nomade/forest_bank.gd")
const Scale=preload("res://scripts/nomade/forest_scale.gd")
var bank:=Bank.new()
var index:=0
var lod:=0
var camera:=Camera3D.new()
var preview:=MeshInstance3D.new()
var base:=MeshInstance3D.new()
var human:=Scale.new()
var roots:=MeshInstance3D.new()
var volumes:=MeshInstance3D.new()
var info:=Label.new()
var view:=0
var turn:=.38
var pitch:=.12
var zoom:=1.
var sources:Dictionary
var table:Dictionary
var collision_rows:Dictionary={}
var active:=false
var lines:=StandardMaterial3D.new()
var root_mat:ShaderMaterial

func _ready() -> void:
	if not bank.open_forest():
		push_error("Banco florestal inválido")
		return
	sockets=bank.read_json(Bank.DIR+"fruit.json")
	sources=bank.read_json(Bank.CFG+"allowed_assets_017a.json")["sources"]
	table=bank.read_json(Bank.CFG+"gallery.json")
	for block:Array in bank.read_json(Bank.DIR+"collisions.json"):
		for row:Array in block[2]:
			if not collision_rows.has(row[7]):collision_rows[row[7]]=[]
			collision_rows[row[7]].append(row)
	lines.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	lines.albedo_color=Color("d9a54b")
	root_mat=bank.materials["oak_1"].duplicate()
	root_mat.set_shader_parameter("root",true)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("344c53")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ebeff2")
	env.ambient_light_energy=.86
	camera.environment=env
	camera.fov=43.
	camera.near=.012
	camera.far=800.
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-48,-29,0)
	sun.light_color=Color("fff0d2")
	sun.shadow_enabled=true
	for node:Node in [sun,preview,base,human,roots,volumes,camera,fruit]:add_child(node)
	camera.current=true
	volumes.visible=false
	var panel:=PanelContainer.new()
	var canvas:=CanvasLayer.new()
	add_child(canvas)
	canvas.add_child(panel)
	panel.position=Vector2(22,22)
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("102522eb")
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel",style)
	panel.add_child(info)
	info.add_theme_font_size_override("font_size",17)
	info.add_theme_color_override("font_color",Color("e5ebcf"))
	active=true
	exhibit()

func _unhandled_input(event:InputEvent) -> void:
	if not active:return
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
		turn-=event.relative.x*.009
		pitch=clampf(pitch+event.relative.y*.006,-.37,1.3)
		aim()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:zoom=maxf(.08,zoom*.84)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=minf(2.45,zoom*1.18)
		aim()
	if not event is InputEventKey or not event.pressed or event.echo:return
	match event.keycode:
		KEY_LEFT:index=posmod(index-1,bank.approved.size())
		KEY_RIGHT:index=(index+1)%bank.approved.size()
		KEY_UP:lod=mini(3,lod+1)
		KEY_DOWN:lod=maxi(0,lod-1)
		KEY_SPACE:view=(view+1)%4;zoom=1.
		KEY_C:volumes.visible=not volumes.visible
		KEY_H:info.get_parent().visible=not info.get_parent().visible
		KEY_ESCAPE:get_tree().quit();return
		_:return
	exhibit()

func aim() -> void:
	var id:String=bank.approved[index]
	var row:Array=table[id]["row"]
	var h:float=row[6]
	var distance:float=maxf(h,preview.get_aabb().size.x*row[5]*.65)
	var radius:float=zoom*[distance*1.57,maxf(1.6,row[7]*1.65),maxf(1.6,h*.49),distance*1.02][view]
	var center:=Vector3.UP*float([h*.47,maxf(.18,row[7]*.18),h*.32,h*.70][view])
	camera.position=center+Vector3(sin(turn)*cos(pitch),sin(pitch),cos(turn)*cos(pitch))*radius
	camera.look_at(center)

func ground(data:Array) -> void:
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color("595737")
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	var mesh:=ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
	var step:float=data[0]/7.
	for j in 14:
		for i in 14:
			for delta:Vector2i in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.ONE,Vector2i.DOWN]:
				var x:=i+delta.x
				var z:=j+delta.y
				mesh.surface_set_normal(Vector3.UP)
				mesh.surface_add_vertex(Vector3((x-7)*step,data[1][z][x]-.02,(z-7)*step))
	mesh.surface_end()
	base.mesh=mesh

func exhibit() -> void:
	var id:String=bank.approved[index]
	var record:Dictionary=bank.trees[id]
	var entry:Dictionary=table[id]
	var row:Array=entry["row"]
	var loc:=Vector3(row[1],row[2],row[3])
	var mesh:=bank.mesh_at(id,lod)
	if not mesh or not mesh.get_surface_count():
		push_error("Malha inválida "+id)
		return
	preview.mesh=mesh
	preview.rotation.y=row[4]
	preview.scale=Vector3.ONE*float(row[5])
	preview.position.y=-minf(.28,row[6]*.018) if row[9]!="log" else -.19*row[6]
	fruit.hide()
	if lod==0 and Fruit.TYPES.has(id):
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=Fruit.make(id)
		var attachments:=sockets.filter(func(q:Array)->bool:return q[0].get_slice("-",0)==row[8])
		mm.instance_count=attachments.size()
		for j in attachments.size():mm.set_instance_transform(j,Fruit.pose(attachments[j]))
		fruit.multimesh=mm
		fruit.position=-loc
		fruit.show()
	ground(entry["support"])
	human.position=Vector3(minf(row[7]*.78+1.05,entry["support"][0]*.72),0.,.2)
	var dx:int=clampi(roundi(human.position.x*7./entry["support"][0])+7,0,14)
	human.position.y=entry["support"][1][7][dx]
	var shapes:Array=collision_rows.get(row[8],[]).duplicate()
	var parts:Array=entry["roots"]
	roots.hide()
	if parts.size()==5:
		var region:Array=bank.root_regions[parts[0]]
		var span:Array=region[5]
		var block:=bank.root_data.slice(span[0],int(span[0]+span[1])).decompress(span[2],FileAccess.COMPRESSION_DEFLATE)
		var raw:=PackedByteArray()
		var offset:=0
		for n:int in [12,12,8]:
			raw.append_array(block.slice(offset+int(parts[1])*n,offset+int(parts[1]+parts[2])*n))
			offset+=int(region[3][0][2])*3*n
		var wood:=Bank.stream_mesh(raw,[["wood",0,int(parts[2])/3]],{"wood":root_mat})
		if wood:
			roots.mesh=wood
			roots.position=-loc
			roots.show()
		shapes.append_array(region[4].slice(parts[3],int(parts[3]+parts[4])))
	if shapes.size()>0:
		var wire:=ImmediateMesh.new()
		wire.surface_begin(Mesh.PRIMITIVE_LINES,lines)
		for shape:Array in shapes:
			var a:=Vector3(shape[0],shape[1],shape[2])-loc
			var b:=Vector3(shape[3],shape[4],shape[5])-loc
			var basis_rot:=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
			for i in 12:
				var step:=TAU/12.
				var p:=basis_rot*Vector3(cos(i*step),0,sin(i*step))*float(shape[6])
				var q:=basis_rot*Vector3(cos((i+1)*step),0,sin((i+1)*step))*float(shape[6])
				for pt:Vector3 in [a+p,a+q,b+p,b+q,a+p,b+p]:wire.surface_add_vertex(pt)
			for side in [1.,-1.]:
				var tip:=b if side>0 else a
				for axis:Vector3 in [Vector3.RIGHT,Vector3.BACK]:
					for j in 6:
						for angle in [PI*j/6.,PI*(j+1)/6.]:
							wire.surface_add_vertex(tip+basis_rot*(axis*cos(angle)+Vector3.UP*side*sin(angle))*float(shape[6]))
		wire.surface_end()
		volumes.mesh=wire
		volumes.position=Vector3.ZERO
	else:volumes.position=Vector3.UP*2000.
	var box:Array=record["bounds"]
	var counts:=[0,0,0,2]
	for i in 3:
		for p:Array in record["lods"][i]:counts[i]+=int(p[2])
	var ext:Array=entry["extent"]
	var label:String="Árvore Ancestral do Nômade" if id=="ancient" else id
	info.text="%02d / %02d    FLORESTA   ·   01.7A\n%s   ·   %s\nAltura  %.2f m    Ø tronco  %.2f m\nProjeção XZ  %.2f × %.2f m\nRaízes adicionais  %.2f × %.2f m\nLOD %d    %s tris\n%d volumes físicos    Referência 1,80 m\nOrigem  %s\n\n← →  modelo    ↑ ↓  LOD    C  colisões\nEspaço  foco    Arraste  órbita\nRoda  zoom    H  painel    Esc  sair"%[index+1,bank.approved.size(),label,record["tag"],row[6],row[7],(box[1][0]-box[0][0])*row[5],(box[1][2]-box[0][2])*row[5],ext[0],ext[2],lod,str(counts),shapes.size(),sources[record["origin"]]]
	aim()
