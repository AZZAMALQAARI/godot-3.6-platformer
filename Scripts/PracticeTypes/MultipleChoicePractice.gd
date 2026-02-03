extends Control


var current_question_type = "WordToMeaning"

var question_types = ["WordToMeaning", "MeaningToWord", "WordToPartOfSpeech"]
var current_question_type_per_card = {}

onready var tween = $Tween

onready var question_label = $QuestionLabel
onready var question_type_label = $QuestionTypeLabel
onready var question_counter_label = $UI/CurrentQuestionLabel
onready var correct_answers_num = $EndPracticePage/CorrectAnswersNum
onready var wrong_answers_num = $EndPracticePage/WrongAnswersNum
onready var success_rate_label = $EndPracticePage/SuccessRateLabel

onready var first_answer = $Answers/Buttons/FirstAnswer
onready var first_answer_label = $Answers/Labels/FirstAnswerLabel
onready var second_answer = $Answers/Buttons/SecondAnswer
onready var second_answer_label = $Answers/Labels/SecondAnswerLabel
onready var third_answer = $Answers/Buttons/ThirdAnswer
onready var third_answer_label = $Answers/Labels/ThirdAnswerLabel
onready var fourth_answer = $Answers/Buttons/FourthAnswer
onready var fourth_answer_label = $Answers/Labels/FourthAnswerLabel

onready var check_button = $UI/CheckButton
onready var next_question_button = $UI/NextQuestion
onready var previous_button = $UI/PreviousButton
onready var next_button = $UI/NextButton

onready var end_practice_page = $EndPracticePage
onready var practice_end_label = $EndPracticePage/Label
var practice_end_texts = [
	"Congratulations",
	"Keep it up",
	"Well done"
]

var wrong_answrs_data = []
var current_wrong_answer_index = 0
onready var answers_page = $AnswersPage
onready var question_label_answers = $AnswersPage/Question
onready var correct_answer_label = $AnswersPage/CorrectAnswerLabel
onready var wrong_answer_label = $AnswersPage/WrongtAnswerLabel
onready var correct_texture =  $AnswersPage/CorrectTexture
onready var wrong_texture = $AnswersPage/WrongTexture
onready var next_answer = $AnswersPage/NextAnswer
onready var previous_answer = $AnswersPage/PreviousAnswer
onready var wrong_answers_num_label = $AnswersPage/WrongAnswersNum
onready var question_type_text_answer_page = $AnswersPage/QuestionTypeText


var selected_answer_color = Color("4c9891")
var default_answer_color = Color("FFFFFF")
var answer_buttons = []
var answer = ""
var selected_answer: String = ""

var correct_label_color = Color("52ff4d")
var wrong_label_color = Color("ff4d4d")
var selected_text_color = Color("ffd700")
var default_text_color = Color("000000")

onready var answer_labels = [
	first_answer_label as Label,
	second_answer_label as Label,
	third_answer_label as Label,
	fourth_answer_label as Label
]

var current_question_index := 0
var max_reached_index := 0
var questions: Array = []
var current_cards: Array = []
var correct_answer: String = ""

var used_cards = []

var user_answers = {}
var reviewd_questions = []
var current_state = "unanswered"

var question_history = {}
var last_loaded_question_index = 0
var current_answers_order = {}



func _ready():
	question_history.clear()
	last_loaded_question_index = 0
	
	answer_buttons = [
		first_answer,
		second_answer,
		third_answer,
		fourth_answer
	]
	
	
	current_cards = PracticeManager.get_current_cards()
	_prepare_questions()
	_show_question()
	_setup_answer_labels()
	_show_random_text()
	
	next_question_button.disabled = true
	next_question_button.modulate.a = 0.5
	
	check_button.disabled = true
	check_button.modulate.a = 0.5
	
	previous_button.disabled = true
	previous_button.modulate.a = 0.5
	
	next_button.disabled = true
	next_button.modulate.a = 0.5
	
	correct_texture.modulate = Color.green
	correct_answer_label.add_color_override("font_color", correct_label_color)
	
	wrong_texture.modulate = Color.red
	wrong_answer_label.add_color_override("font_color", wrong_label_color)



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



func _on_FirstAnswer_pressed():
	_handle_answer_pressed(0)


func _on_SecondAnswer_pressed():
	_handle_answer_pressed(1)


func _on_ThirdAnswer_pressed():
	_handle_answer_pressed(2)


func _on_FourthAnswer_pressed():
	_handle_answer_pressed(3)



func _handle_answer_pressed(index: int):
	if question_history.has(last_loaded_question_index) and question_history[last_loaded_question_index]["checked"]:
		return
	
	if index >= answer_labels.size():
		return
	
	if current_state != "unanswered":
		return
	
	selected_answer = answer_labels[index].text
	
	for i in range(answer_buttons.size()):
		answer_buttons[i].modulate = default_answer_color
		answer_labels[i].add_color_override("font_color", default_text_color)
	
	answer_buttons[index].modulate = selected_answer_color
	answer_labels[index].add_color_override("font_color", selected_text_color)
	
	
	check_button.disabled = false
	check_button.modulate.a = 1.0
	next_question_button.disabled = true
	next_question_button.modulate.a = 0.5
	
	user_answers[current_question_index] = selected_answer
	max_reached_index = max(max_reached_index, current_question_index)



func _prepare_questions():
	used_cards.clear()
	var cards = PracticeManager.get_current_cards()
	
	current_question_type = PracticeManager.selected_multiple_choice_type
	
	var is_all_types = PracticeManager.selected_multiple_choice_type == "AllTypes"
	
	if PracticeManager.current_order == "Random":
		cards.shuffle()
	
	questions.clear()
	current_question_type_per_card.clear()
	
	for card in cards:
		var card_data = card["data"] if card.has("data") else card
		
		var question_type = PracticeManager.selected_multiple_choice_type
		if is_all_types:
			question_type = question_types[randi() % question_types.size()]
			current_question_type_per_card[card.get("id", "")] = question_type
		
		var answers = _prepare_answers(card.get("id", ""), question_type)
		
		var question_text = ""
		match question_type:
			"WordToMeaning":
				question_text = card_data.get("field_1", "No Question")
			"MeaningToWord":
				question_text = card_data.get("field_2", "No Question")
			"WordToPartOfSpeech":
				question_text = card_data.get("field_1", "No Question")
		
		
		questions.append({
			"question": question_text,
			"correct_answer": answers[0],
			"card_id": card.get("id", ""),
			"full_card": card,
			"original_answers": answers.duplicate(),
			"question_type": question_type
		})
	
		current_answers_order[questions.size() - 1] = answers.duplicate()



func _show_question():
	selected_answer = ""
	current_state = "unanswered"
	
	if current_question_index >= questions.size():
		_show_end_page()
		return
	
	if check_button.disabled:
		_highlight_correct_answer(true)
		_set_answer_buttons_state(true)
	
	var current_question = questions[current_question_index]
	question_label.text = current_question["question"]
	
	current_question_type = current_question["question_type"]
	_update_question_type_label()
	
	var correct_card_id = current_question["card_id"]
	for card in current_cards:
		if card.get("id", "") == correct_card_id:
			var card_data = card["data"] if card.has("data") else card
			match current_question_type:
				"WordToMeaning":
					correct_answer = card_data.get("field_2", "No Answer")
				"MeaningToWord":
					correct_answer = card_data.get("field_1", "No Answer")
				"WordToPartOfSpeech":
					correct_answer = card_data.get("word_type_text", "None")
			break
	
	var answers_to_show = current_question["original_answers"]
	
	for i in range(answer_labels.size()):
		if i < answers_to_show.size():
			answer_labels[i].text = answers_to_show[i]
		else:
			answer_labels[i].text = "No Answer"
	
	_reset_answer_buttons()
	
	if question_history.has(current_question_index):
		var history = question_history[current_question_index]
		_highlight_single_answer(history["selected"], history["is_correct"])
		_set_answer_buttons_state(true)
	else:
		_reset_answer_buttons()
	
	next_button.disabled = (current_question_index >= last_loaded_question_index)
	next_button.modulate.a = 0.5 if next_button.disabled else 1.0
	
	previous_button.disabled = (current_question_index == 0)
	previous_button.modulate.a = 0.5 if previous_button.disabled else 1.0
	
	question_counter_label.text = "[%d/%d]" % [current_question_index + 1, questions.size()]


func _prepare_answers(correct_card_id: String, question_type: String) -> Array:
	var answers = []
	var correct_answer_text = ""
	var correct_card_data = {}
	
	for card in current_cards:
		if card.get("id", "") == correct_card_id:
			correct_card_data = card["data"] if card.has("data") else card
			break
	
	match question_type:
		"WordToMeaning":
			correct_answer_text = correct_card_data.get("field_2", "No Answer")
		"MeaningToWord":
			correct_answer_text = correct_card_data.get("field_1", "No Answer")
		"WordToPartOfSpeech":
			correct_answer_text = correct_card_data.get("word_type_text", "None")
	
	answers.append(correct_answer_text)
	
	var other_answers = []
	
	if question_type == "WordToPartOfSpeech":
		var unique_word_types = {}
		for card in current_cards:
			var card_data = card["data"] if card.has("data") else card
			var word_type = card_data.get("word_type_text", "None")
			if word_type != correct_answer_text:
				unique_word_types[word_type] = true
				
		var unique_types_array = unique_word_types.keys()
		unique_types_array.shuffle()
		
		for i in range(min(3, unique_types_array.size())):
			other_answers.append(unique_types_array[i])
		
		while other_answers.size() < 3:
			other_answers.append("None")
	else:
		for card in current_cards:
			if card.get("id", "") != correct_card_id:
				var card_data = card["data"] if card.has("data") else card
				var wrong_answer = ""
				match question_type:
					"WordToMeaning":
						wrong_answer = card_data.get("field_2", "No Answer")
					"MeaningToWord":
						wrong_answer = card_data.get("field_1", "No Answer")
					"WordToPartOfSpeech":
						wrong_answer = card_data.get("word_type_text", "No Answer")
				other_answers.append(wrong_answer)
		other_answers.shuffle()
	
	randomize()
	
	for i in range(min(3, other_answers.size())):
		answers.append(other_answers[i])
	
	while answers.size() < 4:
		answers.append("None")
	
	answers.shuffle()
	current_answers_order[current_question_index] = answers.duplicate()
	
	return answers


func _reset_answer_buttons():
	for button in answer_buttons:
		button.disabled = false
		button.modulate = default_answer_color
	
	for label in answer_labels:
		label.add_color_override("font_color", default_text_color)
	
	check_button.disabled = true
	check_button.modulate.a = 0.5
	
	
	selected_answer = ""
	current_state = "unanswered"


func _on_AnswerLabel_gui_input(event):
	if event is InputEventMouseButton and event.pressed:
		for i in range(answer_labels.size()):
			if answer_labels[i].get_global_rect().has_point(event.global_position):
				_check_answer(answer_labels[i].text)
				break


func _check_answer(selected_answer: String):
	if selected_answer == correct_answer:
		print("correct answer!")
		
		_highlight_correct_answer(true)
	else:
		print("incorrect answer. the correct answer is: ", correct_answer)
	
	yield(get_tree().create_timer(1.0), "timeout")
	current_question_index += 1
	_show_question()


func _highlight_correct_answer(is_correct: bool):
	for i in range(answer_labels.size()):
		if answer_labels[i].text == correct_answer:
			answer_labels[i].add_color_override("font_color", correct_label_color)
			answer_buttons[i].modulate = Color.green
		else:
			answer_labels[i].add_color_override("font_color", default_text_color)
			answer_buttons[i].modulate = default_answer_color
	
	if not is_correct:
		for i in range(answer_labels.size()):
			if answer_labels[i].text == selected_answer:
				answer_labels[i].add_color_override("font_color", wrong_label_color)
				answer_buttons[i].modulate = Color.red
	
#	yield(get_tree().create_timer(1.5), "timeout")
#	for label in answer_labels:
#		label.add_color_override("font_color", Color.white)
#	for button in answer_buttons:
#		button.modulate = default_answer_color


func _on_AnswerButton_pressed(button_index: int):
	var selected_answer = answer_labels[button_index].text
	
	current_question_index += 1
	_show_question()


func _setup_answer_labels():
	for label in answer_labels:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.connect("gui_input", self , "_on_AnswerLabel_gui_input")


func _on_CheckButton_pressed():
	if selected_answer.empty():
		return
	
	var is_correct = (selected_answer == correct_answer)
	
	question_history[current_question_index] = {
		"selected": selected_answer,
		"correct": correct_answer,
		"checked": true,
		"is_correct": is_correct
	}
	
	_highlight_single_answer(selected_answer, is_correct)
	_set_answer_buttons_state(true)
	
	next_question_button.disabled = (current_question_index != last_loaded_question_index)
	next_question_button.modulate.a = 0.5 if next_question_button.disabled else 1.0
	
	if current_question_index == questions.size() - 1:
		next_question_button.disabled = false
		next_question_button.modulate = Color.gold
		next_question_button.modulate.a = 1.0


func _on_NextQuestion_pressed():
	if last_loaded_question_index < questions.size() - 1:
		last_loaded_question_index += 1
		current_question_index = last_loaded_question_index
		_show_question()
		
		next_question_button.disabled = true
		next_question_button.modulate.a = 0.5
		
		previous_button.disabled = (current_question_index == 0)
		previous_button.modulate.a = 0.5 if previous_button.disabled else 1.0
		
	else:
		if selected_answer != "" && !question_history.has(current_question_index):
			var is_correct = (selected_answer == correct_answer)
			question_history[current_question_index] = {
				"selected": selected_answer,
				"correct": correct_answer,
				"checked": true,
				"is_correct": is_correct
			}
		
		_show_end_page()



func _on_PreviousButton_pressed():
	if current_question_index > 0:
		current_question_index -= 1
		_show_question()
		
		next_button.disabled = (current_question_index >= last_loaded_question_index)
		next_button.modulate.a = 0.5 if next_button.disabled else 1.0
		
		previous_button.disabled = (current_question_index == 0)
		previous_button.modulate.a = 0.5 if previous_button.disabled else 1.0


func _on_NextButton_pressed():
	if current_question_index < last_loaded_question_index:
		current_question_index += 1
		_show_question()
		
		previous_button.disabled = (current_question_index == 0)
		previous_button.modulate.a = 0.5 if previous_button.disabled else 1.0


func _set_answer_buttons_state(is_checked: bool):
	for button in answer_buttons:
		button.disabled = is_checked
	check_button.disabled = is_checked
	check_button.modulate.a = 0.5 if check_button.disabled else 1.0

func _disable_answer_buttons():
	for button in answer_buttons:
		button.disabled = true
		check_button.disabled = true
		check_button.modulate.a = 0.5 if check_button.disabled else 1.0


func _highlight_single_answer(user_answer: String, is_correct: bool):
	for label in answer_labels:
		label.add_color_override("font_color", default_text_color)
		
	for button in answer_buttons:
		button.modulate = default_answer_color
	
	for i in range(answer_labels.size()):
		if answer_labels[i].text == user_answer:
			answer_labels[i].add_color_override("font_color",
			correct_label_color if is_correct else wrong_label_color)
			answer_buttons[i].modulate = Color.green if is_correct else Color.red
		
		if answer_labels[i].text == correct_answer and answer_labels[i].text != user_answer:
			answer_labels[i].add_color_override("font_color", correct_label_color)
			answer_buttons[i].modulate = Color.green


func _show_end_page():
	var results = _calculate_results()
	var total_questions = questions.size()
	var success_rate = (float(results["correct"]) / total_questions) * 100
	
	correct_answers_num.text = "Correct: %d" % results["correct"]
	wrong_answers_num.text = "Wrong: %d" % results["wrong"]
	
	success_rate_label.text = "\nSuccess: %.1f%%" % success_rate
	
	correct_answers_num.add_color_override("font_color", Color.green)
	wrong_answers_num.add_color_override("font_color", Color.red)
	
	wrong_answrs_data.clear()
	for i in range(questions.size()):
		if question_history.has(i) and not question_history[i]["is_correct"]:
			var question_data = {
				"question": questions[i]["question"],
				"correct_answer": question_history[i]["correct"],
				"wrong_answer": question_history[i]["selected"],
				"question_type": questions[i]["question_type"]
			}
			wrong_answrs_data.append(question_data)
	
	
	tween.interpolate_property(
		$UI,
		"modulate:a",
		1.0,
		0.0,
		0.3,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	
	tween.interpolate_property(
		$Answers,
		"modulate:a",
		1.0,
		0.0,
		0.3,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	
	end_practice_page.visible = true
	end_practice_page.modulate.a = 0
	end_practice_page.rect_position = $ColorRect.rect_position
	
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
	
	$UI.visible = false
	$Answers.visible = false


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
	current_question_index = 0
	last_loaded_question_index = 0
	max_reached_index = 0
	selected_answer = ""
	current_state = "unanswered"
	user_answers.clear()
	question_history.clear()
	current_answers_order.clear()
	
	_prepare_questions()
	question_counter_label.text = "[%d/%d]" % [current_question_index + 1, questions.size()]
	
	end_practice_page.visible = false
	$UI.visible = true
	$UI.modulate.a = 1.0
	$Answers.visible = true
	$Answers.modulate.a = 1.0
	question_label.visible = true
	
	next_question_button.disabled = true
	next_question_button.modulate.a = 0.5
	
	next_button.disabled = true
	next_button.modulate.a = 0.5
	
	previous_button.disabled = true
	previous_button.modulate.a = 0.5
	
	check_button.disabled = true
	check_button.visible = true
	check_button.modulate.a = 0.5
	
	_show_question()
	
	rect_pivot_offset = rect_size / 2
	rect_position = (get_viewport_rect().size - rect_size) / 2
	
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


func _calculate_results():
	var correct = 0
	var wrong = 0
	
	for i in range(questions.size()):
		if question_history.has(i):
			if question_history[i]["is_correct"]:
				correct += 1
			else:
				wrong += 1
	
	return {"correct": correct, "wrong": wrong}


func _update_question_type_label():
	var text = ""
	var color = Color.white
	
	match current_question_type:
		"WordToMeaning":
			text = "Choose the correct meaning"
		"MeaningToWord":
			text = "Choose the correct word"
		"WordToPartOfSpeech":
			text = "Choose the correct part of speech"
	
	question_type_label.text = text
	question_type_label.add_color_override("font_color", color)



func _show_wrong_answers():
	if wrong_answrs_data.empty():
		return
		
	answers_page.visible = false
	answers_page.rect_pivot_offset = answers_page.rect_size / 2
	answers_page.rect_position = (get_viewport_rect().size - answers_page.rect_size) / 2
	
	question_type_text_answer_page.modulate.a = 0
	
	tween.interpolate_property(
		answers_page,
		"modulate:a",
		0,
		1,
		0.3
	)
	
	tween.interpolate_property(
		question_type_text_answer_page,
		"modulate:a",
		0,
		1,
		0.3
	)
	
	tween.start()
	answers_page.visible = true
	
	current_wrong_answer_index = 0
	_update_wrong_answer_display()
	
	wrong_answers_num_label.text = "Wrong Answers: 1/%d" % wrong_answrs_data.size()


func _update_wrong_answer_display():
	if wrong_answrs_data.empty():
		return
	
	var current_data = wrong_answrs_data[current_wrong_answer_index]
	
	question_label_answers.text = current_data["question"]
	correct_answer_label.text = current_data["correct_answer"]
	wrong_answer_label.text = current_data["wrong_answer"]
	
	match current_data["question_type"]:
		"WordToMeaning":
			question_type_text_answer_page.text = "Choose the correct meaning"
		"MeaningToWord":
			question_type_text_answer_page.text = "Choose the correct word"
		"WordToPartOfSpeech":
			question_type_text_answer_page.text = "Choose the correct part of speech"
	
	wrong_answers_num_label.text = "Wrong Answers: %d/%d" % [current_wrong_answer_index + 1, wrong_answrs_data.size()]
	
	next_answer.disabled = current_wrong_answer_index >= wrong_answrs_data.size() - 1
	next_answer.modulate.a = 0.5 if next_answer.disabled else 1.0
	
	previous_answer.disabled = current_wrong_answer_index <= 0
	previous_answer.modulate.a = 0.5 if previous_answer.disabled else 1.0


func _on_ReviewButton_pressed():
	end_practice_page.visible = false
	
	current_question_index = 0
	last_loaded_question_index = questions.size() - 1
	
	$UI.visible = true
	$Answers.visible = true
	$QuestionLabel.visible = true
	
	_set_review_mode(true)
	
	_show_question()
	
	tween.interpolate_property(
		$UI,
		"modulate:a",
		0.0,
		1.0,
		0.3,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	
	tween.interpolate_property(
		$Answers,
		"modulate:a",
		0.0,
		1.0,
		0.3,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	
	tween.start()


func _set_review_mode(enabled: bool):
	check_button.disabled = enabled
	check_button.visible = not enabled
	
	for button in answer_buttons:
		button.disabled = enabled
	
	next_button.disabled = false
	previous_button.disabled = false


func _on_ShowWrongAnswers_pressed():
	_show_wrong_answers()


func _on_NextAnswer_pressed():
	if current_wrong_answer_index < wrong_answrs_data.size() - 1:
		current_wrong_answer_index += 1
		_update_wrong_answer_display()


func _on_PreviousAnswer_pressed():
	if current_wrong_answer_index > 0:
		current_wrong_answer_index -= 1
		_update_wrong_answer_display()


func _on_BackButton_pressed():
	tween.interpolate_property(
		answers_page,
		"modulate:a",
		1,
		0,
		0.3
	)
	
	tween.start()
	yield(tween, "tween_completed")
	answers_page.visible = false







