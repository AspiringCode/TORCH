extends Node2D

const SIZE = 420.0
const PAD = 12.0
const REVEAL = 14
var mode := ""
var visited := {}
var exit = null
var all_paths: Image
var seen: Image
var seen_paths: ImageTexture
var cells_area := Rect2i()
var brain
var bob: Node2D
var player: Node2D
var tiles: TileMap
var guess: Array = []
var box := Rect2()
var paths: ImageTexture
var paths_area := Rect2()

func _ready() -> void:
	visible = false
	texture_filter = TEXTURE_FILTER_NEAREST

func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.keycode in [KEY_M, KEY_N]:
		toggle("debug" if event.keycode == KEY_M else "explored")

func toggle(which: String) -> void:
	mode = "" if mode == which else which
	visible = mode != ""

func reveal(checkpoint: String) -> void:
	if not box.has_area():
		bake()
	visited[checkpoint] = true
	if seen == null:
		return
	var centre: Vector2i = tiles.local_to_map(tiles.to_local(brain.pos[checkpoint])) - cells_area.position
	for y in range(max(0, centre.y - REVEAL), min(seen.get_height(), centre.y + REVEAL + 1)):
		for x in range(max(0, centre.x - REVEAL), min(seen.get_width(), centre.x + REVEAL + 1)):
			if Vector2i(x, y).distance_to(centre) <= REVEAL:
				seen.set_pixel(x, y, all_paths.get_pixel(x, y))
	seen_paths.update(seen)

static func short(n: String) -> String:
	var num := n.trim_prefix("DecisionPillar").trim_prefix("Landmark")
	return ("P" if n.begins_with("Decision") else "L") + (num if num != "" else "1")

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

func zoom() -> float:
	return (SIZE - 2 * PAD) / max(box.size.x, box.size.y)

func to_map(p: Vector2) -> Vector2:
	return Vector2(get_viewport_rect().size.x - SIZE, 2 * PAD) + (p - box.position) * zoom()

func line(points: Array, color: Color, width: float) -> void:
	if points.size() > 1:
		draw_polyline(PackedVector2Array(points.map(to_map)), color, width)

func bake() -> void:
	box = Rect2(brain.pos.values()[0], Vector2.ZERO)
	for p in brain.pos.values():
		box = box.expand(p)
	var cells = tiles.get_used_cells_by_id(0, 13) if tiles else []
	if cells.is_empty():
		return
	var area = Rect2i(cells[0], Vector2i.ONE)
	for c in cells:
		area = area.expand(c).expand(c + Vector2i.ONE)
	var image = Image.create(area.size.x, area.size.y, false, Image.FORMAT_RGBA8)
	for c in cells:
		image.set_pixelv(c - area.position, Color(0.4, 0.4, 0.4))
	paths = ImageTexture.create_from_image(image)
	all_paths = image
	cells_area = area
	seen = Image.create(area.size.x, area.size.y, false, Image.FORMAT_RGBA8)
	seen_paths = ImageTexture.create_from_image(seen)
	var tile = Vector2(tiles.tile_set.tile_size)
	paths_area = Rect2(tiles.to_global(Vector2(area.position) * tile), Vector2(area.size) * tile)
	box = box.merge(paths_area)

func _draw() -> void:
	if brain == null or brain.pos.is_empty():
		return
	if not box.has_area():
		bake()
	draw_rect(Rect2(to_map(box.position) - Vector2(PAD, PAD), Vector2(SIZE, SIZE)), Color(0, 0, 0, 0.75))
	if paths:
		draw_texture_rect(paths if mode == "debug" else seen_paths, Rect2(to_map(paths_area.position), paths_area.size * zoom()), false)
	var exit_found := false
	for n in brain.pos:
		if mode == "debug" or visited.has(n):
			draw_circle(to_map(brain.pos[n]), 2.5, Color.WHITE)
			exit_found = exit_found or (exit != null and brain.pos[n].distance_to(exit) < REVEAL * 16.0)
		if mode == "explored" and visited.has(n):
			draw_string(ThemeDB.fallback_font, to_map(brain.pos[n]) + Vector2(4, -3), short(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	if exit != null and (mode == "debug" or exit_found):
		draw_circle(to_map(exit), 4.5, Color.GOLD)
	if is_instance_valid(player):
		draw_circle(to_map(player.global_position), 4.0, Color.GREEN)
	if mode != "debug":
		return
	line(guess, Color.CYAN, 2.0)
	for p in guess:
		draw_circle(to_map(p), 3.5, Color.CYAN)
	if is_instance_valid(bob):
		line([bob.global_position] + bob.path, Color.RED, 2.0)
		draw_circle(to_map(bob.global_position), 5.0, Color.RED)
