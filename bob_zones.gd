extends Node2D

const NAMES = ["THE LISTENING WOOD", "THE DROWNED FEN", "THE HOLLOW KEEP"]
const RULES = ["", "MUD SLOWS YOU DOWN   NOT HIM", "RUN HERE AND HE HEARS IT"]
const BROKEN = ["", "THE FEN DRAINS", "THE KEEP GOES QUIET"]
const TALK = ["", "fen", "keep"]
const WARDENS = ["", "res://Scenes/golem.tscn", "res://Scenes/skeleton.tscn"]
const BOSS_NAMES = ["", "THE FEN WARDEN   STONE GOLEM", "THE KEEP WARDEN   SKELETON KNIGHT"]
const BOSS_HEALTH = [0, 180, 150]
const BOSS_PACE = [0, 90.0, 55.0]
const SHRINE_TOLL := 50
const REACH := 24.0
const NOISE_EVERY := 2.0
const FEN_SLOW := 0.7
const ARENA := Vector2i(26, 18)
const WALL := 14
const STATUE = preload("res://Art/objects/Goddess Statue.png")
const CHEST = preload("res://Art/objects/chest_01.png")
const PROPS = [[], ["res://Art/objects/rock_in_water_01.png", "res://Art/objects/rock_in_water_03.png", "res://Art/objects/rock_in_water_05.png"],
	["res://Art/objects/Pillar.png", "res://Art/objects/Broken Power Pillar.png"]]
const MIST = """
shader_type canvas_item;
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
"""
const TINT = [Color(0, 0, 0, 0), Color(0.3, 0.75, 0.8, 0.35), Color(0.55, 0.45, 0.75, 0.3)]

var player: Node2D
var bob: Node2D
var algo: Node
var left := 0.0
var third := 1.0
var top := 0.0
var bottom := 0.0
var zone_of_band := [0, 1, 2]
var shrines := []
var noise := 0.0
var was_in := -1
var fight = null
var want = null
var shake_left := 0.0
var gate_drop := 0.0
var limits := []

func setup(spots: Array, checkpoints: Array) -> void:
	var lo := INF
	var hi := -INF
	top = INF
	bottom = -INF
	for p in spots:
		lo = min(lo, p.x)
		hi = max(hi, p.x)
		top = min(top, p.y)
		bottom = max(bottom, p.y)
	left = lo
	third = max(1.0, (hi - lo) / 3.0)
	var start := band(player.global_position)
	zone_of_band = [1, 0, 2] if start == 1 else [abs(0 - start), abs(1 - start), abs(2 - start)]
	for b in 3:
		var z: int = zone_of_band[b]
		if z == 0:
			continue
		var mist := ColorRect.new()
		mist.position = Vector2(left + b * third, top - 300.0)
		mist.size = Vector2(third, bottom - top + 600.0)
		mist.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mist.material = ShaderMaterial.new()
		mist.material.shader = Shader.new()
		mist.material.shader.code = MIST
		mist.material.set_shader_parameter("tint", TINT[z])
		mist.material.set_shader_parameter("mode", float(z))
		mist.material.set_shader_parameter("size", mist.size)
		mist.z_as_relative = false
		mist.z_index = 1
		mist.set_meta("zone", z)
		add_child(mist)
	for p in spots:
		var z := zone_at(p)
		if z > 0 and randf() < (0.02 if z == 1 else 0.008):
			var prop := Sprite2D.new()
			prop.texture = load(PROPS[z].pick_random())
			prop.position = p + Vector2(randf_range(-6, 6), randf_range(-6, 6))
			prop.scale = Vector2.ONE * (0.9 if z == 1 else 0.13)
			prop.modulate = Color(0.8, 0.9, 1.0) if z == 1 else Color(0.8, 0.75, 0.9)
			prop.z_as_relative = false
			prop.z_index = 2
			add_child(prop)
	for zone in [1, 2]:
		var here = spots.filter(func(p): return zone_at(p) == zone and checkpoints.all(func(c): return c.distance_to(p) > 60.0))
		if here.is_empty():
			continue
		var at: Vector2 = here.pick_random()
		var statue := Sprite2D.new()
		statue.texture = STATUE
		statue.scale = Vector2.ONE * 0.22
		statue.offset.y = -85
		statue.position = at + Vector2(0, 5)
		statue.z_as_relative = false
		statue.z_index = 2
		add_child(statue)
		shrines.append({"at": at, "zone": zone, "broken": false, "state": "standing", "statue": statue, "warden": null, "chest": null})
	bob.shrines_total = shrines.size()
	bob.shrines_left = shrines.size()
	bob.max_health = 75 + SHRINE_TOLL * shrines.size()
	bob.health = bob.max_health

func band(p: Vector2) -> int:
	return clampi(int((p.x - left) / third), 0, 2)

func zone_at(p: Vector2) -> int:
	return zone_of_band[band(p)]

func rule(zone: int) -> bool:
	return shrines.any(func(s): return s.zone == zone and not s.broken)

func hides(p: Vector2) -> bool:
	return zone_at(p) == 1 and rule(1)

func hint(text: String, seconds := 0.2) -> void:
	global.hint = text
	global.hint_until = Time.get_ticks_msec() / 1000.0 + seconds

func break_shrine(s: Dictionary) -> void:
	s.broken = true
	s.statue.modulate = Color(0.35, 0.35, 0.35)
	s.statue.rotation = 0.25
	global.player_coins += 3
	if is_instance_valid(bob):
		bob.shrines_left -= 1
		bob.max_health -= SHRINE_TOLL
		bob.health = min(bob.health, bob.max_health)
		if bob.shrines_left == 0:
			bob.chase_time = bob.DEN_CHASE_TIME
	algo.field.say(BROKEN[s.zone] + ("   BOB CAN BE HURT NOW" if is_instance_valid(bob) and bob.shrines_left == 0 else ""), 4.0)
	for mist in get_children():
		if mist is ColorRect and mist.get_meta("zone") == s.zone:
			mist.visible = false

func enter_arena() -> void:
	for s in shrines:
		if s.state == "standing" and player.global_position.distance_to(s.at) < REACH * 2.0:
			want = s

func shake(seconds: float) -> void:
	shake_left = max(shake_left, seconds)

func build_arena(s: Dictionary, index: int) -> void:
	var tiles: TileMap = algo.get_node("../TileMap")
	var o := tiles.local_to_map(tiles.to_local(Vector2(left + index * 900.0, bottom + 700.0)))
	var wall := wall_tile(tiles)
	var floor := []
	for y in range(-WALL, ARENA.y + WALL):
		for x in range(-WALL, ARENA.x + WALL):
			var c := o + Vector2i(x, y)
			if x >= 0 and y >= 0 and x < ARENA.x and y < ARENA.y:
				floor.append(c)
			else:
				tiles.set_cell(0, c, wall[0], wall[1])
			tiles.erase_cell(1, c)
	tiles.set_cells_terrain_connect(0, floor, 0, 0)
	var at := func(cell: Vector2i) -> Vector2: return tiles.to_global(tiles.map_to_local(o + cell))
	s.center = at.call(ARENA / 2)
	s.gate = at.call(Vector2i(ARENA.x / 2, ARENA.y - 1))
	var torch: PointLight2D = player.get_node("PointLight2D")
	for cell in [Vector2i(3, 3), Vector2i(ARENA.x - 4, 3), Vector2i(3, ARENA.y - 4), Vector2i(ARENA.x - 4, ARENA.y - 4), ARENA / 2]:
		var lamp := PointLight2D.new()
		lamp.texture = torch.texture
		lamp.texture_scale = torch.texture_scale * 1.6
		lamp.energy = 0.9
		lamp.color = Color(1.0, 0.8, 0.6) if s.zone == 1 else Color(0.8, 0.75, 1.0)
		lamp.position = at.call(cell)
		add_child(lamp)

func wall_tile(tiles: TileMap) -> Array:
	var count := {}
	for c in tiles.get_used_cells(0):
		var key = [tiles.get_cell_source_id(0, c), tiles.get_cell_atlas_coords(0, c)]
		if key[0] != 13:
			count[key] = count.get(key, 0) + 1
	var best = count.keys()[0]
	for key in count:
		if count[key] > count[best] and tiles.tile_set.get_source(key[0]).get_tile_data(key[1], 0).get_collision_polygons_count(0) > 0:
			best = key
	return best

func start_fight(s: Dictionary) -> void:
	if not s.has("center"):
		build_arena(s, shrines.find(s))
	fight = s
	s.state = "fight"
	var cam: Camera2D = player.get_node("Camera2D")
	limits = [cam.limit_left, cam.limit_top, cam.limit_right, cam.limit_bottom]
	cam.limit_left = -10000000
	cam.limit_top = -10000000
	cam.limit_right = 10000000
	cam.limit_bottom = 10000000
	player.global_position = s.gate + Vector2(0, -30)
	cam.reset_smoothing()
	if is_instance_valid(bob):
		bob.give_up()
	var w = load(WARDENS[s.zone]).instantiate()
	w.health = BOSS_HEALTH[s.zone]
	w.speed = BOSS_PACE[s.zone]
	w.get_node("enemy_health_bar").modulate.a = 0.0
	w.position = algo.get_parent().to_local(s.center)
	algo.get_parent().add_child(w)
	s.warden = w
	algo.hud.boss = w
	algo.hud.boss_name = BOSS_NAMES[s.zone]
	algo.hud.boss_max = float(BOSS_HEALTH[s.zone])
	gate_drop = 0.0
	create_tween().tween_property(self, "gate_drop", 1.0, 0.35)
	shake(0.7)
	algo.tutor.tip("arena")

func end_fight(s: Dictionary) -> void:
	var cam: Camera2D = player.get_node("Camera2D")
	cam.limit_left = limits[0]
	cam.limit_top = limits[1]
	cam.limit_right = limits[2]
	cam.limit_bottom = limits[3]
	player.global_position = s.at + Vector2(0, 22)
	cam.reset_smoothing()
	fight = null
	break_shrine(s)
	algo.overheard()
	if is_instance_valid(bob):
		algo.resting = 0.0
		bob.set_stance("stalk")
		bob.path = algo.brain.waypoints(algo.brain.find_path(algo.brain.nearest(bob.global_position), algo.brain.nearest(s.at))) + [s.at]
	algo.field.say("THAT WAS LOUD   BOB IS ON HIS WAY", 5.0)
	shake(0.4)

func open_chest(s: Dictionary) -> void:
	s.state = "looted"
	var tw := create_tween()
	for f in [1, 2, 3]:
		tw.tween_property(s.chest, "frame", f, 0.08)
	var kind: String = ["STUN", "BOOST", "FREEZE", "DECOY", "CLOAK"].pick_random()
	algo.field.held.ARROWS += algo.field.QUIVER
	algo.field.held[kind] += 1
	global.player_coins += 3
	player.health = global.player_health_inc
	algo.field.say("IN THE CHEST   5 ARROWS   A %s   3 COINS   YOU PATCH YOURSELF UP" % kind, 5.0)
	create_tween().tween_property(self, "gate_drop", 0.0, 0.6)

func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var cam: Camera2D = player.get_node_or_null("Camera2D")
	if cam:
		shake_left = max(0.0, shake_left - delta)
		cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 4.0 * min(1.0, shake_left * 3.0)
	if want != null:
		start_fight(want)
		want = null
	if fight != null:
		_fight()
		queue_redraw()
		return
	var zone := zone_at(player.global_position)
	if zone != was_in:
		was_in = zone
		algo.hud.announce(NAMES[zone])
		hint(RULES[zone] if rule(zone) else "", 4.0)
		if zone > 0:
			algo.tutor.tip("zone")
	player.slow = FEN_SLOW if zone == 1 and rule(1) else 1.0
	for s in shrines:
		if s.state == "standing" and player.global_position.distance_to(s.at) < REACH:
			algo.tutor.tip("shrine")
			hint("W   TOUCH THE STONE")
			if Input.is_action_just_pressed("interact"):
				algo.story.talk("shrine", TALK[s.zone], [self])
	var running: bool = zone == 2 and rule(2) and Input.is_action_pressed("sprint") and player.move_vector != Vector2.ZERO
	noise = noise + delta if running else 0.0
	if noise > NOISE_EVERY:
		noise = 0.0
		algo.overheard()
		hint("HE HEARD YOU RUN", 2.0)
	queue_redraw()

func _fight() -> void:
	var s: Dictionary = fight
	var w = s.warden
	if s.state == "fight":
		if is_instance_valid(w) and w.is_alive:
			w.player = player
			var still: bool = algo.field.now() < float(w.get_meta("still_until", 0.0))
			w.player_chase = not still
			w.modulate = Color(0.6, 0.8, 1.4) if still else Color.WHITE
			if still:
				player.golem_attack_cooldown = false
				player.skeleton_attack_cooldown = false
			elif w.get_meta("was_still", false):
				player.golem_attack_cooldown = true
				player.skeleton_attack_cooldown = true
			w.set_meta("was_still", still)
		else:
			s.state = "won"
			algo.hud.boss = null
			var chest := Sprite2D.new()
			chest.texture = CHEST
			chest.hframes = 4
			chest.scale = Vector2.ONE * 1.5
			chest.offset.y = -8
			chest.position = s.center + Vector2(0, 12)
			chest.z_as_relative = false
			chest.z_index = 2
			add_child(chest)
			s.chest = chest
			algo.field.say("IT IS DOWN   GO OPEN THE CHEST", 4.0)
	elif s.state == "won" and player.global_position.distance_to(s.center) < REACH:
		hint("W   OPEN THE CHEST")
		if Input.is_action_just_pressed("interact"):
			open_chest(s)
	elif s.state == "looted" and player.global_position.distance_to(s.gate) < REACH:
		end_fight(s)

func _draw() -> void:
	var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 300.0)
	for s in shrines:
		if not s.broken:
			var c: Color = TINT[s.zone]
			c.a = 0.8
			draw_arc(s.at, 14.0 + 2.0 * pulse, 0.0, TAU, 32, c, 2.0)
		if s.has("gate"):
			var g: Vector2 = s.gate + Vector2(0, 10)
			var drop := 30.0 * (gate_drop if s == fight else 0.0)
			draw_rect(Rect2(g + Vector2(-26, -4), Vector2(52, 6)), Color(0.25, 0.2, 0.18))
			for i in 7:
				var x := -24.0 + i * 8.0
				draw_line(g + Vector2(x, -4), g + Vector2(x, -4 + drop), Color(0.45, 0.42, 0.4), 2.5)
