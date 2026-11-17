extends Node2D

const SIZE = 420.0
const PAD = 12.0
var drawn := false

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST

func _draw() -> void:
	var c: Dictionary = global.caught
	if c.is_empty():
		return
	var box: Rect2 = c.box
	var zoom: float = (SIZE - 2 * PAD) / max(box.size.x, box.size.y)
	var corner := Vector2(get_viewport_rect().size.x - SIZE, 2 * PAD)
	var to_map := func(p: Vector2) -> Vector2: return corner + (p - box.position) * zoom
	var font := ThemeDB.fallback_font
	drawn = true
	draw_rect(Rect2(corner - Vector2(PAD, PAD), Vector2(SIZE, SIZE + 96)), Color(0, 0, 0, 0.85))
	if c.paths:
		draw_texture_rect(c.paths, Rect2(to_map.call(c.area.position), c.area.size * zoom), false)
	if c.guess.size() > 1:
		draw_polyline(PackedVector2Array(c.guess.map(to_map)), Color.CYAN, 2.0)
	if c.heard.size() > 1:
		draw_polyline(PackedVector2Array(c.heard.map(to_map)), Color.YELLOW, 2.0)
	for i in c.heard.size():
		draw_circle(to_map.call(c.heard[i]), 4.0, Color.YELLOW)
		draw_string(font, to_map.call(c.heard[i]) + Vector2(6, -4), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.YELLOW)
	draw_circle(to_map.call(c.bob), 5.0, Color.RED)
	draw_circle(to_map.call(c.player), 4.0, Color.GREEN)
	var y := corner.y + SIZE - PAD + 8
	var lines := ["HOW BOB FOUND YOU"]
	if c.names.is_empty():
		lines.append("He never heard you. He found you by sight.")
	else:
		lines.append("Yellow: he heard you at " + " > ".join(PackedStringArray(c.names)))
		lines.append("Cyan: so he expected " + " > ".join(PackedStringArray(c.expected)))
	lines.append("Red: Bob.  Green: you.")
	for text in lines:
		draw_string(font, Vector2(corner.x, y), text, HORIZONTAL_ALIGNMENT_LEFT, SIZE - 2 * PAD, 16)
		y += 22
