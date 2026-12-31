extends Node3D
## Keep physics independent from portrait and mesh switches.
var cells:Array=[]
var active:Dictionary={}
var pool:Array[CollisionShape3D]=[]
var jobs:Array=[]
# Keep each compound body small. Jolt rebuilds a body's shape after edits.
const PAGE_SIZE:=32
var bodies:Array[StaticBody3D]=[]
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
	return true

func new_slot() -> CollisionShape3D:
	if high_water%PAGE_SIZE==0:
		var page:=StaticBody3D.new()
		page.collision_layer=4 if enabled else 0
		page.collision_mask=0
		page.name="FlorestaFisica%d"%bodies.size()
		add_child(page)
		bodies.append(page)
	var slot:=CollisionShape3D.new()
	slot.shape=CapsuleShape3D.new()
	slot.disabled=true
	bodies.back().add_child(slot)
	high_water+=1
	return slot

func refresh(eye:Vector3,on:bool) -> void:
	if enabled!=on:
		enabled=on
		for page in bodies:page.collision_layer=4 if on else 0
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
	touched=high_water-pool.size()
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
			node=new_slot()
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
	touched=high_water-pool.size()
