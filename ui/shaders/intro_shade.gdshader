shader_type canvas_item;
// Soft vignette shading for intro story panels.
void fragment() {
	vec2 d = UV - vec2(0.5, 0.42);
	float edge = smoothstep(0.35, 0.85, length(d * vec2(1.0, 1.25)));
	float foot = smoothstep(0.55, 0.9, UV.y);
	COLOR = vec4(0.0, 0.0, 0.0, clamp(edge * 0.75 + foot * 0.85, 0.0, 0.92));
}
