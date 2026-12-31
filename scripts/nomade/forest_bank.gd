@tool
extends "res://scripts/nomade/bank_017.gd"
## 01.7A extension. Shares the 01.7 file checks and material utilities.
const DIR="res://assets/nomade/forest/"
const CFG="res://resources/nomade/forest/"
const WOOD=preload("res://resources/nomade/forest/wood.gdshader")
const LEAVES=preload("res://resources/nomade/forest/crown.gdshader")
const FAR=preload("res://resources/nomade/forest/far.gdshader")
var trees:Dictionary
var far_mat:ShaderMaterial
var bundle:Dictionary
var labels:Array
var flora:Array
var root_regions:Array
var root_data:PackedByteArray
var approved:Array
var scale_map:Dictionary
var instructions:Dictionary

func open_forest(bake:bool=false) -> bool:
	var src:Variant=read_json(CFG+"manifest_017a.json")
	var policy:Variant=read_json(CFG+"allowed_assets_017a.json")
	if not src is Dictionary or not policy is Dictionary:return false
	if src.get("version")!="01.7A" or src.get("island")!="nomade" or policy.get("island")!="nomade":return false
	if not valid(CFG+"allowed_assets_017a.json",src.get("policy","")) or not valid(CONF+"allowed_assets_017.json",policy.get("inherits","")):return false
	if policy.get("files",{}).size()!=25 or policy.get("sources",{}).size()!=13:return false
	if not bake:
		var check:Variant=read_json(CFG+"forest_017a.json")
		if not check is Dictionary or check.get("island")!="nomade" or check.get("version")!="01.7A":return false
		bundle=check
		for path:String in [CFG+"manifest_017a.json",CFG+"portraits.json",DIR+"portraits_leaf.png",DIR+"instances.json",DIR+"details.json",DIR+"fruit.json",DIR+"collisions.json",DIR+"roots.bin",DIR+"regions.json",ROOT+"objects.json",CONF+"landscape_017.json"]:
			if not valid(path,bundle.get("hashes",{}).get(path,"")):return false
		var meta:Variant=read_json(CFG+"portraits.json")
		var landscape_data:Variant=read_json(DIR+"instances.json")
		var regions:Variant=read_json(DIR+"regions.json")
		if not meta is Dictionary or not landscape_data is Array or not regions is Array:return false
		scale_map=meta
		flora=landscape_data
		root_regions=regions
		instructions=bundle["cameras"]
		approved=bundle["approved"]
		root_data=FileAccess.get_file_as_bytes(DIR+"roots.bin")
		if flora.size()!=int(bundle["instances"]) or root_data.is_empty():return false
		far_mat=ShaderMaterial.new()
		far_mat.shader=FAR
		var atlas:=map(DIR+"portraits_leaf.png")
		if not atlas:return false
		far_mat.set_shader_parameter("atlas",atlas)
		crowns.append(far_mat)
	for path:String in src.get("maps",{}):
		if not path.begins_with("maps/") or path.contains("..") or not valid(DIR+path,src["maps"][path]) or not map(DIR+path):return false
	for id:String in src["materials"]:
		var data:Dictionary=src["materials"][id]
		var material:=ShaderMaterial.new()
		var leaf:bool=data["leaf"]
		material.shader=LEAVES if leaf else WOOD
		if not src["maps"].has(data["color"]):return false
		material.set_shader_parameter("atlas" if leaf else "bark",map(DIR+data["color"]))
		if leaf:
			material.set_shader_parameter("amber",id in ["ancient_1","mixed_23"])
			material.set_shader_parameter("birch",id=="birch_1")
			material.set_shader_parameter("gain",1.13)
			crowns.append(material)
		else:
			if id.begins_with("graft_") or id in ["oakscan_0","cave_0"]:
				material.set_shader_parameter("graft",7.4 if id.contains("cave") else 11.1)
			material.set_shader_parameter("grain",load("res://assets/nomade/reborn/pine_tree_01/bark_color.png"))
			material.set_shader_parameter("moss",load("res://assets/nomade/reborn/mossy_rock/mossy_rock_color.png"))
			if data.has("normal"):
				if not src["maps"].has(data["normal"]):return false
				material.set_shader_parameter("relief",map(DIR+data["normal"]))
				material.set_shader_parameter("has_relief",true)
			material.set_shader_parameter("gain",1.47 if id=="ancient_0" else (.71 if id in ["oakscan_0","cave_0"] else 1.))
		materials[id]=material
	trees=src["variants"]
	labels=trees.keys()
	for id:String in labels:
		var entry:Dictionary=trees[id]
		if not id.is_valid_identifier() or not policy["sources"].has(entry["origin"]):return false
		if not valid(DIR+id+".bin",entry["sha256"]) or entry["lods"].size()!=3:return false
		if not bake and not scale_map.has(id):return false
	if not bake:
		if not valid(CFG+"manifest_017a.json",scale_map.get("_manifest","")):return false
		for row:Array in flora:
			if row.size()!=10 or row[5]<=0 or not trees.has(row[0]) or not approved.has(row[0]):return false
	return trees.size()==69

static func stream_mesh(bytes:PackedByteArray,surfaces:Array,table:Dictionary) -> ArrayMesh:
	var mesh:=ArrayMesh.new()
	for part:Array in surfaces:
		var offset:int=part[1]
		var n:int=int(part[2])*3
		if n<=0 or offset<0 or offset+n*32>bytes.size() or not table.has(part[0]):return null
		var a:Array=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=bytes.slice(offset,offset+n*12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL]=bytes.slice(offset+n*12,offset+n*24).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV]=bytes.slice(offset+n*24,offset+n*32).to_vector2_array()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		mesh.surface_set_material(mesh.get_surface_count()-1,table[part[0]])
	return mesh if mesh.get_surface_count()>0 else null

func mesh_at(id:String,l:int) -> ArrayMesh:
	var k:=id+"/"+str(l)
	if meshes.has(k):return meshes[k]
	var item:Dictionary=trees[id]
	var mesh:ArrayMesh
	if l<3:
		var parts:Array=item["lods"][l].duplicate(true)
		var start:int=parts[0][1]
		var end:int=int(parts.back()[1])+int(parts.back()[2])*96
		var file:=FileAccess.open(DIR+id+".bin",FileAccess.READ)
		if not file or start<0 or end<=start or end>file.get_length():return null
		file.seek(start)
		for part:Array in parts:part[1]-=start
		mesh=stream_mesh(file.get_buffer(end-start),parts,materials)
	else:
		var a:Array=[]
		a.resize(Mesh.ARRAY_MAX)
		var cfg:Array=scale_map[id]
		var left:float=cfg[0]
		var low:float=cfg[1]
		var s:float=cfg[2]
		var x:float=cfg[3]
		var y:float=cfg[4]
		var d:float=cfg[5]
		a[Mesh.ARRAY_VERTEX]=PackedVector3Array([Vector3(left,low,0),Vector3(left,low+s,0),Vector3(left+s,low+s,0),Vector3(left+s,low,0)])
		a[Mesh.ARRAY_TEX_UV]=PackedVector2Array([Vector2(x,y+d),Vector2(x,y),Vector2(x+d,y),Vector2(x+d,y+d)])
		a[Mesh.ARRAY_INDEX]=PackedInt32Array([0,1,2,0,2,3])
		mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		mesh.surface_set_material(0,far_mat)
	if mesh and mesh.get_surface_count()>0:meshes[k]=mesh
	return mesh
