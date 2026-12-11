shader_type canvas_item;
// Radial screen-edge danger vignette when Bob is nearby.
uniform float danger = 0.0;
void fragment() {
	float edge = smoothstep(0.35, 0.75, distance(UV, vec2(0.5)));
	COLOR = vec4(0.8, 0.0, 0.0, edge * danger * (0.65 + 0.15 * sin(TIME * 6.0)));
}
