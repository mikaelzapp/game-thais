@tool
extends RefCounted
## Entirely local visual bank. Never mutates shared resources.
const TERRAIN = preload("res://resources/nomade/terrain.gdshader")
const PLANT = preload("res://resources/nomade/plant.gdshader")
const CARPET = preload("res://resources/nomade/carpet.gdshader")
const ROOT = "res://assets/nomade/"
const OfficialAssets = preload("res://scripts/nomade/official_assets.gd")
var official: OfficialAssets = OfficialAssets.new()
var ok: bool = false
var meshes: Dictionary = {}
var counts: Dictionary = {}
var cfg: Dictionary = {}
var vegetation_cfg: Dictionary = {}
var materials: Dictionary = {}
var terrain_mat: ShaderMaterial
var carpet_mat: ShaderMaterial
var ecology_image: Image
var quality: int = 1
var mode: int = 0
var foliage: bool = true
var baseline: bool = false
var reborn_active: bool = false
# Optional local PBR bundle. A failed or disabled bundle never replaces the 01.6 originals.
var ambientcg_active: bool = false
var ambientcg_layers: Dictionary = {}
var ambientcg_size: int = 1024
const ACG_ROOT = "assets/nomade/ambientcg/"
const ACG_SLOTS = ["dry","wet","forest","grass","moss","roots","pebbles","litter","sand_dry","sand_wet","rock","moss_rock","mud","bark"]
const MODES = ["Completo","Somente solo","Somente grama","Somente arvores","Somente detalhes"]
func read_ambientcg_profile() -> void:
	ambientcg_active=false
	ambientcg_layers.clear()
	var path: String="res://"+ACG_ROOT+"active.json"
	if not FileAccess.file_exists(path):
		return
	var doc: Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not doc is Dictionary or int(doc.get("schema",0))!=1 or str(doc.get("island",""))!="nomade" or not bool(doc.get("enabled",false)):
		return
	var size: int=int(doc.get("runtime_size",0))
	var layers: Variant=doc.get("layers",{})
	if size not in [1024,2048] or not layers is Dictionary:
		return
	var partial: bool=bool(doc.get("partial",false))
	if not partial or size!=1024:
		return
	var expected: Dictionary={"dry":"Ground078","forest":"Ground078","wet":"Ground110","pebbles":"Ground110","grass":"Grass004"}
	if layers.size()!=expected.size():
		return
	for slot: String in layers:
		if slot not in ACG_SLOTS:
			return
		var item: Variant=layers.get(slot,{})
		if not item is Dictionary or expected.get(slot)!=item.get("asset_id",""):
			return
		for suffix: String in ["ah","nra"]:
			var rel: String=str(item.get(suffix,""))
			var digest: String=str(item.get(suffix+"_sha256",""))
			if not rel.begins_with(ACG_ROOT+"library/"+str(expected[slot])+"/") or rel.contains("..") or rel.contains("\\") or not rel.ends_with("/"+suffix+".png") or digest.length()!=64:
				push_warning("Nomade ambientCG: manifesto inválido; usando base 01.6.")
				return
			if not FileAccess.file_exists("res://"+rel) or FileAccess.get_sha256("res://"+rel)!=digest:
				push_warning("Nomade ambientCG: mapa ausente ou alterado; usando base 01.6.")
				return
	ambientcg_layers=layers
	ambientcg_size=size
	ambientcg_active=true

func ambientcg_image(key: String) -> Image:
	for suffix: String in ["ah","nra"]:
		if key.ends_with("_"+suffix):
			var slot: String=key.trim_suffix("_"+suffix)
			if ambientcg_layers.has(slot):
				var im: Image=Image.new()
				var rel: String=str(ambientcg_layers[slot][suffix])
				if im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://"+rel))!=OK or im.is_empty() or im.get_width()!=ambientcg_size or im.get_height()!=ambientcg_size:
					return null
				im.convert(Image.FORMAT_RGBA8)
				im.generate_mipmaps()
				return im
	return null

func has_ambientcg_map(key: String) -> bool:
	return ambientcg_active and ((key.ends_with("_ah") and ambientcg_layers.has(key.trim_suffix("_ah"))) or (key.ends_with("_nra") and ambientcg_layers.has(key.trim_suffix("_nra"))))

func texture_at(key: String) -> Texture2D:
	if has_ambientcg_map(key):
		var im: Image=ambientcg_image(key)
		return ImageTexture.create_from_image(im) if im!=null else null
	return ResourceLoader.load(ROOT+"textures/"+key+".png") as Texture2D

func make_array(keys: Array,suffix: String) -> Texture2DArray:
	var images: Array[Image] = []
	for key: String in keys:
		var im: Image
		if has_ambientcg_map(key+suffix):
			im=ambientcg_image(key+suffix)
		else:
			var tex: Texture2D=texture_at(key+suffix)
			if tex==null:
				return null
			im=tex.get_image()
		if im==null or im.is_empty():
			return null
		if im.is_compressed() and im.decompress()!=OK:
			return null
		im.convert(Image.FORMAT_RGBA8)
		if not im.has_mipmaps():
			im.generate_mipmaps()
		images.append(im)
	var a: Texture2DArray=Texture2DArray.new()
	return a if a.create_from_images(images)==OK else null

func setup(sea: float) -> bool:
	var profile: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://resources/nomade/visual_profile.json"))
	if not profile is Dictionary or str(profile.get("island",""))!="nomade":
		return false
	for path: String in profile["source_sha256"]:
		if FileAccess.get_sha256("res://"+path)!=str(profile["source_sha256"][path]):
			push_warning("Nomade: base alterada; recursos 01.6 desativados por seguranca.")
			return false
	var manifest: Variant=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"manifest.json"))
	var settings: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://resources/nomade/quality_profiles.json"))
	if not manifest is Dictionary or not settings is Dictionary:
		return false
	cfg=settings
	var vegetation: Variant=JSON.parse_string(FileAccess.get_file_as_string("res://resources/nomade/vegetation_profile.json"))
	if not vegetation is Dictionary or str(vegetation.get("island",""))!="nomade":
		return false
	vegetation_cfg=vegetation
	counts=manifest["mesh_triangles"]
	read_ambientcg_profile()
	var ah: Texture2DArray=make_array(manifest["terrain_layers"],"_ah")
	var nr: Texture2DArray=make_array(manifest["terrain_layers"],"_nra")
	var bark: Texture2D=texture_at("bark_ah")
	var bark_nr: Texture2D=texture_at("bark_nra")
	var rock_color: Texture2D=texture_at("rock_ah")
	var rock_nr: Texture2D=texture_at("rock_nra")
	if ambientcg_active and (ah==null or nr==null or bark==null or bark_nr==null or rock_color==null or rock_nr==null):
		push_warning("Nomade ambientCG: falha na decodificação; restaurando todos os materiais 01.6.")
		ambientcg_active=false
		ambientcg_layers.clear()
		ah=make_array(manifest["terrain_layers"],"_ah")
		nr=make_array(manifest["terrain_layers"],"_nra")
		bark=texture_at("bark_ah")
		bark_nr=texture_at("bark_nra")
		rock_color=texture_at("rock_ah")
		rock_nr=texture_at("rock_nra")
	var eco: Texture2D=texture_at("ecology")
	if ah==null or nr==null or eco==null:
		return false
	ecology_image=eco.get_image()
	if ecology_image==null or ecology_image.is_empty():
		return false
	if ecology_image.is_compressed() and ecology_image.decompress()!=OK:
		return false
	terrain_mat=ShaderMaterial.new()
	terrain_mat.shader=TERRAIN
	terrain_mat.set_shader_parameter("albedo_height",ah)
	terrain_mat.set_shader_parameter("normal_rough_ao",nr)
	terrain_mat.set_shader_parameter("ecology",eco)
	terrain_mat.set_shader_parameter("tree_shade",make_tree_mask())
	terrain_mat.set_shader_parameter("sea_level",sea)
	if bark==null or bark_nr==null or rock_color==null or rock_nr==null:
		return false
	for kind: String in ["pine","oak","grass","detail","rock"]:
		var m: ShaderMaterial=ShaderMaterial.new()
		m.shader=PLANT
		var leaf: Texture2D=texture_at(("oak" if kind=="oak" else "pine")+"_foliage")
		if leaf==null:
			return false
		m.set_shader_parameter("foliage_tex",leaf)
		m.set_shader_parameter("bark_color",rock_color if kind=="rock" else bark)
		m.set_shader_parameter("bark_nra",rock_nr if kind=="rock" else bark_nr)
		m.set_shader_parameter("wind",0.0 if kind in ["detail","rock"] else 1.0)
		m.set_shader_parameter("ambientcg_pbr",ambientcg_active and ambientcg_layers.has("rock" if kind=="rock" else "bark"))
		materials[kind]=m
	for key: String in counts:
		var mesh: ArrayMesh=load_mesh(key)
		if mesh==null or mesh.get_surface_count()!=1:
			return false
		meshes[key]=mesh
	carpet_mat=ShaderMaterial.new()
	carpet_mat.shader=CARPET
	var palette: Color=Color("829653")
	if ambientcg_active:
		var grass_map: Image=ambientcg_image("grass_ah")
		if grass_map!=null:
			var sum: Vector3=Vector3.ZERO
			var samples: int=0
			for y in range(16):
				for x in range(16):
					var c: Color=grass_map.get_pixel(int((x+.5)*grass_map.get_width()/16.0),int((y+.5)*grass_map.get_height()/16.0))
					if c.g>c.r and c.g>c.b:
						sum+=Vector3(c.r,c.g,c.b)
						samples+=1
			if samples>0:
				var mean: Vector3=sum/float(samples)
				palette=palette.lerp(Color(mean.x,mean.y,mean.z),.65)
	carpet_mat.set_shader_parameter("palette",palette)
	if ambientcg_active:
		print("Nomade: ambientCG PBR ativo (",ambientcg_size," px)")
	if ambientcg_active and official.setup():
		print("Nomade: biblioteca oficial 01.6.1 pronta; Powered by Poly Haven")
	else:
		print("Nomade: modelos oficiais pendentes; visual 01.6 preservado.")
	ok=true
	return true

func make_tree_mask() -> Texture2D:
	# Use actual LOD0 anchors for the contact zone. The larger ecology map describes the biome.
	var base: String="res://generated/vegetation/v001/nomade/"
	var index: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(base+"index.json"))["index"]
	var records: PackedFloat32Array=FileAccess.get_file_as_bytes(base+"instances.bin").to_float32_array()
	var im: Image=Image.create(600,500,false,Image.FORMAT_R8)
	for key: String in index:
		if not key.ends_with("_0_coarse"):
			continue
		for species: String in ["pine","oak"]:
			if not index[key].has(species):
				continue
			var span: Array=index[key][species]
			for i in range(int(span[0]),int(span[0])+int(span[1])):
				var p: Vector2=Vector2(records[i*7]+299.5,records[i*7+2]+249.5)
				var radius: float=3.8*records[i*7+4]
				for y in range(maxi(0,floori(p.y-radius)),mini(500,ceili(p.y+radius)+1)):
					for x in range(maxi(0,floori(p.x-radius)),mini(600,ceili(p.x+radius)+1)):
						var value: float=1.0-smoothstep(0.0,radius,Vector2(x,y).distance_to(p))
						if value>im.get_pixel(x,y).r:
							im.set_pixel(x,y,Color(value,0,0))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func load_mesh(key: String) -> ArrayMesh:
	var a: PackedFloat32Array=FileAccess.get_file_as_bytes(ROOT+"models/"+key+".bin").to_float32_array()
	if a.size()!=int(counts[key])*36 or a.is_empty():
		return null
	var v: PackedVector3Array=PackedVector3Array()
	var n: PackedVector3Array=PackedVector3Array()
	var uv: PackedVector2Array=PackedVector2Array()
	var uv2: PackedVector2Array=PackedVector2Array()
	var c: PackedColorArray=PackedColorArray()
	for i in range(0,a.size(),12):
		v.append(Vector3(a[i],a[i+1],a[i+2]))
		n.append(Vector3(a[i+3],a[i+4],a[i+5]).normalized())
		uv.append(Vector2(a[i+6],a[i+7]))
		uv2.append(Vector2(a[i+11],0))
		c.append(Color(a[i+8],a[i+9],a[i+10]).srgb_to_linear())
	var ar: Array=[]
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX]=v
	ar[Mesh.ARRAY_NORMAL]=n
	ar[Mesh.ARRAY_TEX_UV]=uv
	ar[Mesh.ARRAY_TEX_UV2]=uv2
	ar[Mesh.ARRAY_COLOR]=c
	var mesh: ArrayMesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
	if mesh.get_surface_count()==1:
		mesh.surface_set_material(0,materials[key.get_slice("_",0)])
	return mesh

func uses(category: String) -> bool:
	if not ok or baseline:
		return false
	return mode==0 or MODES[mode]=={"soil":"Somente solo","grass":"Somente grama","trees":"Somente arvores","details":"Somente detalhes"}.get(category,"")

func eco_at(p: Vector3) -> Color:
	if ecology_image==null:
		return Color(0,0,0,0)
	var x: int=clampi(roundi((p.x/600.0+.5)*float(ecology_image.get_width()-1)),0,ecology_image.get_width()-1)
	var z: int=clampi(roundi((p.z/500.0+.5)*float(ecology_image.get_height()-1)),0,ecology_image.get_height()-1)
	return ecology_image.get_pixel(x,z)

func tree_lod(distance: float, terrain_lod: int) -> int:
	return maxi(terrain_lod,0 if distance<float(cfg["tree_near_m"][quality]) else (1 if distance<float(cfg["tree_mid_m"][quality]) else (3 if official.ready and distance>560.0 else 2)))

func cost(kind: String,lod: int) -> int:
	var highest: int=0
	if official.ready and kind in ["pine","oak","grass"]:
		var ids: Array=["pine_tree_01","fir_tree_01","pine_sapling_medium"] if kind in ["pine","oak"] else ["grass_medium_01","grass_medium_02","moss_01","dandelion_01","flower_heliophila","flower_empodium","fern_02","shrub_01","pine_roots","tree_stump_01"]
		for id: String in ids:
			highest=maxi(highest,official.triangles(id,lod))
		return highest
	for v in range(4 if kind in ["pine","oak"] else 8):
		highest=maxi(highest,int(counts.get("%s_%d_%d" % [kind,v,lod],0)))
	return highest

func update_quality() -> void:
	if ok:
		terrain_mat.set_shader_parameter("quality",quality)
		for crown: ShaderMaterial in official.crowns:
			crown.set_shader_parameter("show_foliage",foliage)
		for k: String in ["pine","oak"]:
			materials[k].set_shader_parameter("show_foliage",1.0 if foliage else 0.0)

func tree_batches(kind: String,records: PackedFloat32Array,start: int,count: int,lod: int) -> Array[MultiMeshInstance3D]:
	if official.ready:
		return official_tree_batches(kind,records,start,count,lod)
	var result: Array[MultiMeshInstance3D]=[]
	var lists: Array=[[],[],[],[]]
	for i in range(count):
		var a: int=(start+i)*7
		var pos: Vector3=Vector3(records[a],records[a+1],records[a+2])
		var scale_value: float=records[a+4]
		var tr: Transform3D=Transform3D(Basis(Vector3.UP,records[a+3]).scaled_local(Vector3.ONE*scale_value),pos-Vector3.UP*.035*scale_value)
		var v: int=posmod(hash(Vector2i(roundi(pos.x*10),roundi(pos.z*10))),4)
		lists[v].append(tr)
	for v in range(4):
		if lists[v].is_empty():
			continue
		var node: MultiMeshInstance3D=make_batch("%s_%d_%d" % [kind,v,lod],lists[v])
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lod<2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin=2.0
		result.append(node)
	return result

func make_batch(key: String,transforms: Array) -> MultiMeshInstance3D:
	var mm: MultiMesh=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=meshes[key]
	mm.instance_count=transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i,transforms[i])
	var node: MultiMeshInstance3D=MultiMeshInstance3D.new()
	node.name="Nomade_"+key
	node.multimesh=mm
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin=.8
	return node

# Same original points and orientations, lower grass meshes rather than old exaggerated tufts.
func ground_batches(kind: String,records: PackedFloat32Array,start: int,count: int,near: bool) -> Array[MultiMeshInstance3D]:
	var groups: Dictionary={}
	var result: Array[MultiMeshInstance3D]=[]
	for i in range(count):
		var a: int=(start+i)*7
		var root: Vector3=Vector3(records[a],records[a+1],records[a+2])
		var nx: float=records[a+5]
		var nz: float=records[a+6]
		var up: Vector3=Vector3(nx,sqrt(maxf(0.0,1.0-nx*nx-nz*nz)),nz).normalized()
		var right: Vector3=(Vector3.RIGHT-up*up.dot(Vector3.RIGHT)).normalized()
		var orient: Basis=Basis(right,up,right.cross(up))*Basis(Vector3.UP,records[a+3])
		var v: int=posmod(hash(Vector2i(roundi(root.x*20),roundi(root.z*20))),3)
		var eco: Color=eco_at(root)
		if kind!="rock" and eco.a>.45:
			continue
		var model: String="rock_%d_%d" % [v,0 if near and quality>0 else 1] if kind=="rock" else "grass_%d_%d" % [v+(3 if kind in ["tuft","coastal"] else 0),0 if near and quality>0 else 2]
		var sc: float=records[a+4] if kind=="rock" else clampf(records[a+4],.8,1.15)
		var tr: Transform3D=Transform3D(orient.scaled_local(Vector3.ONE*sc),root-up*(.035*sc if kind=="rock" else .004))
		if not groups.has(model):
			groups[model]=[]
		groups[model].append(tr)
	for model: String in groups:
		result.append(make_batch(model,groups[model]))
	return result

func mode_title() -> String:
	return str(MODES[mode])

# Sort only when the observer changes cells or the active terrain changes.
# Reserve a silhouette for every anchor before spending the rest on nearby trees.
var tree_levels: Dictionary={}
var focus_key: String=""
var tree_tris: int=0

func plan_forest(tiles: Array,index: Dictionary,data: PackedFloat32Array,eye: Vector3) -> int:
	var focus: Vector3=eye.snapped(Vector3.ONE*8.0)
	var key: String=str(focus)+"/"+str(quality)
	for tile: Dictionary in tiles:
		key+="/"+str(tile["level"])
	if key==focus_key:
		return tree_tris
	focus_key=key
	tree_levels.clear()
	var ordered: Array[Dictionary]=[]
	var limits: Array=cfg["official_tree_m"][quality]
	for tile: Dictionary in tiles:
		var level: int=int(tile["level"])
		var tag: String="%d_%d_%d_coarse" % [tile["x"],tile["z"],level]
		var entries: Dictionary=index.get(tag,{})
		for species: String in ["pine","oak"]:
			if not entries.has(species):
				continue
			var span: Array=entries[species]
			for i in range(int(span[0]),int(span[0])+int(span[1])):
				var p: Vector3=Vector3(data[i*7],data[i*7+1],data[i*7+2])
				ordered.append({"index":i,"tile":tile,"level":level,"d":focus.distance_to(p)})
	ordered.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a["d"]<b["d"])
	var costs: Array[int]=[]
	for l in range(4):
		costs.append(cost("pine",l))
	tree_tris=ordered.size()*costs[3]
	var cap: int=int(cfg["official_tree_triangle_cap"][quality])
	var signatures: Dictionary={}
	for row: Dictionary in ordered:
		var d: float=row["d"]
		var l: int=maxi(int(row["level"]),0 if d<float(limits[0]) else (1 if d<float(limits[1]) else (2 if d<float(limits[2]) else 3)))
		while l<3 and tree_tris+costs[l]-costs[3]>cap:
			l+=1
		tree_tris+=costs[l]-costs[3]
		var idx: int=row["index"]
		tree_levels[idx]=l
		var t: Dictionary=row["tile"]
		var code: int=int(t["x"])*2+int(t["z"])
		signatures[code]=int(signatures.get(code,0))^hash(Vector2i(idx,l))
	for t: Dictionary in tiles:
		t["forest_signature"]=signatures.get(int(t["x"])*2+int(t["z"]),0)
	return tree_tris

func official_tree_batches(_kind: String,records: PackedFloat32Array,start: int,count: int,lod: int) -> Array[MultiMeshInstance3D]:
	var result: Array[MultiMeshInstance3D]=[]
	var groups: Dictionary={}
	for i in range(count):
		var a: int=(start+i)*7
		var p: Vector3=Vector3(records[a],records[a+1],records[a+2])
		var h: int=posmod(hash(Vector2i(roundi(p.x*10),roundi(p.z*10))),100)
		var id: String="pine_sapling_medium" if h<15 else ("fir_tree_01" if h<50 else "pine_tree_01")
		var sc: float=records[a+4]
		var tr: Transform3D=Transform3D(Basis(Vector3.UP,records[a+3]).scaled_local(Vector3(1.38,1.08,1.38)*sc),p-Vector3.UP*.085*sc)
		var key: String="%s/%d" % [id,int(tree_levels.get(start+i,lod))]
		if not groups.has(key):
			groups[key]=[]
		groups[key].append(tr)
	for key: String in groups:
		var id: String=key.get_slice("/",0)
		var level: int=int(key.get_slice("/",1))
		var mesh: ArrayMesh=official.get_mesh(id,level)
		if mesh==null:
			continue
		var node: MultiMeshInstance3D=official_batch(mesh,id,groups[key])
		node.name=str(node.name)+"_LOD%d" % level
		node.extra_cull_margin=.15
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if level<2 and quality>0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		result.append(node)
	return result

func official_batch(mesh: ArrayMesh,id: String,transforms: Array) -> MultiMeshInstance3D:
	var mm: MultiMesh=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i,transforms[i])
	var node: MultiMeshInstance3D=MultiMeshInstance3D.new()
	node.name="Nomade_Oficial_"+id
	node.multimesh=mm
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func official_ground_batches(kind: String,records: PackedFloat32Array,start: int,count: int,lod: int,limit: int) -> Array[MultiMeshInstance3D]:
	var result: Array[MultiMeshInstance3D]=[]
	var groups: Dictionary={}
	var spent: int=0
	for i in range(count):
		var a: int=(start+i)*7
		var p: Vector3=Vector3(records[a],records[a+1],records[a+2])
		var h: int=posmod(hash(Vector2i(roundi(p.x*20),roundi(p.z*20))),100)
		var eco: Color=eco_at(p)
		var id: String=""
		match kind:
			"grass","tuft","coastal": id="grass_medium_01" if h<55 else "grass_medium_02"
			"fern": id="fern_02"
			"flower": id=["dandelion_01","flower_heliophila","flower_empodium"][h%3]
			"bush": id="shrub_01"
			"log": id="tree_stump_01" if h<50 else "pine_roots"
			"mushroom": id="moss_01" if eco.r>.2 else "dandelion_01"
		if id.is_empty() or eco.a>.45:
			continue
		var chosen_lod: int=lod
		var reserved: int=(count-i-1)*30
		var tri: int=official.triangles(id,chosen_lod)
		while chosen_lod<3 and spent+tri+reserved>limit:
			chosen_lod+=1
			tri=official.triangles(id,chosen_lod)
		if spent+tri>limit:
			continue
		var sc: float=clampf(records[a+4],.65,1.45)
		var up: Vector3=Vector3(records[a+5],sqrt(maxf(0.0,1.0-pow(records[a+5],2)-pow(records[a+6],2))),records[a+6]).normalized()
		var right: Vector3=(Vector3.RIGHT-up*up.dot(Vector3.RIGHT)).normalized()
		var orient: Basis=Basis(right,up,right.cross(up))*Basis(Vector3.UP,records[a+3])
		var tr: Transform3D=Transform3D(orient.scaled_local(Vector3.ONE*sc),p-up*.008)
		var key: String=id+"/"+str(chosen_lod)
		if not groups.has(key):
			groups[key]=[]
		groups[key].append(tr)
		spent+=tri
	for key: String in groups:
		var id: String=key.get_slice("/",0)
		var mesh: ArrayMesh=official.get_mesh(id,int(key.get_slice("/",1)))
		if mesh!=null:
			result.append(official_batch(mesh,id,groups[key]))
	return result
