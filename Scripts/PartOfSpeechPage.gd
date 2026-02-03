extends Control

signal language_file_created(file_data)

onready var language_file_popup = $LanguageFilePopup
onready var tween = $LanguageFilePopup/Tween
onready var language_files_container = $ScrollContainer/VBoxContainer

onready var delete_confirmation_popup = preload("res://Scenes/DeleteConfirmationPopup.tscn").instance()


func _ready():
	DataManager.load_groups_data()
	
	add_child(delete_confirmation_popup)
	delete_confirmation_popup.hide()
	
	_load_language_files()
	
	for child in language_files_container.get_children():
		child.queue_free()
	
	for file_id in DataManager.language_files_data.keys():
		var file_data = DataManager.language_files_data[file_id]
		var language_file = preload("res://Scenes/LanguageFile.tscn").instance()
		
		language_file.set_language_file_data(file_id, file_data["name"])
		language_file.connect("language_file_pressed", self, "_on_LanguageFile_pressed")
		language_file.connect("edit_language_file_requested", self, "_on_EditLanguageFile_pressed")
		language_file.connect("delete_language_file", self, "_on_DeleteLanguageFile_pressed")
		
		language_files_container.add_child(language_file)


func _on_BackButton_pressed():
	hide()
#	queue_free()


func _on_CreateLanguageFileButton_pressed():
	language_file_popup.set_meta("file_id", null)
	$LanguageFilePopup/LineEdit.text = ""
	
	language_file_popup.show()
	language_file_popup.rect_position = (get_viewport_rect().size - language_file_popup.rect_size) / 2
	
	language_file_popup.rect_pivot_offset = language_file_popup.rect_size / 2
	language_file_popup.rect_scale = Vector2(0.1, 0.1)
	
	tween.interpolate_property(
		language_file_popup,
		"rect_scale",
		Vector2(0.1, 0.1),
		Vector2(1,1),
		0.2,
		Tween.TRANS_QUART,
		Tween.EASE_OUT
	)
	
	tween.start()


func _on_Cancel_pressed():
	tween.interpolate_property(
		language_file_popup,
		"rect_scale",
		Vector2(1,1),
		Vector2(0.1,0.1),
		0.2,
		Tween.TRANS_QUAD,
		Tween.EASE_IN
	)

	tween.start()

	yield(tween, "tween_completed")
	language_file_popup.hide()
	$LanguageFilePopup/LineEdit.text = ""



func _on_Create_pressed():
	var file_id = language_file_popup.get_meta("file_id", null)
	var new_name = $LanguageFilePopup/LineEdit.text
	
	
	if file_id != null and DataManager.language_files_data.has(file_id):
		DataManager.language_files_data[file_id]["name"] = new_name
		DataManager.save_groups_data()
		
		for language_file in language_files_container.get_children():
			if language_file.file_id == file_id:
				language_file.get_node("LanguageName").text = new_name
				print("LanguageFile updated successfully!")
				break
	
	else:
		file_id = str(OS.get_unix_time())
		var language_file = preload("res://Scenes/LanguageFile.tscn").instance()
		
		language_file.set_language_file_data(file_id, new_name)
		language_file.connect("delete_language_file", self, "_on_DeleteLanguageFile_pressed")
		language_file.connect("language_file_pressed", self, "_on_LanguageFile_pressed")
		language_file.connect("edit_language_file_requested", self, "_on_EditLanguageFile_pressed")
		
		language_files_container.add_child(language_file)
		language_files_container.queue_sort()
		
		DataManager.language_files_data[file_id] = {
			"id": file_id,
			"name": $LanguageFilePopup/LineEdit.text
		}
		DataManager.save_groups_data()
	
	var file_data = {
		"id": file_id,
		"name": $LanguageFilePopup/LineEdit.text
	}
	emit_signal("language_file_created", file_data)
	
	tween.interpolate_property(
		language_file_popup,
		"rect_scale",
		Vector2(1,1),
		Vector2(0.1,0.1),
		0.2,
		Tween.TRANS_QUAD,
		Tween.EASE_IN
	)
	
	tween.start()
	yield(tween, "tween_completed")
	language_file_popup.hide()
	language_file_popup.set_meta("file_id", null)
	$LanguageFilePopup/LineEdit.text = ""


func _on_LanguageFile_pressed(file_id):
	print("Opening LanguageFilesPage for ID: ", file_id)
	var language_files_page = preload("res://Scenes/LanguageFilesPage.tscn").instance()
	language_files_page.set_meta("file_id", file_id)
	
	get_tree().root.add_child(language_files_page)
	language_files_page.show()


func _on_EditLanguageFile_pressed(file_id):
	print("Opening LanguageFilePopup for editing ID: ", file_id)
	
	language_file_popup.show()
	language_file_popup.rect_position = (get_viewport_rect().size - language_file_popup.rect_size) / 2
	
	language_file_popup.rect_pivot_offset = language_file_popup.rect_size / 2
	language_file_popup.rect_scale = Vector2(0.1, 0.1)
	
	if not DataManager.language_files_data.has(file_id):
		print("Error: LanguageFile ID not found!")
		return
	
	var file_data = DataManager.language_files_data[file_id]
	language_file_popup.set_meta("file_id", file_id)
	$LanguageFilePopup/LineEdit.text = file_data["name"]
	
	tween.interpolate_property(
		language_file_popup,
		"rect_scale",
		Vector2(0.1, 0.1),
		Vector2(1,1),
		0.2,
		Tween.TRANS_QUART,
		Tween.EASE_OUT
	)
	
	tween.start()
	$LanguageFilePopup.show()


func _on_DeleteLanguageFile_pressed(file_id, file_name):
	print("Opening DeleteConfirmationPopup for: ", file_name)
	
	if delete_confirmation_popup.is_connected("delete_confirmed", self, "_on_ConfirmDeleteLanguageFile"):
		delete_confirmation_popup.disconnect("delete_confirmed", self, "_on_ConfirmDeleteLanguageFile")
	
	delete_confirmation_popup.connect("delete_confirmed", self, "_on_ConfirmDeleteLanguageFile")
	delete_confirmation_popup.show_popup(file_id, file_name, "language_file")


func _on_ConfirmDeleteLanguageFile(file_id):
	print("Confirmed Deletion for ID: ", file_id)
	
	for language_file in language_files_container.get_children():
		if language_file.file_id == file_id:
			language_file.queue_free()
			break
	
	if file_id in DataManager.language_files_data:
		DataManager.language_files_data.erase(file_id)
		DataManager.save_groups_data()
	
	delete_confirmation_popup.disconnect("delete_confirmed", self, "_on_ConfirmDeleteLanguageFile")



func _on_delete_confirmed(id):
	print("Confirmed deletion for ID: ", id)
	
	for child in language_files_container.get_children():
		if child.has_method("set_language_file_data") and child.file_id == id:
			print("Deleting LanguageFile: ", child.file_id)
			child.queue_free()
			break
	
	if id in DataManager.language_files_data:
		DataManager.language_files_data.erase(id)
		DataManager.save_groups_data()



func _load_language_files():
	for child in language_files_container.get_children():
		child.queue_free()
	
	for file_id in DataManager.language_files_data.keys():
		var file_data = DataManager.language_files_data[file_id]
		var language_file = preload("res://Scenes/LanguageFile.tscn").instance()
		
		language_file.set_language_file_data(file_id, file_data["name"])
		language_file.connect("language_file_pressed", self, "_on_LanguageFile_pressed")
		language_file.connect("edit_language_file_requested", self, "_on_EditLanguageFile_pressed")
		language_file.connect("delete_language_file", self, "_DeleteLanguageFile_pressed")
		
		language_files_container.add_child(language_file)


func _on_EditElement_requested(element_data: Dictionary):
	var language_file_pape = get_parent().get_node("LanguageFilesPage")
	if language_file_pape:
		language_file_pape.open_part_of_speech_popup_for_edit(element_data)





