extends Node2D

const NAMES = ["THE WOOD", "THE FEN", "THE KEEP"]
const RULES = ["", "THE WET GROUND SLOWS YOU, NOT HIM", "HE HEARS YOU SPRINT"]
const BROKEN = ["", "THE FEN DRAINS", "THE KEEP FALLS SILENT"]
const TINT = [Color(0, 0, 0, 0), Color(0.15, 0.45, 0.6, 0.22), Color(0.45, 0.3, 0.55, 0.22)]
const WARDENS = ["", "res://Scenes/golem.tscn", "res://Scenes/skeleton.tscn"]
const WARDEN_HEALTH = [0, 60, 45]
const SHRINE_TOLL := 50
const LEASH := 110.0
const REACH := 24.0
const LOUD_EVERY := 3.0
const NOISE_EVERY := 2.0
const FEN_SLOW := 0.7

var player: Node2D
var bob: Node2D
var algo: Node
var left := 0.0
var third := 1.0
var zone_of_band := [0, 1, 2]
var shrines := []
var tint := Node2D.new()
var loud := 0.0
var noise := 0.0
var was_in := -1

func setup(spots: Array, checkpoints: Array) -> void:
	var lo := INF
	var hi := -INF
	for p in spots:
		lo = min(lo, p.x)
		hi = max(hi, p.x)
	left = lo
	third = max(1.0, (hi - lo) / 3.0)
	var start := band(player.global_position)
	zone_of_band = [1, 0, 2] if start == 1 else [abs(0 - start), abs(1 - start), abs(2 - start)]
	for zone in [1, 2]:
		var here = spots.filter(func(p): return zone_at(p) == zone and checkpoints.all(func(c): return c.distance_to(p) > 60.0))
		if here.is_empty():
			continue
		var at: Vector2 = here.pick_random()
		var w = load(WARDENS[zone]).instantiate()
		w.health = WARDEN_HEALTH[zone]
		w.position = algo.get_parent().to_local(at + Vector2(26, 0))
		algo.get_parent().add_child.call_deferred(w)
		shrines.append({"at": at, "zone": zone, "warden": w, "broken": false})
	bob.shrines_total = shrines.size()
	bob.shrines_left = shrines.size()
	bob.max_health = 75 + SHRINE_TOLL * shrines.size()
	bob.health = bob.max_health
	tint.z_as_relative = false
	tint.z_index = 1
	tint.draw.connect(_draw_tint)
	add_child(tint)

func band(p: Vector2) -> int:
	return clampi(int((p.x - left) / third), 0, 2)

func zone_at(p: Vector2) -> int:
	return zone_of_band[band(p)]

func rule(zone: int) -> bool:
	return shrines.any(func(s): return s.zone == zone and not s.broken)

func hides(p: Vector2) -> bool:
	return zone_at(p) == 1 and rule(1)

func warden_alive(s: Dictionary) -> bool:
	return is_instance_valid(s.warden) and s.warden.is_alive

func hint(text: String, seconds := 0.2) -> void:
	global.hint = text
	global.hint_until = Time.get_ticks_msec() / 1000.0 + seconds

func break_shrine(s: Dictionary) -> void:
	s.broken = true
	global.player_coins += 3
	if is_instance_valid(bob):
		bob.shrines_left -= 1
		bob.max_health -= SHRINE_TOLL
		bob.health = min(bob.health, bob.max_health)
		if bob.shrines_left == 0:
			bob.chase_time = bob.DEN_CHASE_TIME
	algo.field.note = BROKEN[s.zone] + ("   BOB CAN BE HURT NOW" if is_instance_valid(bob) and bob.shrines_left == 0 else "")
	algo.field.note_until = Time.get_ticks_msec() / 1000.0 + 4.0

func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var zone := zone_at(player.global_position)
	if zone != was_in:
		was_in = zone
		hint(NAMES[zone] + ("   " + RULES[zone] if rule(zone) else ""), 3.0)
	player.slow = FEN_SLOW if zone == 1 and rule(1) else 1.0
	var fighting := false
	for s in shrines:
		var w = s.warden
		if is_instance_valid(w) and w.is_inside_tree():
			if w.global_position.distance_to(s.at) > LEASH:
				w.global_position = s.at + (w.global_position - s.at).limit_length(LEASH)
			fighting = fighting or (w.is_alive and w.player_chase and is_instance_valid(w.player) and w.player.has_method("player"))
		if not s.broken and player.global_position.distance_to(s.at) < REACH:
			if warden_alive(s):
				hint("KILL THE WARDEN FIRST")
			else:
				hint("INTERACT TO BREAK THE SHRINE")
				if Input.is_action_just_pressed("interact"):
					break_shrine(s)
	loud = loud + delta if fighting else 0.0
	if loud > LOUD_EVERY:
		loud = 0.0
		algo.overheard()
	var running: bool = zone == 2 and rule(2) and Input.is_action_pressed("sprint") and player.move_vector != Vector2.ZERO
	noise = noise + delta if running else 0.0
	if noise > NOISE_EVERY:
		noise = 0.0
		algo.overheard()
		hint("HE HEARD YOU RUN", 2.0)
	queue_redraw()
	tint.queue_redraw()

func _draw() -> void:
	var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 300.0)
	for s in shrines:
		var at: Vector2 = s.at
		if s.broken:
			draw_circle(at, 5.0, Color(0.3, 0.3, 0.3))
			draw_line(at + Vector2(-6, -6), at + Vector2(6, 6), Color(0.5, 0.5, 0.5), 2.0)
			continue
		var c: Color = TINT[s.zone]
		c.a = 1.0
		var h := 10.0 * pulse
		draw_colored_polygon([at + Vector2(0, -h), at + Vector2(5, 0), at + Vector2(0, h * 0.5), at + Vector2(-5, 0)], c.lightened(0.4))
		draw_arc(at, 13.0, 0.0, TAU, 24, c, 2.0)

func _draw_tint() -> void:
	for b in 3:
		var z: int = zone_of_band[b]
		if z > 0 and rule(z):
			tint.draw_rect(Rect2(left + b * third, -100000.0, third, 200000.0), TINT[z])
