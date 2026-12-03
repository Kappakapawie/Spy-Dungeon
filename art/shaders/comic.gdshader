// Comic-book look for the map: ink outlines found from edges, halftone dots
// in the shading, and colour misregistration that kicks in on big hits.
// Tweak the uniforms on art/shaders/comic_material.tres in the Godot editor.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec4 ink_color : source_color = vec4(0.043, 0.043, 0.055, 1.0);
// How dark the found edges get (0 = no outlines).
uniform float edge_strength : hint_range(0.0, 1.0) = 0.85;
// Brightness difference that counts as an edge.
uniform float edge_threshold : hint_range(0.01, 1.0) = 0.10;
// Edge width in pixels.
uniform float edge_width : hint_range(0.5, 4.0) = 1.5;
// Halftone dot strength (set per map from MapArt.halftone).
uniform float halftone : hint_range(0.0, 1.0) = 0.35;
// Dot spacing in pixels.
uniform float dot_spacing : hint_range(3.0, 24.0) = 7.0;
// Colour misregistration in pixels, set by the view on big moments.
uniform float misregister : hint_range(0.0, 12.0) = 0.0;

float luma(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

vec3 sample_at(vec2 uv) {
	return textureLod(screen_tex, uv, 0.0).rgb;
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * edge_width;
	vec2 uv = SCREEN_UV;
	vec3 c = sample_at(uv);
	if (misregister > 0.01) {
		vec2 shift = vec2(misregister, misregister * 0.5) * SCREEN_PIXEL_SIZE;
		c.r = sample_at(uv + shift).r;
		c.b = sample_at(uv - shift).b;
	}

	// Sobel edges on brightness.
	float tl = luma(sample_at(uv + vec2(-px.x, -px.y)));
	float t  = luma(sample_at(uv + vec2(0.0, -px.y)));
	float tr = luma(sample_at(uv + vec2(px.x, -px.y)));
	float l  = luma(sample_at(uv + vec2(-px.x, 0.0)));
	float r  = luma(sample_at(uv + vec2(px.x, 0.0)));
	float bl = luma(sample_at(uv + vec2(-px.x, px.y)));
	float b  = luma(sample_at(uv + vec2(0.0, px.y)));
	float br = luma(sample_at(uv + vec2(px.x, px.y)));
	float gx = (tr + 2.0 * r + br) - (tl + 2.0 * l + bl);
	float gy = (bl + 2.0 * b + br) - (tl + 2.0 * t + tr);
	float edge = smoothstep(edge_threshold, edge_threshold * 2.0, length(vec2(gx, gy)));

	// Halftone: a 45-degree dot grid. Dark areas get lighter dots (printed
	// texture on dark paper), bright areas get ink dots in their shading.
	float lum = luma(c);
	vec2 p = FRAGCOORD.xy * mat2(vec2(0.7071, -0.7071), vec2(0.7071, 0.7071));
	vec2 cell = fract(p / dot_spacing) - 0.5;
	float dist = length(cell);
	float radius = mix(0.18, 0.42, abs(lum - 0.5) * 2.0);
	float dot_mask = 1.0 - smoothstep(radius - 0.06, radius, dist);
	vec3 dotted = lum < 0.5 ? c * 1.7 + vec3(0.02) : c * 0.72;
	c = mix(c, dotted, dot_mask * halftone);

	c = mix(c, ink_color.rgb, edge * edge_strength);
	COLOR = vec4(c, 1.0);
}
