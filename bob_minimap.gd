extends Node2D

const SIZE = 420.0
const PAD = 12.0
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
	if event.pressed and not event.echo and event.keycode == KEY_M:
		visible = not visible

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
		draw_texture_rect(paths, Rect2(to_map(paths_area.position), paths_area.size * zoom()), false)
	for p in brain.pos.values():
		draw_circle(to_map(p), 2.5, Color.WHITE)
	line(guess, Color.CYAN, 2.0)
	for p in guess:
		draw_circle(to_map(p), 3.5, Color.CYAN)
	if is_instance_valid(bob):
		line([bob.global_position] + bob.path, Color.RED, 2.0)
		draw_circle(to_map(bob.global_position), 5.0, Color.RED)
	if is_instance_valid(player):
		draw_circle(to_map(player.global_position), 4.0, Color.GREEN)
