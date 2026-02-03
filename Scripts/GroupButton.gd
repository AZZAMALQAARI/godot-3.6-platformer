extends Control

signal button_pressed(id)
signal deletion_completed(id)
signal edit_group_button_pressed(subgroup_data)


onready var long_press_timer = $LongPressTimer
var is_selected = false
var suppress_open = false

var force_select_only = false
var long_press_triggered = false

onready var check_box = $CheckBox
onready var group_button = $GroupButton

var button_id = null

export var delete_popup_scene = preload("res://Scenes/DeleteConfirmationPopup.tscn")
var delete_popup_instance = null

export var add_group_popup_scene : PackedScene = preload("res://Scenes/AddGroupPopup.tscn")
var popup_instance = null

export(PackedScene) var clear_group_popup_scene = preload("res://Scenes/ClearGroupButton.tscn")




func set_button_id(id):
	button_id = id


func _set_disabled(state):
	if state:
		group_button.modulate = Color(0.7, 0.7, 0.7, 1)
	else:
		group_button.modulate = Color("9367e1")
	group_button.disabled = state


func _ready():
	group_button.connect("pressed", self, "_on_pressed")
	$DeleteButton.connect("pressed", self, "_on_delete_button_pressed")
	$EditGroupButton.connect("pressed", self, "_on_edit_group_button_pressed")
	
	group_button.connect("button_down", self, "_on_GroupButton_button_down")
	group_button.connect("button_up", self, "_on_GroupButton_button_up")
	long_press_timer.connect("timeout", self, "_on_LongPress_timeout")
	
	check_box.connect("toggled", self, "_on_CheckBox_toggled")
	
	refresh_checkbox_state()




func _on_pressed():
	if suppress_open:
		suppress_open = false
		return
	
	if SelectionManager.selection_mode:
		_toggle_selection()
		return
	
	emit_signal("button_pressed", button_id)


func _on_delete_button_pressed():
	if delete_popup_instance == null:
		delete_popup_instance = delete_popup_scene.instance()
		get_tree().root.add_child(delete_popup_instance)
		delete_popup_instance.connect("delete_confirmed", self, "_on_delete_confirmed")
	
	var group_name = $GroupName.text
	delete_popup_instance.show_popup(button_id, group_name, "group")


func _on_delete_confirmed(id):
	print("Delete confirmed for ID:", id)
	if id == button_id:
		print("Deleting group with ID:", id)
		DataManager.delete_group(str(id))
		DataManager.save_groups_data()
		emit_signal("deletion_completed", id)
		queue_free()
		get_tree().call_group("ui_listeners", "refresh_ui")


func _on_edit_group_button_pressed():
	print("Edit button pressed for group with ID: ", button_id)
	if popup_instance == null:
		popup_instance = add_group_popup_scene.instance()
		get_tree().root.add_child(popup_instance)
	
	var group_data = DataManager.find_group_by_id(button_id)
	if group_data:
		popup_instance.show_popup_for_editing(button_id, group_data["name"], group_data["description"])
	else:
		print("Error: Group data not found for ID:", button_id)
		
	emit_signal("edit_group_button_pressed", {"id": button_id})


func _on_CheckBox_toggled(button_pressed):
	DataManager.set_group_checked(button_id, bool(button_pressed))




func refresh_checkbox_state():
	var group = DataManager.find_group_by_id(button_id)
	if group:
		check_box.pressed = bool(group.get("checked", false))
	else:
		check_box.pressed = false


func _on_ClearGroupButton_pressed():
	var popup = clear_group_popup_scene.instance()
	get_tree().root.add_child(popup)
	popup._show_popup()
	
	popup.connect("confirmed", self, "_on_clear_confirmed")
	popup.connect("cancelled", self, "_on_clear_canceled")


func _on_clear_confirmed(delete_subgroups, delete_flashcards):
	var group = DataManager.find_group_by_id(button_id)
	if not group:
		return
	
	if delete_subgroups:
		if group.has("subgroups"):
			var subgroups = group["subgroups"]
			for subgroup in subgroups:
				if subgroup.has("id") and DataManager.groups_data.has(subgroup["id"]):
					DataManager.groups_data.erase(subgroup["id"])
			group["subgroups"].clear()
	
	if delete_flashcards and group.has("flashcards"):
		group["flashcards"].clear()
	
	DataManager.save_groups_data()
	get_tree().call_group("ui_listeners", "refresh_ui")



func _on_GroupButton_button_down():
	long_press_timer.start()


func _on_GroupButton_button_up():
	if long_press_timer.is_stopped():
		if SelectionManager.selection_mode and not long_press_triggered:
			_toggle_selection()
			long_press_triggered = false
	else:
		long_press_timer.stop()


func _on_LongPress_timeout():
	suppress_open = true
	long_press_triggered = true
	_toggle_selection()
	SelectionManager.selection_mode = true
	get_tree().call_group("ui_listeners", "update_selection_bar")


func _toggle_selection():
	if force_select_only:
		force_select_only = false
		if not is_selected:
			is_selected = true
			SelectionManager.select_group(button_id)
			group_button.modulate = Color.lightblue
		return
	
	is_selected = not is_selected
	if is_selected:
		SelectionManager.select_group(button_id)
		group_button.modulate = Color.lightblue
		get_tree().call_group("ui_listeners", "update_selection_bar")
	else:
		SelectionManager.deselect_group(button_id)
		group_button.modulate = Color("9367e1")
		get_tree().call_group("ui_listeners", "update_selection_bar")






