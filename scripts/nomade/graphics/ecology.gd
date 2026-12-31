@tool
extends RefCounted
const DIR="res://assets/nomade/graphics/"
const RES="res://resources/nomade/graphics/"
const SIZE=Vector2i(600,500)
const SHIFT=Vector2(300,250)
var source:Dictionary
var image:=Image.create(600,500,false,Image.FORMAT_RGBA8)
var texture:ImageTexture
var field:ImageTexture
var noise:ImageTexture
var waves:ImageTexture
var cells:Dictionary={}
var manual:Dictionary={}
var excluded:Dictionary={}
var last_pixels:=0
var last_regions:=0
var forest_on:=true

static func read(path:String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null

static func map(name:String,w:int,h:int) -> ImageTexture:
	var bytes:=FileAccess.get_file_as_bytes(DIR+name+".bin")
	if bytes.size()!=w*h*4:return null
	var data:=Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,bytes)
	data.generate_mipmaps()
	return ImageTexture.create_from_image(data)

func open() -> bool:
	var locks:Variant=read(RES+"fields.json")
	if not locks is Dictionary or locks.size()!=5:return false
	for file:String in ["land.bin","waves.bin","noise.bin","sources.json","litter.json"]:
		if FileAccess.get_sha256(DIR+file)!=locks.get(file,""):return false
	field=map("land",600,500)
	noise=map("noise",512,512)
	waves=map("waves",512,512)
	source=read(DIR+"sources.json")
	for id:String in source:index(id,source[id],true)
	rebuild(cells.keys())
	return field!=null and noise!=null and waves!=null and source.size()==4570

func index(id:String,row:Array,add:bool) -> Array:
	var p:=Vector2(row[0],row[1])+SHIFT
	var r:=Vector2.ONE*(float(row[2])+1.)
	var lo:=Vector2i(((p-r)/24.).floor()).max(Vector2i.ZERO)
	var hi:=Vector2i(((p+r)/24.).floor()).min(Vector2i(24,20))
	var result:Array=[]
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var k:=Vector2i(x,z)
			if not cells.has(k):cells[k]={}
			if add:cells[k][id]=row
			else:cells[k].erase(id)
			result.append(k)
	return result

func sync(records:Array,hidden:Dictionary,catalog:Dictionary,show_forest:bool=true) -> void:
	var dirty:Dictionary={}
	var next:Dictionary={}
	for entry:Dictionary in records:
		if entry["island"]!="nomade":continue
		var key:String=entry["asset"]
		var meta:Dictionary=catalog.get(key,{})
		if meta.get("category") not in ["tree","rock"]:continue
		var h:float=meta["height"]*entry["scale"]
		var rock:bool=meta["category"]=="rock"
		var pine:bool="pine" in key or "fir" in key or meta.get("conifer",false)
		next["m"+entry["id"]]=[entry["p"][0],entry["p"][2],maxf(.75,h*1.3) if rock else clampf(h*(.225 if pine else .31),.74,20.),2 if rock else int(not pine),h]
	for id:String in manual:
		if next.get(id)!=manual[id]:
			for k in index(id,manual[id],false):dirty[k]=true
	for id:String in next:
		if manual.get(id)!=next[id]:
			for k in index(id,next[id],true):dirty[k]=true
	for id:String in excluded.keys()+hidden.keys():
		if source.has(id) and excluded.has(id)!=hidden.has(id):
			for k in index(id,source[id],true):dirty[k]=true
	manual=next
	excluded=hidden.duplicate()
	if forest_on!=show_forest:
		forest_on=show_forest
		for k in cells:
			for id:String in cells[k]:
				if id.begins_with("f"):
					dirty[k]=true
					break
	rebuild(dirty.keys())

func rebuild(keys:Array) -> void:
	last_pixels=0
	last_regions=keys.size()
	for k:Vector2i in keys:
		var rect:=Rect2i(k*24,Vector2i(24,24)).intersection(Rect2i(Vector2i.ZERO,SIZE))
		image.fill_rect(rect,Color(0,0,0,0))
		last_pixels+=rect.get_area()
		for id:String in cells[k]:
			if excluded.has(id) or (not forest_on and id.begins_with("f")):continue
			var row:Array=cells[k][id]
			var p:=Vector2(row[0],row[1])+SHIFT-Vector2.ONE*.5
			var r:float=row[2]
			var channel:int=row[3]
			for y in range(maxi(rect.position.y,floori(p.y-r)),mini(rect.end.y,ceili(p.y+r)+1)):
				for x in range(maxi(rect.position.x,floori(p.x-r)),mini(rect.end.x,ceili(p.x+r)+1)):
					var d:=p.distance_to(Vector2(x,y))/r
					if d>=1.:continue
					var color:=image.get_pixel(x,y)
					var impact:=1.-smoothstep(.19,1.,d)
					if channel==2:color.a=maxf(color.a,1.-smoothstep(.52,1.,d))
					else:
						color[channel]=minf(1.,color[channel]+impact*.87)
						color.b=minf(1.,color.b+.43*impact)
					image.set_pixel(x,y,color)
	if texture==null:texture=ImageTexture.create_from_image(image)
	elif last_pixels>0:texture.update(image)

func bind(mat:ShaderMaterial) -> void:
	mat.set_shader_parameter("crowns18",texture)
	mat.set_shader_parameter("land18",field)
	mat.set_shader_parameter("noise18",noise)
