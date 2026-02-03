extends Control


onready var part_of_speech_popup = $PartOfSpeechPopup
onready var tween = $PartOfSpeechPopup/Tween
onready var palette_popup = $PalettePopup
onready var eg_part_of_speech = $PartOfSpeechPopup/TextureRect
onready var part_of_speech_elements_container = $ScrollContainer/VBoxContainer

var selected_color = Color("FFFFFF")
var file_id = null

onready var delete_confirmation_popup = preload("res://Scenes/DeleteConfirmationPopup.tscn").instance()

var editing_element = null


func _ready():
	add_child(delete_confirmation_popup)
	delete_confirmation_popup.hide()
	
	for child in part_of_speech_elements_container.get_children():
		if not child.is_connected("edit_element_requested", self, "_on_EditElement_requested"):
			child.connect("edit_element_requested", self, "_on_EditElement_requested")
		
		if not child.is_connected("delete_element_requested", self, "_on_DeleteElement_requested"):
			child.connect("delete_element_requested", self, "_on_DeleteElement_requested")
	
	file_id = get_meta("file_id")
	if file_id and DataManager.language_files_data.has(file_id):
		var file_data = DataManager.language_files_data[file_id]
		print("Opened LanguageFilesPage for: ", file_data["name"])
		
		if "parts_of_speech" in file_data:
			for part_data in file_data["parts_of_speech"]:
				var part_of_speech_element = preload("res://Scenes/PartOfSpeechElement.tscn").instance()
				part_of_speech_element.get_node("Label").text = part_data["name"]
				part_of_speech_element.get_node("element").modulate = Color(part_data["color"])
				
				part_of_speech_element.set_element_data(part_data)
				
				if not part_of_speech_element.connect("edit_element_requested", self, "_on_EditElement_requested"):
					part_of_speech_element.connect("edit_element_requested", self, "_on_EditElement_requested")
				
				if not part_of_speech_element.is_connected("delete_element_requested", self, "_on_DeleteElement_requested"):
					part_of_speech_element.connect("delete_element_requested", self, "_on_DeleteElement_requested")
				
				part_of_speech_elements_container.add_child(part_of_speech_element)
	
#	add_child(delete_confirmation_popup)
#	delete_confirmation_popup.hide()


func _process(delta):
	$PartOfSpeechPopup/Label.text = $PartOfSpeechPopup/LineEdit.text



func _on_AddPartOfSpeechButton_pressed():
	part_of_speech_popup.show()
	part_of_speech_popup.rect_position = (part_of_speech_popup.get_viewport_rect().size - part_of_speech_popup.rect_size) / 2
	part_of_speech_popup.rect_pivot_offset = part_of_speech_popup.rect_size / 2
	
	tween.interpolate_property(
		part_of_speech_popup,
		"rect_scale",
		Vector2(0.1, 0.1),
		Vector2(1,1),
		0.2,
		Tween.TRANS_QUART,
		Tween.EASE_OUT
	)
	
	tween.start()



func _on_Add_pressed():
	var updated_name = $PartOfSpeechPopup/LineEdit.text
	var updated_color = selected_color.to_html()
	
	if editing_element != null:
		
		if file_id in DataManager.language_files_data:
			var parts_list = DataManager.language_files_data[file_id].get("parts_of_speech", [])
			for i in range(parts_list.size()):
				if parts_list[i] == editing_element:
					parts_list[i]["name"] = updated_name
					parts_list[i]["color"] = updated_color
					editing_element = parts_list[i]
					break
		
		for child in part_of_speech_elements_container.get_children():
			if child.element_data == editing_element:
				child.set_element_data(child.element_data)
				break
				
		DataManager.save_groups_data()
		
		editing_element = null
		
	else:
		var part_of_speech_element = preload("res://Scenes/PartOfSpeechElement.tscn").instance()
		var part_of_speech_label = part_of_speech_element.get_node("Label")
		
		part_of_speech_element.get_node("element").modulate = selected_color
		part_of_speech_label.text = $PartOfSpeechPopup/LineEdit.text
		
		var new_data = {
			"name": updated_name,
			"color": updated_color
		}
		
		
		if file_id in DataManager.language_files_data:
			if not "parts_of_speech" in DataManager.language_files_data[file_id]:
				DataManager.language_files_data[file_id]["parts_of_speech"] = []
				
			DataManager.language_files_data[file_id]["parts_of_speech"].append(new_data)
			DataManager.save_groups_data()
	
	
		if not part_of_speech_element.is_connected("delete_element_requested", self, "_on_DeleteElement_requested"):
			part_of_speech_element.connect("delete_element_requested", self, "_on_DeleteElement_requested")
	
		part_of_speech_element.set_element_data(new_data)
		part_of_speech_element.connect("edit_element_requested", self, "_on_EditElement_requested")
		part_of_speech_elements_container.add_child(part_of_speech_element)
	
	
	tween.interpolate_property(
		part_of_speech_popup,
		"rect_scale",
		Vector2(1,1),
		Vector2(0.1,0.1),
		0.2,
		Tween.TRANS_QUAD,
		Tween.EASE_IN
	)

	tween.start()

	yield(tween, "tween_completed")
	part_of_speech_popup.hide()
	$PartOfSpeechPopup/LineEdit.text = ""
	eg_part_of_speech.modulate = Color("FFFFFF")
	selected_color = Color("FFFFFF")
	
	var element_data = get_meta("element_data", {})
	var new_name = $PartOfSpeechPopup/LineEdit.text
	var new_color = $PartOfSpeechPopup/TextureRect.modulate



func _on_Cancel_pressed():
	tween.interpolate_property(
		part_of_speech_popup,
		"rect_scale",
		Vector2(1,1),
		Vector2(0.1,0.1),
		0.2,
		Tween.TRANS_QUAD,
		Tween.EASE_IN
	)

	tween.start()

	yield(tween, "tween_completed")
	part_of_speech_popup.hide()
	$PartOfSpeechPopup/LineEdit.text = ""
	eg_part_of_speech.modulate = Color("FFFFFF")



func _on_BackButton_pressed():
	hide()
	queue_free()



func _on_Color_pressed():
	palette_popup.show()
	palette_popup.rect_position = (palette_popup.get_viewport_rect().size - palette_popup.rect_size) / 2
	palette_popup.rect_pivot_offset = palette_popup.rect_size / 2
	
	tween.interpolate_property(
		palette_popup,
		"rect_scale",
		Vector2(0.1, 0.1),
		Vector2(1,1),
		0.2,
		Tween.TRANS_QUART,
		Tween.EASE_OUT
	)
	
	tween.start()



func _on_CancelPalettePopup_pressed():
	close_palette_popup()


func close_palette_popup():
	tween.interpolate_property(
		palette_popup,
		"rect_scale",
		Vector2(1,1),
		Vector2(0.1,0.1),
		0.2,
		Tween.TRANS_QUAD,
		Tween.EASE_IN
	)

	tween.start()

	yield(tween, "tween_completed")
	palette_popup.hide()


func _on_FFFACD_pressed():
	selected_color = Color("FFFACD")
	eg_part_of_speech.modulate = selected_color
	close_palette_popup()



func _on_FFDAB9_pressed():
	selected_color = Color("FFDAB9")
	eg_part_of_speech.modulate = selected_color
	close_palette_popup()


func _on_A7C7E7_pressed():
	selected_color = Color("A7C7E7")
	eg_part_of_speech.modulate = selected_color
	close_palette_popup()


func _on_98FB98_pressed():
	selected_color = Color("98FB98")
	eg_part_of_speech.modulate = selected_color
	close_palette_popup()


func _on_D8BFD8_pressed():
	selected_color = Color("D8BFD8")
	eg_part_of_speech.modulate = selected_color
	close_palette_popup()


func _on_B0E0E6_pressed():
	selected_color = Color("B0E0E6")
	eg_part_of_speech.modulate = selected_color
	close_palette_popup()


func _on_F08080_pressed():
	selected_color = Color("F08080")
	eg_part_of_speech.modulate = selected_color
	close_palette_popup()


func _on_FFC0CB_pressed():
	selected_color = Color("FFC0CB")
	eg_part_of_speech.modulate = selected_color
	close_palette_popup()


func _on_D2B48C_pressed():
	selected_color = Color("D2B48C")
	eg_part_of_speech.modulate = selected_color
	close_palette_popup()


func _on_C5E17A_pressed():
	selected_color = Color("C5E17A")
	eg_part_of_speech.modulate = selected_color
	close_palette_popup()


func _on_FFFFF0_pressed():
	selected_color = Color("FFFFF0")
	eg_part_of_speech.modulate = selected_color
	close_palette_popup()


func _on_D3D3D3_pressed():
	selected_color = Color("D3D3D3")
	eg_part_of_speech.modulate = selected_color
	close_palette_popup()


func _on_C3B1E1_pressed():
	selected_color = Color("C3B1E1")
	eg_part_of_speech.modulate = selected_color
	close_palette_popup()


func _on_B0C4DE_pressed():
	selected_color = Color("B0C4DE")
	eg_part_of_speech.modulate = selected_color
	close_palette_popup()


func _on_D1E231_pressed():
	selected_color = Color("D1E231")
	eg_part_of_speech.modulate = selected_color
	close_palette_popup()


func _on_EditElement_requested(element_data):
	print("Received edit reques with data: ", element_data)
	
	if not element_data or not element_data.has("name") or not element_data.has("color"):
		print("Error: Received invalid element_data!")
		return
	
	
	editing_element = element_data
	
	part_of_speech_popup.show()
	part_of_speech_popup.rect_position = (part_of_speech_popup.get_viewport_rect().size - part_of_speech_popup.rect_size) / 2
	part_of_speech_popup.rect_pivot_offset = part_of_speech_popup.rect_size / 2
	
	tween.interpolate_property(
		part_of_speech_popup,
		"rect_scale",
		Vector2(0.1, 0.1),
		Vector2(1,1),
		0.2,
		Tween.TRANS_QUART,
		Tween.EASE_OUT
	)
	
	tween.start()
	
	$PartOfSpeechPopup/LineEdit.text = element_data["name"]
	$PartOfSpeechPopup/TextureRect.modulate = Color(element_data["color"])


func _on_DeleteElement_requested(element_data):
	var element_name = element_data["name"]
	delete_confirmation_popup.show_popup(element_data, element_name, "part_of_speech_element")
	delete_confirmation_popup.connect("delete_confirmed", self, "_on_ConfirmDeleteElement")


func _on_ConfirmDeleteElement(element_data):
	for child in part_of_speech_elements_container.get_children():
		if child.element_data == element_data:
			part_of_speech_elements_container.remove_child(child)
			child.queue_free()
			break
	
	if file_id in DataManager.language_files_data:
		var parts_list = DataManager.language_files_data[file_id].get("parts_of_speech", [])
		for i in range(parts_list.size()):
			if parts_list[i] == element_data:
				parts_list.remove(i)
				break
		DataManager.save_groups_data()





