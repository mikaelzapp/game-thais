extends Node3D
## Keep physics independent from portrait and mesh switches.
var cells:Array=[]
var active:Dictionary={}
var pool:Array[CollisionShape3D]=[]
var jobs:Array=[]
var body:=StaticBody3D.new()
var enabled:=false
var touched:int=0
var high_water:int=0
var recycled:int=0

func setup(bank) -> bool:
	var list:Variant=bank.read_json(bank.DIR+"collisions.json")
	if not list is Array:return false
	for row:Array in list:cells.append([Vector2(row[0],row[1]),row[2],false])
	for row:Array in bank.root_regions:
		if row[4].size()>0:cells.append([Vector2(row[0],row[2]),row[4],true])
	body.collision_layer=0
	body.collision_mask=0
	body.name="FlorestaFisica"
	add_child(body)
	return true

func refresh(eye:Vector3,on:bool) -> void:
	enabled=on
	body.collision_layer=4 if on else 0
	jobs.clear()
	var p:=Vector2(eye.x,eye.z)
	for i in cells.size():
		var c:Array=cells[i]
		var dist:float=c[0].distance_to(p)
		if not on or dist>87.:
			if active.has(i):
				for shape:CollisionShape3D in active[i]:
					shape.disabled=true
					pool.append(shape)
				active.erase(i)
			continue
		if dist>70. and not active.has(i):continue
		if not active.has(i):active[i]=[]
		var offset:int=active[i].size()
		if offset<c[1].size():jobs.append([i,dist])
	jobs.sort_custom(func(a:Array,b:Array)->bool:return a[1]>b[1])

func fill(budget:int=76) -> void:
	var created:=0
	while not jobs.is_empty() and created<budget:
		var i:int=jobs.back()[0]
		var group:Array=active[i]
		var rows:Array=cells[i][1]
		var data:Array=rows[group.size()]
		var a:=Vector3(data[0],data[1],data[2])
		var b:=Vector3(data[3],data[4],data[5])
		var radius:float=data[6]
		var node:CollisionShape3D
		if pool.is_empty():
			node=CollisionShape3D.new()
			node.shape=CapsuleShape3D.new()
			body.add_child(node)
		else:
			node=pool.pop_back()
			recycled+=1
		var shape:=node.shape as CapsuleShape3D
		shape.radius=radius
		shape.height=a.distance_to(b)+radius*2.
		node.transform=Transform3D(Basis(Quaternion(Vector3.UP,(b-a).normalized())),(a+b)*.5)
		node.disabled=false
		group.append(node)
		if group.size()==rows.size():jobs.pop_back()
		created+=1
	high_water=maxi(high_water,body.get_child_count())
	touched=body.get_child_count()-pool.size()
