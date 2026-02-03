extends Control


signal part_of_speech_selected(color, label_text)
signal edit_element_requested(element_data)
signal delete_element_requested(element_data)

var element_data: Dictionary = {
	"name": "Default Name",
	"color": "#FFFFFF"
}


func _on_element_pressed():
	var color = $element.modulate
	var label_text = $Label.text
	emit_signal("part_of_speech_selected", color, label_text)


func set_element_data(data: Dictionary):
	element_data = data
	$Label.text = element_data["name"]
	$element.modulate = Color(element_data["color"])


func _on_EditElement_pressed():
	emit_signal("edit_element_requested", element_data)


func _on_DeleteElement_pressed():
	print("Delete button pressed for element: ", element_data)
	emit_signal("delete_element_requested", element_data)







