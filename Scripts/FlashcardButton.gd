extends Control

signal edit_flashcard_pressed(flashcard_data)
signal edit_flashcard()
signal on_edit_flashcard_pressed(flashcard_id)

signal deletion_completed(id)

export var flashcard_edit_scene = preload("res://Scenes/FlashcardEdit.tscn")
export var delete_popup_scene = preload("res://Scenes/DeleteConfirmationPopup.tscn")

var delete_popup_instance = null
var  page_id = null

var flashcard_id : int
var flashcard_data

onready var name_label = $FlashcardName if has_node("FlashcardName") else null
onready var name_meaning_label = $FlashcardNameMeaning
onready var image_display = $ImageDisplay
onready var flashcard_button = $FlashcardButton

onready var long_press_timer = $LongPressTimer

var is_selected = false
var suppress_open = false
var long_press_triggered = false


func _set_disabled(state):
	if state:
		flashcard_button.modulate = Color(0.7, 0.7, 0.7, 1)
	else:
		flashcard_button.modulate = Color("ace357")
	flashcard_button.disabled = state


func get_flashcard_id():
	return flashcard_id


func set_card_disabled(state):
	self.mouse_filter = Control.MOUSE_FILTER_IGNORE if state else Control.MOUSE_FILTER_STOP
	$FlashcardButton.disabled = state
	$EditFlashcard.disabled = state
	$DragButton.disabled = state
	$DeleteButton.disabled = state


func _ready():
	flashcard_button.connect("pressed", self, "_on_FlashcardButton_pressed")
	update_flashcard_text()
	$DeleteButton.connect("pressed", self, "_on_delete_button_pressed")
	
	flashcard_button.connect("button_down", self, "_on_FlashcardButton_button_down")
	flashcard_button.connect("button_up", self, "_on_FlashcardButton_button_up")
	
	long_press_timer.connect("timeout", self, "_on_LongPress_timeout")


func _on_FlashcardButton_button_down():
	long_press_timer.start()
	long_press_triggered = false


func _on_FlashcardButton_button_up():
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
	is_selected = not is_selected
	if is_selected:
		SelectionManager.select_flashcard(flashcard_id)
		flashcard_button.modulate = Color.lightblue
		get_tree().call_group("ui_listeners", "update_selection_bar")
	else:
		SelectionManager.deselect_flashcard(flashcard_id)
		flashcard_button.modulate = Color("ace357")
		get_tree().call_group("ui_listeners", "update_selection_bar")


func update_flashcard_text():
	if not name_label:
		print("Error: FlashcardName_label is missing!")
		return
	
	if flashcard_data.has("field_1"):
		name_label.text = flashcard_data["field_1"]
	else:
		name_label.text = "No Data"
		
	if flashcard_data.has("field_2"):
		name_meaning_label.text = flashcard_data["field_2"]
	
	if flashcard_data.has("image_path") and flashcard_data["image_path"] != "":
		var image = Image.new()
		var error = image.load(flashcard_data["image_path"])
		if error == OK:
			var texture = ImageTexture.new()
			texture.create_from_image(image)
			$FlashcardImage.texture = texture
			$FlashcardImage.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		else:
			print("Failed to load image:", error)
	else:
		$FlashcardImage.texture = preload("res://cropped_image.png")





func _on_EditFlashcard_pressed():
	emit_signal("edit_flashcard_pressed", flashcard_data)
	emit_signal("edit_flashcard")
	emit_signal("on_edit_flashcard_pressed", flashcard_id)
	
	var edit_flashcard = flashcard_edit_scene.instance()
	get_tree().root.add_child(edit_flashcard)
	
	edit_flashcard.flashcard_id = str(flashcard_id)
	
	if not flashcard_data.has("id"):
		flashcard_data["id"] = flashcard_id
	
	edit_flashcard.set_flashcard_data(flashcard_data)
	edit_flashcard.connect("data_saved", self, "_on_flashcard_updated")


func _on_flashcard_updated(updated_data, updated_id):
	flashcard_data = updated_data
	update_flashcard_text()


func _on_FlashcardButton_pressed():
	if suppress_open:
		suppress_open = false
		return
	
	if SelectionManager.selection_mode:
		_toggle_selection()
		return
	
	open_flashcard_page()


func open_flashcard_page():
	var flashcard_page_scene = preload("res://Scenes/FlashcardPage.tscn")
	var flashcard_page =  flashcard_page_scene.instance()
	
	flashcard_page.set_flashcard_data(flashcard_data)
	flashcard_page.connect("back_button_pressed", self, "_on_FlashcardPage_back_button_pressed")
	
	get_tree().root.add_child(flashcard_page)
	self.visible = false


func _on_FlashcardPage_back_button_pressed():
	self.visible = true



func _on_delete_button_pressed():
	if delete_popup_instance == null:
		delete_popup_instance = delete_popup_scene.instance()
		get_tree().root.add_child(delete_popup_instance)
		delete_popup_instance.connect("delete_confirmed", self, "_on_delete_confirmed")
	
	var flashcard_name = name_label.text
	delete_popup_instance.show_popup(flashcard_id, flashcard_name, "flashcard")


func _on_delete_confirmed(id):
	if id == flashcard_id:
		if page_id != null:
			DataManager.delete_flashcard(str(page_id), str(flashcard_id))
			DataManager.save_groups_data()
			print("Flashcard deleted successfully: ", flashcard_id)
			emit_signal("deletion_completed", id)
			queue_free()
		else:
			print("Error: page_id is null")







