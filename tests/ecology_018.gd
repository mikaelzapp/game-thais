extends SceneTree
const Ecology=preload("res://scripts/nomade/graphics/ecology.gd")
func _initialize() -> void:
	var eco:=Ecology.new()
	if not eco.open():
		quit(1)
		return
	var base:=eco.image.get_data()
	var tree={"id":"sample","p":[-62.,43.,24.],"island":"nomade","asset":"pine_tree_01:0","scale":1.0}
	var catalog={"pine_tree_01:0":{"category":"tree","height":19.}}
	eco.sync([tree],{},catalog)
	var painted:=eco.image.get_data()
	var ok:=base!=painted and eco.last_pixels<5000
	var count:=eco.last_pixels
	tree.p=[-79.,42.,21.]
	eco.sync([tree],{},catalog)
	ok=ok and painted!=eco.image.get_data() and eco.last_pixels<5000
	eco.sync([],{},catalog)
	ok=ok and eco.image.get_data()==base
	eco.sync([],{"b0":true},catalog)
	ok=ok and eco.image.get_data()!=base
	eco.sync([],{},catalog)
	print("ECO add pixels=",count," move/remove/hide/restore=",ok and eco.image.get_data()==base)
	quit(0 if ok and eco.image.get_data()==base else 1)
