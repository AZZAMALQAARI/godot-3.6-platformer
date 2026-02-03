extends Control


var current_cards = []
var cards_to_display: int = 0

var correct_pairs = 0
var total_pairs = 0

onready var tween = $Tween
onready var questions_container = $QuestionsContainer/VBoxContainer
onready var answers_container = $AnswersContainer/VBoxContainer
onready var cards_left_label = $CardsLeftLabel

onready var end_practice_page = $EndPracticePage
onready var practice_end_label = $EndPracticePage/Label


var selected_question_card = null
var selected_answer_card = null

var is_processing_mismatch = false


func _ready():
	current_cards = PracticeManager.get_current_cards()
	cards_to_display = PracticeManager.selected_card_count
	total_pairs = min(cards_to_display, current_cards.size())
	
	cards_left_label.text = "Progress: 0/%d" % total_pairs
	
	end_practice_page.visible = false
	
	setup_matching_practice()


func setup_matching_practice():
	yield(get_tree(), "idle_frame")
	
	for child in questions_container.get_children():
		child.queue_free()
	
	for child in answers_container.get_children():
		child.queue_free()
	
	var cards_to_use = []
	
	if PracticeManager.current_order == "DFS":
		cards_to_use = current_cards.duplicate()
		if !PracticeManager.use_all_matched_cards:
			var target_count = min(PracticeManager.selected_card_count, cards_to_use.size()) - 1
			cards_to_use = cards_to_use.slice(0, target_count)
	else:
		cards_to_use = current_cards.duplicate()
		cards_to_use.shuffle()
		if !PracticeManager.use_all_matched_cards:
			var target_count = min(PracticeManager.selected_card_count, cards_to_use.size()) - 1
			cards_to_use = cards_to_use.slice(0, target_count)
	
	var question_cards = []
	for card_data in cards_to_use:
		var question_card = preload("res://Scenes/MatchingCard.tscn").instance()
		question_card.setup_questions(card_data)
		question_cards.append(question_card)
	
	var answer_cards = []
	for card_data in cards_to_use:
		var answer_card = preload("res://Scenes/MatchingCard.tscn").instance()
		answer_card.setup_answers(card_data)
		answer_cards.append(answer_card)
	
	question_cards.shuffle()
	answer_cards.shuffle()
	
	for card in question_cards:
		card.connect("card_selected", self, "_on_QuestionCard_pressed")
		questions_container.add_child(card)
	
	for card in answer_cards:
		card.connect("card_selected", self, "_on_AnswerCard_pressed")
		answers_container.add_child(card)


func _on_QuestionCard_pressed(card_instance, is_selected):
	if is_processing_mismatch:
		return
	
	if is_selected:
		if selected_question_card:
			selected_question_card.toggle_selection()
		selected_question_card = card_instance
	else:
		selected_question_card = null
	
	check_match()


func _on_AnswerCard_pressed(card_instance, is_selected):
	if is_processing_mismatch:
		return
	
	if is_selected:
		if selected_answer_card:
			selected_answer_card.toggle_selection()
		selected_answer_card = card_instance
	else:
		selected_answer_card = null
	
	check_match()


func check_match():
	if is_processing_mismatch:
		return
	
	if not selected_answer_card or not selected_answer_card:
		return
	
	if selected_question_card and selected_answer_card:
		if selected_question_card.card_data["id"] == selected_answer_card.card_data["id"]:
			correct_pairs += 1
			remove_matched_pair(selected_question_card, selected_answer_card)
			
			if correct_pairs >= total_pairs:
				show_completion_message()
		
		else:
			is_processing_mismatch = true
			disable_all_cards(true)
			if selected_question_card and selected_answer_card:
				var last_selected = get_last_selected_card()
				if last_selected:
					shake_card(last_selected)
					yield(get_tree().create_timer(1), "timeout")
					last_selected.toggle_selection()
					if last_selected == selected_question_card:
						selected_question_card = null
					else:
						selected_answer_card = null
				disable_all_cards(false)
				is_processing_mismatch = false


func get_last_selected_card():
	if selected_question_card and selected_answer_card:
		if selected_question_card.last_click_time > selected_answer_card.last_click_time:
			return selected_question_card
		else:
			return selected_answer_card
	return null


func remove_matched_pair(question_card, answer_card):
	cards_left_label.text = "Progress: %d/%d" % [correct_pairs, total_pairs]
	
	tween.interpolate_property(
		question_card,
		"modulate:a",
		1,
		0,
		0.5,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	
	tween.interpolate_property(
		answer_card,
		"modulate:a",
		1,
		0,
		0.5,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	
	tween.start()
	yield(tween, "tween_completed")
	
	questions_container.remove_child(question_card)
	answers_container.remove_child(answer_card)
	question_card.queue_free()
	answer_card.queue_free()
	
	selected_question_card = null
	selected_answer_card = null


func show_completion_message():
	practice_end_label.text = PracticeManager.get_random_practice_text()
	
	end_practice_page.rect_position = (get_viewport_rect().size - end_practice_page.rect_size) / 2
	end_practice_page.rect_pivot_offset = end_practice_page.rect_size / 2
	
	tween.interpolate_property(
		end_practice_page,
		"modulate:a",
		0.0,
		1.0,
		0.5,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	
	tween.start()
	end_practice_page.visible = true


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



func shake_card(card):
	if not card or not is_instance_valid(card):
		return
	
	var original_pos = card.rect_position
	var shake_strength = 10
	var shake_duration = 0.1
	
	for i in range(1):
		tween.interpolate_property(
			card,
			"modulate",
			Color(1, 0.5, 0.5, 1),
			Color(1, 1, 1, 1),
			0.5,
			Tween.TRANS_SINE,
			Tween.EASE_OUT
		)
		
		tween.interpolate_property(
			card,
			"rect_position:x",
			original_pos.x,
			original_pos.x + shake_strength,
			shake_duration,
			Tween.TRANS_SINE,
			Tween.EASE_IN_OUT
		)
		tween.start()
		yield(tween, "tween_completed")
		
		tween.interpolate_property(
			card,
			"rect_position:x",
			original_pos.x,
			original_pos.x - shake_strength,
			shake_duration,
			Tween.TRANS_SINE,
			Tween.EASE_IN_OUT
		)
		tween.start()
		yield(tween, "tween_completed")
	
	tween.interpolate_property(
		card,
		"rect_position",
		card.rect_position,
		original_pos,
		shake_duration,
		Tween.TRANS_SINE,
		Tween.EASE_IN_OUT
		)


func disable_all_cards(disabled: bool):
	for card in questions_container.get_children():
		var question_btn = card.get_node("TextureButton")
		question_btn.disabled = disabled
		
	for card in answers_container.get_children():
		var answer_btn = card.get_node("TextureButton")
		answer_btn.disabled = disabled



func _on_RepracticeButton_pressed():
	tween.interpolate_property(
		end_practice_page,
		"modulate:a",
		1.0,
		0.0,
		0.3,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	
	rect_pivot_offset = rect_size / 2
	
	tween.interpolate_property(
		self,
		"rect_scale",
		Vector2(0.9, 0.9),
		Vector2(1, 1),
		0.3,
		Tween.TRANS_BACK,
		Tween.EASE_OUT
	)
	
	tween.start()
	yield(tween, "tween_completed")
	end_practice_page.visible = false
	
	correct_pairs = 0
	setup_matching_practice()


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






