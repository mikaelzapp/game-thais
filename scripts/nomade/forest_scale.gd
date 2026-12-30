extends Node3D
## Articulated survey mannequin, 1.80 m to the top of its hood.
func piece(a:Vector3,b:Vector3,bottom:float,top:float,shade:String) -> void:
	var node:=MeshInstance3D.new()
	var shape:=CylinderMesh.new()
	shape.top_radius=top
	shape.bottom_radius=bottom
	shape.height=a.distance_to(b)
	shape.radial_segments=14
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(shade)
	shape.material=mat
	node.mesh=shape
	node.transform=Transform3D(Basis(Quaternion(Vector3.UP,(b-a).normalized())),(a+b)*.5)
	add_child(node)

func _ready() -> void:
	for sign_x:float in [-1.,1.]:
		var hip:=Vector3(.093*sign_x,.92,0)
		var knee:=Vector3(.11*sign_x,.49,.044*sign_x)
		var foot:=Vector3(.143*sign_x,.086,.055*sign_x)
		piece(hip,knee,.105,.082,"473b37")
		piece(knee,foot,.081,.065,"382f2b")
		piece(foot-Vector3.UP*.086,foot+Vector3(0,.062,.031),.091,.071,"2b2522")
		var arm:=Vector3(.198*sign_x,1.423,0)
		var elbow:=Vector3(.271*sign_x,1.133,-.018)
		piece(arm,elbow,.092,.066,"8b3b23")
		piece(elbow,Vector3(.26*sign_x,.865,.089),.073,.054,"5e3927")
	piece(Vector3.UP*.754,Vector3.UP*1.15,.237,.156,"8b3b23")
	piece(Vector3.UP*1.1,Vector3.UP*1.49,.154,.218,"a54724")
	piece(Vector3.UP*1.06,Vector3.UP*1.14,.189,.178,"503926")
	piece(Vector3.UP*1.39,Vector3.UP*1.54,.258,.185,"c59f62")
	piece(Vector3.UP*1.51,Vector3.UP*1.71,.129,.136,"6e3930")
	piece(Vector3.UP*1.71,Vector3.UP*1.80,.136,.061,"6e3930")
	piece(Vector3(0,1.545,.078),Vector3(0,1.716,.081),.063,.088,"c48b68")
