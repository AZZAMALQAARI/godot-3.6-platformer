extends Control

signal back_button_pressed

var flashcard_data = {}

var show_back_button: bool = true setget set_show_back_button

onready var word_label = $FlashcardName if has_node("FlashcardName") else null
onready var meaning_label = $FlashcardMeaning if has_node("FlashcardMeaning") else null
onready var example_label = $FlashcardExample if has_node("FlashcardExample") else null
onready var ex_meaning_label = $FlashcardExMeaning if has_node("FlashcardExMeaning") else null
onready var image_display = $ImageDisplay if has_node("ImageDisplay") else null
onready var back_button = $BackButton if has_node("BackButton") else null

onready var word_type_button = $WordType if has_node("WordType") else null
onready var word_type_label = $WordTypeLabel if has_node("WordTypeLabel") else null




func set_flashcard_data(data: Dictionary):
	if not data:
		printerr("Error: No data provided to FlashcardPage!")
		return
	
	print("Received flashcard data", data)
	flashcard_data = data
	call_deferred("_update_flashcard_display")


func _update_flashcard_display():
	
	if not flashcard_data:
		print("No flashcard data found!")
		return
	
	if word_label:
		word_label.text = flashcard_data.get("field_1", "No Data")
	else:
		printerr("word_label is NULL!")
	
	if meaning_label:
		meaning_label.text = flashcard_data.get("field_2", "No Data")
		
	if example_label:
		example_label.text = flashcard_data.get("field_3", "No Data")
		
	if ex_meaning_label:
		ex_meaning_label.text = flashcard_data.get("field_4", "No Data")
	
	var image_path = flashcard_data.get("image_path", "")
	if image_path != "" and File.new().file_exists(image_path):
		var image  = Image.new()
		var error = image.load(image_path)
		if error == OK:
			var texture = ImageTexture.new()
			texture.create_from_image(image)
			image_display.texture = texture
			image_display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		else:
			print("Failed to load image:", error)
#			image_display.texture = preload("res://default_image.png")
	
	if word_type_button:
		word_type_button.modulate = Color(flashcard_data.get("word_type_color", "FFFFFF"))
	
	if word_type_label:
		word_type_label.text = flashcard_data.get("word_type_text", "None")



func _on_BackButton_pressed():
	emit_signal("back_button_pressed")
	queue_free()



func set_show_back_button(value: bool):
	show_back_button = value
	if has_node("BackButton"):
		$BackButton.visible = value










