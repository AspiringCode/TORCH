extends Node2D

const SIZE = 420.0
const PAD = 12.0
var brain
var bob: Node2D
var player: Node2D
var guess: Array = []
var box := Rect2()

func _ready() -> void:
	visible = false

func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.keycode == KEY_M:
		visible = not visible

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

func to_map(p: Vector2) -> Vector2:
	var corner = Vector2(get_viewport_rect().size.x - SIZE - PAD, PAD)
	return corner + Vector2(PAD, PAD) + (p - box.position) * (SIZE - 2 * PAD) / max(box.size.x, box.size.y)

func line(points: Array, color: Color, width: float) -> void:
	if points.size() > 1:
		draw_polyline(PackedVector2Array(points.map(to_map)), color, width)

func _draw() -> void:
	if brain == null or brain.pos.is_empty():
		return
	if not box.has_area():
		box = Rect2(brain.pos.values()[0], Vector2.ZERO)
		for p in brain.pos.values():
			box = box.expand(p)
		for points in brain.corridor.values():
			for p in points:
				box = box.expand(p)
	draw_rect(Rect2(to_map(box.position) - Vector2(PAD, PAD), Vector2(SIZE, SIZE)), Color(0, 0, 0, 0.75))
	for a in brain.links:
		for b in brain.links[a]:
			if a < b:
				line(brain.corridor.get(a + ">" + b, [brain.pos[a], brain.pos[b]]), Color.GRAY, 1.5)
	for p in brain.pos.values():
		draw_circle(to_map(p), 2.5, Color.GRAY)
	line(guess, Color.CYAN, 2.0)
	for p in guess:
		draw_circle(to_map(p), 3.5, Color.CYAN)
	if is_instance_valid(bob):
		line([bob.global_position] + bob.path, Color.RED, 2.0)
		draw_circle(to_map(bob.global_position), 5.0, Color.RED)
	if is_instance_valid(player):
		draw_circle(to_map(player.global_position), 4.0, Color.GREEN)
