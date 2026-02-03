shader_type canvas_item;

uniform vec2 selection_center;
uniform float selection_radius;
uniform vec2 texture_size;

void fragment(){
	vec2 uv = UV;
	
	vec2 image_pos = uv * texture_size;
	
	float distance = length(image_pos - selection_center);
	
	COLOR = vec4(0.0, 0.0, 0.0, (distance < selection_radius) ? 0.0 : 0.6);
}


