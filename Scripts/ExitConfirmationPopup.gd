extends Control


signal exit_confirmed

onready var tween = $Tween


func _on_Cancel_pressed():
	tween.interpolate_property(
		self,
		"rect_scale",
		Vector2(1, 1),
		Vector2(0.1, 0.1),
		0.2,
		Tween.TRANS_QUART,
		Tween.EASE_IN
	)
	
	tween.start()
	yield(tween, "tween_completed")
	
	queue_free()



func _on_Exit_pressed():
	emit_signal("exit_confirmed")
	
#	tween.interpolate_property(
#		self,
#		"rect_scale",
#		Vector2(1, 1),
#		Vector2(0.1, 0.1),
#		0.2,
#		Tween.TRANS_QUART,
#		Tween.EASE_IN
#	)
#
#	tween.start()
#	yield(tween, "tween_completed")
#
#	queue_free()












