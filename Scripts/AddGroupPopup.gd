extends TextureRect

onready var tween = $Tween

signal group_updated

var editing_id = null

var is_editing = false


func popup_with_animation():
	rect_position = (get_viewport_rect().size - rect_size) / 2
	rect_pivot_offset = rect_size / 2
	rect_scale = Vector2(0.1, 0.1)
	
	tween.interpolate_property(
		self,
		"rect_scale",
		Vector2(0.1, 0.1),
		Vector2(1,1),
		0.2,
		Tween.TRANS_QUART,
		Tween.EASE_OUT
	)
	
	tween.start()


func _ready():
	$CancelButton.connect("pressed",self,"_on_cancel_button")
	$CreateButton.connect("pressed",self,"_on_create_button")



func _on_add_group():
	$".".visible = true
	popup_with_animation()


func _on_cancel_button():
	tween.interpolate_property(
		self,
		"rect_scale",
		Vector2(1,1),
		Vector2(0.1,0.1),
		0.2,
		Tween.TRANS_QUAD,
		Tween.EASE_IN
	)

	tween.start()

	yield(tween, "tween_completed")
	hide()
	$LineEdit.text = ""
	$TextEdit.text = ""
	is_editing = false
	editing_id = null
#	$CreateButton.text = "Create"


func _on_create_button():
	var name = $LineEdit.text
	var description = $TextEdit.text
	
	if is_editing and editing_id != null:
		
		var group_to_edit = DataManager.find_group_by_id(editing_id)
		if group_to_edit != null:
			group_to_edit["name"] = name
			group_to_edit["description"] = description
			for parent_group in DataManager.groups_data.values():
				if "subgroups" in parent_group:
					for i in range(parent_group["subgroups"].size()):
						if parent_group["subgroups"][i]["id"] == editing_id:
							parent_group["subgroups"][i]["name"] = name
							parent_group["subgroups"][i]["description"] = description
			DataManager.save_groups_data()
			print("Group updated successfully: ", group_to_edit)
	
		else:
			print("Error: Group ID not found in DataManager:", editing_id)
	
		is_editing = false
		editing_id = null
#		$CreateButton.text = "Create"
		emit_signal("group_updated")
		print("Signal emitted: group_updated")
		get_tree().call_group("ui_listeners", "_on_group_updated")
		DataManager.load_groups_data()
		get_tree().call_group("group_page_listeners", "refresh_subgroups")
	
	else:
		var new_group_id = str(OS.get_unix_time())
		DataManager.groups_data[new_group_id] = {
			"id": new_group_id,
			"name": name,
			"description": description,
			"subgroups": [],
			"flashcards": []
		}
		DataManager.save_groups_data()
		print("New group created successfully:", DataManager.groups_data[new_group_id])
		
		emit_signal("group_updated")
		print("Signal emitted: group_updated")
		get_tree().call_group("ui_listeners", "_on_group_updated")
	
#	tween.interpolate_property(
#		self,
#		"rect_scale",
#		Vector2(1,1),
#		Vector2(0.1,0.1),
#		0.2,
#		Tween.TRANS_QUAD,
#		Tween.EASE_IN
#	)
#
#	tween.start()
#
#	yield(tween, "tween_completed")
	hide()
	$LineEdit.text = ""
	$TextEdit.text = ""
	
	var parent_node = get_parent()
	while parent_node != null:
		if parent_node.has_method("load_group_data"):
			parent_node.load_group_data()
			break
		parent_node = parent_node.get_parent()



func show_popup_for_editing(id, name, description):
	editing_id = id
	is_editing = true
	
	$LineEdit.text = name
	$TextEdit.text = description
#	$CreateButton.text = "Update"
	
	visible = true
	popup_with_animation()
	print("Editing group or subgroup with ID: ", editing_id)







