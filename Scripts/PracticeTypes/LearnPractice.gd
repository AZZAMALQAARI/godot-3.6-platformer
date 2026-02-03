extends Control


var current_index: int = 0
var cards: Array = []
var is_animating: bool = false

onready var current_card: Control = $CurrentCard
onready var next_card: Control = $NextCard
onready var next_button = $UI/NextButton
onready var previous_button = $UI/PreviousButton
onready var current_card_label = $UI/CurrentCardLabel
onready var end_practice_page = $EndPracticePage
onready var practice_end_label = $EndPracticePage/Label
onready var tween = $Tween



var is_dragging := false
var drag_start_position := Vector2.ZERO
var card_start_position := Vector2.ZERO
var drag_threshold := 150
var drag_sensitivity := 1
var target_card_index := 0
var is_swiping := false
var is_first_card := true
var is_last_card := false
var prev_card := Control.new()

var is_returning_from_drag = false

var showing_end_page = false


var practice_end_texts = [
	"Congratulations",
	"Keep it up",
	"Well done"
]


func _ready():
	print("===== Current Order =====")
	print(PracticeManager.current_order)
	print("========================================")
	
	print("EndPracticePage node exists: ", has_node("EndPracticePage"))
	end_practice_page.visible = false
	
	cards = _get_valid_cards()
	
	if cards.size() > 0:
		_load_card(0, current_card)
		is_last_card = (cards.size() == 1)
	else:
		print("Error: No cards available!")
	
	next_card.rect_size  = current_card.rect_size
	next_card.rect_position = Vector2(current_card.rect_size.x, 0)
	
	
	$UI.raise()
	_update_buttons_state()
	_update_cards_labels()
	_show_random_text()
	
	
	set_process_input(false)
	yield(get_tree().create_timer(0.1), "timeout")
	set_process_input(true)
	
	add_child(prev_card)
	prev_card.rect_size = current_card.rect_size
	prev_card.rect_position = Vector2(-current_card.rect_size.x, 0)


func _get_valid_cards() -> Array:
	var valid_cards = []
	for  card in PracticeManager.get_current_cards():
		if card and card.has("id"):
			
			var card_data = card["data"] if card.has("data") else card
			
			var processed_card = {
				"id": card.get("id", ""),
				"field_1": card_data.get("field_1", "No Data"),
				"field_2": card_data.get("field_2", "No Data"),
				"field_3": card_data.get("field_3", "No Data"),
				"field_4": card_data.get("field_4", "No Data"),
				"image_path": card_data.get("image_path", ""),
				"word_type_color": card_data.get("word_type_color", "#FFFFFF"),
				"word_type_text": card_data.get("word_type_text", "None")
			}
			
			valid_cards.append(processed_card)
	return valid_cards


func _load_card(index: int, container: Control):
	if index >= 0 and index < cards.size():
		for child in container.get_children():
			child.queue_free()
		
		var flashcard_page = preload("res://Scenes/FlashcardPage.tscn").instance()
		flashcard_page.set_show_back_button(false)
		
		flashcard_page.set_flashcard_data(cards[index])
		container.add_child(flashcard_page)


func _prepare_card_data(raw_data: Dictionary) -> Dictionary:
	return {
		"field_1": raw_data.get("field_1", "No Data"),
		"field_2": raw_data.get("field_2", "No Data"),
		"field_3": raw_data.get("field_3", "No Data"),
		"field_4": raw_data.get("field_4", "No Data"),
		"image_path": raw_data.get("image_path", ""),
		"word_type_color": raw_data.get("word_type_color", "#FFFFFF"),
		"word_type_text": raw_data.get("word_type_text", "None")
	}


func _on_NextButton_pressed():
	if not is_animating and not is_dragging and not is_last_card:
		if current_index < cards.size() - 1:
			current_index += 1
			_animate_cards("left")
			is_first_card = (current_index == 0)
			is_last_card = (current_index == cards.size() - 1)
			_update_buttons_state()
	elif current_index == cards.size() - 1:
		_show_end_page()



func _on_PreviousButton_pressed():
	if not is_animating and not is_dragging and not is_first_card:
		if current_index > 0:
			current_index -= 1
			_animate_cards("right")
			is_first_card = (current_index == 0)
			is_last_card = (current_index == cards.size() - 1)
			_update_buttons_state()
			is_returning_from_drag = false


func _animate_cards(direction: String):
	is_animating = true
	
	var target_position = Vector2(-1000 if direction == "left" else 1000, 0)
	next_card.rect_position = Vector2(1000 if direction == "left" else -1000, 0)
	_load_card(current_index, next_card)
	
	tween.interpolate_property(
		current_card,
		"rect_position",
		current_card.rect_position,
		target_position,
		0.3,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	
	tween.interpolate_property(
		next_card,
		"rect_position",
		next_card.rect_position,
		Vector2.ZERO,
		0.3,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	tween.start()
	
	yield(tween, "tween_completed")
	
	current_card.get_child(0).queue_free()
	var temp = current_card
	current_card = next_card
	next_card = temp
	is_animating = false
	is_first_card = (current_index == 0)
	is_last_card = (current_index == cards.size() - 1)
	_update_buttons_state()
	_update_cards_labels()



func _input(event:InputEvent):
	if showing_end_page:
		return
	
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT:
		if event.pressed:
			_start_drag(event.position)
		else:
			if is_dragging:
				_end_drag(event.position)
	
	if event is InputEventMouseMotion and is_dragging:
		_process_drag(event.position)


func _start_drag(position: Vector2):
	if is_animating or _is_over_button(position):
		return
		
	is_dragging = true
	drag_start_position = position
	card_start_position = current_card.rect_position
	_prepare_next_card()
	
	is_first_card = (current_index == 0)
	is_last_card = (current_index == cards.size() - 1)
	
	if not is_last_card:
		_load_card(current_index + 1, next_card)
		next_card.rect_position.x = current_card.rect_size.x
	
	if current_index > 0:
		_load_card(current_index - 1, prev_card)
		prev_card.rect_position.x = -current_card.rect_size.x



func _prepare_next_card():
	if current_index < cards.size() - 1:
		_load_card(current_index + 1, next_card)
		next_card.rect_position.x = current_card.rect_size.x
	else:
		next_card.rect_position.x = current_card.rect_size.x
		for child in next_card.get_children():
			child.queue_free()


func _process_drag(current_position: Vector2):
	if not is_dragging or _is_over_button(current_position):
		_reset_drag()
		return
	
	var drag_distance = (current_position.x - drag_start_position.x) * drag_sensitivity
	
	if is_first_card:
		
		if drag_distance < 0:
			current_card.rect_position.x = drag_distance
			if current_index < cards.size() - 1:
				next_card.rect_position.x = current_card.rect_position.x + current_card.rect_size.x
		return
	
	if is_last_card:
		current_card.rect_position.x = drag_distance
		if drag_distance > 0:
			prev_card.rect_position.x = -current_card.rect_size.x + drag_distance
		return
	
	current_card.rect_position.x = card_start_position.x + drag_distance
	
	if drag_distance < 0:
		if current_index < cards.size() - 1:
			_load_card(current_index + 1, next_card)
			next_card.rect_position.x = current_card.rect_position.x + current_card.rect_size.x
		else:
			current_card.rect_position.x = max(current_card.rect_position.x, 0)
		
	elif drag_distance > 0:
		if current_index > 0:
			_load_card(current_index - 1, next_card)
			next_card.rect_position.x = current_card.rect_position.x - current_card.rect_size.x
		else:
			current_card.rect_position.x = min(current_card.rect_position.x, 0)
	
	current_card.rect_position.x = clamp(
		current_card.rect_position.x,
		-current_card.rect_size.x if current_index > 0 else 0,
		current_card.rect_size.x if current_index < cards.size() - 1 else 0
	)


func _reset_drag():
	is_dragging = false
	_reset_cards_position()


func _end_drag(position: Vector2):
	if not is_dragging or is_animating:
		return
	
	is_dragging = false
	var drag_distance = position.x - drag_start_position.x
	
	if is_first_card:
		if drag_distance < -drag_threshold:
			_complete_swipe("left")
		else:
			_reset_cards_position()
		return
	
	if is_last_card:
		if drag_distance > drag_threshold:
			_complete_last_card_swipe()
		else:
			_reset_cards_position()
		return
	
	if abs(drag_distance) > drag_threshold:
		if drag_distance < 0 and current_index < cards.size() - 1:
			_complete_swipe("left")
		elif drag_distance > 0 and current_index > 0:
			_complete_swipe("right")
		else:
			_reset_cards_position()
	else:
		_reset_cards_position()


func _complete_swipe(direction: String):
	if direction == "left" and current_index >= cards.size() - 1:
		_reset_cards_position()
		return
	
	is_animating = true
	var target_current = -current_card.rect_size.x if direction == "left" else current_card.rect_size.x
	var duration = 0.3
	
	tween.interpolate_property(
		current_card,
		"rect_position:x",
		current_card.rect_position.x,
		target_current,
		duration,
		Tween.TRANS_QUINT,
		Tween.EASE_OUT
	)
	
	tween.interpolate_property(
		next_card,
		"rect_position:x",
		next_card.rect_position.x,
		0,
		duration,
		Tween.TRANS_QUINT,
		Tween.EASE_OUT
	)
	
	tween.start()
	yield(tween, "tween_completed")
	_finalize_swipe(direction)


func _complete_last_card_swipe():
	$UI.raise()
	is_animating = true
	
	tween.interpolate_property(
		current_card,
		"rect_position:x",
		current_card.rect_position.x,
		current_card.rect_size.x,
		0.3,
		Tween.TRANS_QUINT,
		Tween.EASE_OUT
	)
	
	tween.interpolate_property(
		prev_card,
		"rect_position:x",
		prev_card.rect_position.x,
		0,
		0.3,
		Tween.TRANS_QUINT,
		Tween.EASE_OUT
	)
	
	tween.start()
	yield(tween, "tween_completed")
	_finalize_last_card_swipe()


func _reset_cards_position():
	is_animating = true
	is_returning_from_drag = true
	
	var direction = current_card.rect_position.x
	
	if direction < 0:
		if not next_card and current_index < cards.size() - 1:
			_load_card(current_index + 1, next_card)
		if next_card:
			next_card.rect_position.x = current_card.rect_position.x + current_card.rect_size.x
	elif direction > 0:
		if not prev_card and current_index > 0:
			_load_card(current_index - 1, prev_card)
		if prev_card:
			prev_card.rect_position.x = current_card.rect_position.x - current_card.rect_size.x
	
	tween.interpolate_property(
		current_card,
		"rect_position:x",
		current_card.rect_position.x,
		0,
		0.3,
		Tween.TRANS_BACK,
		Tween.EASE_OUT
	)
	
	tween.start()
	yield(tween, "tween_completed")
	is_animating = false
	is_returning_from_drag = false
	_update_cards_labels()



func _finalize_swipe(direction: String):
	if current_card.get_child_count() > 0:
		current_card.get_child(0).queue_free()
	
	var temp = current_card
	current_card = next_card
	next_card = temp
	
	if direction == "left":
		current_index = min(current_index + 1, cards.size() - 1)
	else:
		current_index = max(current_index - 1, 0)
	
	is_first_card = (current_index == 0)
	is_last_card = (current_index == cards.size() - 1)
	is_animating = false
	_prepare_next_card()
	_update_buttons_state()
	_update_cards_labels()


func _finalize_last_card_swipe():
	current_card.get_child(0).queue_free()
	current_card.rect_position = Vector2.ZERO
	
	var temp = current_card
	current_card = prev_card
	prev_card = temp
	
	current_index -= 1
	is_last_card = (current_index == cards.size())
	is_animating = false
	
	if current_index > 0:
		_load_card(current_index - 1, prev_card)
		prev_card.rect_position.x = -current_card.rect_size.x
	
	_update_buttons_state()
	_update_cards_labels()


func _is_over_button(position: Vector2) -> bool:
	var next_button_rect = $UI/NextButton.get_global_rect()
	var prev_button_rect = $UI/PreviousButton.get_global_rect()
	return next_button_rect.has_point(position) or prev_button_rect.has_point(position)


func _update_buttons_state():
	previous_button.modulate.a = 0.5 if current_index == 0 else 1.0
	previous_button.disabled = (current_index == 0)
	
	if current_index == cards.size() - 1:
		next_button.modulate = Color("534fc9")
	else:
		next_button.modulate = Color("4fc982")
	
#	next_button.modulate.a = 0.5 if current_index == cards.size() - 1 else 1.0
#	next_button.disabled = (current_index == cards.size() - 1)


func _update_cards_labels():
	current_card_label.text = "[%d/%d]" % [current_index + 1, cards.size()]
#	current_card_label.text = str(current_index + 1) + " / " + str(cards.size())


func _process(delta):
	$UI.raise()
	if is_animating and is_returning_from_drag:
		if next_card:
			next_card.rect_position.x = current_card.rect_position.x + current_card.rect_size.x
		if prev_card:
			prev_card.rect_position.x = current_card.rect_position.x - current_card.rect_size.x



func _show_end_page():
	showing_end_page = true
	is_animating = true
	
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
		$UI,
		"modulate:a",
		1.0,
		0.0,
		0.3,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	
	end_practice_page.visible = true
	end_practice_page.modulate.a = 0.0
	end_practice_page.rect_position = current_card.rect_position
	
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
	yield(tween, "tween_completed")
	
	is_animating = false
	current_card.visible = false
	$UI.visible = false


func _show_random_text():
	practice_end_label.text = PracticeManager.get_random_practice_text()
	
	practice_end_label.modulate.a = 0
	
	tween.interpolate_property(
		practice_end_label,
		"modulate:a",
		0,
		1,
		0.8,
		Tween.TRANS_SINE,
		Tween.EASE_IN_OUT
	)
	tween.start()


func _on_RepracticeButton_pressed():
	PracticeManager.order_cards(PracticeManager.current_order)
	PracticeManager.load_selected_cards(PracticeManager.current_selection)
	
	current_index = 0
	cards = _get_valid_cards()
	
	end_practice_page.visible = false
	$UI.visible = true
	$UI.modulate.a = 1.0
	current_card.visible = true
	current_card.modulate.a = 1.0
	
	_load_card(0, current_card)
	_update_buttons_state()
	_update_cards_labels()
	practice_end_label.modulate.a = 0
	_show_random_text()
	
	is_animating = false
	is_dragging = false
	is_last_card = false
	showing_end_page = false
	
	current_card.rect_pivot_offset = current_card.rect_size / 2
	current_card.rect_position = (get_viewport_rect().size - current_card.rect_size) / 2
	
	tween.interpolate_property(
		current_card,
		"rect_scale",
		Vector2(0.9, 0.9),
		Vector2(1.0, 1.0),
		0.3,
		Tween.TRANS_BACK,
		Tween.EASE_OUT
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


func _on_ExitButton_pressed():
	var exit_confirmation_popup = preload("res://Scenes/ExitConfirmationPopup.tscn").instance()
	$UI.add_child(exit_confirmation_popup)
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







