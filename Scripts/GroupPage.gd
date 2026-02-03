extends Control

signal back_pressed(page_id)

var page_id = null

var current_page_id

onready var subgroups_container = $ScrollContainer/SubGroupsContainer
onready var flashcard_container = $ScrollContainer/SubGroupsContainer

onready var tween = $AddSubGroupPopup/Tween

export var flashcard_button_scene = preload("res://Scenes/FlashcardButton.tscn")
export var flashcard_edit_scene = preload("res://Scenes/FlashcardEdit.tscn")


export var group_button_scene = preload("res://Scenes/GroupButton.tscn")


const GroupButton = preload("res://Scripts/GroupButton.gd")


func reload_group():
	load_group_data()

func get_current_group_id():
	return page_id


func clear_subgroups_and_flashcards():
	
	for child in subgroups_container.get_children():
		child.queue_free()
	
	for child in flashcard_container.get_children():
		child.queue_free()


func delete_subgroup(subgroup_id):
	if DataManager.groups_data.has(str(page_id)) and DataManager.groups_data[str(page_id)].has("subgroups"):
		var subgroups = DataManager.groups_data[str(page_id)]["subgroups"]
		for i in range(subgroups.size()):
			if subgroups[i]["id"] == subgroup_id:
				subgroups.remove(i)
				break
		DataManager.save_groups_data()


func delete_flashcard(flashcard_id):
	if DataManager.groups_data.has(str(page_id)) and DataManager.groups_data[str(page_id)].has("flashcards"):
		var flashcards = DataManager.groups_data[str(page_id)]["flashcards"]
		for i in range(flashcards.size()):
			if flashcards[i]["id"] == flashcard_id:
				flashcards.remove(i)
				DataManager.save_groups_data()


func _ready():
	add_to_group("group_page_listeners")
	load_group_data()
	
	var popup_instance = preload("res://Scenes/AddGroupPopup.tscn").instance()
	popup_instance.connect("group_updated", self, "_on_subgroup_updated")
	
	
#	 SubPopup Centered
	var control_size = $".".rect_size
	var subpopup = $AddSubGroupPopup.rect_size
	var target_position = (control_size - subpopup) / 2
	
	$AddSubGroupPopup/Tween.interpolate_property(
		$AddSubGroupPopup,
		"rect_position",
		$AddSubGroupPopup.rect_position,
		target_position,
		0.0,
		Tween.TRANS_LINEAR,
		Tween.EASE_IN_OUT
	)




func load_group_data():
	clear_subgroups_and_flashcards()
	DataManager.load_groups_data()
	
	if DataManager.groups_data.has(str(page_id)):
		var data = DataManager.groups_data[str(page_id)]
		
		if data.has("flashcards"):
			for i in range(data["flashcards"].size() - 1, -1, -1):
				var flashcard = data["flashcards"][i]
				if flashcard:
					add_flashcard_button(flashcard)
	
		if data.has("subgroups"):
			for subgroup in data["subgroups"]:
				if subgroup and subgroup.get("parent_id") == str(page_id):
					add_subgroup_button(subgroup)
		
		if not data.has("subgroups"):
			data["subgroups"] = []
		
		if not data.has("flashcards"):
			data["flashcards"] = []
		
		for subgroup in data.get("subgroups", []):
			if subgroup and subgroup.get("parent_id") == str(page_id):
				add_subgroup_button(subgroup)
		
		for flashcard in data.get("flashcards", []):
			if flashcard:
				add_flashcard_button(flashcard)
	
	refresh_subgroups()


func add_subgroup_button(subgroup_data):
	var new_group_button = group_button_scene.instance()
	new_group_button.set_button_id(subgroup_data["id"])
	new_group_button.get_node("GroupName").text = subgroup_data["name"]
	new_group_button.get_node("GroupDescription").text = subgroup_data["description"]
	subgroups_container.add_child(new_group_button)
	sort_items()
	
	new_group_button.connect("button_pressed", self, "_on_group_button_pressed")
	new_group_button.connect("edit_group_button_pressed", self, "_on_edit_group_button_pressed", [subgroup_data])
#	print("Connected edit_group_button_pressed for ID: ", subgroup_data["id"])


func _on_edit_group_button_pressed(subgroup_data):
	print("Signal received: Editing subgroup with ID: ", subgroup_data["id"])
	
	DataManager.load_groups_data()
	
	var updated_subgroup_data = DataManager.find_group_by_id(subgroup_data["id"])
	if updated_subgroup_data == null:
		print("Error: Subgroup not found in DataManager, using existing data.")
		updated_subgroup_data = subgroup_data
	
	print("Editing subgroup - ID:", updated_subgroup_data["id"], " Name:", updated_subgroup_data["name"])
	
	var popup_instance = preload("res://Scenes/AddGroupPopup.tscn").instance()
	popup_instance.connect("group_updated", self, "_on_subgroup_updated")
	
	popup_instance.show_popup_for_editing(
		updated_subgroup_data["id"],
		updated_subgroup_data["name"],
		updated_subgroup_data["description"]
	)
	
	get_tree().root.add_child(popup_instance)


func add_flashcard_button(flashcard_data):
	var new_flashcard_button = flashcard_button_scene.instance()
	new_flashcard_button.flashcard_id = flashcard_data["id"]
	new_flashcard_button.flashcard_data = flashcard_data["data"]
	new_flashcard_button.page_id = page_id
	new_flashcard_button.update_flashcard_text()
	
	flashcard_container.add_child(new_flashcard_button)
	
	flashcard_container.move_child(new_flashcard_button, flashcard_container.get_child_count() - 1)
	
	new_flashcard_button.add_to_group("flashcard")
	sort_items()
	new_flashcard_button.connect("edit_flashcard_pressed", self, "_on_edit_flashcard")
	
	if SelectionManager.move_in_progress:
		for moved_card in SelectionManager.items_to_move["flashcards"]:
			if str(moved_card.get("id", "")) == str(flashcard_data.get("id", "")):
				new_flashcard_button.modulate.a = 0.5
			else:
				new_flashcard_button.modulate.a = 0.8




func set_page_id(id):
	page_id = id
	update_page()
#	load_group_data()


func update_page():
	$Label.text = "This is the page for Button ID: " + str(page_id)



func _on_CreateSubButton_pressed():
	print("All stored groups IDs: ", DataManager.groups_data.keys())
	print("current page_id: ", page_id)
	
	if not DataManager.groups_data.has(str(page_id)):
		print("Error: pade_id not found in group data: ", page_id)
		print("DataManager.groups_data: ", DataManager.groups_data)
		return
	
	if not DataManager.groups_data.has(str(page_id)):
		DataManager.groups_data[str(page_id)] = {
			"id": str(page_id),
			"name": "Unnamed Group",
			"description": "",
			"subgroups": [],
			"flashcards": []
		}
		DataManager.save_groups_data()
	
	var group_button_scene = preload("res://Scenes/GroupButton.tscn")
	var new_group_button = group_button_scene.instance()
	
#	var sub_group_id = str(page_id) + "." + str(subgroups_container.get_child_count() + 1)
#	var sub_group_id = str(page_id) + "." + str(OS.get_system_time_msecs())

	var sub_group_id = str(page_id) + "." + str(OS.get_unix_time())
	new_group_button.set_button_id(sub_group_id)
	
	subgroups_container.add_child(new_group_button)
	new_group_button.add_to_group("subgroup")
	sort_items()
	new_group_button.connect("button_pressed", self, "_on_group_button_pressed")
	
	$AddSubGroupPopup.hide()
	
	var subname_input = $AddSubGroupPopup/LineEdit
	var subdescription_input = $AddSubGroupPopup/TextEdit
	var name_label = new_group_button.get_node("GroupName")
	var description_label = new_group_button.get_node("GroupDescription")
	
	name_label.text = subname_input.text
	description_label.text = subdescription_input.text
	
	var subgroup_data = {
		"id": sub_group_id,
		"name": subname_input.text,
		"description": subdescription_input.text,
		"parent_id": str(page_id),
		"subgroups": [],
		"flashcards": []
	}
	
	
	if not DataManager.groups_data[str(page_id)].has("subgroups"):
		DataManager.groups_data[str(page_id)]["subgroups"] = []
	
	
	DataManager.groups_data[str(page_id)]["subgroups"].append(subgroup_data)
	
	DataManager.groups_data[str(sub_group_id)] = subgroup_data
	
	DataManager.save_groups_data()
	print("Saved groups data: ", DataManager.groups_data)



func _on_group_button_pressed(button_id):
	print("Subgroups Button pressed with ID:", button_id)
	get_parent().get_parent().open_group_page(button_id)



func _on_CancelSubButton_pressed():
	tween.interpolate_property(
		$AddSubGroupPopup,
		"rect_scale",
		Vector2(1,1),
		Vector2(0.1,0.1),
		0.3,
		Tween.TRANS_QUAD,
		Tween.EASE_IN
	)

	tween.start()

	yield(tween, "tween_completed")
	$AddSubGroupPopup.visible = false
	$AddSubGroupPopup/LineEdit.text = ""
	$AddSubGroupPopup/TextEdit.text = ""


func _on_BackButton_pressed():
	var tween = Tween.new()
	add_child(tween)
	tween.interpolate_property(
		self,
		"modulate:a",
		1,
		0,
		0.5,
		Tween.TRANS_LINEAR,
		Tween.EASE_IN_OUT
	)
	tween.connect("tween_completed", self, "_on_fade_out_completed")
#	tween.start()
	
	SelectionManager.clear_selection()
	get_tree().call_group("ui_listeners", "update_selection_bar")
	
	emit_signal("back_pressed", page_id)
	queue_free()



func _on_fade_out_completed():
	queue_free()

#Flashcards



func _on_AddFlashcard_pressed():
	self.visible = false
	print("GroupPage hidden")
	
#	var flashcard_id = str(page_id) + "." + str(flashcard_container.get_child_count() + 1)
#	var flashcard_id = str(page_id) + "." + str(OS.get_unique_id())
	var flashcard_id = str(page_id) + "." + str(OS.get_unix_time()) + "_" + str(randi() % 1000)
	
	var edit_flashcard = flashcard_edit_scene.instance()
	edit_flashcard.flashcard_id = flashcard_id
	edit_flashcard.connect("data_saved", self, "_on_flashcard_saved")
	edit_flashcard.connect("edit_canceled", self, "_on_edit_canceled")
	
	edit_flashcard.connect("data_saved", self, "_on_flashcard_saved")
	edit_flashcard.connect("edit_canceled", self, "_on_edit_canceled")
	get_tree().root.add_child(edit_flashcard)


const FlashcardButton = preload("res://Scripts/FlashcardButton.gd")


func _on_flashcard_saved(flashcard_data, flashcard_id):
	self.visible = true
	
	flashcard_data["group_id"] = str(page_id)
	
	var new_flashcard = {
		"id": flashcard_id,
		"data": flashcard_data
	}
	
	if not DataManager.groups_data.has(str(page_id)):
		DataManager.groups_data[str(page_id)] = {
			"id": str(page_id),
			"name": "Unnamed Group",
			"description": "",
			"subgroups": [],
			"flashcards": []
		}
	
	if not DataManager.groups_data[str(page_id)].has("flashcards"):
		DataManager.groups_data[str(page_id)]["flashcards"] = []
	
	var flashcards = DataManager.groups_data[str(page_id)]["flashcards"]
	var updated_flashcards = []
	var found = false
	
	for card in flashcards:
		if card.has("id") and str(card["id"]) == str(flashcard_id):
			updated_flashcards.append(new_flashcard)
			found = true
		else:
			updated_flashcards.append(card)
	if not found:
		updated_flashcards.append(new_flashcard)
	
	DataManager.groups_data[str(page_id)]["flashcards"] = updated_flashcards
	
	if not flashcard_data.has("word_type_color"):
		flashcard_data["word_type_color"] = "FFFFFF"
	if not flashcard_data.has("word_type_text"):
		flashcard_data["word_type_text"] = "None"
	
	DataManager.save_groups_data()
	
	var flashcard_button = preload("res://Scenes/FlashcardButton.tscn").instance()
	flashcard_button.flashcard_id = flashcard_id
	flashcard_button.flashcard_data = flashcard_data
	flashcard_button.page_id = page_id
	flashcard_button.update_flashcard_text()
	$ScrollContainer/SubGroupsContainer.add_child(flashcard_button)


func _on_edit_canceled():
	self.visible = true
	print("Edit canceled.")


func _on_edit_flashcard(flashcard_id):
	for child in flashcard_container.get_children():
		if child is FlashcardButton and  str(child.flashcard_id) == str(flashcard_id):
			print("Child properties: ", child)
			
			var edit_flashcard = flashcard_edit_scene.instance()
			edit_flashcard.flashcard_id = flashcard_id
			edit_flashcard.flashcard_data = child.flashcard_data
			print("Flashcard data being passed:", child.flashcard_data)
			
			edit_flashcard.connect("data_saved", self, "_on_flashcard_saved")
			edit_flashcard.connect("edit_canceled", self, "_on_edit_canceled")

			get_tree().root.add_child(edit_flashcard)
			self.visible = false
			return
	print("flashcard_id", flashcard_id)



func open_flashcard_page(flashcar_data):
	var flashcard_page_scene = preload("res://Scenes/FlashcardPage.tscn")
	var flashcard_page = flashcard_page_scene.instance()
	
	flashcard_page.set_flashcard_data(flashcar_data)
	flashcard_page.connect("back_button_pressed", self, "_on_FlashcardPage_back_button_pressed")
	
	get_tree().root.add_child(flashcard_page)
	self.visible = false


func _on_FlashcardPage_back_button_pressed():
	self.visible = true
	load_group_data()



func sort_items():
	var children = $ScrollContainer/SubGroupsContainer.get_children()
	
	var subgroups = []
	var flashcards = []
	
	for child in children:
		if child.is_in_group("subgroup"):
			subgroups.append(child)
		elif child.is_in_group("flashcard"):
			flashcards.append(child)
	
	for group in subgroups:
		subgroups_container.move_child(group, subgroups_container.get_children().size())
	
	for flashcard in flashcards:
		subgroups_container.move_child(flashcard, subgroups_container.get_children().size())



func _sort_items(a, b):
	
	if a.is_in_group("subgroup") and not b.is_in_group("subgroup"):
		return true
	
	elif not a.is_in_group("subgroup") and b.is_in_group("subgroup"):
		return false
	
	else:
		return a.get_index() < b.get_index()


func _on_subgroup_updated():
	print("Subgroup updated refreshing...")
	refresh_subgroups()
	get_tree().call_group("ui_listeners", "refresh_ui")


func refresh_subgroups():
#	print("Refreshing Subgroups and Flashcards...")
	
	DataManager.load_groups_data()
	
	for child in subgroups_container.get_children():
		child.queue_free()
	
	for child in flashcard_container.get_children():
		child.queue_free()
	
	if DataManager.groups_data.has(str(page_id)):
		var data = DataManager.groups_data[str(page_id)]
		if data.has("subgroups"):
			for subgroup in data["subgroups"]:
				add_subgroup_button(subgroup)
		else:
			print("No subgroups found for ", page_id)
	else:
		print("Error: page_id not found in groups_data: ", page_id)
	
	if DataManager.groups_data.has(str(page_id)):
		var data = DataManager.groups_data[str(page_id)]
		if data.has("flashcards"):
			for flashcard in data["flashcards"]:
				add_flashcard_button(flashcard)








