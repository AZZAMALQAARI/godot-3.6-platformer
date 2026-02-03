extends Control


signal intro_clicked
signal practice_setting_received(mode, selection_type)

onready var tween = $Tween
onready var color_rect = $ColorRect
onready var tip_label = $TipText

onready var progress_bar = $LoadingProgress
onready var tap_label = $TapToStartLabel

onready var no_cards_label = $LoadingLabel

var loaded_cards = []

var practice_mode = ""
var selection_type = ""
var loading_complete = false
var cards_to_load = []



var tips = [
	"Practice makes perfect.",
	"The more you practice, the more you get.",
	"Repetition is the mother of learning.",
	"Consistency is key to mastery.",
	"Small daily improvements lead to big results.",
	"Learning is a journey, not a destination.",
	"Mistakes are proof you are trying.",
	"Knowledge is power, practice is the key."
	]


func _ready():
	set_process_input(true)
	show_random_tip()
	progress_bar.visible = true
	progress_bar.value = 0
	tap_label.visible = false
	no_cards_label.visible = false
	
	start_loading()

func setup_practice_settings(mode, selection):
	practice_mode = mode
	selection_type = selection
	emit_signal("practice_setting_received", mode, selection)


func show_random_tip():
	randomize()
	var random_index = randi() % tips.size()
	tip_label.text = tips[random_index]
#	print(random_index)
	tip_label.modulate.a = 0
	
	tween.interpolate_property(
		tip_label,
		"modulate:a",
		0,
		1,
		0.8,
		Tween.TRANS_SINE,
		Tween.EASE_IN_OUT
	)
	tween.start()


func start_loading():
	loaded_cards = PracticeManager.get_current_cards()
	
	if loaded_cards.size() == 0:
		handle_no_cards()
		return
	
	progress_bar.max_value = loaded_cards.size()
	progress_bar.value = 0
	
	for i in range(loaded_cards.size()):
		progress_bar.value = i + 1
		yield(get_tree().create_timer(0.01), "timeout")
	
	loading_complete = true
	show_tap_label()
#	print("Finished loading ", loaded_cards.size(), " cards")


func handle_no_cards():
	progress_bar.visible = false
	no_cards_label.text = "No cards available for selected groups!"
	no_cards_label.visible = true
	
	yield(get_tree().create_timer(3.0), "timeout")
	slide_out()


func show_tap_label():
	tap_label.text = "Tap to start practice"
	tap_label.visible = true
	
	while true:
		tween.interpolate_property(
			tap_label,
			"modulate:a",
			0,
			1,
			0.5,
			Tween.TRANS_SINE,
			Tween.EASE_IN_OUT
		)
		tween.start()
		yield(tween, "tween_completed")
		yield(get_tree().create_timer(0.5), "timeout")
	
		tween.interpolate_property(
			tap_label,
			"modulate:a",
			1,
			0,
			0.5,
			Tween.TRANS_SINE,
			Tween.EASE_IN_OUT
		)
		tween.start()
		yield(tween, "tween_completed")
		yield(get_tree().create_timer(0.3), "timeout")


func _input(event):
	if event is InputEventMouseButton and event.pressed:
		if loading_complete:
			emit_signal("intro_clicked")
			slide_out()
		else:
			print("Loading not complete yet!")


func slide_out():
	tween.interpolate_property(
		self,
		"rect_position:x",
		rect_position.x,
		- get_viewport_rect().size.x,
		0.5,
		Tween.TRANS_LINEAR,
		Tween.EASE_IN_OUT
	)
	tween.start()
	yield(tween, "tween_completed")
	queue_free()









