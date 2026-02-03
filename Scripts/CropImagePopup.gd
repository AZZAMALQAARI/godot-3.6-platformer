extends Node2D

signal image_cropped(cropped_image)

var original_image: Image = null
var original_texture_size: Vector2 = Vector2(448, 448)
var can_edit_selection = true

var is_zoomed_out: bool = false

onready var selection_rect = $SelectionRect
onready var texture_rect = $TextureRect
onready var resize_handle = $SelectionRect/ResizeHandleBottomRight
onready var color_rect = $SelectionRect/ColorRect

onready var overlay = $Overlay

const HANDLE_ANGLE = 45

var is_resizing = false
var is_dragging = false
var initial_mouse_pos = Vector2()
var drag_start_pos = Vector2()
var initial_rect_size = Vector2()


func _ready():
	
	var handles = [
		$SelectionRect/ResizeHandleBottomRight
		]
	for handle in handles:
		handle.connect("gui_input", self, "_on_ResizeHandle_gui_input")
	
	overlay.material = ShaderMaterial.new()
	overlay.material.shader = preload("res://Scripts/SelectionShader.gdshader")
	overlay.hide()



func _update_shader_params():
	var local_center = selection_rect.rect_position + (selection_rect.rect_size / 2) - texture_rect.rect_position
	var radius = min(selection_rect.rect_size.x, selection_rect.rect_size.y) / 2
	
	var mat = overlay.material as ShaderMaterial
	mat.set_shader_param("selection_center", local_center)
	mat.set_shader_param("selection_radius", radius)
	mat.set_shader_param("texture_size", texture_rect.rect_size)



func initialize(image):
	image = process_image(image)
	var image_size = image.get_size()
	original_image = image
	var texture = ImageTexture.new()
	texture.create_from_image(image)
	texture_rect.texture = texture
	
	var max_size = Vector2(448, 448)
	var scale_factor = min(max_size.x / image_size.x, max_size.y / image_size.y)
	
	texture_rect.rect_size = image_size * scale_factor
	var offset = (max_size - texture_rect.rect_size) / 2
	texture_rect.rect_position = offset
	texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	
	var selection_size = min(texture_rect.rect_size.x, texture_rect.rect_size.y)
	selection_rect.rect_size = Vector2(selection_size, selection_size)
	selection_rect.rect_position = texture_rect.rect_position + (texture_rect.rect_size / 2) - (selection_rect.rect_size / 2)
	selection_rect.set("custom_styles/panel", null)
	selection_rect.set("modulate", Color(1, 1, 1, 0.5))
	_update_resize_handle_positions()
	
	overlay.color = Color(0, 0, 0, 0.5)
	overlay.rect_size = texture_rect.rect_size
	overlay.rect_position = texture_rect.rect_position
	overlay.show()
	
	var shader_material = ShaderMaterial.new()
	shader_material.shader = preload("res://Scripts/SelectionShader.gdshader")
	overlay.material = shader_material
	_update_shader_params()



func _update_resize_handle_positions():
	var radius = selection_rect.rect_size.x / 2
	var angle_rad = deg2rad(HANDLE_ANGLE)
	
	var handle_x = radius * cos(angle_rad)
	var handle_y = radius * sin(angle_rad)
	
	resize_handle.rect_position = Vector2(
		handle_x + radius - resize_handle.rect_size.x / 2,
		handle_y + radius - resize_handle.rect_size.y / 2
	)



func _on_ResizeHandle_gui_input(event):
	if event is InputEventMouseButton:
		if event.button_index == BUTTON_LEFT:
			if event.pressed:
				is_resizing = true
				initial_mouse_pos = texture_rect.get_local_mouse_position()
				initial_rect_size = selection_rect.rect_size
			else:
				is_resizing = false
	elif event is InputEventMouseMotion and is_resizing:
		_resize_selection_rect(texture_rect.get_local_mouse_position())



func _on_FillSelectionButton_pressed():
	is_zoomed_out = false
	can_edit_selection = true
	
	var image_size = original_image.get_size()
	var max_size = Vector2(448, 448)
	var scale_factor = min(max_size.x / image_size.x, max_size.y / image_size.y)
	
	texture_rect.rect_size = image_size * scale_factor
	var offset = (max_size - texture_rect.rect_size) / 2
	texture_rect.rect_position = offset
	texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	
	var selection_size = min(texture_rect.rect_size.x, texture_rect.rect_size.y)
	selection_rect.rect_size = Vector2(selection_size, selection_size)
	selection_rect.rect_position = texture_rect.rect_position + (texture_rect.rect_size / 2) - (selection_rect.rect_size / 2)
	
	_update_resize_handle_positions()
	_update_shader_params()


func _resize_selection_rect(mouse_pos):
	if not is_resizing or not can_edit_selection:
		return
	
	var texture_size = texture_rect.rect_size
	var delta = mouse_pos - initial_mouse_pos
	var new_size = initial_rect_size + Vector2(delta.x, delta.x)
	
	var min_size = 149
	
	var max_size_x = texture_rect.rect_size.x - (selection_rect.rect_position.x - texture_rect.rect_position.x)
	var max_size_y = texture_rect.rect_size.y - (selection_rect.rect_position.y - texture_rect.rect_position.y)
	var max_size = min(max_size_x, max_size_y)
	
	new_size.x = clamp(new_size.x, min_size, max_size)
	new_size.y = new_size.x
	
	selection_rect.rect_size = new_size
	var new_position = selection_rect.rect_position
	new_position.x = clamp(new_position.x, texture_rect.rect_position.x, texture_rect.rect_position.x + texture_size.x - selection_rect.rect_size.x)
	new_position.y = clamp(new_position.y, texture_rect.rect_position.y, texture_rect.rect_position.y + texture_size.y - selection_rect.rect_size.y)
	
	selection_rect.rect_position = new_position
	_update_resize_handle_positions()
	_update_shader_params()



func _on_TextureButton_gui_input(event):
	if event is InputEventMouseButton:
		if event.button_index == BUTTON_LEFT:
			if event.pressed:
				is_dragging = true
				is_resizing = false
				drag_start_pos = texture_rect.get_local_mouse_position() - selection_rect.rect_position
			else:
				is_dragging = false
	elif event is InputEventMouseMotion and is_dragging and !is_resizing:
		_move_selection_rect()




func _move_selection_rect():
	if not can_edit_selection:
		return
	
	var texture_size = texture_rect.rect_size
	var selection_size = selection_rect.rect_size
	var new_position = texture_rect.get_local_mouse_position() - drag_start_pos
	
	new_position.x = clamp(new_position.x, texture_rect.rect_position.x, texture_rect.rect_position.x + texture_size.x - selection_size.x)
	new_position.y = clamp(new_position.y, texture_rect.rect_position.y, texture_rect.rect_position.y + texture_size.y - selection_size.y)

	selection_rect.rect_position = new_position
	_update_resize_handle_positions()
	_update_shader_params()



func _on_ConfirmButton_pressed():
	var adjusted_pos = selection_rect.rect_position - texture_rect.rect_position
	var crop_rect = Rect2(adjusted_pos, selection_rect.rect_size)
	var scale = Vector2(original_image.get_width() / texture_rect.rect_size.x, original_image.get_height() / texture_rect.rect_size.y)

	crop_rect.position *= scale
	crop_rect.size *= scale
	
	var cropped_image = Image.new()
	cropped_image.create(crop_rect.size.x, crop_rect.size.y, false, original_image.get_format())
	cropped_image.blit_rect(original_image, crop_rect, Vector2())
	emit_signal("image_cropped", cropped_image)
	hide()



func _on_CancelButton_pressed():
	hide()


func process_image(image: Image) -> Image:
	var used_rect = image.get_used_rect()
	if used_rect.size == Vector2():
		return image
	
	var cropped_image = Image.new()
	cropped_image.create(used_rect.size.x, used_rect.size.y, false, image.get_format())
	cropped_image.blit_rect(image, used_rect, Vector2())
	return cropped_image



func _on_MoveUpButton_pressed():
	if not can_edit_selection:
		return
	var new_position = selection_rect.rect_position - Vector2(0, 10)
	selection_rect.rect_position = _clamp_position(new_position)
	_update_shader_params()


func _on_MoveDownButton_pressed():
	if not can_edit_selection:
		return
	var new_position = selection_rect.rect_position + Vector2(0, 10)
	selection_rect.rect_position = _clamp_position(new_position)
	_update_shader_params()


func _on_MoveLeftButton_pressed():
	if not can_edit_selection:
		return
	var new_position = selection_rect.rect_position - Vector2(10, 0)
	selection_rect.rect_position = _clamp_position(new_position)
	_update_shader_params()


func _on_MoveRightButton_pressed():
	if not can_edit_selection:
		return
	var new_position = selection_rect.rect_position + Vector2(10, 0)
	selection_rect.rect_position = _clamp_position(new_position)
	_update_shader_params()



func _clamp_position(new_position: Vector2) -> Vector2:
	var texture_size = texture_rect.rect_size
	var selection_size = selection_rect.rect_size
	var texture_pos = texture_rect.rect_position
	
	new_position.x = clamp(new_position.x, texture_pos.x, texture_pos.x + texture_size.x - selection_size.x)
	new_position.y = clamp(new_position.y, texture_pos.y, texture_pos.y + texture_size.y - selection_size.y)
	
	return new_position



func _on_ZoomOutButton_pressed():
	if is_zoomed_out:
		return
	is_zoomed_out = true
	var scale_factor = 0.707
	texture_rect.rect_size *= scale_factor
	
	var offset = (original_texture_size - texture_rect.rect_size) / 2
	texture_rect.rect_position = offset
	
	selection_rect.rect_size = original_texture_size
	selection_rect.rect_position = (texture_rect.rect_size - selection_rect.rect_size) / 2 + texture_rect.rect_position
	
	can_edit_selection = false
	
	_update_resize_handle_positions()
	_update_shader_params()










