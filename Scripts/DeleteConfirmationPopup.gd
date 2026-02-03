extends TextureRect


signal delete_confirmed(id)

var target_id = null
var target_name = ""
var target_type = ""

onready var tween = $PopupTween
onready var cancel_button = $CancelButton
onready var confirm_button = $ConfirmButton
onready var confirmation_label = $ConfirmationLabel


func _ready():
	cancel_button.connect("pressed", self, "_on_cancel_button_pressed")
	confirm_button.connect("pressed", self, "_on_confirm_button_pressed")


func show_popup(id, name, type):
	if confirmation_label == null:
		print("Error: confirmation_label is null! Popup not initialized properly.")
		return
	
	target_id = id
	target_name = name
	target_type = type
	
	if target_type == "group":
		confirmation_label.text = "Are you sure you want to delete \"" + target_name + "\" group?"
		
	elif target_type == "flashcard":
		confirmation_label.text = "Are you sure you want to delete \"" + target_name + "\" flashcard?"
		
	elif target_type == "language_file":
		confirmation_label.text = "Are you sure you want to delete \"" + target_name + "\" language file?"
		
	elif target_type == "part_of_speech_element":
		confirmation_label.text = "Are you sure you want to delete \"" + target_name + "\" element?"
		
	else:
		confirmation_label.text = "Are you sure you want to delete this item?"
	
	print("Popup shown for ID:", target_id)
	rect_pivot_offset = rect_size / 2
	rect_position = (get_viewport_rect().size - rect_size) / 2
	rect_scale = Vector2(0.1, 0.1)
	visible = true
	
	tween.interpolate_property(
		self,
		"rect_scale",
		Vector2(0.1, 0.1),
		Vector2(1, 1),
		0.2,
		Tween.TRANS_QUART,
		Tween.EASE_OUT
	)
	tween.start()


func _hide_popup():
	tween.interpolate_property(
		self,
		"rect_scale",
		Vector2(1, 1),
		Vector2(0.1, 0.1),
		0.2,
		Tween.TRANS_QUART,
		Tween.EASE_IN
	)
	tween.start()
	yield(tween, "tween_completed")
	visible = false


func _on_cancel_button_pressed():
	_hide_popup()


func _on_confirm_button_pressed():
	print("Confirm button pressed for deletion. ID:", target_id)
	emit_signal("delete_confirmed", target_id)
	DataManager.save_groups_data()
	_hide_popup()










