extends Control


var option_buttons = []
var selected_mode = ""
var next_scene_path = ""

var selection_buttons = []
var selected_selection = "All"

var selected_color = Color("5b8c5a")
var default_color = Color("c5fde3")

var selected_selection_color = Color("804545")
var default_selection_color = Color("ff8989")

onready var start_practice_button = $StartPractice
onready var cancel_practice_popup = $CancelPracticePopup
onready var practice_popup_tween = $PracticePopupTween

onready var all_button = $AllButton
onready var checked_groups_button = $CheckedGroupsButton

onready var learn_button = $Learn
onready var multiple_choice_button = $MultipleChoice
onready var matching_button = $Matching
onready var missing_letters = $MissingLetters


var selected_order = "DFS"
var default_selected_order_color = Color("e2ff54")
var selected_order_color = Color("6c7a2b")
onready var dfs_button = $DFSButton
onready var random_button = $RandomButton


onready var multiple_choice_types_popup = $"../MultipleChoiceTypesPopup"

var multiple_choice_types = []
var selected_multiple_choice_type = "AllTypes"
onready var word_to_meaning = $"../MultipleChoiceTypesPopup/WordToMeaning"
onready var meaning_to_word = $"../MultipleChoiceTypesPopup/MeaningToWord"
onready var word_part_of_speech = $"../MultipleChoiceTypesPopup/WordToPartOfSpeech"
onready var all_types = $"../MultipleChoiceTypesPopup/AllTypes"

var selected_type_color = Color("57da50")
var default_selected_type_color = Color("FFFFFF")


onready var matching_options_popup = $"../MatchingOptions"

onready var all_matched_cards_button = $"../MatchingOptions/AllMatchedCards"
onready var cards_count_input = $"../MatchingOptions/CardsCountInput"
var matched_cards_selected = false

onready var missing_letters_options = $"../MissingLettersOptions"
onready var hide_all_letters_check_box = $"../MissingLettersOptions/HideAllLettersCheckBox"
onready var show_first_letters_check_box = $"../MissingLettersOptions/ShowFirstLetterCheckBox"

onready var flip_card_button = $FlipCard


func _ready():
	option_buttons = [
		learn_button,
		multiple_choice_button,
		matching_button,
		missing_letters,
		flip_card_button
		]
	
	for button in option_buttons:
		button.connect("pressed", self, "_on_OptionButton_pressed", [button])
	
	selection_buttons = [
		all_button,
		checked_groups_button
	]
	
	for button in selection_buttons:
		button.connect("pressed", self, "_on_SelectionButton_pressed", [button])
	
	
	multiple_choice_types = [
		word_to_meaning,
		meaning_to_word,
		word_part_of_speech,
		all_types
	]
	
	for button in multiple_choice_types:
		button.connect("pressed", self, "_on_MultipleChoiceTypeButton_pressed", [button])
		button.modulate = default_selected_type_color
	
	word_to_meaning.modulate = selected_type_color
	
	
	start_practice_button.connect("pressed", self, "_on_StartPractice_pressed")
	cancel_practice_popup.connect("pressed", self, "_on_CancelPracticePopup_pressed")
	all_button.connect("pressed", self, "_on_AllButton_pressed")
	checked_groups_button.connect("pressed", self, "_on_CheckedGroupsButton_pressed")
	all_button.modulate = selected_selection_color
	
	dfs_button.connect("pressed", self, "_on_DFSButton_pressed")
	random_button.connect("pressed", self, "_on_RandomButton_pressed")
	dfs_button.modulate = selected_order_color
	
	word_to_meaning.connect("pressed", self, "_on_WordToMeaning_pressed")
	meaning_to_word.connect("pressed", self, "_on_MeaningToWord_pressed")
	word_part_of_speech.connect("pressed", self, "_on_WordToPartOfSpeech_pressed")
	all_types.connect("pressed", self, "_on_AllTypes_pressed")
	
	
	selected_selection = "All"
	PracticeManager.current_selection = "All"
	
	selected_order = "DFS"
	PracticeManager.current_order = "DFS"
	
	missing_letters.connect("pressed", self, "_on_OptionButton_pressed", [missing_letters])
	
	flip_card_button.connect("pressed", self, "_on_OptionButton_pressed", [flip_card_button])



func _on_OptionButton_pressed(button):
	selected_mode = button.name
	
	print("Selected Mode: ", selected_mode)
	
	for btn in option_buttons:
		if btn == button:
			btn.modulate = selected_color
		else:
			btn.modulate = default_color


func _on_SelectionButton_pressed(button):
	selected_selection = button.name
	
	print("Selected selection: ", selected_selection)
	
	for btn in selection_buttons:
		if btn == button:
			btn.modulate = selected_selection_color
		else:
			btn.modulate = default_selection_color
	emit_signal("practice_selected", selected_mode, selected_selection)


func _on_CancelPracticePopup_pressed():
	practice_popup_tween.interpolate_property(
		self,
		"rect_scale",
		Vector2(1,1),
		Vector2(0.1,0.1),
		0.2,
		Tween.TRANS_QUAD,
		Tween.EASE_IN
	)
	
	practice_popup_tween.start()
	
	yield(practice_popup_tween, "tween_completed")
	hide()
	
	selected_mode = ""
	selected_selection = ""
	
	for btn in option_buttons:
		btn.modulate = default_color
	
	for btn in selection_buttons:
		btn.modulate = default_selection_color



func _on_StartPractice_pressed():
	if selected_mode == "" or selected_selection == "":
		print("please select a practice mode and selection type.")
		return
	
	var current_cards = PracticeManager.get_current_cards()
	
	PracticeManager.current_mode = selected_mode
	PracticeManager.current_selection = selected_selection
	PracticeManager.current_order = selected_order
	
	PracticeManager.order_cards(selected_order)
	
	if selected_mode == "MultipleCoice":
		PracticeManager.current_multiple_choice_type = selected_multiple_choice_type
	
	if selected_order == "Random" or selected_selection == "Checked_Groups":
		PracticeManager.selected_card_count = current_cards.size()
		PracticeManager.order_cards(selected_order)
	else:
		if !PracticeManager.use_all_matched_cards:
			var input_text = cards_count_input.text
			var input_number = 2
			
			if input_text.is_valid_integer():
				input_number = int(input_text)
			
			if input_number < 2:
				cards_count_input = "2"
				input_number = 2
			
			PracticeManager.selected_card_count = clamp(input_number, 2, current_cards.size())
			PracticeManager.order_cards(selected_order, PracticeManager.selected_card_count)
		else:
			PracticeManager.selected_card_count = current_cards.size()
			PracticeManager.order_cards(selected_order)
	
	
	
	match selected_mode:
		"Learn":
			next_scene_path = "res://Scenes/PracticeTypes/LearnPractice.tscn"
			
		"MultipleChoice":
			next_scene_path = "res://Scenes/PracticeTypes/MultipleChoicePractice.tscn"
		"Matching":
			next_scene_path = "res://Scenes/PracticeTypes/MatchingPractice.tscn"
		"MissingLetters":
			next_scene_path = "res://Scenes/PracticeTypes/MissingLettersPractice.tscn"
		"FlipCard":
			next_scene_path = "res://Scenes/PracticeTypes/FlipCardPractice.tscn"
	
	
	var practice_scene = load(next_scene_path).instance()
	get_tree().root.add_child(practice_scene)
	practice_scene.visible = false
	
	var fade = load("res://Scenes/BlackFade.tscn").instance()
	get_tree().root.add_child(fade)
	fade.start_fade()
	
	yield(fade, "fade_completed")
	
	var intro = preload("res://Scenes/PracticeIntro.tscn").instance()
	
	get_tree().root.add_child(intro)
	
	intro.connect("intro_clicked", self, "_on_IntroClicked", [practice_scene])
	
	practice_popup_tween.interpolate_property(
		self,
		"rect_scale",
		Vector2(1,1),
		Vector2(0.1,0.1),
		0.2,
		Tween.TRANS_QUAD,
		Tween.EASE_IN
	)
	
	practice_popup_tween.start()
	
	yield(practice_popup_tween, "tween_completed")
	hide()



func _on_IntroClicked(practice_scene):
	practice_scene.visible = true


func _on_AllButton_pressed():
	selected_selection = "All"
	PracticeManager.load_selected_cards("All")


func _on_CheckedGroupsButton_pressed():
	selected_selection = "CheckedGroups"
	PracticeManager.load_selected_cards("CheckedGroups")


func _on_DFSButton_pressed():
	print("DFS order")
	selected_order = "DFS"
	dfs_button.modulate = selected_order_color
	random_button.modulate = default_selected_order_color
	PracticeManager.practice_mode = "DFS"


func _on_RandomButton_pressed():
	print("Random order")
	selected_order = "Random"
	random_button.modulate = selected_order_color
	dfs_button.modulate = default_selected_order_color
	
	PracticeManager.current_order = "Random"
	PracticeManager.order_cards("Random")
	PracticeManager.load_selected_cards(PracticeManager.current_selection)
	PracticeManager.practice_mode = "Random"
	print("Debug: Current order after shuffle: ", PracticeManager.current_order)



func _on_MultipleChoiceTypesButton_pressed():
	multiple_choice_types_popup.show()
	multiple_choice_types_popup.rect_position = (get_viewport_rect().size - multiple_choice_types_popup.rect_size) / 2
	multiple_choice_types_popup.rect_pivot_offset = multiple_choice_types_popup.rect_size / 2
	
	practice_popup_tween.interpolate_property(
	multiple_choice_types_popup,
	"rect_scale",
	Vector2(0.1, 0.1),
	Vector2(1,1),
	0.2,
	Tween.TRANS_QUART,
	Tween.EASE_OUT
	)
	
	practice_popup_tween.start()


func _on_Cancel_pressed():
	practice_popup_tween.interpolate_property(
	multiple_choice_types_popup,
	"rect_scale",
	Vector2(1, 1),
	Vector2(0.1, 0.1),
	0.2,
	Tween.TRANS_QUART,
	Tween.EASE_IN
	)
	
	practice_popup_tween.start()
	yield(practice_popup_tween, "tween_completed")
	
	multiple_choice_types_popup.hide()


func _on_WordToMeaning_pressed():
	PracticeManager.selected_multiple_choice_type = "WordToMeaning"
	_update_multiple_choice_buttons_color(word_to_meaning)
	print("word to meaning type.")


func _on_MeaningToWord_pressed():
	PracticeManager.selected_multiple_choice_type = "MeaningToWord"
	_update_multiple_choice_buttons_color(meaning_to_word)
	print("meaning to word type.")


func _on_WordToPartOfSpeech_pressed():
	PracticeManager.selected_multiple_choice_type = "WordToPartOfSpeech"
	_update_multiple_choice_buttons_color(word_part_of_speech)
	print("word to part of speech type.")


func _on_AllTypes_pressed():
	PracticeManager.selected_multiple_choice_type = "AllTypes"
	_update_multiple_choice_buttons_color(all_types)
	print("all types.")


func _update_multiple_choice_buttons_color(selected_button):
	for button in multiple_choice_types:
		if button == selected_button:
			button.modulate = selected_type_color
		else:
			button.modulate = default_selected_type_color


func _on_MatchingOptionsButton_pressed():
	matching_options_popup.show()
	matching_options_popup.rect_position = (get_viewport_rect().size - matching_options_popup.rect_size) / 2
	matching_options_popup.rect_pivot_offset = matching_options_popup.rect_size / 2
	
	practice_popup_tween.interpolate_property(
	matching_options_popup,
	"rect_scale",
	Vector2(0.1, 0.1),
	Vector2(1,1),
	0.2,
	Tween.TRANS_QUART,
	Tween.EASE_OUT
	)
	
	practice_popup_tween.start()


func _on_CancelMatchingPopup_pressed():
	practice_popup_tween.interpolate_property(
	matching_options_popup,
	"rect_scale",
	Vector2(1, 1),
	Vector2(0.1, 0.1),
	0.2,
	Tween.TRANS_QUART,
	Tween.EASE_IN
	)
	
	practice_popup_tween.start()
	yield(practice_popup_tween, "tween_completed")
	
	matching_options_popup.hide()


func _on_AllMatchedCards_pressed():
	PracticeManager.use_all_matched_cards = true
	cards_count_input.text = str(PracticeManager.current_cards.size())
	all_matched_cards_button.modulate = selected_color


func _on_CardsCount_text_changed(new_text):
	if new_text.is_valid_integer():
		PracticeManager.use_all_matched_cards = false
		all_matched_cards_button.modulate = default_color
	elif new_text != "":
		cards_count_input.text = str(PracticeManager.selected_card_count)



func _on_MissingLettersOptionsButton_pressed():
	missing_letters_options.show()
	missing_letters_options.rect_position = (get_viewport_rect().size - missing_letters_options.rect_size) / 2
	missing_letters_options.rect_pivot_offset = missing_letters_options.rect_size / 2
	
	practice_popup_tween.interpolate_property(
	missing_letters_options,
	"rect_scale",
	Vector2(0.1, 0.1),
	Vector2(1,1),
	0.2,
	Tween.TRANS_QUART,
	Tween.EASE_OUT
	)
	
	practice_popup_tween.start()


func _on_CancelMissingLettersOptions_pressed():
	practice_popup_tween.interpolate_property(
	missing_letters_options,
	"rect_scale",
	Vector2(1, 1),
	Vector2(0.1, 0.1),
	0.2,
	Tween.TRANS_QUART,
	Tween.EASE_IN
	)
	
	practice_popup_tween.start()
	yield(practice_popup_tween, "tween_completed")
	
	missing_letters_options.hide()


func _on_HideAllLettersCheckBox_toggled(button_pressed):
	PracticeManager.hide_all_letters = button_pressed


func _on_ShowFirstLetterCheckBox_toggled(button_pressed):
	PracticeManager.show_first_letter = button_pressed



func _on_NormalModeButton_pressed():
	hide_all_letters_check_box.pressed = false
	show_first_letters_check_box.pressed = false
	
	PracticeManager.hide_all_letters = false
	PracticeManager.show_first_letter = false








