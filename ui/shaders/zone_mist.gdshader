shader_type canvas_item;
// Animated fog/mist overlay for Fen and Keep zones.
uniform vec4 tint : source_color;
uniform float mode;
uniform vec2 size;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * size / 90.0;
	float n;
	if (mode < 1.5) {
		n = noise(p + vec2(TIME * 0.12, TIME * 0.03)) * 0.6 + noise(p * 2.3 - vec2(TIME * 0.2, 0.0)) * 0.4;
		n = smoothstep(0.35, 0.85, n);
	} else {
		n = 0.35 + 0.25 * noise(p * 0.7 + vec2(0.0, TIME * 0.05));
		vec2 cell = floor(p * 6.0);
		float mote = step(0.985, hash(cell + floor(TIME * 0.5)));
		n += mote * 0.8;
	}
	COLOR = vec4(tint.rgb, tint.a * n);
}
