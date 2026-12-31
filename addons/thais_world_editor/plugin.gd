@tool
extends EditorPlugin

const EditorPanel = preload("res://addons/thais_world_editor/editor_panel.gd")
var panel: Control

func _enter_tree() -> void:
	# There is no editor screen during command-line imports.
	if not _has_main_screen():return
	panel = EditorPanel.new()
	get_editor_interface().get_editor_main_screen().add_child(panel)
	panel.hide()

func _exit_tree() -> void:
	if is_instance_valid(panel):
		panel.free()

func _has_main_screen() -> bool:
	return DisplayServer.get_name()!="headless"

func _get_plugin_name() -> String:
	return "Thais World"

func _get_plugin_icon() -> Texture2D:
	return get_editor_interface().get_base_control().get_theme_icon("Node3D", "EditorIcons")

func _make_visible(visible: bool) -> void:
	if is_instance_valid(panel):
		panel.visible = visible
		if visible:
			panel.call_deferred("initialize")
