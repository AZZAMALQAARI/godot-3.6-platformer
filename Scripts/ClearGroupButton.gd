extends Control


signal confirmed(delete_subgroups, delete_flashcards)
signal cancelled

onready var delete_subgroups_check = $DeleteSubGroupsCheckBox
onready var delete_flashcards_check = $DeleteFlashcardsCheckBox
onready var confirm_button = $ConfirmButton
onready var tween = $Tween



func _ready():
	delete_subgroups_check.connect("toggled", self, "_on_CheckBox_toggled")
	delete_flashcards_check.connect("toggled", self, "_on_CheckBox_toggled")
	_update_confirm_button_state()


func _show_popup():
	self.show()
	
	rect_position = (get_viewport_rect().size - rect_size) / 2
	rect_pivot_offset = rect_size / 2
	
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


func _on_ConfirmButton_pressed():
	emit_signal("confirmed", delete_subgroups_check.pressed, delete_flashcards_check.pressed)
	
	tween.interpolate_property(
		self,
		"rect_scale",
		Vector2(1,1),
		Vector2(0.1, 0.1),
		0.2,
		Tween.TRANS_QUART,
		Tween.EASE_IN
	)
	
	tween.start()
	yield(tween, "tween_completed")
	self.hide()
	queue_free()


func _on_CancelButton_pressed():
	emit_signal("cancelled")
	
	tween.interpolate_property(
		self,
		"rect_scale",
		Vector2(1,1),
		Vector2(0.1, 0.1),
		0.2,
		Tween.TRANS_QUART,
		Tween.EASE_IN
	)
	
	tween.start()
	yield(tween, "tween_completed")
	self.hide()
	queue_free()


func _on_CheckBox_toggled(button_pressed):
	_update_confirm_button_state()


func _update_confirm_button_state():
	confirm_button.disabled = not (delete_subgroups_check.pressed or delete_flashcards_check.pressed)
	confirm_button.modulate.a = 0.5 if not (delete_subgroups_check.pressed or delete_flashcards_check.pressed) else 1.0






