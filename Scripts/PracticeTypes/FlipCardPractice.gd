extends Control


onready var tween = $Tween
onready var next_button = $NextButton
onready var previous_button = $PreviousButton
onready var current_card = $CurrentFlashcard
onready var next_card = $NextFlashcard
onready var cards_left_label = $CardsLeftLabel
onready var end_practice_page = $EndPracticePage
onready var end_page_practice_label = $EndPracticePage/Label

var cards = []
var current_index = 0
var flipped = false
var is_animating = false

var front_face_color = Color.cadetblue
var back_face_color = Color.coral

var is_dragging = false
var drag_start_position = Vector2()
var card_start_position = Vector2()
var drag_threshold = 80
var drag_sensitvity = 1.0
var drag_direction = ""

var original_card_position = Vector2()

var was_dragged = false
var drag_blocked = false

func _ready():
	cards = PracticeManager.get_current_cards()
	_load_card(current_index, current_card, false)
	_update_buttons()
	_update_cards_left_label()
	
	original_card_position = current_card.rect_position
	
	current_card.get_node("CardButton").modulate = front_face_color
	next_card.get_node("CardButton").modulate = front_face_color
	
	current_card.get_node("CardButton").connect("pressed", self, "_on_CardButton_pressed")
	next_card.get_node("CardButton").connect("pressed", self, "_on_CardButton_pressed")
	
	set_process_input(true)


func _input(event):
	if is_animating:
		return
	
	if event is InputEventScreenTouch and event.pressed:
		_start_drag(event.position)
	elif event is InputEventMouseButton and event.button_index == BUTTON_LEFT and event.pressed:
		_start_drag(event.position)
	elif event is InputEventScreenDrag:
		_process_drag(event.position)
	elif event is InputEventMouseMotion and is_dragging:
		_process_drag(event.position)
	elif event is InputEventScreenTouch and not event.pressed and is_dragging:
		_end_drag(event.position)
	elif event is InputEventMouseButton and event.button_index == BUTTON_LEFT and not event.pressed and is_dragging:
		_end_drag(event.position)


func _start_drag(position):
	was_dragged = false
	drag_direction = ""
	is_dragging = true
	drag_start_position = position
	
	if next_button.get_global_rect().has_point(position) or previous_button.get_global_rect().has_point(position):
		drag_blocked = true
	else:
		drag_blocked = false
	
	if $ExitButton.get_global_rect().has_point(position):
		drag_blocked = true
	else:
		drag_blocked = false


func _process_drag(position):
	if not is_dragging or drag_blocked:
		return
	
	next_card.visible = true
	
	if abs(position.x - drag_start_position.x) > 10:
		was_dragged = true
	
	var delta = position.x - drag_start_position.x
	current_card.rect_position = original_card_position + Vector2(delta * drag_sensitvity, 0)
	
	if delta < 0 and current_index < cards.size() - 1:
		if drag_direction != "left":
			drag_direction = "left"
			var next_index = current_index + 1
			var offset = get_viewport_rect().size.x
			_load_card(next_index, next_card, false)
			next_card.get_node("CardButton").modulate = front_face_color
			next_card.rect_position = original_card_position + Vector2(offset, 0)
	elif delta > 0 and current_index > 0:
		if drag_direction != "right":
			drag_direction = "right"
			var next_index = current_index - 1
			var offset = get_viewport_rect().size.x
			_load_card(next_index, next_card, false)
			next_card.get_node("CardButton").modulate = front_face_color
			next_card.rect_position = original_card_position - Vector2(offset, 0)
	else:
		return
	
	if drag_direction == "left":
		next_card.rect_position = original_card_position + Vector2(get_viewport_rect().size.x + delta, 0)
	elif drag_direction == "right":
		next_card.rect_position = original_card_position - Vector2(get_viewport_rect().size.x - delta, 0)


func _end_drag(position):
	if drag_blocked:
		return
	
	is_dragging = false
	var delta_x = position.x - drag_start_position.x
	
	if abs(delta_x) > drag_threshold:
		if delta_x < 0 and current_index < cards.size() - 1:
			_perform_swipe("left")
		elif delta_x > 0 and current_index > 0:
			_perform_swipe("right")
		elif delta_x < 0 and current_index == cards.size() - 1:
			_animate_back()
#			_show_end_practice_page()
		else:
			_animate_back()
	else:
		_animate_back()


func _perform_swipe(direction):
	is_animating = true
	var next_index = current_index + (-1 if direction == "right" else 1)
	var screen_width = get_viewport_rect().size.x
	
	var out_offset = Vector2(screen_width, 0)
	if direction == "right":
		out_offset = -out_offset
	
	tween.interpolate_property(
		current_card,
		"rect_position",
		current_card.rect_position,
		original_card_position - out_offset,
		0.2,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	
	tween.interpolate_property(
		next_card,
		"rect_position",
		next_card.rect_position,
		original_card_position,
		0.2,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	tween.start()
	yield(tween, "tween_completed")
	
	var temp = current_card
	current_card = next_card
	next_card = temp
	
	current_index = next_index
	flipped = false
	current_card.get_node("CardButton").modulate = Color.cadetblue
	
	next_card.rect_position = original_card_position + Vector2(3000, 0)
	
	is_animating = false
	_update_cards_left_label()
	_update_buttons()
	


func _animate_back():
	next_card.visible = false
	tween.interpolate_property(
		current_card,
		"rect_position",
		current_card.rect_position,
		original_card_position,
		0.2,
		Tween.TRANS_QUAD,
		Tween.EASE_OUT
	)
	
	var offset = Vector2(2000, 0)
	if drag_direction == "right":
		offset = -offset
		
	tween.interpolate_property(
		next_card,
		"rect_position",
		next_card.rect_position,
		original_card_position + offset,
		0.2,
		Tween.TRANS_QUAD,
		Tween.EASE_OUT
	)
	tween.start()
	yield(tween, "tween_completed")
	next_card.rect_position = original_card_position + Vector2(3000, 0)


func _complete_swipe(direction):
	var next_index= current_index
	if direction == "left":
		next_index += 1
	else:
		next_index -= 1
	
	if next_index < 0 or next_index >= cards.size():
		return
	
	var screen_width = get_viewport_rect().size.x
	var offset = Vector2(screen_width, 0)
	var base_pos = original_card_position
#	var base_pos = current_card.rect_position
	
	_load_card(next_index, next_card, false)
	
	if direction == "left":
		next_card.rect_position = original_card_position + offset
	else:
		next_card.rect_position = original_card_position - offset
	
	var current_target = Vector2()
	var next_target = base_pos
	
	if direction == "left":
		current_target = original_card_position - offset
	else:
		current_target = original_card_position + offset
	
	tween.interpolate_property(
		current_card,
		"rect_position",
		base_pos,
		current_target,
		0.3,
		Tween.TRANS_SINE,
		Tween.EASE_IN_OUT
	)
	
	tween.interpolate_property(
		next_card,
		"rect_position",
		next_card.rect_position,
		next_target,
		0.3,
		Tween.TRANS_SINE,
		Tween.EASE_IN_OUT
	)
	tween.start()
	yield(tween, "tween_completed")
	
	var temp = current_card
	current_card = next_card
	next_card = temp
	
	current_index = next_index
	flipped = false
	
	current_card.get_node("CardButton").modulate = Color.cadetblue
	
	next_card.rect_position = original_card_position + Vector2(3000, 0)
	
	is_animating = false
	_update_cards_left_label()
	_update_buttons()


func _on_CardButton_pressed():
	if was_dragged:
		return
	
	is_animating = true
	
	next_card.visible = false
	
	var card_data = cards[current_index]["data"]
	var card_button = current_card.get_node("CardButton")
	var label_1 = current_card.get_node("Label1")
	var label_2 = current_card.get_node("Label2")
	
	card_button.disabled = true
	
	current_card.rect_pivot_offset = card_button.rect_size / 2
	
	if !flipped:
		current_card.get_node("CardButton").modulate = front_face_color
		next_card.get_node("CardButton").modulate = front_face_color
	
	tween.interpolate_property(
		current_card,
		"rect_scale:x",
		1,
		0,
		0.2,
		Tween.TRANS_QUAD,
		Tween.EASE_IN
	)
	tween.start()
	yield(tween, "tween_completed")
	
	flipped = !flipped
	
	if flipped:
		label_1.text = card_data.get("field_2", "")
		label_2.text = card_data.get("field_4", "")
		card_button.modulate = back_face_color
	else:
		label_1.text = card_data.get("field_1", "")
		label_2.text = card_data.get("field_3", "")
		card_button.modulate = front_face_color
	
	tween.interpolate_property(
		current_card,
		"rect_scale:x",
		0,
		1,
		0.2,
		Tween.TRANS_QUAD,
		Tween.EASE_OUT
	)
	tween.start()
	yield(tween, "tween_completed")
	
	card_button.disabled = false
	
	is_animating = false
	next_card.visible = true



func _on_NextButton_pressed():
	if is_animating:
		return
	
	if current_index >= cards.size() - 1:
		_show_end_practice_page()
		return
	
	next_card.visible = true
	
	_transition_to_card(current_index + 1, "left")
	if !flipped:
		current_card.get_node("CardButton").modulate = front_face_color
		next_card.get_node("CardButton").modulate = front_face_color


func _on_PreviousButton_pressed():
	if is_animating or current_index <= 0:
		return
	
	next_card.visible = true
	
	_transition_to_card(current_index - 1, "right")
	if !flipped:
		current_card.get_node("CardButton").modulate = front_face_color
		next_card.get_node("CardButton").modulate = front_face_color


func _transition_to_card(target_index: int, direction: String):
	is_animating = true
	var screen_width = get_viewport_rect().size.x
	var base_pos = current_card.rect_position
	
	current_index = target_index
	_load_card(target_index, next_card, false)
	_update_cards_left_label()
	
	if direction == "left":
		next_card.rect_position = base_pos + Vector2(screen_width, 0)
		
		tween.interpolate_property(
			current_card,
			"rect_position",
			base_pos,
			base_pos - Vector2(screen_width, 0),
			0.3,
			Tween.TRANS_QUAD,
			Tween.EASE_IN_OUT
		)
		
		tween.interpolate_property(
			next_card,
			"rect_position",
			base_pos + Vector2(screen_width ,0),
			base_pos,
			0.3,
			Tween.TRANS_QUAD,
			Tween.EASE_IN_OUT
		)
		
	else:
		next_card.rect_position = base_pos - Vector2(screen_width, 0)
		
		tween.interpolate_property(
			current_card,
			"rect_position",
			base_pos,
			base_pos + Vector2(screen_width, 0),
			0.3,
			Tween.TRANS_QUAD,
			Tween.EASE_IN_OUT
		)
		
		tween.interpolate_property(
			next_card,
			"rect_position",
			base_pos - Vector2(screen_width, 0),
			base_pos,
			0.3,
			Tween.TRANS_QUAD,
			Tween.EASE_IN_OUT
		)
	
	tween.start()
	yield(tween, "tween_completed")
	
	var temp = current_card
	current_card = next_card
	next_card = temp
	
	flipped = false
	
	next_card.rect_position = original_card_position + Vector2(3000, 0)
	
	_update_buttons()
	is_animating = false



func _load_card(index: int, container: Control, flipped_face: bool):
	var data = cards[index]["data"]
	var label_1 = container.get_node("Label1")
	var label_2 = container.get_node("Label2")
	
	if flipped_face:
		label_1.text = data.get("field_2", "")
		label_2.text = data.get("field_4", "")
	else:
		label_1.text = data.get("field_1", "")
		label_2.text = data.get("field_3", "")


func _update_buttons():
	next_button.disabled = false
	next_button.modulate.a = 0.5 if next_button.disabled else 1.0
	
	if current_index >= cards.size() - 1:
		next_button.modulate = Color("534fc9")
	else:
		next_button.modulate = Color("4fc982")
	
	
	previous_button.disabled = current_index <= 0
	previous_button.modulate.a = 0.5 if previous_button.disabled else 1.0


func _update_cards_left_label():
	cards_left_label.text = "[%d / %d]" % [current_index + 1, cards.size()]



func _on_ExitButton_pressed():
	var exit_confirmation_popup = preload("res://Scenes/ExitConfirmationPopup.tscn").instance()
	add_child(exit_confirmation_popup)
	exit_confirmation_popup.show()
	exit_confirmation_popup.rect_position = (get_viewport_rect().size - exit_confirmation_popup.rect_size) / 2
	exit_confirmation_popup.rect_pivot_offset = exit_confirmation_popup.rect_size / 2
	
	exit_confirmation_popup.connect("exit_confirmed", self, "_on_Exit_confirmed")
	
	tween.interpolate_property(
		exit_confirmation_popup,
		"rect_scale",
		Vector2(0.1, 0.1),
		Vector2(1,1),
		0.2,
		Tween.TRANS_QUART,
		Tween.EASE_OUT
	)
	
	tween.start()


func _on_Exit_confirmed():
	var fade = preload("res://Scenes/BlackFade.tscn").instance()
	get_tree().root.add_child(fade)
	
	fade.get_node("ColorRect").visible = true
	fade.modulate = Color(1, 1, 1, 0)
	
	tween.interpolate_property(
		fade,
		"modulate:a",
		0,
		1,
		0.5,
		Tween.TRANS_LINEAR,
		Tween.EASE_IN_OUT
	)
	
	tween.start()
	yield(tween, "tween_completed")
	
	fade.modulate.a = 0
	
	var user_interface_scene = preload("res://Scenes/UserInterface.tscn").instance()
	get_tree().root.add_child(user_interface_scene)
	
	fade.get_node("ColorRect").visible = false
	queue_free()


func _show_end_practice_page():
	end_page_practice_label.text = PracticeManager.get_random_practice_text()
	
	tween.interpolate_property(
		current_card,
		"modulate:a",
		1.0,
		0.0,
		0.3,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	
	tween.interpolate_property(
		next_card,
		"modulate:a",
		1.0,
		0.0,
		0.3,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	
	end_practice_page.visible = true
	end_practice_page.modulate.a = 0.0
	end_practice_page.rect_position = rect_position
	
	
	tween.interpolate_property(
		end_practice_page,
		"modulate:a",
		0.0,
		1.0,
		0.3,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	
	tween.start()




func _on_MenuButton_pressed():
	var fade = preload("res://Scenes/BlackFade.tscn").instance()
	get_tree().root.add_child(fade)
	
	fade.get_node("ColorRect").visible = true
	fade.modulate = Color(1, 1, 1, 0)
	
	tween.interpolate_property(
		fade,
		"modulate:a",
		0,
		1,
		0.5,
		Tween.TRANS_LINEAR,
		Tween.EASE_IN_OUT
	)
	tween.start()
	yield(tween, "tween_completed")
	
	fade.modulate.a = 0
	
	var user_interface_scene = preload("res://Scenes/UserInterface.tscn").instance()
	get_tree().root.add_child(user_interface_scene)
	
	fade.get_node("ColorRect").visible = false
	queue_free()



func _on_RepracticeButton_pressed():
	current_index = 0
	flipped = false
	is_animating = false
	
	cards = PracticeManager.get_current_cards()
	
	if PracticeManager.practice_mode == "Random":
		cards.shuffle()
	
	current_card.get_node("CardButton").modulate = front_face_color
	
	_load_card(current_index, current_card, false)
	_update_cards_left_label()
	_update_buttons()
	
	tween.interpolate_property(
		end_practice_page,
		"modulate:a",
		1.0,
		0.0,
		0.3,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	
	tween.interpolate_property(
		current_card,
		"modulate:a",
		0.0,
		1.0,
		0.3,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	
	tween.interpolate_property(
		next_card,
		"modulate:a",
		0.0,
		1.0,
		0.3,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	
	rect_pivot_offset = rect_size / 2
	
	tween.interpolate_property(
		self,
		"rect_scale",
		Vector2(0.9, 0.9),
		Vector2(1.0, 1.0),
		0.3,
		Tween.TRANS_BACK,
		Tween.EASE_OUT
	)
	
	tween.start()
	yield(tween, "tween_completed")
	
	end_practice_page.visible = false







