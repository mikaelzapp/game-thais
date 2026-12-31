@tool
extends Node3D
## Per-cell immutable instance buffers with four nested subsets and independently animated blades.
const SHADER=preload("res://resources/nomade/reborn/blades.gdshader")
const ROOT="res://assets/nomade/reborn/"
const RANGES=[13.0,29.0,61.0,118.0]
const FRACTION=[1.0,.54,.245,.095]
const NUM_BLADES=[48,23,12,8]
const SECTIONS=[3,2,1,1]
var grass_mat:ShaderMaterial
var meshes:Array[ArrayMesh]=[]
var costs:Array[int]=[]
var blocks:PackedByteArray
var cells:Array
var active:Dictionary={}
var jobs:Array[Array]=[]
var brush_list:Array=[]
var last_key:String=""
var density_scale:=1.
var previous_density:=1.
var total:int=0
var triangles:int=0

func build_grass(lod:int) -> ArrayMesh:
	var rng:=RandomNumberGenerator.new()
	rng.seed=120010+lod
	var points:=PackedVector3Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	var uv:=PackedVector2Array()
	var roots:=PackedVector2Array()
	var normals:=PackedVector3Array()
	var n:int=NUM_BLADES[lod]
	var segments:int=SECTIONS[lod]
	for i in range(n):
		var ear:bool=i==0 and lod<2
		var tall:bool=i%5<3
		var angle:float=rng.randf_range(0,TAU)
		var lean:=Vector2.from_angle(angle)
		var side:=Vector2.from_angle(angle+1.57+rng.randf_range(-.68,.68))
		var r:float=rng.randf()
		var radius:float=sqrt(rng.randf())*float([.28,.36,.52,.76][lod])
		var root:=Vector2.from_angle(rng.randf_range(0,TAU))*radius
		var width:float=rng.randf_range(.006,.015)*float([1.0,1.57,2.94,4.3][lod])
		var curl:float=rng.randf_range(.055,.51)*(1.0 if tall else .40)
		var bias:float=rng.randf_range(-.16,.16)
		var steps:int=5 if ear else segments
		if ear:
			r=1.
			curl*=.48
		for j in range(steps+1):
			var t:float=float([0.,.45,.79,.825,.92,1.][j]) if ear else float(j)/segments
			var center:Vector2=root+lean*curl*(.28*t+.72*t*t)+side*bias*t*t
			var half_width:float=width*(1.-t*t*.69)
			if ear:half_width=float([.004,.003,.002,.012,.009,0.][j])
			var offset:int=points.size()
			for s in ([0.] if j==steps else [-1.,1.]):
				var p:Vector2=center+side*half_width*float(s)
				points.append(Vector3(p.x,t,p.y))
				uv.append(Vector2(float(s),t))
				roots.append(root)
				colors.append(Color(t,r,1. if tall else 0.,0. if ear else 1.))
				normals.append(Vector3.UP)
			if j>0:
				indices.append_array(PackedInt32Array([offset-2,offset,offset-1]))
				if j!=steps:indices.append_array(PackedInt32Array([offset-1,offset,offset+1]))
	var arrays:Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=roots
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,grass_mat)
	return mesh

func setup(info:Dictionary,zones:Texture2D) -> bool:
	blocks=FileAccess.get_file_as_bytes(ROOT+"meadow.bin")
	cells=info["cells"]
	var end:int=0
	var count:int=0
	for row:Array in cells:
		if row.size()!=6 or int(row[3])!=end or row[4]<=0 or row[5]<=0 or row[5]>3000:
			return false
		end+=int(row[4])
		count+=int(row[5])
	if end!=blocks.size() or count!=int(info["tufts"]):return false
	grass_mat=ShaderMaterial.new()
	grass_mat.shader=SHADER
	grass_mat.set_shader_parameter("zones",zones)
	grass_mat.set_shader_parameter("blade_atlas",load("res://assets/nomade/processed/models/grass_medium_02/grass_medium_02_color.png"))
	for l in range(4):
		var mesh:=build_grass(l)
		if mesh.get_surface_count()!=1 or mesh.surface_get_array_index_len(0)<3:return false
		meshes.append(mesh)
		costs.append(mesh.surface_get_array_index_len(0)/3)
	return true

func refresh(eye:Vector3,quality:int,short_on:bool,tall_on:bool,painting:Array) -> void:
	var focus:Vector3=eye.snapped(Vector3.ONE*3.)
	var key:=str(visible,focus,quality,short_on,tall_on,density_scale,hash(painting))
	if key==last_key:return
	last_key=key
	var reach:float=[.74,1.,1.14,1.27][quality]
	grass_mat.set_shader_parameter("reach",RANGES[3]*reach)
	grass_mat.set_shader_parameter("short_grass",1. if short_on else 0.)
	grass_mat.set_shader_parameter("long_grass",1. if tall_on else 0.)
	var dirty:bool=hash(brush_list)!=hash(painting) or previous_density!=density_scale
	previous_density=density_scale
	brush_list=painting.duplicate(true)
	jobs.clear()
	var wanted:Dictionary={}
	if visible and (short_on or tall_on):
		for i in range(cells.size()):
			var row:Array=cells[i]
			var d:float=focus.distance_to(Vector3(row[0],row[1],row[2]))/reach
			if d>RANGES[3]+8.:continue
			var lod:int=0 if d<RANGES[0] else (1 if d<RANGES[1] else (2 if d<RANGES[2] else 3))
			wanted[i]=true
			if dirty or not active.has(i) or int(active[i][1])!=lod or active[i][2]!=density_scale:
				jobs.append([i,lod,d])
	for i in active.keys():
		if not wanted.has(i):remove_cell(i)
	jobs.sort_custom(func(a:Array,b:Array)->bool:return a[2]>b[2])

func remove_cell(i:int) -> void:
	var record:Array=active[i]
	var node:MultiMeshInstance3D=record[0]
	var count:int=node.multimesh.instance_count
	total-=count
	triangles-=count*costs[record[1]]
	node.hide()
	node.queue_free()
	active.erase(i)

func process_cells() -> void:
	var start:=Time.get_ticks_usec()
	while not jobs.is_empty() and Time.get_ticks_usec()-start<2100:
		var next:Array=jobs.pop_back()
		var i:int=next[0]
		var lod:int=next[1]
		var row:Array=cells[i]
		var amount:int=int(row[5])
		var begin:int=int(row[3])
		var raw:PackedByteArray=blocks.slice(begin,begin+int(row[4])).decompress(amount*64,FileAccess.COMPRESSION_DEFLATE)
		if raw.size()!=amount*64:
			push_error("Invalid meadow block %d"%i)
			return
		var count:int=maxi(1,roundi(amount*float(FRACTION[lod])*density_scale))
		var buffer:PackedFloat32Array=raw.slice(0,count*64).to_float32_array()
		for b:Dictionary in brush_list:
			if b.get("island")!="nomade" or b.get("mode")!="erase":continue
			var center:=Vector2(b["x"],b["z"])
			var radius:float=b["radius"]
			if center.distance_to(Vector2(row[0],row[2]))>radius+9.:continue
			for k in range(count):
				var offset:int=k*16
				if center.distance_squared_to(Vector2(buffer[offset+3],buffer[offset+11]))<radius*radius:
					buffer[offset+7]-=30.
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=meshes[lod]
		mm.instance_count=count
		mm.buffer=buffer
		if active.has(i):remove_cell(i)
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.extra_cull_margin=2.
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		active[i]=[node,lod,density_scale]
		total+=count
		triangles+=count*costs[lod]
