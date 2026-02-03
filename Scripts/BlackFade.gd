extends Control


signal fade_completed

onready var tween = $Tween
onready var color_rect = $ColorRect


func start_fade():
	color_rect.visible = true
	modulate = Color(1, 1, 1, 0)
	
	tween.interpolate_property(
		self,
		"modulate:a",
		0,
		1,
		0.5,
		Tween.TRANS_LINEAR,
		Tween.EASE_IN_OUT
	)
	tween.start()
	yield(tween, "tween_completed")
	emit_signal("fade_completed")
	
#	yield(get_tree().create_timer(0.5),"timeout")

	tween.interpolate_property(
		self,
		"modulate:a",
		1,
		0,
		0.5,
		Tween.TRANS_LINEAR,
		Tween.EASE_IN_OUT
	)
	tween.start()
	yield(tween, "tween_completed")
	queue_free()







