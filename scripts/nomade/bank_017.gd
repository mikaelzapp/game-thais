@tool
extends RefCounted
## The extension is independent of the closed 01.6.1 manifest. All references stay local.
const ROOT="res://assets/nomade/reborn/"
const CONF="res://resources/nomade/reborn/"
const PLANT=preload("res://resources/nomade/official_foliage.gdshader")
const ROCK=preload("res://resources/nomade/reborn/stone.gdshader")
const EXPECTED={
	"fir_sapling_medium":3,"pine_sapling_small":3,"rock_07":1,
	"rock_moss_set_01":6,"rock_moss_set_02":7,"weed_plant_02":5,"shrub_03":4,
	"leafy_grass":0,"lichen_rock":0,"mossy_rock":0
}
var meshes:Dictionary={}
var materials:Dictionary={}
var crowns:Array[ShaderMaterial]=[]
var surfaces:Dictionary={}
var landscape:Dictionary
var zones:Texture2D
var records:Array=[]
var manifest:Dictionary

func read_json(path:String) -> Variant:
	if not FileAccess.file_exists(path):return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))

func map(path:String) -> Texture2D:
	if not ResourceLoader.exists(path,"Texture2D"):return null
	return load(path) as Texture2D

func valid(path:String,digest:String) -> bool:
	return digest.length()==64 and FileAccess.file_exists(path) and FileAccess.get_sha256(path)==digest

func setup(base) -> bool:
	var policy:Variant=read_json(CONF+"allowed_assets_017.json")
	var scene:Variant=read_json(CONF+"landscape_017.json")
	var data:Variant=read_json(CONF+"manifest_017.json")
	if not base.official.ready or not base.ambientcg_active or not policy is Dictionary or not scene is Dictionary or not data is Dictionary:return false
	if policy.get("island")!="nomade" or data.get("island")!="nomade" or data.get("version")!="01.7" or scene.get("version")!="01.7":return false
	if not valid("res://resources/nomade/allowed_assets.json",policy.get("base_sha256","")) or not valid(CONF+"allowed_assets_017.json",data.get("allowlist_sha256","")):return false
	if data.get("inherited",[])!=policy.get("inherited") or data["inherited"].size()!=17 or data.get("assets",{}).size()!=10 or policy.get("additional",{}).size()!=10:return false
	for id in base.official.IDS+base.official.TERRAIN:
		if id not in data["inherited"]:return false
	var hashes:Dictionary=scene.get("sha256",{})
	for p in ["assets/nomade/reborn/objects.json","assets/nomade/reborn/zones.bin","assets/nomade/reborn/meadow.bin","resources/nomade/reborn/manifest_017.json","generated/snapshots/v001/nomade/top.bin","generated/snapshots/v001/nomade/wet.bin","generated/vegetation/v001/nomade/instances.bin","generated/hydrology/v001/nomade/water.bin","generated/hydrology/v001/nomade/wetness.bin","generated/hydrology/v001/nomade/index.json"]:
		if not valid("res://"+p,hashes.get(p,"")):return false
	landscape=scene
	manifest=data["assets"]
	for id:String in EXPECTED:
		var entry:Dictionary=manifest.get(id,{})
		if entry.is_empty() or entry.get("role")!=policy["additional"].get(id) or entry.get("variants",[]).size()!=EXPECTED[id]:return false
		var maps:Dictionary=entry.get("maps",{})
		if maps.size()!=(2 if EXPECTED[id]==0 else (6 if entry["role"]=="tree" else 3)):return false
		for file:String in maps:
			if file!=file.get_file() or not file.begins_with(id+"_") or not file.ends_with(".png"):return false
			var path:String=ROOT+id+"/"+file
			if not valid(path,maps[file].get("sha256","")):return false
			var tex:Texture2D=map(path)
			var dims:Array=maps[file]["size"]
			if tex==null or tex.get_size()!=Vector2(dims[0],dims[1]):return false
			if EXPECTED[id]==0:surfaces[file.get_basename()]=tex
	for id:String in EXPECTED:
		for i in range(EXPECTED[id]):
			var levels:Array=manifest[id]["variants"][i]["lods"]
			if levels.size()!=4:return false
			var last:int=100000
			for l in range(4):
				var record:Dictionary=levels[l]
				var file:String="v%d_lod%d.glb"%[i,l]
				var path:=ROOT+id+"/"+file
				if record.get("file")!=file or not valid(path,record.get("sha256","")) or int(record["triangles"])>=last:return false
				var mesh:=read_level(path,id,i,record,base.official)
				if mesh==null:
					push_warning("Reborn invalid GLB "+path)
					return false
				meshes[key(id,i,l)]=mesh
				last=int(record["triangles"])
	if not pine_close(base.official):return false
	var zone_bytes:=FileAccess.get_file_as_bytes(ROOT+"zones.bin")
	if zone_bytes.size()!=1200000:return false
	var zones_img:=Image.create_from_data(600,500,false,Image.FORMAT_RGBA8,zone_bytes)
	zones_img.generate_mipmaps()
	zones=ImageTexture.create_from_image(zones_img)
	var objs:Variant=read_json(ROOT+"objects.json")
	if not objs is Array or objs.size()!=int(scene["objects"]):return false
	for row:Array in objs:
		if row.size()!=8 or row[6]<=0 or row[7]<=0 or row[7]>28:return false
		if not meshes.has(key(row[0],int(row[1]),0)) and not base.official.records.has(row[0]):return false
	records=objs
	return true

static func key(id:String,i:int,l:int) -> String:
	return "%s/%d/%d"%[id,i,l]

func read_level(path:String,id:String,index:int,info:Dictionary,old) -> ArrayMesh:
	if not ResourceLoader.exists(path,"PackedScene"):return null
	var scene:PackedScene=load(path) as PackedScene
	if not scene:return null
	var node:=scene.instantiate()
	var instances:=node.find_children("*","MeshInstance3D",true,false)
	if node is MeshInstance3D:instances.push_front(node)
	var mesh:ArrayMesh
	if instances.size()==1 and instances[0].transform.is_equal_approx(Transform3D.IDENTITY) and instances[0].mesh is ArrayMesh:
		mesh=instances[0].mesh.duplicate() as ArrayMesh
	node.free()
	if not mesh or mesh.get_surface_count()!=(2 if manifest[id]["role"]=="tree" else 1) or old.mesh_triangles(mesh)!=int(info["triangles"]):return null
	var dim:Array=info["dimensions"]
	var box:=mesh.get_aabb()
	if absf(box.position.y)>.002 or box.size.distance_to(Vector3(dim[0],dim[1],dim[2]))>.006:return null
	for s in range(mesh.get_surface_count()):
		var std:=mesh.surface_get_material(s) as StandardMaterial3D
		if not std or std.albedo_texture==null or std.normal_texture==null or std.roughness_texture==null:return null
		var slot:String=id+"/"+str(s)
		if not materials.has(slot):
			if manifest[id]["role"]=="rock":
				var stone:=ShaderMaterial.new()
				stone.shader=ROCK
				stone.set_shader_parameter("albedo_tex",std.albedo_texture)
				stone.set_shader_parameter("normal_tex",std.normal_texture)
				stone.set_shader_parameter("arm_tex",std.roughness_texture)
				stone.set_shader_parameter("moss",surfaces["mossy_rock_color"])
				stone.set_shader_parameter("moss_nra",surfaces["mossy_rock_nra"])
				stone.set_shader_parameter("lichen",surfaces["lichen_rock_color"])
				stone.set_shader_parameter("lichen_nra",surfaces["lichen_rock_nra"])
				materials[slot]=stone
			elif std.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:
				var leaf:=ShaderMaterial.new()
				leaf.shader=PLANT
				leaf.set_shader_parameter("color_map",std.albedo_texture)
				leaf.set_shader_parameter("normal_map",std.normal_texture)
				leaf.set_shader_parameter("has_normal",true)
				leaf.set_shader_parameter("rough_map",std.roughness_texture)
				leaf.set_shader_parameter("rough_channel",Vector4(0,1,0,0))
				leaf.set_shader_parameter("ao_map",std.roughness_texture)
				leaf.set_shader_parameter("plant_height",float(manifest[id]["variants"][index]["height_m"]))
				leaf.set_shader_parameter("wind_strength",minf(.062,box.size.y*.135))
				leaf.set_shader_parameter("alpha_cut",.32)
				if manifest[id]["role"]=="tree":
					leaf.set_shader_parameter("canopy",true)
					crowns.append(leaf)
				materials[slot]=leaf
			else:
				if manifest[id]["role"]!="tree" or s!=0:return null
				materials[slot]=std
		mesh.surface_set_material(s,materials[slot])
	return mesh

func pine_close(old) -> bool:
	var prefix:=ROOT+"pine_tree_01/"
	var receipt:Variant=read_json(prefix+"receipt.json")
	if not receipt is Dictionary or receipt.size()!=9:return false
	var slots:Array=["bark","twig","trunk_a"]
	var ref:ArrayMesh=old.get_mesh("pine_tree_01",0)
	if ref==null or ref.get_surface_count()!=3:return false
	for s in range(3):
		var textures:Dictionary={}
		for kind in ["color","normal","rough"]:
			var file:String=slots[s]+"_"+kind+".png"
			if not valid(prefix+file,receipt.get(file,"")):return false
			var tex:=map(prefix+file)
			if tex==null or tex.get_width()!=2048:return false
			textures[kind]=tex
		var mat:Material=ref.surface_get_material(s).duplicate()
		if s==1 and mat is ShaderMaterial:
			mat.set_shader_parameter("color_map",textures["color"])
			mat.set_shader_parameter("normal_map",textures["normal"])
			mat.set_shader_parameter("rough_map",textures["rough"])
			mat.set_shader_parameter("rough_channel",Vector4(1,0,0,0))
			crowns.append(mat)
		elif mat is StandardMaterial3D:
			mat.albedo_texture=textures["color"]
			mat.normal_texture=textures["normal"]
			mat.roughness_texture=textures["rough"]
			mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
		else:return false
		materials["pine/"+str(s)]=mat
	for l in range(2):
		var mesh:ArrayMesh=old.get_mesh("pine_tree_01",l).duplicate()
		for s in range(3):mesh.surface_set_material(s,materials["pine/"+str(s)])
		meshes[key("pine_tree_01",0,l)]=mesh
	return true
