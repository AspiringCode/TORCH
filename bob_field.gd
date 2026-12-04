extends Node2D

const KINDS = ["STUN", "BOOST", "FREEZE", "DECOY", "CLOAK", "ARROWS"]
const SCATTER = {"STUN": 4, "BOOST": 4, "FREEZE": 2, "DECOY": 2, "CLOAK": 2, "ARROWS": 4}
const ICON = "res://Art/generated/icon_%s.png"
const LASTS = {"STUN": 4.0, "BOOST": 4.0, "FREEZE": 10.0, "DECOY": 0.0, "CLOAK": 5.0, "ARROWS": 0.0}
const SAYS = {"STUN": "STOPS BOB IF HE IS CLOSE", "BOOST": "YOU RUN FASTER", "FREEZE": "STOPS BOB ANYWHERE",
	"DECOY": "A FAR OFF STONE LIES ABOUT YOU", "CLOAK": "HE CANNOT SEE YOU", "ARROWS": "F SHOOTS ONE"}
const PICKUP := 14.0
const STUN_RANGE := 220.0
const BOSS_SAYS = {"STUN": "THE WARDEN IS STUNNED", "FREEZE": "THE WARDEN IS FROZEN", "CLOAK": "THE WARDEN HAS LOST YOU", "DECOY": "THE WARDEN TURNS TO THE NOISE"}
const HOLD := 4.0
const QUIVER := 5
const ARROW_SPEED := 360.0
const ARROW_RANGE := 420.0
const ARROW_DAMAGE := 15
const ARROW_REACH := 12.0

var bob: Node2D
var player: Node2D
var exit = null
var pickups: Array = []
var held := {"STUN": 0, "BOOST": 0, "FREEZE": 0, "DECOY": 0, "CLOAK": 0, "ARROWS": 0}
var active := {}
var flying: Array = []
var icons := {}
var zones
var decoy: Callable
var found: Callable
var note := ""
var note_until := 0.0
const TRAIL_STEP := 20.0
const TRAIL_LIFE := 60.0
var trail: Array = []
var clock := 0.0

func _ready() -> void:
	for kind in KINDS:
		var path: String = ICON % kind.to_lower()
		icons[kind] = load(path) if ResourceLoader.exists(path) else null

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

func now() -> float:
	return Time.get_ticks_msec() / 1000.0

func say(text: String, seconds := 2.5) -> void:
	note = text
	note_until = now() + seconds

func use(kind: String) -> void:
	if held[kind] == 0:
		return
	if kind == "ARROWS":
		shoot()
		return
	var t := now()
	var w = warden()
	if w and kind in BOSS_SAYS:
		if kind == "STUN" and w.global_position.distance_to(player.global_position) > STUN_RANGE:
			say("TOO FAR TO STUN")
			return
		var secs: float = LASTS[kind] if kind in ["STUN", "FREEZE"] else HOLD
		w.set_meta("still_until", max(float(w.get_meta("still_until", 0.0)), t + secs))
		say(BOSS_SAYS[kind])
		active[kind] = [t, t + secs]
		held[kind] -= 1
		return
	if not is_instance_valid(bob):
		return
	if kind == "STUN":
		if bob.global_position.distance_to(player.global_position) > STUN_RANGE:
			say("TOO FAR TO STUN")
			return
		bob.frozen_until = max(bob.frozen_until, t + LASTS.STUN)
		say("BOB STUNNED")
	elif kind == "FREEZE":
		bob.frozen_until = max(bob.frozen_until, t + LASTS.FREEZE)
		say("BOB FROZEN")
	elif kind == "DECOY":
		if not decoy.call():
			say("NO STONE CLOSE ENOUGH TO USE")
			return
		say(SAYS.DECOY)
	elif kind == "CLOAK":
		bob.blind_until = t + LASTS.CLOAK
		bob.give_up()
		say(SAYS.CLOAK)
	else:
		player.boost_until = t + LASTS.BOOST
		say("SPEED BOOST")
	if LASTS[kind] > 0.0:
		active[kind] = [t, t + LASTS[kind]]
	held[kind] -= 1

func warden():
	if zones and zones.fight != null and is_instance_valid(zones.fight.warden) and zones.fight.warden.is_alive:
		return zones.fight.warden
	return null

func shoot() -> void:
	var dir: Vector2 = {"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP}.get(player.current_dir, Vector2.DOWN)
	if player.move_vector.length() > 0.2:
		dir = player.move_vector.normalized()
	var target = aim()
	if target != null:
		dir = player.global_position.direction_to(target)
	flying.append({"at": player.global_position, "dir": dir, "left": ARROW_RANGE})
	held.ARROWS -= 1

func aim():
	var best = null
	for t in [bob, warden()]:
		if is_instance_valid(t) and "is_alive" in t and t.is_alive and t.global_position.distance_to(player.global_position) <= ARROW_RANGE:
			if best == null or t.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position):
				best = t
	if best == null:
		return null
	var at: Vector2 = best.global_position
	return at + pace.get(best, Vector2.ZERO) * player.global_position.distance_to(at) / ARROW_SPEED

var seen := {}
var pace := {}

func effects() -> Array:
	var out := []
	for kind in active:
		var span: Array = active[kind]
		if now() < span[1]:
			out.append([kind, (span[1] - now()) / (span[1] - span[0]), span[1] - now()])
	return out

func _physics_process(delta: float) -> void:
	for t in [bob, warden()]:
		if is_instance_valid(t):
			if seen.has(t):
				pace[t] = pace.get(t, Vector2.ZERO).lerp(((t.global_position - seen[t]) / delta).limit_length(260.0), 0.2)
			seen[t] = t.global_position
	var space := get_world_2d().direct_space_state
	for i in range(flying.size() - 1, -1, -1):
		var a: Dictionary = flying[i]
		var to: Vector2 = a.at + a.dir * ARROW_SPEED * delta
		var ray := PhysicsRayQueryParameters2D.create(a.at, to)
		ray.exclude = [player.get_rid()]
		var hit := space.intersect_ray(ray)
		if is_instance_valid(bob) and "is_alive" in bob and bob.is_alive and Geometry2D.get_closest_point_to_segment(bob.global_position, a.at, to).distance_to(bob.global_position) < ARROW_REACH:
			hit = {"collider": bob}
		a.left -= ARROW_SPEED * delta
		a.at = to
		if not hit.is_empty() or a.left <= 0.0:
			flying.remove_at(i)
			if not hit.is_empty():
				strike(hit.collider)

func strike(body: Object) -> void:
	if body.has_method("struck"):
		body.struck(ARROW_DAMAGE)
	elif "health" in body and "is_alive" in body and body.is_alive:
		body.health -= ARROW_DAMAGE
		if body.health <= 0:
			body.is_alive = false

func _process(delta: float) -> void:
	clock += delta
	if is_instance_valid(bob) and (trail.is_empty() or trail[-1][0].distance_to(bob.global_position) > TRAIL_STEP):
		trail.append([bob.global_position, clock])
	while not trail.is_empty() and clock - trail[0][1] > TRAIL_LIFE:
		trail.pop_front()
	for i in range(pickups.size() - 1, -1, -1):
		if pickups[i][0].distance_to(player.global_position) < PICKUP:
			var kind: String = pickups[i][1]
			held[kind] += QUIVER if kind == "ARROWS" else 1
			say("FOUND %s   %s%s" % [kind, SAYS[kind], ("   %d S" % LASTS[kind]) if LASTS[kind] > 0.0 else ""], 3.5)
			pickups.remove_at(i)
			if found.is_valid():
				found.call()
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
		var size := 13.0 + 2.0 * pulse
		if icons[p[1]] != null:
			draw_texture_rect(icons[p[1]], Rect2(at - Vector2.ONE * size / 2.0, Vector2.ONE * size), false)
		else:
			draw_circle(at, size / 2.0, Color.BLACK)
			draw_arc(at, size / 2.0, 0.0, TAU, 16, Color.WHITE, 1.5)
	for a in flying:
		draw_line(a.at - a.dir * 8.0, a.at, Color(0.9, 0.85, 0.7), 1.5)
