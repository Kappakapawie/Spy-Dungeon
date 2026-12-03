// Screen backdrop: dark paper with halftone dots that thicken toward one
// corner. Tweak on art/shaders/halftone_backdrop_material.tres.
shader_type canvas_item;

uniform vec4 paper : source_color = vec4(0.086, 0.094, 0.118, 1.0);
uniform vec4 dot_color : source_color = vec4(0.17, 0.18, 0.22, 1.0);
uniform float dot_spacing : hint_range(4.0, 40.0) = 14.0;
uniform vec2 focus = vec2(1.0, 1.0);

void fragment() {
	vec2 p = FRAGCOORD.xy * mat2(vec2(0.7071, -0.7071), vec2(0.7071, 0.7071));
	vec2 cell = fract(p / dot_spacing) - 0.5;
	float grow = clamp(1.0 - distance(UV, focus) / 1.3, 0.0, 1.0);
	float radius = mix(0.05, 0.45, grow);
	float d = 1.0 - smoothstep(radius - 0.05, radius, length(cell));
	COLOR = mix(paper, dot_color, d);
}
