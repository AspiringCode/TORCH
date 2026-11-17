extends Node2D

const COLORS = {"STUN": Color.YELLOW, "BOOST": Color.LIME, "FREEZE": Color.CYAN}
const SCATTER = {"STUN": 4, "BOOST": 4, "FREEZE": 2}
const PICKUP := 14.0
const STUN_RANGE := 220.0
const STUN_TIME := 4.0
const FREEZE_TIME := 10.0
const BOOST_TIME := 4.0
const RING = {"calm": Color(1, 1, 1, 0.35), "chase": Color(1, 0.2, 0.2, 0.8), "windup": Color(1, 0.6, 0, 1),
	"lunge": Color(1, 0, 0, 1), "tired": Color(0.5, 0.6, 1, 0.8), "frozen": Color(0, 1, 1, 0.9)}

var bob: Node2D
var player: Node2D
var exit = null
var pickups: Array = []
var held := {"STUN": 0, "BOOST": 0, "FREEZE": 0}
var note := ""
var note_until := 0.0

func scatter(spots: Array) -> void:
	pickups.clear()
	for kind in SCATTER:
		var left: int = SCATTER[kind]
		for _try in 200:
			if left == 0 or spots.is_empty():
				break
			var p: Vector2 = spots.pick_random()
			if p.distance_to(player.global_position) > 150.0:
				pickups.append([p, kind])
				left -= 1

func use(kind: String) -> void:
	if held[kind] == 0 or not is_instance_valid(bob):
		return
	var now := Time.get_ticks_msec() / 1000.0
	note_until = now + 2.5
	if kind == "STUN":
		if bob.global_position.distance_to(player.global_position) > STUN_RANGE:
			note = "TOO FAR TO STUN"
			return
		bob.frozen_until = max(bob.frozen_until, now + STUN_TIME)
		note = "BOB STUNNED"
	elif kind == "FREEZE":
		bob.frozen_until = max(bob.frozen_until, now + FREEZE_TIME)
		note = "BOB FROZEN"
	else:
		player.boost_until = now + BOOST_TIME
		note = "SPEED BOOST"
	held[kind] -= 1

func _process(_delta: float) -> void:
	for i in range(pickups.size() - 1, -1, -1):
		if pickups[i][0].distance_to(player.global_position) < PICKUP:
			held[pickups[i][1]] += 1
			note = "FOUND " + pickups[i][1]
			note_until = Time.get_ticks_msec() / 1000.0 + 2.5
			pickups.remove_at(i)
	queue_redraw()

func _draw() -> void:
	var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 200.0)
	if is_instance_valid(bob):
		var phase: String = bob.phase()
		draw_circle(bob.global_position, bob.vision(), Color(RING[phase], 0.06))
		draw_arc(bob.global_position, bob.vision(), 0.0, TAU, 64, RING[phase], 2.5 if phase in ["windup", "lunge"] else 1.5)
	if exit != null:
		draw_arc(exit, 9.0 + 3.0 * pulse, 0.0, TAU, 24, Color.GOLD, 2.0)
		draw_circle(exit, 3.0, Color.GOLD)
	for p in pickups:
		var at: Vector2 = p[0]
		var size := 5.0 * pulse
		draw_colored_polygon([at + Vector2(0, -size), at + Vector2(size, 0), at + Vector2(0, size), at + Vector2(-size, 0)], COLORS[p[1]])
		draw_arc(at, 7.0, 0.0, TAU, 16, Color(COLORS[p[1]], 0.5), 1.0)
