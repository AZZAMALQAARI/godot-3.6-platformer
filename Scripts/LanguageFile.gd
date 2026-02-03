extends Control


signal language_file_pressed(file_id)
signal edit_language_file_requested(file_id)
signal delete_language_file(file_id, file_name)

var file_id : String
var file_name : String

onready var button = $TextureButton
onready var edit_button = $EditLanguageFile
onready var delete_button = $DeleteLanguageFile


func _ready():
	button.connect("pressed", self, "_on_button_pressed")
	edit_button.connect("pressed", self, "_on_edit_button_pressed")
	delete_button.connect("pressed", self, "_on_delete_button_pressed")
#	print("LanguageFile Ready - ID: ", file_id)

func set_language_file_data(id: String, name: String):
	file_id = id
	file_name = name
	$LanguageName.text = name
#	print("LanguageFile Set - ID: ", file_id, " Name ", name)


func _on_button_pressed():
#	print("Button Pressed - ID: ", file_id)
#	print("Selected Language File: ", file_name)
	emit_signal("language_file_pressed", file_id)


func _on_edit_button_pressed():
#	print("Edit Requested for ID: ", file_id)
	emit_signal("edit_language_file_requested", file_id)



func _on_delete_button_pressed():
#	print("Delete Requested for ID: ", file_id)
	emit_signal("delete_language_file", file_id, $LanguageName.text)


func hide_edit_and_delete_buttons():
	$EditLanguageFile.hide()
	$DeleteLanguageFile.hide()




