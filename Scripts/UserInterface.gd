extends Control


#var texture_rect: TextureRect

onready var animation_player = $AnimationPlayer
onready var overlay = $Overlay/ColorRect
onready var color_picker = $ColorPicker
onready var overlay_tween = $OverlayTween
onready var tween = $Tween

export var groupbutton_scene : PackedScene = preload("res://Scenes/GroupButton.tscn")
export var add_group_popup_scene : PackedScene = preload("res://Scenes/AddGroupPopup.tscn")
var group_popup_instance = null

onready var vbox_container = $ScrollContainer/VBoxContainer

onready var pages_container = $ControlPages

onready var practice_popup = $PracticePopup
onready var practice_popup_tween = $PracticePopup/PracticePopupTween

var menu_open = false

var texture_rects = []

export var popup_scene : PackedScene = preload("res://Scenes/AddGroupPopup.tscn")
var popup_instance = popup_scene.instance()


var delete_popup_scene = preload("res://Scenes/DeleteConfirmationPopup.tscn")
var delete_popup_instance = null

onready var selection_bar = $SelectionBar

onready var properties_popup = $PropertiesPopup

onready var move_here_button = $MoveHereButton

var current_group_id = null

var is_flashcard_disabled = false




func _ready():
	add_to_group("ui_listeners")
	DataManager.load_groups_data()
	get_tree().call_group("group_buttons", "refresh_checkbox_state")
	refresh_all_checkboxes()
	
	for group_id in DataManager.groups_data:
		var group = DataManager.find_group_by_id(group_id)
		if group and not group.has("checked"):
			group["checked"] = false
	
	print("Data loaded at startup: ", DataManager.groups_data)
	refresh_ui()
	
	DataManager.connect("group_checked_status_changed", self, "_on_group_checked_changed")
	
	var part_of_speech_page = preload("res://Scenes/PartOfSpeechPage.tscn").instance()
	part_of_speech_page.connect("language_file_created", self, "_on_LanguageFile_created")
	
	
	connect("back_pressed", self, "_on_back_pressed")
	popup_instance.connect("group_updated", self, "_on_group_updated")
	
	delete_popup_instance = delete_popup_scene.instance()
	add_child(delete_popup_instance)
	delete_popup_instance.visible = false
	
	delete_popup_instance.rect_position = (rect_size - delete_popup_instance.rect_size) / 2
	
	
	for group_id in DataManager.groups_data:
		var group_data = DataManager.groups_data[group_id]
		var new_groupbutton = groupbutton_scene.instance()
		new_groupbutton.set_button_id(group_id)
		new_groupbutton.get_node("GroupName").text = group_data["name"]
		new_groupbutton.get_node("GroupDescription").text = group_data["description"]
#		vbox_container.add_child(new_groupbutton)
		new_groupbutton.connect("button_pressed", self, "_on_group_button_pressed")
		new_groupbutton.connect("deletion_completed", self, "update_after_deletion")
	
	
	# Popup Centered
	var control_size = $".".rect_size
	var popup_size = popup_instance.rect_size
	var target_position = (control_size - popup_size) / 2
	var tween_centered = popup_instance.get_node("Tween")
	
	tween_centered.interpolate_property(
		popup_instance,
		"rect_position",
		popup_instance.rect_position,
		target_position,
		0.0,
		Tween.TRANS_LINEAR,
		Tween.EASE_IN_OUT
	)
	
	
#	Add Group Popup
	add_child(popup_instance)
	var create_button = popup_instance.get_node("CreateButton")
	create_button.connect("pressed", self, "_on_CreateButton_pressed")
	
#	Back Button
	var back_scene = preload("res://Scenes/GroupPage.tscn")
	var back_instance = back_scene.instance()
	var back_button = back_instance.get_node("BackButton")
	back_button.connect("pressed", self, "_on_BackButton_pressed")
	
#	Theme
	texture_rects.append($TextureRect4)
	texture_rects.append($AppBar/TextureRect4)
	texture_rects.append($Buttons/SettingsButton)
	texture_rects.append($Buttons/AddGroupButton)
	texture_rects.append($Settings/SettingsBar/Control/TextureRect2)
	texture_rects.append($Buttons/SettingsButtons/Control4/BackButton)
	
	for texture_rect in texture_rects:
		texture_rect.modulate = Color("9687c9")
	
	color_picker.color = Color("9687c9")
	
	$Settings/Options/Control3/ThemeColor.modulate = Color("9687c9")
	
	
#	Night Mode
	backgrounds.append($Buttons/SettingsButtons/Control4/Circle)
	backgrounds.append($UserInterface/ColorRect)
	backgrounds.append($Settings/SettingMenu/Control2/Menu/ColorRect)
	
	
	
	$Buttons/AddGroupButton.connect("pressed", self, "_on_add_group_button_pressed")
	group_popup_instance = add_group_popup_scene.instance()
	
	if group_popup_instance:
		add_child(group_popup_instance)
	
	selection_bar.rect_position.y = -selection_bar.rect_size.y



func _on_add_group_button_pressed():
	if group_popup_instance:
		group_popup_instance.visible = true
		group_popup_instance.popup_with_animation()


func _on_group_updated():
	print("Signal received : Group updated, refreshing UI...")
	refresh_ui()
	for page in pages_container.get_children():
		if page.has_method("refresh_subgroups"):
			page.refresh_subgroups()




func _on_TextureButton_pressed():
	if menu_open:
		animation_player.play("CloseMenu")
		menu_open = false
		
	
	else:
		overlay.visible = true
		animation_player.play("OpenMenu")
		menu_open = true

func _on_AnimationPlayer_animation_finished(anim_name):
	if anim_name == "CloseMenu":
		overlay.visible = false

func _on_ColorRect2_gui_input(event):
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and event.pressed:
		if menu_open:
			animation_player.play("CloseMenu")
			menu_open = false

# Night Mode Starts

var backgrounds = []

func _on_NMCheckButton_toggled(button_pressed):
	for background in backgrounds:
		if button_pressed:
			background.modulate = Color("424242")
			$AnimationPlayer.play("NightModeButtonON")
		else:
			background.modulate = Color("ffffff")
			$AnimationPlayer.play("NightModeButtonOFF")
# Night Mode Ends
#ede7f6

func _on_TICheckButton_toggled(button_pressed):
	if button_pressed:
		$AnimationPlayer.play("TouchIndicatorButtonON")
	else:
		$AnimationPlayer.play("TouchIndicatorButtonOFF")


func _on_ChangeColorButton_pressed():
	color_picker.visible = true


func _on_ColorPicker_color_changed(color):
	for texture_rect in texture_rects:
		texture_rect.modulate = color
	$Settings/Options/Control3/ThemeColor.modulate = color



func _on_BackButton_pressed():
	$AnimationPlayer.play("CloseMenu")
	menu_open = false



#Touch Indicator Starts
func _input(event):
	if event is InputEventMouseButton and event.pressed:
		var touch_effect = $TouchEffectContainer/CanvasLayer/TouchEffect
		touch_effect.global_position = event.position
		$AnimationPlayer.play("TouchIndicator")
#Touch Indicator Ends



#Groups Start


func _on_CreateButton_pressed():
	var name_input = popup_instance.get_node("LineEdit")
	var description_input = popup_instance.get_node("TextEdit")
	
	var new_groupbutton = groupbutton_scene.instance()
#	vbox_container.add_child(new_groupbutton)
	
	var name_label = new_groupbutton.get_node("GroupName")
	var description_label = new_groupbutton.get_node("GroupDescription")
	name_label.text = name_input.text
	description_label.text = description_input.text
	
	
	button_count += 1
	new_groupbutton.set_button_id(button_count)
	new_groupbutton.connect("button_pressed",self, "_on_group_button_pressed")
	
	
	var group_id = str(button_count)
	DataManager.groups_data[group_id] = {
		"id": group_id,
		"name": name_input.text,
		"description": description_input.text,
		"subgroups": [],
		"flashcards": [],
		"checked": false
	}
	DataManager.save_groups_data()
	print("New group created successfully: ", DataManager.groups_data[group_id])




#Group Page


var button_count = 0


func _on_group_button_pressed(button_id):
	open_group_page(button_id)
	print("Button pressed  with ID:", button_id)


func open_group_page(button_id):
	current_group_id = str(button_id)
	check_move_here_validity()
	
	var page_scene = preload("res://Scenes/GroupPage.tscn")
	var new_page = page_scene.instance()
	new_page.set_page_id(button_id)
	new_page.name = "GroupPage_" + str(button_id)
	pages_container.add_child(new_page)
	new_page.load_group_data()
	
	new_page.connect("back_pressed", self, "_on_back_pressed")
	
#	var tween_new = Tween.new()
#	pages_container.add_child(tween_new)
#	tween_new.interpolate_property(
#		new_page,
#		"modulate:a",
#		0,
#		1,
#		0.5,
#		Tween.TRANS_LINEAR,
#		Tween.EASE_IN_OUT
#	)
#	tween_new.start()
	print("Page added with ID:", button_id)


func _on_back_pressed(page_id):
	print("Back Signal received from page ID: ", page_id)
	refresh_ui()
	
#	for page in pages_container.get_children():
#		if page.has_method("load_group_data"):
#			page.load_group_data()
	
	for page in pages_container.get_children():
		if page.name == "GroupPage_" + str(page_id):
			page.queue_free()
			break
	
	yield(get_tree(), "idle_frame")
	
	if pages_container.get_child_count() > 0:
		var latest_page = pages_container.get_child(pages_container.get_child_count() - 1)
		if latest_page.has_method("get_current_group_id"):
			current_group_id = latest_page.get_current_group_id()
		else:
			current_group_id = null
	else:
		current_group_id = null
	
	check_move_here_validity()


func on_BackButton_pressed():
	if pages_container.get_child_count() > 0:
		var current_page = pages_container.get_child(pages_container.get_child_count() - 1)
		
		current_page._on_BackButton_pressed()



func update_after_deletion(deleted_id):
	for child in vbox_container.get_children():
		if child.button_id == deleted_id:
			child.queue_free()
			break
	DataManager.load_groups_data()
	refresh_ui()


func refresh_ui():
	
	DataManager.load_groups_data()
	
	var sorted_group_ids = []
	
	for group_id in DataManager.groups_data:
		var group = DataManager.groups_data[group_id]
		if not group.has("parent_id") or group["parent_id"] == "" or group["parent_id"] == null:
			sorted_group_ids.append(group_id)
	
	for child in vbox_container.get_children():
		child.queue_free()
	
	if SelectionManager.move_in_progress and SelectionManager.items_to_move["groups"].size() == 1:
		var moved_id = SelectionManager.items_to_move["groups"][0]
		var moved_group_data = DataManager.find_group_by_id(moved_id)
		if moved_group_data and (not moved_group_data.has("parent_id") or moved_group_data["parent_id"] == "" or moved_group_data["parent_id"] == null):
			if sorted_group_ids.has(moved_id):
				sorted_group_ids.erase(moved_id)
			sorted_group_ids.append(moved_id)
	
	for group_id in sorted_group_ids:
		var group_data = DataManager.groups_data[group_id]
		
		var new_groupbutton = groupbutton_scene.instance()
		new_groupbutton.set_button_id(group_data["id"])
		
		new_groupbutton.get_node("GroupName").text = group_data["name"]
		new_groupbutton.get_node("GroupDescription").text = group_data["description"]
		
		vbox_container.add_child(new_groupbutton)
		
		new_groupbutton.connect("button_pressed", self, "_on_group_button_pressed")
		new_groupbutton.connect("deletion_completed", self, "update_after_deletion")



func _on_PartOfSpeechButton_pressed():
	var part_of_speech_page = preload("res://Scenes/PartOfSpeechPage.tscn")
	var part_of_speech = part_of_speech_page.instance()
	get_tree().root.add_child(part_of_speech)


func _on_LanguageFile_created(file_data):
	var flashcard_edit = get_node("FlashcardEdit")
	flashcard_edit.add_language_file_to_container(file_data)


func refresh_groups():
	var container = $ScrollContainer/VBoxContainer
	
	for child in container.get_children():
		child.queue_free()
	
	DataManager.load_groups_data()
	
	for group_id in DataManager.groups_data.keys():
		var group = DataManager.groups_data[group_id]
		if not group.has("parent_id"):
			add_group_button(group)


func add_group_button(group_data):
	var container = $ScrollContainer/VBoxContainer
	
	if group_data.has("parent_id") and group_data["parent_id"] != "":
#		print("Skipping subgroup in add_group_button: ", group_data["id"])
		return
	
	for child in container.get_children():
		if child is Control and child.has_method("set_button_id") and child.button_id == group_data["id"]:
			return
	
	var new_group_button = preload("res://Scenes/GroupButton.tscn").instance()
	
	new_group_button.set_button_id(group_data["id"])
	new_group_button.get_node("GroupName").text = group_data["name"]
	new_group_button.get_node("GroupDescription").text = group_data["description"]
	
	new_group_button.add_to_group("group_buttons")
	
	container.add_child(new_group_button)
	new_group_button.connect("button_pressed", self, "_on_group_button_pressed")



func _on_PracticeButton_pressed():
	practice_popup.show()
	practice_popup.rect_position = (get_viewport_rect().size - practice_popup.rect_size) / 2
	
	practice_popup.rect_pivot_offset = practice_popup.rect_size / 2
	
	practice_popup_tween.interpolate_property(
		practice_popup,
		"rect_scale",
		Vector2(0.1, 0.1),
		Vector2(1,1),
		0.2,
		Tween.TRANS_QUART,
		Tween.EASE_OUT
	)

	practice_popup_tween.start()



func _on_group_checked_changed():
	if PracticeManager.current_selection == "CheckedGroups":
		PracticeManager.refresh_checked_cards()



func refresh_all_checkboxes():
	for child in vbox_container.get_children():
		if child.has_method("refresh_checkbox_state"):
			child.refresh_checkbox_state()



func _on_ResetButton_pressed():
	DataManager.delete_all_flashcards()
	refresh_ui()



func update_selection_bar():
	var bar_height = selection_bar.rect_size.y
	var visible_pos = Vector2(selection_bar.rect_position.x, 0)
	var hidden_pos = Vector2(selection_bar.rect_position.x, -bar_height)
	
	tween.stop_all()
	
	var has_selection = SelectionManager.selected_group_ids.size() > 0 or SelectionManager.selected_flashcards_ids.size() > 0
	
	
	if has_selection:
		SelectionManager.selection_mode = true
		tween.interpolate_property(
			selection_bar,
			"rect_position",
			selection_bar.rect_position,
			visible_pos,
			0.3,
			Tween.TRANS_SINE,
			Tween.EASE_OUT
		)
	else:
		SelectionManager.selection_mode = false
		tween.interpolate_property(
			selection_bar,
			"rect_position",
			selection_bar.rect_position,
			hidden_pos,
			0.3,
			Tween.TRANS_SINE,
			Tween.EASE_IN
		)
	tween.start()


func _on_PropertiesButton_pressed():
	properties_popup.show()
	
	tween.interpolate_property(
		properties_popup,
		"rect_scale",
		Vector2(0.1, 0.1),
		Vector2(1,1),
		0.2,
		Tween.TRANS_QUART,
		Tween.EASE_OUT
	)
	
	tween.start()


func _on_DeleteButton_pressed():
	var popup = delete_popup_scene.instance()
	get_tree().root.add_child(popup)
	popup.show_popup(null, "selected_items", "selection")
	popup.connect("delete_confirmed", self, "_on_delete_confirmed")


func _on_delete_confirmed():
	for group_id in SelectionManager.selected_group_ids:
			DataManager.delete_group(str(group_id))
			print("Deleted group: ", group_id)
	
	for flashcard_id in SelectionManager.selected_flashcards_ids:
		for group_id in DataManager.groups_data:
			var group = DataManager.find_group_by_id(group_id)
			if group and group.has("flashcards"):
				var flashcards = group["flashcards"]
				for i in range(flashcards.size()):
					if str(flashcards[i]["id"]) == str(flashcard_id):
						DataManager.delete_flashcard(group_id, flashcard_id)
						print("Deleted flashcard: ", flashcard_id)
						break
	
	DataManager.save_groups_data()
	SelectionManager.clear_selection()
	update_selection_bar()
	refresh_ui()
	get_tree().call_group("group_pages", "reload_group")



func _on_MoveToButton_pressed():
	SelectionManager.move_in_progress = true
	SelectionManager.begin_move()
	SelectionManager.capture_selected_items()
	
	var bar_height = selection_bar.rect_size.y
	var hidden_pos = Vector2(selection_bar.rect_position.x, -bar_height)
	
	tween.stop_all()
	
	tween.interpolate_property(
		selection_bar,
		"rect_position",
		selection_bar.rect_position,
		hidden_pos,
		0.3,
		Tween.TRANS_SINE,
		Tween.EASE_IN
	)
	tween.start()
	
	for button in get_tree().get_nodes_in_group("group_buttons"):
		if button.has_method("_set_disabled"):
			button._set_disabled(true)
	
	
	for button in get_tree().get_nodes_in_group("flashcard_buttons"):
		var card_node = button.get_parent()
	
		if card_node.has_method("get_flashcard_id"):
			var id = card_node.get_flashcard_id()
			button.modulate = Color("ace357")
			if SelectionManager.selected_flashcards_ids.has(id):
				card_node.modulate.a = 0.5
			else:
				card_node.modulate.a = 0.8
	
	is_flashcard_disabled = true
	move_here_button.visible = true
	
	if pages_container.get_child_count() > 0:
		var latest_page = pages_container.get_child(pages_container.get_child_count() - 1)
		if latest_page.has_method("get_current_group_id"):
			current_group_id = latest_page.get_current_group_id()
	
	SelectionManager.clear_selection()
	check_move_here_validity()



func _on_MoveHereButton_pressed():
	var target_group_id = null
	
	var current_page = _get_latest_group_page()
	if current_page != null and current_page.has_method("get_current_group_id"):
		target_group_id = str(current_page.get_current_group_id())
	
	if target_group_id != null and not DataManager.groups_data.has(target_group_id):
		return
	
	var moved_groups = []
	for group_id in SelectionManager.items_to_move["groups"]:
		if str(group_id) == str(target_group_id):
			continue
			
		var group = DataManager.find_group_by_id(group_id)
		if group:
			moved_groups.append(group_id)
			
			if group.has("parent_id") and group["parent_id"] != null and group["parent_id"] != "":
				var old_parent_id = group["parent_id"]
				if DataManager.groups_data.has(old_parent_id):
					var parent_group = DataManager.groups_data[old_parent_id]
					if parent_group.has("subgroups"):
						var updated_subgroups = []
						for sub in parent_group["subgroups"]:
							if sub.has("id") and str(sub["id"]) != str(group_id):
								updated_subgroups.append(sub)
						parent_group["subgroups"] = updated_subgroups
				
				group["parent_id"] = target_group_id
				
				if target_group_id == null:
					group.erase("parent_id")
			
			if target_group_id != null and DataManager.groups_data.has(target_group_id):
				var new_parent = DataManager.groups_data[target_group_id]
				if not new_parent.has("subgroups"):
					new_parent["subgroups"] = []
				
				var already_in = false
				for sub in new_parent["subgroups"]:
					if sub["id"] == group_id:
						already_in = true
						break
				if not already_in and DataManager.groups_data.has(group_id):
					var full_group_data = DataManager.groups_data[group_id]
					new_parent["subgroups"].append(full_group_data)
	
	for flashcard_data in SelectionManager.items_to_move["flashcards"]:
		var flashcard_id = str(flashcard_data.get("id", ""))
		for group in DataManager.groups_data.values():
			if group.has("flashcards"):
				var new_list = []
				for card in group["flashcards"]:
					if not (card.has("id") and str(card["id"]) == flashcard_id):
						new_list.append(card)
				group["flashcards"] = new_list
	
	for flashcard_data in SelectionManager.items_to_move["flashcards"]:
		var group = DataManager.groups_data[target_group_id]
		if not group.has("flashcards"):
			group["flashcards"] = []
		
		var flashcard_copy = flashcard_data.duplicate(true)
		if not flashcard_copy.has("data"):
			flashcard_copy["data"] = {}
		flashcard_copy["data"]["group_id"] = target_group_id
		group["flashcards"].append(flashcard_copy)
	
	for button in get_tree().get_nodes_in_group("flashcard_buttons"):
		var card_node = button.get_parent()
		card_node.modulate.a = 1.0
		if card_node.has_method("set_card_disabled"):
			card_node.set_card_disabled(false)
	is_flashcard_disabled = false
	
	SelectionManager.end_move()
	move_here_button.visible = false
	DataManager.save_groups_data()
	
	get_tree().call_group("group_buttons", "_set_disabled", false)
	get_tree().call_group("flashcard_buttons", "_set_disabled", false)
	
	update_selection_bar()
	get_tree().call_group("ui_listeners", "refresh_ui")
	get_tree().call_group("group_pages", "reload_group")



func _disable_all_flashcards():
	get_tree().call_group("group_buttons", "_set_disabled", true)
	get_tree().call_group("flashcard_buttons", "_set_disabled", true)


func _enable_all_flashcards():
	get_tree().call_group("group_buttons", "_set_disabled", false)
	get_tree().call_group("flashcard_buttons", "_set_disabled", false)


func _get_latest_group_page():
	for i in range(pages_container.get_child_count() -1, -1, -1):
		var child = pages_container.get_child(i)
		if child.has_method("get_current_group_id"):
			return child
	return null


func check_move_here_validity():
	if not SelectionManager.move_in_progress:
		move_here_button.disabled = true
		move_here_button.modulate.a = 0.5
		return
	
	if current_group_id == null or current_group_id == "":
		if SelectionManager.items_to_move["flashcards"].size() > 0:
			move_here_button.disabled = true
			move_here_button.modulate.a = 0.5
			return
	
	var move_invalid = false
	
	for card_data in SelectionManager.items_to_move["flashcards"]:
		if card_data.has("group_id") and str(card_data["group_id"]) == str(current_group_id):
			move_invalid = true
			break
	
	for group_id in SelectionManager.items_to_move["groups"]:
		if str(group_id) == str(current_group_id):
			move_invalid = true
			break
	
	move_here_button.disabled = move_invalid
	move_here_button.modulate.a = 0.5 if move_here_button.disabled else 1.0
	
	for button in get_tree().get_nodes_in_group("flashcard_buttons"):
		var card_node = button.get_parent()
	
		if card_node.has_method("set_card_disabled"):
			card_node.set_card_disabled(is_flashcard_disabled)










