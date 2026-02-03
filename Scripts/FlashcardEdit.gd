extends Control


signal data_saved(flashcard_data, flashcard_id)
signal edit_canceled()


onready var word_type_popup = $WordTypePopup
onready var tween = $WordTypePopup/Tween

onready var word_type_container = $WordTypePopup/ScrollContainer/VBoxContainer

onready var part_of_speech_popup = $PartOfSpeechPopup
onready var part_of_speech_container = $PartOfSpeechPopup/ScrollContainer/VBoxContainer 

onready var word_type_button = $WordTypeButton
onready var word_type_label = $WordTypeLabel

var flashcard_id = 0

var temp_image_path: String = ""
var is_image_removed: bool = false

var temp_word_type_color: String = ""
var temp_word_type_text: String = ""

var flashcard_data = {
	"field_1" : "",
	"field_2" : "",
	"field_3" : "",
	"field_4" : "",
	"image_path" : "",
	"word_type_color": "FFFFFF",
	"word_type_text": "None"
}

onready var field_1 = $WordInput
onready var field_2 = $MeaningInput
onready var field_3 = $ExampleInput
onready var field_4 = $ExMeaningInput

onready var profile_image = $ProfileImage


func _ready():
	
	for file_id in DataManager.language_files_data.keys():
		var file_data = DataManager.language_files_data[file_id]
		add_language_file_to_container(file_data)
	
	temp_word_type_color = "FFFFFF"
	temp_word_type_text = "None"
	
	word_type_button.modulate = Color(temp_word_type_color)
	word_type_label.text = temp_word_type_text
	
	if str(flashcard_id) == "":
		field_1.text = ""
		field_2.text = ""
		field_3.text = ""
		field_4.text = ""
		profile_image.texture = preload("res://cropped_image.png")
		word_type_button.modulate = Color("FFFFFF")
		word_type_label.text = "None"
	else:
		field_1.text = flashcard_data["field_1"]
		field_2.text = flashcard_data["field_2"]
		field_3.text = flashcard_data["field_3"]
		field_4.text = flashcard_data["field_4"]
	
	if flashcard_data["image_path"] != "" :
		var image = Image.new()
	
		image.load(flashcard_data["image_path"])
		
		var texture = ImageTexture.new()
		texture.create_from_image(image)


func _on_SaveButton_pressed():
	flashcard_data["field_1"] = field_1.text
	flashcard_data["field_2"] = field_2.text
	flashcard_data["field_3"] = field_3.text
	flashcard_data["field_4"] = field_4.text
	
	
	if is_image_removed:
		flashcard_data["image_path"] = ""
		
	elif temp_image_path != "" and not is_image_removed:
		var image_dir = "user://flashcard_images/"
		var dir = Directory.new()
		if !dir.dir_exists(image_dir):
			dir.make_dir(image_dir)
		
		var final_image_path = image_dir + str(flashcard_id) + "_" + str(OS.get_ticks_msec()) +".png"
		dir.copy(temp_image_path, final_image_path)
		flashcard_data["image_path"] = final_image_path
	
	elif flashcard_data.has("image_path"):
		pass
	
	if not flashcard_data.has("id") or flashcard_data["id"] == "":
		flashcard_id = str(randi())
		flashcard_data["id"] = flashcard_id
	
	if temp_word_type_color == "":
		flashcard_data["word_type_color"] = "FFFFFF"
	
	if temp_word_type_text == "":
		flashcard_data["word_type_text"] = "None"
	
	flashcard_data["word_type_color"] = temp_word_type_color
	flashcard_data["word_type_text"] = temp_word_type_text
	
	emit_signal("data_saved",flashcard_data, flashcard_id)
	DataManager.save_groups_data()
	queue_free()



func _on_CancelButton_pressed():
	temp_word_type_color = "FFFFFF"
	temp_word_type_text = "None"
	
	if temp_image_path != "":
		var dir = Directory.new()
		dir.remove(temp_image_path)
		
	emit_signal("edit_canceled")
	queue_free()


func _on_RemoveImageButton_pressed():
	profile_image.texture = null
	is_image_removed = true
	
	if temp_image_path != "":
		var dir = Directory.new()
		dir.remove(temp_image_path)
		temp_image_path = ""
	
	profile_image.texture = preload("res://cropped_image.png")


func set_flashcard_data(data):
	
	if not data.has("field_1"):
		data["field_1"] = ""
	if not data.has("field_2"):
		data["field_2"] = ""
	if not data.has("field_3"):
		data["field_3"] = ""
	if not data.has("field_4"):
		data["field_4"] = ""
	if not data.has("image_path"):
		data["image_path"] = ""
	if not data.has("word_type_color"):
		data["word_type_color"] = "FFFFFF"
	if not data.has("word_type_text"):
		data["word_type_text"] = "None"
	
	
	if not data.has("id"):
		flashcard_id = str(randi())
		data["id"] = flashcard_id
	else:
		flashcard_id = data["id"]
	
	flashcard_data = data
	
	field_1.text = flashcard_data["field_1"]
	field_2.text = flashcard_data["field_2"]
	field_3.text = flashcard_data["field_3"]
	field_4.text = flashcard_data["field_4"]
	
	word_type_button.modulate = Color(flashcard_data["word_type_color"])
	word_type_label.text = flashcard_data["word_type_text"]
	
	temp_word_type_color = flashcard_data["word_type_color"]
	temp_word_type_text = flashcard_data["word_type_text"]
	
	if flashcard_data["image_path"] != "" :
		var image = Image.new()
		var error = image.load(flashcard_data["image_path"])
		if error == OK:
			var texture = ImageTexture.new()
			texture.create_from_image(image)
			profile_image.texture = _resize_profile_image(texture)
		else:
			print("Failed to load image:", error)



var selected_image: Image = null

func _on_ChooseImageButton_pressed():
	$ImageFileDialog.popup_centered()


func _on_ImageFileDialog_file_selected(path):
	var image = Image.new()
	var error = image.load(path)
	if error != OK :
		print("Failed to load image:", error)
		return
	selected_image = image
	_open_crop_popup(selected_image)


func _open_crop_popup(image):
	var crop_popup_scene = preload("res://Scenes/CropImagePopup.tscn")
	var crop_popup = crop_popup_scene.instance()
	add_child(crop_popup)
	crop_popup.initialize(image)
	crop_popup.connect("image_cropped", self, "_on_image_cropped")



func _on_image_cropped(cropped_image: Image):
	var texture = ImageTexture.new()
	texture.create_from_image(cropped_image)
	
	var resized_image = Image.new()
	resized_image.copy_from(cropped_image)
	resized_image.resize(200, 200, Image.INTERPOLATE_LANCZOS)
	
	var temp_dir = "user://flashcard_images/"
	var dir = Directory.new()
	if !dir.dir_exists(temp_dir):
		dir.make_dir(temp_dir)
	
	temp_image_path = temp_dir + "temp_" + str(flashcard_id) + ".png"
	resized_image.save_png(temp_image_path)
	
	
	var resized_texture = ImageTexture.new()
	resized_texture.create_from_image(resized_image)
	profile_image.texture = resized_texture
	profile_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED 
	profile_image.rect_size = Vector2(448, 448)

	is_image_removed = false


func _resize_profile_image(texture: ImageTexture) -> ImageTexture:
	var profile_size = Vector2(448, 448)
	var image = texture.get_data()
	
	image.resize(profile_size.x, profile_size.y, Image.INTERPOLATE_LANCZOS)
	
	var resized_texture = ImageTexture.new()
	resized_texture.create_from_image(image)
	return resized_texture


func _on_WordTypeButton_pressed():
	word_type_popup.rect_position = (word_type_popup.get_viewport_rect().size - word_type_popup.rect_size) / 2
	word_type_popup.rect_pivot_offset = word_type_popup.rect_size / 2
	
	tween.interpolate_property(
		word_type_popup,
		"rect_scale",
		Vector2(0.1, 0.1),
		Vector2(1,1),
		0.2,
		Tween.TRANS_QUART,
		Tween.EASE_OUT
	)
	
	tween.start()
	word_type_popup.show()



func _on_CancelWordType_pressed():
	tween.interpolate_property(
		word_type_popup,
		"rect_scale",
		Vector2(1,1),
		Vector2(0.1,0.1),
		0.2,
		Tween.TRANS_QUAD,
		Tween.EASE_IN
	)

	tween.start()

	yield(tween, "tween_completed")
	word_type_popup.hide()


func add_language_file_to_container(file_data: Dictionary):
	var language_file = preload("res://Scenes/LanguageFile.tscn").instance()
	language_file.set_language_file_data(file_data["id"], file_data["name"])
	language_file.hide_edit_and_delete_buttons()
	language_file.connect("language_file_pressed", self, "_on_LanguageFile_selected")
	word_type_container.add_child(language_file)


func _on_LanguageFile_selected(file_id):
	open_part_of_speech_popup(file_id)



func open_part_of_speech_popup(file_id: String):
	part_of_speech_popup.show()
	
	for child in part_of_speech_container.get_children():
		child.queue_free()
	
	if DataManager.language_files_data.has(file_id):
		var file_data = DataManager.language_files_data[file_id]
		if "parts_of_speech" in file_data:
			for part_data in file_data["parts_of_speech"]:
				var part_of_speech_element = preload("res://Scenes/PartOfSpeechElement.tscn").instance()
				part_of_speech_element.get_node("Label").text = part_data["name"]
				part_of_speech_element.get_node("element").modulate = Color(part_data["color"])
				
				part_of_speech_element.get_node("EditElement").visible = false
				part_of_speech_element.get_node("DeleteElement").visible = false
				
				part_of_speech_element.connect("part_of_speech_selected", self, "_on_PartOfSpeech_selected")
				part_of_speech_container.add_child(part_of_speech_element)
	
	part_of_speech_popup.rect_position = (get_viewport_rect().size - part_of_speech_popup.rect_size) / 2
	part_of_speech_popup.rect_pivot_offset = part_of_speech_popup.rect_size / 2


func _on_CancelPartOfSpeech_pressed():
	part_of_speech_popup.hide()


func _on_PartOfSpeech_selected(color: Color, label_text: String):
	word_type_button.modulate = color
	word_type_label.text = label_text
	
	temp_word_type_color = color.to_html()
	temp_word_type_text = label_text
	
	part_of_speech_popup.hide()
	word_type_popup.hide()



func _on_DefaultButton_pressed():
	word_type_button.modulate = Color("FFFFFF")
	word_type_label.text = "None"
	
	temp_word_type_color = "FFFFFF"
	temp_word_type_text = "None"
	
	tween.interpolate_property(
		word_type_popup,
		"rect_scale",
		Vector2(1,1),
		Vector2(0.1,0.1),
		0.2,
		Tween.TRANS_QUAD,
		Tween.EASE_IN
	)
	
	tween.start()
	
	yield(tween, "tween_completed")
	word_type_popup.hide()






