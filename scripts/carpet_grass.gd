extends RefCounted
## Short, individually distributed blades, independent from taller tufts.
## Reuse the validated dry triangle index; never sample a bounding box as if it were land.
const Island = preload("res://scripts/island.gd")
const MicroGrass = preload("res://scripts/micrograss.gd")
const SHADER = preload("res://resources/carpet_grass.gdshader")
const CFG: String = "res://resources/carpet_grass.json"
const SAVE: String = "user://carpetgrass_brushes.json"
var settings: Dictionary = {}
var micro: MicroGrass
var models: Array[ArrayMesh] = []
var materials: Dictionary = {}
var brushes: Array = []
var user_brushes: Array = []
var active: Dictionary = {}
var desired: Dictionary = {}
var jobs: Array[Dictionary] = []
var work: Dictionary = {}
var enabled: bool = true
var ok: bool = false
var count: int = 0
var triangles: int = 0
var cell_count: int = 0
var snapshot_key: String = ""
var seed_value: int = 0
var cell_size: float = 4.0
var grids: Array = [120,60,30]
var distances: Array = [8,16,28]
var refresh_signature: String = ""
var force_refresh: bool = true
var last_player: Vector3 = Vector3(INF,INF,INF)

func setup(index: MicroGrass) -> bool:
	micro=index
	if not micro.ok:
		return false
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not raw is Dictionary or str(raw.get("version",""))!="carpet_v1":
		push_warning("Grama-tapete: configuracao invalida")
		return false
	settings=raw
	enabled=bool(settings.get("enabled",true))
	cell_size=clampf(float(settings.get("cell_size",4)),2.0,6.0)
	var g: Array=settings.get("grids",[120,60,30])
	var ds: Array=settings.get("distances",[8,16,28])
	if g.size()!=3 or ds.size()!=3:
		return false
	for i in range(3):
		grids[i]=clampi(int(g[i]),8,128)
		distances[i]=clampf(float(ds[i]),3.0,48.0)
	if int(grids[0])%int(grids[1])!=0 or int(grids[0])%int(grids[2])!=0 or int(grids[0])<int(grids[1]) or int(grids[1])<int(grids[2]) or float(distances[0])>=float(distances[1]) or float(distances[1])>=float(distances[2]):
		push_warning("Grama-tapete: grids/distancias invalidos")
		return false
	snapshot_key=micro.snapshot_key
	seed_value=micro.world_seed
	# Copy the six authored scenic presets, not the mutable old brush file.
	var authored: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://resources/micrograss_brushes.json"))
	if authored is Dictionary and authored.get("brushes",[]) is Array:
		brushes=authored["brushes"].duplicate(true)
	if FileAccess.file_exists(SAVE):
		var saved: Variant=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if saved is Dictionary and str(saved.get("snapshot_key",""))==snapshot_key and saved.get("brushes",[]) is Array:
			user_brushes=saved["brushes"].duplicate(true)
			brushes.append_array(user_brushes)
	for l in range(3):
		models.append(blade(l))
	ok=true
	return true

static func blade(level: int) -> ArrayMesh:
	# Single blade at origin. No clump or tall stems. Height 4 cm before instance scale.
	var vs: PackedVector3Array=PackedVector3Array()
	var ns: PackedVector3Array=PackedVector3Array()
	var a: Vector3=Vector3(-.009,0,0)
	var b: Vector3=Vector3(.009,0,0)
	var c: Vector3=Vector3(-.0065,.022,.002)
	var d: Vector3=Vector3(.0065,.022,.002)
	var tip: Vector3=Vector3(.001,.04,.005)
	if level==0:
		vs=PackedVector3Array([a,c,b,b,c,d,c,tip,d])
	elif level==1:
		vs=PackedVector3Array([a,tip,b])
	else:
		vs=PackedVector3Array([a,tip,b])
	for i in range(vs.size()):
		ns.append(Vector3.UP)
	var arr: Array=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=vs
	arr[Mesh.ARRAY_NORMAL]=ns
	var mesh: ArrayMesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return mesh

func profile(island: Island) -> Dictionary:
	var profiles: Dictionary=settings.get("islands",{})
	return profiles.get(str(island.data["id"]),{})

func cost(level: int) -> int:
	return int(models[level].surface_get_array_len(0)/3.0)

func official_mesh(island: Island,level: int) -> ArrayMesh:
	if island.nomade_assets!=null and island.nomade_assets.uses("grass") and island.nomade_assets.official.ready:
		return island.nomade_assets.official.get_mesh("grass_bermuda_01",level)
	return null

func grid_for(island: Island,level: int) -> int:
	return int([20,10,5][level]) if official_mesh(island,level)!=null else int(grids[level])

func cost_for(island: Island,level: int) -> int:
	var mesh: ArrayMesh=official_mesh(island,level)
	return island.nomade_assets.official.mesh_triangles(mesh) if mesh!=null else cost(level)

func material(island: Island) -> ShaderMaterial:
	if island.nomade_assets!=null and island.nomade_assets.uses("grass"):
		return island.nomade_assets.carpet_mat
	var key: String=str(island.data["id"])
	if not materials.has(key):
		var mat: ShaderMaterial=ShaderMaterial.new()
		mat.shader=SHADER
		mat.set_shader_parameter("palette",Color(str(profile(island).get("color","#9ab577"))))
		materials[key]=mat
	return materials[key]

func remove_cell(key: String) -> void:
	if not active.has(key):
		return
	var node: MultiMeshInstance3D=active[key]["node"] as MultiMeshInstance3D
	if is_instance_valid(node):
		node.hide()
		if node.get_parent()!=null:
			node.get_parent().remove_child(node)
		node.queue_free()
	active.erase(key)

func clear() -> void:
	for key: String in active.keys():
		remove_cell(key)
	jobs.clear()
	work.clear()
	desired.clear()
	count=0
	triangles=0
	cell_count=0
	force_refresh=true

func recount() -> void:
	count=0
	triangles=0
	cell_count=0
	for key: String in active.keys():
		var r: Dictionary=active[key]
		var node: MultiMeshInstance3D=r["node"] as MultiMeshInstance3D
		var tile: Dictionary=r["tile"]
		if not is_instance_valid(node) or not is_instance_valid(tile["node"]) or node.get_parent()!=tile["node"] or int(tile["level"])!=0:
			remove_cell(key)
			force_refresh=true
			continue
		count+=int(r["count"])
		triangles+=int(r["count"])*int(r.get("tri_cost",cost(int(r["level"]))))
		cell_count+=1

func local_brushes(iid: String, box: AABB) -> Array:
	var out: Array=[]
	for b: Variant in brushes:
		if not b is Dictionary or str(b.get("island",""))!=iid:
			continue
		var p: Vector2=Vector2(float(b.get("x",0)),float(b.get("z",0)))
		var q: Vector2=Vector2(clampf(p.x,box.position.x,box.end.x),clampf(p.y,box.position.z,box.end.z))
		if p.distance_to(q)<=clampf(float(b.get("radius",8)),1.0,40.0):
			out.append(b)
	return out

static func brush_at(p: Vector2, list: Array) -> float:
	var factor: float=1.0
	for b: Dictionary in list:
		var d: float=p.distance_to(Vector2(float(b["x"]),float(b["z"])))
		var radius: float=clampf(float(b.get("radius",8)),1.0,40.0)
		if d<radius:
			if str(b.get("mode","add"))=="erase":
				factor=0.0
			else:
				factor=maxf(factor,lerpf(1.0,1.8,1.0-smoothstep(radius*.70,radius,d)))
	return factor

func paint(island: Island, point: Vector3, erase: bool, normal: Vector3 = Vector3.UP) -> bool:
	if not ok or float(profile(island).get("coverage",0))<=0:
		return false
	var p: Vector3=island.to_local(point)
	var prof: Dictionary=profile(island)
	if normal.y<cos(deg_to_rad(float(prof.get("max_slope",32)))) or (not island.sky and p.y<island.sea+float(prof.get("beach_height",0))*.65):
		return false
	if not micro.allowed_root(island,p) or not micro.eligible_point(island,p):
		return false
	if user_brushes.size()>=clampi(int(settings.get("max_brushes",256)),1,512):
		return false
	var b: Dictionary={"island":str(island.data["id"]),"x":p.x,"z":p.z,"radius":clampf(float(settings.get("brush_radius",8)),1.0,40.0),"mode":"erase" if erase else "add"}
	var updated: Array=user_brushes.duplicate()
	updated.append(b)
	var file: FileAccess=FileAccess.open(SAVE,FileAccess.WRITE)
	if file==null:
		return false
	file.store_string(JSON.stringify({"snapshot_key":snapshot_key,"brushes":updated},"\t"))
	file.close()
	user_brushes=updated
	brushes.append(b)
	# Invalidate only affected cells. Do not touch old micrograss painting.
	for key: String in active.keys():
		var rec: Dictionary=active[key]
		if str(rec["island"])==str(island.data["id"]):
			var a: AABB=rec["box"]
			var q: Vector2=Vector2(clampf(p.x,a.position.x,a.end.x),clampf(p.z,a.position.z,a.end.z))
			if q.distance_to(Vector2(p.x,p.z))<=float(b["radius"]):
				remove_cell(key)
	work.clear()
	jobs.clear()
	force_refresh=true
	return true

# Triangle record has cached 2D inverse and support frame. LOD0 index is the same as collision.
static func triangle(a: Vector3,b: Vector3,c: Vector3) -> Dictionary:
	var ab: Vector3=b-a
	var ac: Vector3=c-a
	var det: float=ab.x*ac.z-ab.z*ac.x
	if absf(det)<.000001:
		return {}
	var up: Vector3=ac.cross(ab).normalized()
	if up.y<0.0:
		up=-up
	var right: Vector3=(Vector3.RIGHT-up*up.dot(Vector3.RIGHT)).normalized()
	return {"a":a,"ab":ab,"ac":ac,"inv":1.0/det,"up":up,"basis":Basis(right,up,right.cross(up))}

static func support(t: Dictionary,x: float,z: float) -> Vector3:
	var a: Vector3=t["a"]
	var ab: Vector3=t["ab"]
	var ac: Vector3=t["ac"]
	var dx: float=x-a.x
	var dz: float=z-a.z
	var inv: float=t["inv"]
	var u: float=(dx*ac.z-dz*ac.x)*inv
	var v: float=(ab.x*dz-ab.z*dx)*inv
	if u<0.0 or v<0.0 or u+v>1.0:
		return Vector3(INF,INF,INF)
	return Vector3(x,a.y+u*ab.y+v*ac.y,z)

func cell_key(island: Island,tile: Dictionary,ix: int,iz: int) -> String:
	return "%s/%d/%d/%d/%d" % [island.data["id"],tile["x"],tile["z"],ix,iz]

func eligible_triangles(island: Island,tile: Dictionary,entry: Array,src: Dictionary,near: Vector3,far: float,out: Dictionary) -> void:
	var tris: PackedInt32Array=src["triangles"]
	var layout=island.layouts[0]
	var x0: int=int(tile["x"])*island.n
	var z0: int=int(tile["z"])*island.n
	var p: Dictionary=profile(island)
	var min_y: float=island.sea+float(p.get("beach_height",0))*.65 if not island.sky else -INF
	var min_normal: float=cos(deg_to_rad(float(p.get("max_slope",32))))
	for j in range(int(entry[1]),int(entry[1])+int(entry[2])):
		var tri: int=tris[j]
		var ia: Vector2i=layout.samples[layout.indices[tri*3]]
		var ib: Vector2i=layout.samples[layout.indices[tri*3+1]]
		var ic: Vector2i=layout.samples[layout.indices[tri*3+2]]
		var a: Vector3=island.point(island.top,x0+ia.x,z0+ia.y)
		var b: Vector3=island.point(island.top,x0+ib.x,z0+ib.y)
		var c: Vector3=island.point(island.top,x0+ic.x,z0+ic.y)
		if minf(a.y,minf(b.y,c.y))<min_y:
			continue
		var record: Dictionary=triangle(a,b,c)
		if record.is_empty() or float(record["up"].y)<min_normal:
			continue
		var lo: Vector3=a.min(b).min(c)
		var hi: Vector3=a.max(b).max(c)
		if island.distance_to_box(near,AABB(lo,hi-lo))>far+cell_size:
			continue
		var x_start: int=maxi(floori(lo.x/cell_size),floori((near.x-far-cell_size)/cell_size))
		var z_start: int=maxi(floori(lo.z/cell_size),floori((near.z-far-cell_size)/cell_size))
		var x_end: int=mini(floori(hi.x/cell_size),floori((near.x+far+cell_size)/cell_size))
		var z_end: int=mini(floori(hi.z/cell_size),floori((near.z+far+cell_size)/cell_size))
		for iz in range(z_start,z_end+1):
			for ix in range(x_start,x_end+1):
				var center: Vector3=Vector3((float(ix)+.5)*cell_size,clampf(near.y,lo.y,hi.y),(float(iz)+.5)*cell_size)
				var distance: float=center.distance_to(near)
				if distance>far*1.12:
					continue
				var key: String=cell_key(island,tile,ix,iz)
				if not out.has(key):
					out[key]={"key":key,"island":island,"tile":tile,"ix":ix,"iz":iz,"tris":[],"distance":distance,"min_y":lo.y,"max_y":hi.y}
				var cell: Dictionary=out[key]
				cell["tris"].append(record)
				cell["distance"]=minf(float(cell["distance"]),distance)
				cell["min_y"]=minf(float(cell["min_y"]),lo.y)
				cell["max_y"]=maxf(float(cell["max_y"]),hi.y)

func refresh(islands: Array[Island],player: Vector3,quality: int,vegetation_on: bool) -> void:
	if not ok or not enabled or not vegetation_on:
		if not active.is_empty() or not work.is_empty() or not jobs.is_empty():
			clear()
		return
	recount()
	var mul: float=[.72,1.0,1.15,1.28,.72][clampi(quality,0,4)]
	var far: float=float(distances[2])*mul
	var eligible: Array[Dictionary]=[]
	var sig: String=str(quality)
	for island: Island in islands:
		if not island.region_active or island.proxy.visible or float(profile(island).get("coverage",0))<=0:
			continue
		var local: Vector3=island.to_local(player)
		if island.distance_to_box(local,island.bounds)>far+25:
			continue
		for tile: Dictionary in island.tiles:
			if int(tile["level"])==0 and is_instance_valid(tile["node"]) and island.distance_to_box(local,tile["bounds"])<far+cell_size*2:
				eligible.append({"island":island,"tile":tile,"local":local})
				sig+="/%s:%d" % [island.data["id"],tile["node"].get_instance_id()]
	if not force_refresh and sig==refresh_signature and last_player.distance_to(player)<1.5:
		return
	force_refresh=false
	refresh_signature=sig
	last_player=player
	var candidates: Dictionary={}
	for item: Dictionary in eligible:
		var island: Island=item["island"]
		var tile: Dictionary=item["tile"]
		var local: Vector3=item["local"]
		var src: Dictionary=micro.source(island)
		if src.is_empty():
			continue
		var idx: Dictionary=src["index"]
		for e: Array in idx.get("%d_%d" % [tile["x"],tile["z"]],[]):
			var lo: Vector3=Vector3(float(e[3]),float(e[4]),float(e[5]))
			var hi: Vector3=Vector3(float(e[6]),float(e[7]),float(e[8]))
			if island.distance_to_box(local,AABB(lo,hi-lo))<=far+cell_size:
				eligible_triangles(island,tile,e,src,local,far,candidates)
	var ordered: Array=candidates.values()
	ordered.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a["distance"])<float(b["distance"]) or (float(a["distance"])==float(b["distance"]) and str(a["key"])<str(b["key"])))
	var selected: Dictionary={}
	var planned: int=0
	var planned_tri: int=0
	var max_instances: int=clampi(int(float(settings.get("max_instances",320000))*mul),5000,360000)
	var max_triangles: int=clampi(int(float(settings.get("max_triangles",900000))*mul),20000,1000000)
	var max_cells: int=clampi(int(float(settings.get("max_cells",175))*mul),10,260)
	for item: Dictionary in ordered:
		if selected.size()>=max_cells:
			break
		var key: String=item["key"]
		var prev: int=int(active[key]["level"]) if active.has(key) else (int(desired[key]["level"]) if desired.has(key) else -1)
		var d: float=item["distance"]
		var level: int=0 if d<float(distances[0])*mul*(1.14 if prev==0 else 1.0) else (1 if d<float(distances[1])*mul*(1.14 if prev==1 else 1.0) else 2)
		while level<3:
			var grid: int=grid_for(item["island"],level)
			var trial_estimate: int=grid*grid
			if planned+trial_estimate<=max_instances and planned_tri+trial_estimate*cost_for(item["island"],level)<=max_triangles:
				break
			level+=1
		if level>=3:
			continue
		var grid: int=grid_for(item["island"],level)
		var estimate: int=grid*grid
		planned+=estimate
		planned_tri+=estimate*cost_for(item["island"],level)
		item["level"]=level
		var box: AABB=AABB(Vector3(float(item["ix"])*cell_size,float(item["min_y"]),float(item["iz"])*cell_size),Vector3(cell_size,float(item["max_y"])-float(item["min_y"]),cell_size))
		item["box"]=box
		selected[key]=item
	for key: String in active.keys():
		if not selected.has(key) or int(active[key]["level"])!=int(selected[key]["level"]) or active[key]["tile"]["node"]!=selected[key]["tile"]["node"]:
			remove_cell(key)
	if not work.is_empty():
		var key: String=work["item"]["key"]
		if not selected.has(key) or int(selected[key]["level"])!=int(work["item"]["level"]) or work["item"]["tile"]["node"]!=selected[key]["tile"]["node"]:
			work.clear()
	desired=selected
	jobs.clear()
	for item: Dictionary in ordered:
		var key: String=item["key"]
		if selected.has(key) and not active.has(key) and (work.is_empty() or str(work["item"]["key"])!=key):
			jobs.append(selected[key])
	jobs.reverse()
	recount()

# Stable lattice: lower LODs use a subset of the same high resolution root coordinates.
static func hash32(value: int) -> int:
	var x: int=value & 0xffffffff
	x=((x^(x>>16))*0x45d9f3b)&0xffffffff
	x=((x^(x>>16))*0x45d9f3b)&0xffffffff
	return (x^(x>>16))&0xffffffff

func begin(item: Dictionary) -> Dictionary:
	var island: Island=item["island"]
	var box: AABB=item["box"]
	var reserves: Array[Vector4]=[]
	for m: Vector4 in island.reserved:
		var q: Vector2=Vector2(clampf(m.x,box.position.x,box.end.x),clampf(m.z,box.position.z,box.end.z))
		if q.distance_to(Vector2(m.x,m.z))<=m.w+.55:
			reserves.append(m)
	var grid: int=grid_for(island,int(item["level"]))
	var storage: PackedFloat32Array=PackedFloat32Array()
	storage.resize(grid*grid*16)
	var p: Dictionary=profile(island)
	return {"item":item,"official":official_mesh(island,int(item["level"]))!=null,"at":0,"count":0,"buffer":storage,"grid":grid,"reserves":reserves,"brushes":local_brushes(str(island.data["id"]),box),"coverage":float(p.get("coverage",0)),"humidity":float(p.get("humidity",.5)),"seed":seed_value+int(island.data["seed"])*104729}

func append_sample(job: Dictionary,at: int,buf: PackedFloat32Array,amount: int) -> int:
	var item: Dictionary=job["item"]
	var grid: int=job["grid"]
	var step: int=int(float(grids[0])/float(grid))
	var ix: int=int(item["ix"])*int(grids[0])+(at%grid)*step
	var iz: int=int(item["iz"])*int(grids[0])+floori(float(at)/float(grid))*step
	var h: int=hash32(ix*73856093^iz*19349663^int(job["seed"]))
	var h2: int=hash32(h^0x1729abcd)
	var h3: int=hash32(h2^0x3a17b52d)
	var spacing: float=cell_size/float(grids[0])
	var use_official: bool=job["official"]
	var jitter: float=float(grids[0])/20.0 if use_official else 1.0
	var x: float=(float(ix)+(.15+float(h&65535)/65535.0*.70)*jitter)*spacing
	var z: float=(float(iz)+(.15+float((h>>16)&65535)/65535.0*.70)*jitter)*spacing
	var point2: Vector2=Vector2(x,z)
	var paint_factor: float=brush_at(point2,job["brushes"])
	if paint_factor<=0.0:
		return amount
	var macro: float=.96+.04*sin(x*.17+sin(z*.10)*1.8)
	var opening: float=1.0-.16*smoothstep(.35,.92,sin(x*1.37+sin(z*.91))*sin(z*1.09))
	var probability: float=clampf(float(job["coverage"])*(.84+.14*float(job["humidity"]))*macro*opening*paint_factor,0.0,1.0)
	if float(h2&65535)/65535.0>=probability:
		return amount
	for m: Vector4 in job["reserves"]:
		if point2.distance_squared_to(Vector2(m.x,m.z))<(m.w+.55)*(m.w+.55):
			return amount
	for tr: Dictionary in item["tris"]:
		var root: Vector3=support(tr,x,z)
		if not root.is_finite():
			continue
		var island: Island=item["island"]
		if island.nomade_assets!=null and island.nomade_assets.uses("grass"):
			var ec: Color=island.nomade_assets.eco_at(root)
			if ec.a>.45 or (ec.r>.42 and float(h3&65535)/65535.0<ec.r*(.33 if use_official else .64)):
				return amount
		var level: int=int(item["level"])
		var width: float=[1.0,1.45,1.95][level]*(.78+.40*float((h3>>16)&65535)/65535.0)
		var height: float=.45+.675*float((h2>>16)&65535)/65535.0
		if use_official:
			width=(1.28+.48*float((h3>>16)&65535)/65535.0)*[1.0,1.35,1.65][level]
			height=.5+1.5*sqrt(float((h2>>16)&65535)/65535.0)
		var orient: Basis=tr["basis"]
		var angle: float=float(h3&65535)/65535.0*TAU
		var basis: Basis=(orient*Basis(Vector3.UP,angle)).scaled_local(Vector3(width,height,width))
		var up: Vector3=tr["up"]
		root-=up*.002
		var offset: int=amount*16
		# RenderingServer MultiMesh buffer: row-major 3x4 transform, four custom floats.
		buf[offset]=basis.x.x;buf[offset+1]=basis.y.x;buf[offset+2]=basis.z.x;buf[offset+3]=root.x
		buf[offset+4]=basis.x.y;buf[offset+5]=basis.y.y;buf[offset+6]=basis.z.y;buf[offset+7]=root.y
		buf[offset+8]=basis.x.z;buf[offset+9]=basis.y.z;buf[offset+10]=basis.z.z;buf[offset+11]=root.z
		buf[offset+12]=float(h&65535)/65535.0;buf[offset+13]=float((h3>>16)&65535)/65535.0;buf[offset+14]=0.0;buf[offset+15]=1.0
		return amount+1
	return amount

func step_work(job: Dictionary,limit: int,deadline: int) -> bool:
	var grid: int=job["grid"]
	var at: int=job["at"]
	var amount: int=job["count"]
	var buffer: PackedFloat32Array=job["buffer"]
	var stop_at: int=mini(grid*grid,at+limit)
	while at<stop_at:
		amount=append_sample(job,at,buffer,amount)
		at+=1
		if at%32==0 and Time.get_ticks_usec()>=deadline:
			break
	job["at"]=at
	job["count"]=amount
	job["buffer"]=buffer
	return at>=grid*grid

func finish(job: Dictionary) -> void:
	var item: Dictionary=job["item"]
	var key: String=item["key"]
	var tile: Dictionary=item["tile"]
	var island: Island=item["island"]
	var parent: MeshInstance3D=tile["node"] as MeshInstance3D
	if not is_instance_valid(parent) or int(tile["level"])!=0 or island.proxy.visible or not desired.has(key) or int(desired[key]["level"])!=int(item["level"]):
		return
	var amount: int=job["count"]
	var level: int=item["level"]
	var node: MultiMeshInstance3D=MultiMeshInstance3D.new()
	node.name="Tapete_%d_%d" % [item["ix"],item["iz"]]
	var mm: MultiMesh=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	var real_mesh: ArrayMesh=official_mesh(island,level)
	mm.mesh=real_mesh if real_mesh!=null else models[level]
	var bounds: AABB=item["box"]
	mm.custom_aabb=bounds.grow(.15)
	mm.instance_count=amount
	if amount>0:
		var buffer: PackedFloat32Array=job["buffer"]
		buffer.resize(amount*16)
		mm.buffer=buffer
	node.multimesh=mm
	node.material_override=null if real_mesh!=null else material(island)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin=.15
	parent.add_child(node)
	active[key]={"node":node,"tile":tile,"island":str(island.data["id"]),"box":item["box"],"level":level,"count":amount,"tri_cost":cost_for(island,level)}
	count+=amount
	triangles+=amount*cost_for(island,level)
	cell_count+=1

func process_jobs(started: int) -> void:
	if not ok or not enabled or Time.get_ticks_usec()-started>7000:
		return
	if work.is_empty():
		if jobs.is_empty():
			return
		work=begin(jobs.pop_back())
	var deadline: int=mini(started+9000,Time.get_ticks_usec()+clampi(int(settings.get("time_budget_usec",2600)),500,4500))
	if step_work(work,clampi(int(settings.get("samples_per_frame",3500)),128,5000),deadline):
		finish(work)
		work.clear()
