extends RefCounted
## Shared indexed surfaces. The top of each stem is the local origin at a real branch vertex.
const TYPES={
	"grove_3":[.042,"bb341b",.83,.42,5],
	"grove_9":[.013,"941c22",.94,1.75,2],
	"grove_12":[.023,"542448",1.23,.64,2],
	"grove_18":[.011,"ac1839",1.14,.22,8]
}

static func make(id:String) -> ArrayMesh:
	var spec:Array=TYPES[id]
	var radius:float=spec[0]
	var base:=Color(spec[1])
	var height:float=spec[2]
	var stem:float=spec[3]
	var berry:=id=="grove_18"
	var apple:=id=="grove_3"
	var sides:=12 if apple or berry else 9
	var profile:=[Vector2(.035,0),Vector2(.057,stem+.16),Vector2(.25,stem+.055),Vector2(.58,stem),Vector2(.93,stem+.31*height),Vector2(1.,stem+.86*height),Vector2(.84,stem+1.49*height),Vector2(.47,stem+1.87*height),Vector2(.14,stem+1.93*height),Vector2(.001,stem+1.84*height)]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profile.size():
		var v:Vector2=profile[i]
		for j in sides:
			var t:=TAU*j/sides
			var ridge:=sin(t*int(spec[4])+.37*i)
			var w:=v.x*(1.+(.13 if berry else .037)*ridge)
			var drift:=.095*minf(1.,v.y/stem)
			var shade:=clampf(.85+.13*cos(t)+.09*ridge-.034*i,.47,1.)
			var color:=Color("605427") if i<2 else base.lerp(Color("e58a37"),(.27 if apple else .045)*maxf(0.,sin(t+.2)))
			st.set_color(color.darkened(1.-shade))
			st.add_vertex(Vector3(cos(t)*w+drift,-v.y,sin(t)*w)*radius)
			if i==0:continue
			var a:=(i-1)*sides+j
			var b:=(i-1)*sides+(j+1)%sides
			for k:int in [a,a+sides,b,b,a+sides,b+sides]:st.add_index(k)
	st.generate_normals()
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.vertex_color_is_srgb=true
	material.roughness=.57 if berry else .39
	st.set_material(material)
	return st.commit()

static func pose(row:Array) -> Transform3D:
	var seed_value:int=String(row[0]).hash()
	var axis:=Basis(Vector3.UP,float(seed_value%128)*.049)*Basis(Vector3.FORWARD,.04+.015*(seed_value%9))
	return Transform3D(axis.scaled(Vector3.ONE*(.89+float(seed_value%23)*.01)),Vector3(row[2],row[3],row[4]))
