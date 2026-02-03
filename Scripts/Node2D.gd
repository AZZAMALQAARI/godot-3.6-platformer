extends Node2D



func _ready():
	$Node/ColorRect3.visible = false

func _process(delta):
	pass


func _on_TextureButton_pressed():
	$Node/ColorRect2/AnimationPlayer.play("Setting Page")


