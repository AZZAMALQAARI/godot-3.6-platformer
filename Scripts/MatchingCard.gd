extends Control


signal card_selected(card_instance, is_selected)

var last_click_time = 0

var card_data = {}
var is_selected = false
var is_question_selected = false
var is_answer_selected = false
var default_color = Color.white
var selected_color = Color("4c9891")
var default_text_color = Color.black
var selected_text_color = Color("ffd700")

onready var matching_card = $TextureButton
onready var matching_card_label = $MatchingCardLabel



func _ready():
	$TextureButton.connect("pressed", self, "_on_MatchingQuestionCard_pressed")
	reset_appearance()


func setup_questions(card_data):
	self.card_data = card_data
	$MatchingCardLabel.text = str(card_data["data"]["field_1"])


func setup_answers(card_data):
	self.card_data = card_data
	$MatchingCardLabel.text = str(card_data["data"]["field_2"])



func _on_MatchingQuestionCard_pressed():
	if $TextureButton.disabled:
		return
	
	last_click_time = OS.get_ticks_msec()
	is_selected = !is_selected
	update_appearance()
	emit_signal("card_selected", self, is_selected)


func select():
	is_question_selected = true
	$TextureButton.modulate = selected_color
	$MatchingCardLabel.add_color_override("font_color", selected_text_color)


func deselect():
	is_question_selected = false
	$TextureButton.modulate = default_color
	$MatchingCardLabel.add_color_override("font_color", default_text_color)


func update_appearance():
	if is_selected:
		$TextureButton.modulate = selected_color
		$MatchingCardLabel.add_color_override("font_color", selected_text_color)
	else:
		$TextureButton.modulate = default_color
		$MatchingCardLabel.add_color_override("font_color", default_text_color)


func reset_appearance():
	is_selected = false
	update_appearance()


func toggle_selection():
	is_selected = !is_selected
	update_appearance()
	return is_selected



