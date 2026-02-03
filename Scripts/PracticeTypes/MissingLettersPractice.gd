extends Control


var current_cards = []
var current_question_index = 0
var original_word = ""
var hidden_word = ""
var correct_answer = ""

var available_chars = []
var entered_chars = []
var hidden_indices = []
var corrected_positions = []
var correct_word = ""

var is_checked = false
var all_questions_loaded = false
var is_reviewing_mode = false
var check_button_used = false

var loaded_question_indices = []
var questions_states = {}

var wrong_words_data = []
var current_wrong_word_index = 0

onready var tween = $Tween
onready var letters_container = $UI/LettersContainer as HBoxContainer
onready var word_hint_label = $UI/WordHintLabel
onready var check_button = $UI/CheckButton
onready var next_question_button = $UI/NextQuestionButton
onready var correct_button = $UI/CorrectButton
onready var delete_letter_button = $UI/LettersButtons/DeleteLetterButton
onready var next_button = $UI/NextButton
onready var previous_button = $UI/PreviousButton
onready var cards_left_label = $CardsLeftLabel

onready var end_practice_page = $EndPracticePage
onready var end_practice_label = $EndPracticePage/Label

onready var correct_words_page = $CorrectWordsPage

onready var letter_button_1 = $UI/LettersButtons/LetterButton1
onready var letter_button_2 = $UI/LettersButtons/LetterButton2
onready var letter_button_3 = $UI/LettersButtons/LetterButton3
onready var letter_button_4 = $UI/LettersButtons/LetterButton4
onready var letter_button_5 = $UI/LettersButtons/LetterButton5
onready var letter_button_6 = $UI/LettersButtons/LetterButton6
onready var letter_button_7 = $UI/LettersButtons/LetterButton7
onready var letter_button_8 = $UI/LettersButtons/LetterButton8

onready var letter_label_1 = $UI/LettersLabels/LetterLabel1
onready var letter_label_2 = $UI/LettersLabels/LetterLabel2
onready var letter_label_3 = $UI/LettersLabels/LetterLabel3
onready var letter_label_4 = $UI/LettersLabels/LetterLabel4
onready var letter_label_5 = $UI/LettersLabels/LetterLabel5
onready var letter_label_6 = $UI/LettersLabels/LetterLabel6
onready var letter_label_7 = $UI/LettersLabels/LetterLabel7
onready var letter_label_8 = $UI/LettersLabels/LetterLabel8

var letters_buttons = []
var letters_labels = []

onready var success_rate_label = $EndPracticePage/SuccessRateLabel
onready var correct_answers_num = $EndPracticePage/CorrectAnswersNum
onready var wrong_answers_num =  $EndPracticePage/WrongAnswersNum


onready var wrong_word_hint = $CorrectWordsPage/WrongWordHint
onready var word_label = $CorrectWordsPage/WordLabel
onready var correct_word_label = $CorrectWordsPage/CorrectWordLabel
onready var wrong_word_label = $CorrectWordsPage/WrongWordLabel
onready var back_button = $CorrectWordsPage/BackButton
onready var previous_word_button = $CorrectWordsPage/PreviousWordButton
onready var next_word_button = $CorrectWordsPage/NextWordButton
onready var wrong_word_num = $CorrectWordsPage/WrongWordsNum



func _ready():
	letters_buttons = [
	letter_button_1,
	letter_button_2,
	letter_button_3,
	letter_button_4,
	letter_button_5,
	letter_button_6,
	letter_button_7,
	letter_button_8
]
	
	letters_labels = [
	letter_label_1,
	letter_label_2,
	letter_label_3,
	letter_label_4,
	letter_label_5,
	letter_label_6,
	letter_label_7,
	letter_label_8
]
	
	for btn in letters_buttons:
		if btn != null:
			btn.connect("pressed", self, "_on_LetterButton_pressed", [btn])
	
	current_cards = PracticeManager.get_current_cards()
	
	var all_chars = []
	for card in current_cards:
		var word = card["data"]["field_1"]
		for c in word:
			if not c in all_chars:
				all_chars.append(c)
	available_chars = all_chars
	
	check_button.disabled = true
	check_button.modulate.a = 0.5
	
	next_question_button.disabled = true
	next_question_button.modulate.a = 0.5 if next_question_button.disabled else 1.0
	
	end_practice_page.visible = false
	
	_collect_unique_chars()
	_update_letter_buttons()
	_update_display()
	update_cards_counter()
	load_question()


func _create_letter_font():
	var font = DynamicFont.new()
	font.font_data = load("res://JosefinSans-Regular.ttf")
	font.size = 70
	return font


func load_question():
	if current_question_index >= current_cards.size():
		show_completion_message()
		return
	
	entered_chars.clear()
	hidden_indices.clear()
	corrected_positions.clear()
	is_checked = false
	
	check_button_used = false
	
	var letters_container_pos = letters_container.rect_position
	var letters_container_size = letters_container.rect_size
	letters_container.queue_free()
	letters_container = HBoxContainer.new()
	letters_container.rect_position = letters_container_pos
	letters_container.rect_size = letters_container_size
	letters_container.alignment = BoxContainer.ALIGN_CENTER
	add_child(letters_container)
	
	var card = current_cards[current_question_index]
	original_word = card["data"]["field_1"].to_lower()
	
	word_hint_label.text = card["data"]["field_2"]
	
	if not loaded_question_indices.has(current_question_index):
		loaded_question_indices.append(current_question_index)
	
	if original_word.empty():
		current_question_index += 1
		load_question()
		return
	
	correct_word = original_word
	if correct_word.length() > 0:
		correct_word = correct_word.substr(0, 1).to_upper() + correct_word.substr(1)
	
	if questions_states.has(current_question_index):
		var state = questions_states[current_question_index]
		entered_chars.clear()
		corrected_positions.clear()
		
		for char_data in state["chars_state"]:
			if char_data["char"] != "_":
				entered_chars.append({
					"position": char_data["position"],
					"char": char_data["char"]
				})
			if char_data["is_corrected"]:
				corrected_positions.append(char_data["position"])
		
		is_checked = state["is_checked"]
		check_button_used = state["check_button_used"]
		available_chars = state["available_chars"]
		hidden_indices = state["hidden_indices"]
	
		if state["is_checked"]:
			var has_errors = false
			for char_data in state["chars_state"]:
				if char_data["char"] != "_" and char_data["char"] != correct_word[char_data["position"]].to_lower():
					has_errors = true
					break
			correct_button.disabled = !has_errors
			correct_button.modulate.a = 1.0 if has_errors else 0.5
	
	else:
		for pos in hidden_indices:
			var lbl = letters_container.get_node("Char_%d" % pos)
			if lbl != null:
				lbl.text = "_"
		
		hide_random_letters(original_word)
		available_chars = _select_random_chars()
	
	if PracticeManager.hide_all_letters:
		hidden_indices.clear()
		for i in range(correct_word.length()):
			if PracticeManager.show_first_letter and i == 0:
				continue
			hidden_indices.append(i)
	elif PracticeManager.show_first_letter:
		if hidden_indices.has(0):
			hidden_indices.erase(0)
	
	if loaded_question_indices.size() >= current_cards.size():
		all_questions_loaded = true
	else:
		all_questions_loaded = false
	
	check_button.disabled = true
	check_button.modulate.a = 0.5 if check_button.disabled else 1.0
	
	_create_letter_labels()
	yield(get_tree(), "idle_frame")
	
	_update_letter_buttons()
	_update_letter_display()
	update_cards_counter()
	
	var filled_count = 0
	for pos in hidden_indices:
		var lbl = letters_container.get_node_or_null("Char_%d" % pos)
		if lbl != null and lbl.text != "_":
			filled_count += 1
	
	if not check_button_used and filled_count >= hidden_indices.size():
		check_button.disabled = false
		check_button.modulate.a = 1.0
	else:
		check_button.disabled = true
		check_button.modulate.a = 0.5
	
	correct_button.disabled = true
	correct_button.modulate.a = 0.5
	
	update_navigation_buttons()


func hide_random_letters(word: String):
	if PracticeManager.hide_all_letters:
		hidden_indices.clear()
		for i in range(word.length()):
			if PracticeManager.show_first_letter and i == 0:
				continue
			hidden_indices.append(i)
	else:
		var letters_to_hide = min(3, word.length())
		var possible_indices = []
		for i in range(word.length()):
			possible_indices.append(i)
		possible_indices.shuffle()
		hidden_indices = possible_indices.slice(0, letters_to_hide)
		hidden_indices.sort()



func get_hidden_letters_count(word_length):
	match word_length:
		1:
			return 0
		2, 3:
			return 1
		4, 5:
			return 2
		6:
			return 2 if (randi() % 2) == 0 else 3
		7, 8:
			return 3 if (randi() % 2) == 0 else 4
		9, 10:
			return 4 if (randi() % 2) == 0 else 5
		_:
			return min(5, word_length - 1)


func _create_letter_labels():
	for child in letters_container.get_children():
		child.queue_free()
		
	var font = _create_letter_font()
	for i in range(correct_word.length()):
		var lbl = Label.new()
		lbl.name = "Char_%d" % i
		
		if hidden_indices.has(i):
			var char_text = "_"
			var is_corrected = false
			
			if questions_states.has(current_question_index):
				for char_data in questions_states[current_question_index]["chars_state"]:
					if char_data["position"] == i:
						char_text = char_data["char"]
						is_corrected = char_data["is_corrected"]
						break
			lbl.text = char_text.to_upper() if i == 0 else char_text
			
			if is_corrected:
				lbl.add_color_override("font_color", Color.yellow)
			elif is_checked:
				if char_text == correct_word[i].to_lower():
					lbl.add_color_override("font_color", Color.green)
				else:
					lbl.add_color_override("font_color", Color.red)
			else:
				lbl.add_color_override("font_color", Color.blue if char_text != "_" else Color.gray)
		else:
			lbl.text = correct_word[i].to_upper() if i == 0 else correct_word[i].to_lower()
			lbl.add_color_override("font_color", Color.gray)
			
		lbl.add_font_override("font", font)
		lbl.add_color_override("font_color", Color.gray)
		letters_container.add_child(lbl)
		
#		if PracticeManager.hide_all_letters:
#			lbl.text = "_"
#		elif PracticeManager.show_first_letter and i == 0:
#			lbl.text = correct_word[0].to_upper()
#		elif hidden_indices.has(i):
#			lbl.text = "_"
#		else:
#			lbl.text = correct_word[i]


func is_position_filled(pos):
	for entry in entered_chars:
		if entry["position"] == pos:
			return true
	return false


func _update_letter_display():
	var filled_count = 0
	
	for entry in entered_chars:
		var pos = entry["position"]
		var chars = entry["char"]
		
		var lbl = letters_container.get_node_or_null("Char_%d" % pos)
		if lbl == null:
			continue
			
		lbl.text = chars.to_upper() if pos == 0 else chars.to_lower()
		
		if corrected_positions.has(pos):
			lbl.add_color_override("font_color", Color.yellow)
		elif is_checked:
			if chars == correct_word[pos].to_lower():
				lbl.add_color_override("font_color", Color.green)
			else:
				lbl.add_color_override("font_color", Color.red)
		else:
			lbl.add_color_override("font_color", Color.blue)
		
		filled_count += 1
	
	if not check_button_used:
		if filled_count >= hidden_indices.size():
			check_button.disabled = false
			check_button.modulate.a = 1.0
		else:
			check_button.disabled = true
			check_button.modulate.a = 0.5


func _update_letter_buttons():
	for i in range(min(letters_labels.size(), available_chars.size())):
		letters_labels[i].text = available_chars[i].to_lower()
	for i in range(available_chars.size(), letters_labels.size()):
		letters_labels[i].text = ""
		letters_buttons[i].disabled = true


func _collect_unique_chars():
	var all_chars = []
	var seen_chars = {}
	
	for card in current_cards:
		var word = card["data"].get("field_1", "").to_lower()
		for c in word:
			var char_str = str(c)
			if not seen_chars.has(char_str):
				seen_chars[char_str] = true
				all_chars.append(char_str)
	
	check_button.disabled = true
	check_button.modulate.a = 0.5 if check_button.disabled else 1.0
	
	return all_chars


func _update_display():
	var display_chars = []
	var filled_count = 0
	
	for i in range(correct_word.length()):
		if hidden_indices.has(i):
			display_chars.append("_")
		else:
			display_chars.append(correct_word[i])
	
	for entry in entered_chars:
		var pos = entry["position"]
		var chars = entry["char"]
		if pos < display_chars.size():
			var formatted_char = chars
			if pos == 0:
				formatted_char = chars.to_upper()
			else:
				formatted_char = chars.to_lower()
			
			var color = null
				
			if corrected_positions.has(pos):
				color = "yellow"
			elif is_checked:
				if chars == correct_word[pos].to_lower():
					color = "green"
				else:
					color = "red"
			else:
				color = "blue"
			
			display_chars[pos] = "[color=%s]%s[/color]" % [color, formatted_char]
			filled_count += 1
	
	check_button.disabled = filled_count < hidden_indices.size()
	check_button.modulate.a = 0.5 if check_button.disabled else 1.0


func _on_LetterButton_pressed(button):
	var char_index = letters_buttons.find(button)
	if char_index == -1:
		return
	
	var selected_char = letters_labels[char_index].text.to_lower()
	
	for pos in hidden_indices:
		var lbl = letters_container.get_node("Char_%d" % pos)
		if lbl.text == "_":
			entered_chars.append({"char": selected_char, "position": pos})
			lbl.text = selected_char.to_upper() if pos == 0 else selected_char
			break
			
	_update_letter_display()
	save_current_question_state()


func _select_random_chars():
	var hidden_chars = []
	for pos in hidden_indices:
		var ch = correct_word[pos].to_lower()
		if not hidden_chars.has(ch):
			hidden_chars.append(ch)
			
	var all_chars = []
	for card in current_cards:
		var w = card["data"]["field_1"].to_lower()
		for c in w:
			if not all_chars.has(c):
				all_chars.append(c)
	all_chars.shuffle()
	
	var selected_chars = hidden_chars.duplicate()
	for c in all_chars:
		if selected_chars.size() >= 8:
			break
		if not selected_chars.has(c):
			selected_chars.append(c)
	selected_chars.shuffle()
	return selected_chars


func _on_CheckButton_pressed():
	is_checked = true
	var has_errors = false
	
	check_button_used = true
	check_button.disabled = true
	check_button.modulate.a = 0.5
	
	for entry in entered_chars:
		var pos = entry["position"]
		if entry["char"] != correct_word[pos].to_lower():
			has_errors = true
			break
			
	correct_button.disabled = !has_errors
	correct_button.modulate.a = 1.0 if has_errors else 0.5
	
	
	next_question_button.disabled = false
	next_question_button.modulate.a = 0.5 if next_question_button.disabled else 1.0
	
	for btn in letters_buttons:
		btn.disabled = true
		btn.modulate.a = 0.5
	
	delete_letter_button.disabled = true
	delete_letter_button.modulate.a = 0.5 if delete_letter_button.disabled else 1.0
	
	
	_update_letter_display()
	save_current_question_state()


func _on_NextQuestionButton_pressed():
	save_current_question_state()
	
	var next_question_index = loaded_question_indices.max() + 1 if loaded_question_indices.size() > 0 else 0
	
	if next_question_index >= current_cards.size():
		show_completion_message()
		return
	
	is_checked = false
	entered_chars.clear()
	hidden_indices.clear()
	corrected_positions.clear()
	
	var letters_container_pos = letters_container.rect_position
	var letters_container_size = letters_container.rect_size
	letters_container.queue_free()
	letters_container = HBoxContainer.new()
	letters_container.rect_position = letters_container_pos
	letters_container.rect_size = letters_container_size
	letters_container.alignment = BoxContainer.ALIGN_CENTER
	add_child(letters_container)
	
	current_question_index = next_question_index
	
	next_question_button.disabled = true
	next_question_button.modulate.a = 0.5 if next_question_button.disabled else 1.0
	
	for btn in letters_buttons:
		btn.disabled = false
		btn.modulate.a = 1.0
	
	delete_letter_button.disabled = false
	delete_letter_button.modulate.a = 0.5 if delete_letter_button.disabled else 1.0
	
	check_button.disabled = false
	check_button.modulate.a = 0.5 if check_button.disabled else 1.0
	
	update_cards_counter()
	load_question()



func _on_CorrectButton_pressed():
	for entry in entered_chars:
		var pos = entry["position"]
		var chars = entry["char"]
		if chars != correct_word[pos].to_lower():
			corrected_positions.append(pos)
			entry["char"] = correct_word[pos].to_lower()
			var lbl = letters_container.get_node("Char_%d" % pos)
			
			tween.interpolate_property(
				lbl,
				"modulate:a",
				1,
				0,
				0.3,Tween.TRANS_LINEAR,Tween.EASE_IN
			)
			tween.interpolate_property(
				lbl,
				"rect_position:y",
				lbl.rect_position.y,
				lbl.rect_position.y + 30,
				0.3,Tween.TRANS_LINEAR,Tween.EASE_IN
			)
			tween.start()
#			yield(get_tree().create_timer(0.1), "timeout")
			lbl.text = correct_word[pos].to_lower()
			lbl.modulate.a = 0
			lbl.rect_position.y -= 30
			tween.interpolate_property(
				lbl,
				"modulate:a",
				0,
				1,
				0.3,Tween.TRANS_LINEAR,Tween.EASE_OUT
			)
			tween.interpolate_property(
				lbl,
				"rect_position:y",
				lbl.rect_position.y,
				lbl.rect_position.y + 30,
				0.3,Tween.TRANS_LINEAR,Tween.EASE_OUT
			)
			tween.start()
	
	_update_letter_display()
	correct_button.disabled = true
	correct_button.modulate.a = 0.5
	
	save_current_question_state()


func show_completion_message():
	if is_reviewing_mode:
		pass
	else:
		end_practice_label.text = PracticeManager.get_random_practice_text()
	
	end_practice_page.rect_position = (get_viewport_rect().size - end_practice_page.rect_size) / 2
	end_practice_page.rect_pivot_offset = end_practice_page.rect_size / 2
	
	for btn in letters_container.get_children():
		btn.visible = false
	
	delete_letter_button.disabled = true
	delete_letter_button.modulate.a = 0.5 if delete_letter_button.disabled else 1.0
	
	var results = _calculate_results()
	var total_questions = questions_states.size()
	var success_rate = (float(results["correct"]) / total_questions) * 100.0
	
	success_rate_label.text = "\nSuccess: %.1f%%" % success_rate
	correct_answers_num.text = "Correct Words: %d" % results["correct"]
	wrong_answers_num.text = "Wrong Words: %d" % results["wrong"]
	
	correct_answers_num.add_color_override("font_color", Color.green)
	wrong_answers_num.add_color_override("font_color", Color.red)
	
	
	for question_idx in questions_states.keys():
		var state = questions_states[question_idx]
		if state.has("has_errors") and state["has_errors"]:
			var wrong_data = {
				"hint": current_cards[question_idx]["data"]["field_2"],
				"original_word": state["correct_word"],
				"user_entries": state["chars_state"],
				"hidden_indices": state["hidden_indices"]
			}
			
			wrong_words_data.append(wrong_data)
	
	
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


func _on_DeleteLetterButton_pressed():
	if entered_chars.size() > 0:
		var last_entry = entered_chars.pop_back()
		var lbl = letters_container.get_node("Char_%d" % last_entry["position"])
		lbl.text = "_"
		lbl.add_color_override("font_color", Color.gray)
		_update_letter_display()



func _on_NextButton_pressed():
	save_current_question_state()
	if current_question_index + 1 in loaded_question_indices:
		current_question_index += 1
		update_cards_counter()
		load_question()


func _on_PreviousButton_pressed():
	save_current_question_state()
	if current_question_index > 0:
		current_question_index -= 1
		update_cards_counter()
		load_question()


func update_navigation_buttons():
	previous_button.disabled = current_question_index == 0
	previous_button.modulate.a = 0.5 if previous_button.disabled else 1.0
	
	if all_questions_loaded:
		next_question_button.modulate = Color(1, 0.5, 0.5, 0.5 if next_question_button.disabled else 1.0)
	else:
		next_question_button.modulate = Color("6f9ab1")
		next_question_button.modulate.a = 0.5 if next_question_button.disabled else 1.0
	
	var max_loaded_index = loaded_question_indices.max()
	if current_question_index >= max_loaded_index:
		next_button.disabled = true
		next_button.modulate.a = 0.5
	else:
		next_button.disabled = false
		next_button.modulate.a = 1.0
		
#	next_button.disabled = current_question_index >= current_cards.size() - 1
#	next_button.modulate.a = 0.5 if next_button.disabled else 1.0
	
	if questions_states.has(current_question_index) and questions_states[current_question_index]["is_checked"]:
		correct_button.disabled = !questions_states[current_question_index]["has_errors"]
		correct_button.modulate.a = 1.0 if questions_states[current_question_index]["has_errors"] else 0.5
	else:
		correct_button.disabled = true
		correct_button.modulate.a = 0.5



func save_current_question_state():
	var current_chars = []
	var has_errors = false
	
	for pos in hidden_indices:
		var lbl = letters_container.get_node("Char_%d" % pos)
		if lbl != null:
			var char_text = lbl.text.to_lower()
			if char_text != "_" and char_text != correct_word[pos].to_lower():
				has_errors = true
				
			var char_data = {
				"position": pos,
				"char": lbl.text.to_lower() if lbl.text != "_" else "_",
				"is_corrected": corrected_positions.has(pos)
			}
			
			current_chars.append(char_data)
			
	questions_states[current_question_index] = {
		"chars_state": current_chars,
		"correct_word": correct_word.to_lower(),
		"is_checked": is_checked,
		"check_button_used": check_button_used,
		"available_chars": available_chars.duplicate(),
		"hidden_indices": hidden_indices.duplicate(),
		"has_errors": has_errors
	}


func get_current_unfilled_positions():
	var unfilled = []
	for pos in hidden_indices:
		var lbl = letters_container.get_node_or_null("Char_%d" % pos)
		if lbl != null and lbl.text == "_":
			unfilled.append(pos)
	
	return unfilled



func update_cards_counter():
	var current_question = current_question_index + 1
	var total = current_cards.size()
	cards_left_label.text = "[%d/%d]" % [current_question, total]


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
	is_reviewing_mode = false
	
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
	
	current_question_index = 0
	questions_states.clear()
	loaded_question_indices.clear()
	entered_chars.clear()
	hidden_indices.clear()
	corrected_positions.clear()
	is_checked = false
	
	success_rate_label.text = "\nSuccess: 0.0%"
	correct_answers_num.text = "Correct Words: 0"
	wrong_answers_num.text = "Wrong Words: 0"
	
	correct_answers_num.add_color_override("font_color", Color.gray)
	wrong_answers_num.add_color_override("font_color", Color.gray)
	
	
	if PracticeManager.practice_mode == "Random":
		current_cards.shuffle()
	elif PracticeManager.practice_mode == "DFS":
		pass
	
	
	for btn in letters_container.get_children():
		btn.visible = true
	
	for btn in letters_buttons:
		btn.disabled = false
		btn.modulate.a = 1.0
	
	next_question_button.disabled = true
	next_question_button.modulate.a = 0.5
	
	load_question()


func _on_ReviewButton_pressed():
	end_practice_page.visible = false
	is_reviewing_mode = true
	
	for btn in letters_container.get_children():
		btn.visible = true
	
	current_question_index = 0
	
	next_question_button.disabled = false
	next_question_button.modulate.a = 0.5 if next_question_button.disabled else 1.0
	
	load_question()


func _calculate_results():
	var correct = 0
	var wrong = 0
	
	for question_idx in questions_states.keys():
		var state = questions_states[question_idx]
		
		if not state.has("chars_state") or not state.has("correct_word"):
			wrong += 1
			continue
			
		var chars_state = state["chars_state"]
		var correct_word_saved = state["correct_word"]
		var all_correct = true
		
		for char_data in chars_state:
			var pos = char_data["position"]
			var user_char = char_data["char"]
			
			if pos >= correct_word_saved.length():
				all_correct = false
				break
			
			if user_char != correct_word_saved[pos]:
				all_correct = false
				break
		
		if all_correct:
			correct += 1
		else:
			wrong += 1
	
	return {"correct": correct, "wrong": wrong}



func _on_ShowWrongWords_pressed():
	if wrong_words_data.empty():
		return
	
	correct_words_page.visible = true
	
	current_wrong_word_index = 0
	_show_wrong_word()
	
	correct_words_page.rect_position = (get_viewport_rect().size - correct_words_page.rect_size) / 2
	correct_words_page.rect_pivot_offset = correct_words_page.rect_size / 2
	
	tween.interpolate_property(
		correct_words_page,
		"modulate:a",
		0.0,
		1.0,
		0.4,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	tween.start()


func _show_wrong_word():
	var wrong_data = wrong_words_data[current_wrong_word_index]
	
	wrong_word_hint.text = wrong_data["hint"]
	
	for label in word_label.get_children():
		label.queue_free()
	
	for label in correct_word_label.get_children():
		label.queue_free()
	
	for label in wrong_word_label.get_children():
		label.queue_free()
	
	var font = _create_letter_font()
	
	for i in range(wrong_data["original_word"].length()):
		var lbl = Label.new()
		var lbl_correct = Label.new()
		
		if i == 0:
			lbl.text = "_" if wrong_data["hidden_indices"].has(i) else wrong_data["original_word"][i].to_upper()
			lbl_correct.text = wrong_data["original_word"][i].to_upper()
		else:
			lbl.text = "_" if wrong_data["hidden_indices"].has(i) else wrong_data["original_word"][i].to_lower()
			lbl_correct.text = wrong_data["original_word"][i].to_lower()
		lbl.add_font_override("font", font)
		word_label.add_child(lbl)
		
		lbl_correct.add_font_override("font", font)
		for char_data in wrong_data["user_entries"]:
			if char_data["position"] == i:
				if char_data["char"] != wrong_data["original_word"][i].to_lower():
					lbl_correct.add_color_override("font_color", Color.yellow)
				break
		correct_word_label.add_child(lbl_correct)
		
		var lbl_wrong = Label.new()
		lbl_wrong.text = "_"
		lbl_wrong.add_font_override("font", font)
		for char_data in wrong_data["user_entries"]:
			if char_data["position"] == i:
				if i == 0:
					lbl_wrong.text = char_data["char"].to_upper()
				else:
					lbl_wrong.text = char_data["char"].to_lower()
					
				if char_data["char"] == wrong_data["original_word"][i].to_lower():
					lbl_wrong.add_color_override("font_color", Color.green)
				else:
					lbl_wrong.add_color_override("font_color", Color.red)
				break
		wrong_word_label.add_child(lbl_wrong)
	
	wrong_word_num.text = "%d / %d" % [current_wrong_word_index + 1, wrong_words_data.size()]
	
	previous_word_button.disabled = current_wrong_word_index == 0
	previous_word_button.modulate.a = 0.5 if previous_word_button.disabled else 1.0
	
	next_word_button.disabled = current_wrong_word_index >= wrong_words_data.size() - 1
	next_word_button.modulate.a = 0.5 if next_word_button.disabled else 1.0


func _on_NextWordButton_pressed():
	if current_wrong_word_index  < wrong_words_data.size() - 1:
		current_wrong_word_index += 1
		_show_wrong_word()


func _on_PreviousWordButton_pressed():
	if current_wrong_word_index > 0:
		current_wrong_word_index -= 1
		_show_wrong_word()



func _on_BackButton_pressed():
	tween.interpolate_property(
		correct_words_page,
		"modulate:a",
		1.0,
		0.0,
		0.4,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	tween.start()
	yield(tween, "tween_completed")
	
	correct_words_page.visible = false















