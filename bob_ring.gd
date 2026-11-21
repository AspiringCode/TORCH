extends Node2D

const RING = {"stalk": Color(1, 1, 1, 0.35), "lurk": Color(0.7, 0.5, 1, 0.6), "rest": Color(0.6, 0.8, 0.6, 0.3), "chase": Color(1, 0.2, 0.2, 0.8), "windup": Color(1, 0.6, 0, 1),
	"lunge": Color(1, 0, 0, 1), "recover": Color(0.5, 0.6, 1, 0.8), "frozen": Color(0, 1, 1, 0.9)}
const LIT := 0.5

var bob: Node2D
var lights: Array = []
var counted := 0.0

func bob_lit() -> bool:
	for l in lights:
		if is_instance_valid(l) and l.is_visible_in_tree() and l.enabled and l.texture != null:
			var radius: float = l.texture.get_width() * 0.5 * l.texture_scale * l.global_scale.x * LIT
			if l.global_position.distance_to(bob.global_position) < radius:
				return true
	return false

func _process(delta: float) -> void:
	counted -= delta
	if counted <= 0.0:
		counted = 1.0
		lights = get_tree().current_scene.find_children("*", "PointLight2D", true, false)
	queue_redraw()

func _draw() -> void:
	if is_instance_valid(bob) and bob_lit():
		var phase: String = bob.phase()
		draw_circle(bob.global_position, bob.vision(), Color(RING[phase], 0.06))
		draw_arc(bob.global_position, bob.vision(), 0.0, TAU, 64, RING[phase], 2.5 if phase in ["windup", "lunge"] else 1.5)
		if phase == "windup":
			var reach: float = bob.LUNGE_SPEED * bob.LUNGE_TIME
			var tip: Vector2 = bob.global_position + bob.lunge_dir * reach * bob.charge()
			var c := Color(1, 0.55, 0, 0.5 + 0.5 * bob.charge())
			draw_line(bob.global_position, tip, c, 3.0)
			draw_colored_polygon([tip + bob.lunge_dir * 8.0, tip + bob.lunge_dir.orthogonal() * 5.0, tip - bob.lunge_dir.orthogonal() * 5.0], c)
