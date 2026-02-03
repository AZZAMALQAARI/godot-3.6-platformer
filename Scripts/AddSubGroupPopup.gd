extends TextureRect

onready var tween = $Tween

func subpopup_with_animation():
	rect_pivot_offset = rect_size / 2
	rect_scale = Vector2(0.1, 0.1)
	
	tween.interpolate_property(
		self,
		"rect_scale",
		Vector2(0.1, 0.1),
		Vector2(1,1),
		0.2,
		Tween.TRANS_QUART,
		Tween.EASE_OUT
	)
	
	tween.start()


func _on_SubGroupPopupButton_pressed():
	visible = true
	subpopup_with_animation()

	$LineEdit.text = ""
	$TextEdit.text = ""








