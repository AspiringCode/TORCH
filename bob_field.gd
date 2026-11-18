extends Node2D

const COLORS = {"STUN": Color.YELLOW, "BOOST": Color.LIME, "FREEZE": Color.CYAN, "LENS": Color.WHITE, "DECOY": Color.ORANGE, "CLOAK": Color.MAGENTA}
const SCATTER = {"STUN": 4, "BOOST": 4, "FREEZE": 2, "LENS": 2, "DECOY": 2, "CLOAK": 2}
const PICKUP := 14.0
const STUN_RANGE := 220.0
const STUN_TIME := 4.0
const FREEZE_TIME := 10.0
const BOOST_TIME := 4.0

var bob: Node2D
var player: Node2D
var exit = null
var pickups: Array = []
var held := {"STUN": 0, "BOOST": 0, "FREEZE": 0, "LENS": 0, "DECOY": 0, "CLOAK": 0}
const LENS_TIME := 5.0
const CLOAK_TIME := 5.0
var ring
var zones
var decoy: Callable
var note := ""
var note_until := 0.0
const TRAIL_STEP := 20.0
const TRAIL_LIFE := 60.0
var trail: Array = []
var clock := 0.0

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
	elif kind == "LENS":
		ring.reveal_until = now + LENS_TIME
		note = "YOU SEE HIM"
	elif kind == "DECOY":
		if not decoy.call():
			note = "NOTHING NEAR TO FOOL HIM WITH"
			return
		note = "A FAR STONE SAYS YOU PASSED"
	elif kind == "CLOAK":
		bob.blind_until = now + CLOAK_TIME
		bob.give_up()
		note = "HE CANNOT SEE YOU"
	else:
		player.boost_until = now + BOOST_TIME
		note = "SPEED BOOST"
	held[kind] -= 1

func _process(delta: float) -> void:
	clock += delta
	if is_instance_valid(bob) and (trail.is_empty() or trail[-1][0].distance_to(bob.global_position) > TRAIL_STEP):
		trail.append([bob.global_position, clock])
	while not trail.is_empty() and clock - trail[0][1] > TRAIL_LIFE:
		trail.pop_front()
	for i in range(pickups.size() - 1, -1, -1):
		if pickups[i][0].distance_to(player.global_position) < PICKUP:
			held[pickups[i][1]] += 1
			note = "FOUND " + pickups[i][1]
			note_until = Time.get_ticks_msec() / 1000.0 + 2.5
			pickups.remove_at(i)
	queue_redraw()

func _draw() -> void:
	var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 200.0)
	for drop in trail:
		if zones and zones.hides(drop[0]):
			continue
		draw_circle(drop[0], 3.0, Color(0.5, 1.0, 0.6, 0.6 * (1.0 - (clock - drop[1]) / TRAIL_LIFE)))
	if exit != null:
		draw_arc(exit, 9.0 + 3.0 * pulse, 0.0, TAU, 24, Color.GOLD, 2.0)
		draw_circle(exit, 3.0, Color.GOLD)
	for p in pickups:
		var at: Vector2 = p[0]
		var size := 5.0 * pulse
		draw_colored_polygon([at + Vector2(0, -size), at + Vector2(size, 0), at + Vector2(0, size), at + Vector2(-size, 0)], COLORS[p[1]])
		draw_arc(at, 7.0, 0.0, TAU, 16, Color(COLORS[p[1]], 0.5), 1.0)
