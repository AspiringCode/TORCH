extends Node

@export var enemy_path: NodePath
@onready var enemy = get_node(enemy_path) as CharacterBody2D
@export var player_path: NodePath
@onready var player = get_node(player_path) as CharacterBody2D
var last_news := 0.0
var est_speed := 90.0
var est_velocity := Vector2.ZERO
var believed := Vector2.ZERO
var came_from := ""
var trust := 1.0
const SURPRISE = 0.9
const HEDGE_BELOW = 0.4
var overdue_at := INF
@export var data_path: NodePath
@export_group("Words")
@export var habit_note := ""
@export var lost_line := ""
@export var lit_line := ""
@export var extra_lit_line := ""
@export var put_out_note := ""
@export var hunt_line := ""
@export var lost_trail_note := ""
@export_group("")
@onready var data = get_node(data_path) as Node
var lastNodeVisited: Node =  null
var nextNodePredicted= null
var _accum_time: float = 0.0
var halt = false
var nodeDictionary = {}
const Brain = preload("res://bob_brain.gd")
const Cave = preload("res://cave_map.gd")
var brain = Brain.new()
var memory_path = "user://bob_memory.json"
var overlay = preload("res://bob_debug_overlay.gd").new()
var hud = preload("res://bob_hud.tscn").instantiate()
var minimap = preload("res://bob_minimap.gd").new()
var field = preload("res://bob_field.tscn").instantiate()
var ring = preload("res://bob_ring.tscn").instantiate()
var zones = preload("res://bob_zones.tscn").instantiate()
var ghost = preload("res://bob_ghost.gd").new()
var tutor = preload("res://bob_tutor.tscn").instantiate()
var story = preload("res://bob_story.tscn").instantiate()
const TORCH_GROWTH = 0.06
const PILLAR_HEAL = 25
const ESCAPE_MEMORY = 30.0
const FED = 0.02
var sighting := Vector2.ZERO
var sight_heading := Vector2.ZERO
var sight_at := -1.0
const NEAR = 300.0
const MENACE_NEAR = 1.0 / 25
const MENACE_CHASE = 1.0 / 8
const MENACE_FADE = 1.0 / 40
const REST_TIME = 20.0
var menace := 0.0
var resting := 0.0
var met := false
var fake := false
var heard: Array = []
var by_name = {}
var last_visit_time: Dictionary = {}
var totalPredictions = 0
var tempNodeList: Array = []


signal accuracy(lastNode, nextNode)

func _ready() -> void:
	enemy.connect("stop_snail", Callable(self, "in_snail_captive_zone"))
	enemy.connect("start_snail", Callable(self, "left_snail_captive_zone"))
	call_deferred("_on_data_ready")
	global.caught = {}
	var layer = CanvasLayer.new()
	layer.follow_viewport_enabled = true
	overlay.bob = enemy
	layer.add_child(overlay)
	field.bob = enemy
	field.player = player
	field.decoy = decoy
	field.found = func(): tutor.tip("item")
	tutor.add_to_group("tutor")
	tutor.enabled = global.map == 1
	add_child(tutor)
	global.global_light = 1
	field.z_index = 5
	field.top_level = true
	get_parent().add_child.call_deferred(field)
	ring.bob = enemy
	layer.add_child(ring)
	global.ending = ""
	global.run_started = Time.get_ticks_msec() / 1000.0
	ghost.player = player
	ghost.load_run()
	if global.mode == "bob":
		ghost.top_level = true
		ghost.z_index = 5
		get_parent().add_child.call_deferred(ghost)
	else:
		layer.add_child(ghost)
	enemy.lost_player.connect(on_lost_player)
	enemy.hurt.connect(on_bob_hurt)
	add_child(layer)
	var map_layer = CanvasLayer.new()
	map_layer.layer = 11
	minimap.brain = brain
	minimap.bob = enemy
	minimap.player = get_node_or_null("../player")
	minimap.tiles = get_node_or_null("../TileMap")
	map_layer.add_child(minimap)
	add_child(map_layer)
	hud.bob = enemy
	hud.player = player
	hud.music = get_node_or_null("../AudioStreamPlayer2D")
	hud.field = field
	hud.map_toggle = minimap.toggle.bind("explored")
	add_child(hud)
	story.algo = self
	story.player = player
	story.top_level = true
	story.y_sort_enabled = true

signal prediction(node, tempNodeList)
const PENALTY = 0.07
const PENALTY_FLOOR = 0.03
const PREDICTIONS = 30
const DEPTH = 3

var penalty = PENALTY

####----------------------------JSON MASK EXTRACT--------------------------------------------------
func node_to_id(n: Node, all_landmarks: Array, all_intersects: Array) -> int:
	if n in all_landmarks:
		return all_landmarks.find(n)
	else:
		return all_landmarks.size() + all_intersects.find(n)

func export_full_graph() -> void:
	var all_landmarks  = global.landmark_list
	var all_intersects = global.intersection_list
	var total_nodes    = all_landmarks.size() + all_intersects.size()
	var adj: Dictionary = {}

	# 1) init every ID → empty list
	for i in range(total_nodes):
		adj[str(i)] = []

	# 2) fill forward edges
	for from_node in nodeDictionary.keys():
		var from_id = node_to_id(from_node, all_landmarks, all_intersects)
		for entry in nodeDictionary[from_node]:
			var to_node = entry[0] if (typeof(entry) == TYPE_ARRAY) else entry
			var to_id   = node_to_id(to_node, all_landmarks, all_intersects)
			adj[str(from_id)].append(to_id)

	# 3) undirect + self-edges
	for key in adj.keys():
		var fid = int(key)
		for tid in adj[key]:
			if fid not in adj[str(tid)]:
				adj[str(tid)].append(fid)
		if fid not in adj[key]:
			adj[key].append(fid)
		adj[key].sort()

	# 4) write JSON
	var f = FileAccess.open("user://graph.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(adj, "  "))
	f.close()
	print("Exported full graph.json:", total_nodes, "nodes")
	
	
func _features_for_origin(origin: Node) -> Array:
	if origin == null or not nodeDictionary.has(origin):
		return []
	# copy base [target, base_prob]
	var node_list: Array = []
	var local_temp: Array = []
	for e in nodeDictionary[origin]:
		node_list.append([e[0], e[1]])
		local_temp.append([e[0], 0, 0, 0, 0]) # [node, freq, cos, dist, penalty]

	# run your same weighting pipeline, but writing into local_temp
	var old_ref = tempNodeList
	tempNodeList = local_temp
	node_list = normalizeProbabilities(
		amountOfTimesVisistedWeightage(
		playerDistancerWeightage(
		playerVectorWeightage(
		posteriorWeightage(node_list, origin)))))  # <- uses origin
	var result = tempNodeList
	tempNodeList = old_ref
	return result


####----------------------------MARKOVIAN MACHINE LEARNING-----------------------------------------

func penaltyExploitReversal():
	var t = float(totalPredictions) / float(PREDICTIONS)
	t = clamp(t, 0.0, 1.0)
	penalty = lerp(PENALTY, PENALTY_FLOOR, t)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	global.totalPredictions = totalPredictions
	direct(delta)
	if is_instance_valid(enemy) and ring.bob_lit():
		tutor.tip("windup" if enemy.phase() == "windup" else "bob")
	if ghost.hunting:
		var body = player.get_node_or_null("BobBody")
		if body:
			body.play("walk" if player.move_vector != Vector2.ZERO else "idle")
			if player.move_vector.x != 0.0:
				body.flip_h = player.move_vector.x < 0.0
	if player.health <= 0 and global.caught.is_empty() and not brain.pos.is_empty():
		if not minimap.box.has_area():
			minimap.bake()
		global.bank(global.intersection_list.filter(func(p): return p.lit).size(), false)
		global.caught = {"paths": minimap.paths, "area": minimap.paths_area, "box": minimap.box,
			"names": heard.map(minimap.short), "heard": heard.map(func(n): return brain.pos[n]),
			"expected": overlay.guess.map(func(p): return minimap.short(brain.pos.find_key(p))), "guess": overlay.guess.duplicate(),
			"bob": enemy.global_position if is_instance_valid(enemy) else player.global_position, "player": player.global_position}
	if not halt and lastNodeVisited != null and Time.get_ticks_msec() / 1000.0 > overdue_at:
		plan()

func in_snail_captive_zone():
	print("stop_snail")
	halt = true
	if resting <= 0.0 and not enemy.search_on():
		enemy.path = []

# makes bob back off after too much pressure
func direct(delta: float) -> void:
	if not is_instance_valid(enemy) or brain.pos.is_empty():
		return
	enemy.fed = 1.0 + FED * global.intersection_list.filter(func(p): return p.lit).size()
	if resting > 0.0 and enemy.player_chase:
		resting = 0.0
		menace = 0.0
	if resting > 0.0:
		resting -= delta
		if resting <= 0.0:
			menace = 0.0
			enemy.set_stance("lurk" if trust < HEDGE_BELOW else "stalk")
			enemy.look()
			if lastNodeVisited != null and not halt:
				plan()
		return
	if enemy.player_chase and not met:
		met = true
		var habit = brain.strongest(1)
		if not habit.is_empty():
			field.note = habit_note % [hud.pretty(habit[0][0]), hud.pretty(habit[0][1])]
			field.note_until = Time.get_ticks_msec() / 1000.0 + 4.0
	var near = enemy.global_position.distance_to(player.global_position) < NEAR
	menace = clamp(menace + delta * (MENACE_CHASE if enemy.player_chase else (MENACE_NEAR if near else -MENACE_FADE)), 0.0, 1.0)
	if menace >= 1.0 and not enemy.player_chase and not enemy.search_on():
		resting = REST_TIME
		enemy.give_up()
		var from = believed if lastNodeVisited != null else enemy.global_position
		var far = brain.pos.keys()[0]
		for n in brain.pos:
			if brain.pos[n].distance_to(from) > brain.pos[far].distance_to(from):
				far = n
		enemy.set_stance("rest")
		enemy.patrol_speed = enemy.PATROL_SPEED
		enemy.path = brain.waypoints(brain.find_path(brain.nearest(enemy.global_position), far))
		print("director: Bob rests, walking to ", far)

func left_snail_captive_zone():
	print("start_snail")
	halt = false

func _on_data_ready():
	nodeDictionary = {
	# Decision Pillars
	global.intersection_list[0]: [  # "DecisionPillar"
		[ global.landmark_list[9],  0.33 ],  # "Landmark11
		[ global.intersection_list[1],  0.33 ],  # "DecisionPillar2"
		[ global.intersection_list[15], 0.33 ]   # "DecisionPillar16"
	],
	global.intersection_list[1]: [  # "DecisionPillar2"
		[ global.intersection_list[2],  0.25 ],  # "DecisionPillar3"
		[ global.intersection_list[7],  0.25 ],  # "DecisionPillar8"
		[ global.intersection_list[14], 0.25 ],  # "DecisionPillar15"
		[ global.intersection_list[0],  0.25 ]   # "DecisionPillar"
	],
	global.intersection_list[2]: [  # "DecisionPillar3"
		[ global.intersection_list[3],  0.33 ],  # "DecisionPillar4"
		[ global.landmark_list[5],       0.33 ],  # "Landmark7"
		[ global.intersection_list[1],  0.33 ]   # "DecisionPillar2"
	],
	global.intersection_list[3]: [  # "DecisionPillar4"
		[ global.landmark_list[1],       0.33 ],  # "Landmark2"
		[ global.intersection_list[4],  0.33 ],  # "DecisionPillar5"
		[ global.intersection_list[2],  0.33 ]   # "DecisionPillar3"
	],
	global.intersection_list[4]: [  # "DecisionPillar5"
		[ global.intersection_list[5],  0.33 ],  # "DecisionPillar6"
		[ global.intersection_list[14], 0.33 ],  # "DecisionPillar15"
		[ global.intersection_list[3],  0.33 ]   # "DecisionPillar4"
	],
	global.intersection_list[5]: [  # "DecisionPillar6"
		[ global.landmark_list[2],       0.20 ],  # "Landmark3"
		[ global.intersection_list[9],  0.20 ],  # "DecisionPillar10"
		[ global.landmark_list[10],      0.20 ],  # "Landmark12
		[ global.landmark_list[11],      0.20 ],  # "Landmark13
		[ global.intersection_list[4],  0.20 ]   # "DecisionPillar5"
	],
	global.intersection_list[6]: [  # "DecisionPillar7"
		[ global.intersection_list[14], 0.33 ],  # "DecisionPillar15"
		[ global.intersection_list[7],  0.33 ],  # "DecisionPillar8"
		[ global.intersection_list[9],  0.33 ]   # "DecisionPillar10"
	],
	global.intersection_list[7]: [  # "DecisionPillar8"
		[ global.intersection_list[1],  0.25 ],  # "DecisionPillar2"
		[ global.intersection_list[6],  0.25 ],  # "DecisionPillar7"
		[ global.intersection_list[8],  0.25 ]  # "DecisionPillar9"
	],
	global.intersection_list[8]: [  # "DecisionPillar9"
		[ global.intersection_list[7],  0.33 ],  # "DecisionPillar8"
		[ global.intersection_list[15], 0.33 ],  # "DecisionPillar16"
		[ global.landmark_list[6],       0.33 ]   # "Landmark8"
	],
	global.intersection_list[9]: [  # "DecisionPillar10"
		[ global.landmark_list[11],      0.25 ],  # "Landmark13
		[ global.intersection_list[10], 0.25 ],  # "DecisionPillar11"
		[ global.intersection_list[6],  0.25 ],  # "DecisionPillar7"
		[ global.intersection_list[5],  0.25 ]   # "DecisionPillar6"
	],
	global.intersection_list[10]: [ # "DecisionPillar11"
		[ global.intersection_list[9],  0.33 ],  # "DecisionPillar10"
		[ global.landmark_list[4],       0.33 ],  # "Landmark6"
		[ global.landmark_list[3],       0.33 ]   # "Landmark4"
	],
	global.intersection_list[11]: [ # "DecisionPillar12"
		[ global.intersection_list[15], 0.25 ],  # "DecisionPillar16"
		[ global.intersection_list[16], 0.25 ],  # "DecisionPillar17"
		[ global.intersection_list[13], 0.25 ],  # "DecisionPillar14"
		[ global.landmark_list[0],       0.25 ]   # "Landmark"
	],
	global.intersection_list[12]: [ # "DecisionPillar13"
		[ global.landmark_list[7],       0.33 ],  # "Landmark9"
		[ global.landmark_list[8],       0.33 ],  # "Landmark10"
		[ global.intersection_list[16],  0.33 ]   # "DecisionPillar17"
	],
	global.intersection_list[13]: [ # "DecisionPillar14"
		[ global.intersection_list[16], 0.33 ],  # "DecisionPillar17"
		[ global.intersection_list[11], 0.33 ],  # "DecisionPillar12"
		[ global.landmark_list[0],       0.33 ]   # "Landmark"
	],
	global.intersection_list[14]: [ # "DecisionPillar15"
		[ global.intersection_list[1],  0.25 ],  # "DecisionPillar2"
		[ global.intersection_list[6],  0.25 ],  # "DecisionPillar7"
		[ global.intersection_list[4],  0.25 ],  # "DecisionPillar5"
		[ global.intersection_list[16], 0.25 ]   # "DecisionPillar17"
	],
	global.intersection_list[15]: [ # "DecisionPillar16"
		[ global.intersection_list[8],  0.25 ],  # "DecisionPillar9"
		[ global.intersection_list[11], 0.25 ],  # "DecisionPillar12"
		[ global.intersection_list[0],  0.25 ],  # "DecisionPillar"
		[ global.landmark_list[9],       0.25 ]   # "Landmark11
	],
	global.intersection_list[16]: [ # "DecisionPillar17"
		[ global.intersection_list[12], 0.25 ],  # "DecisionPillar13"
		[ global.intersection_list[13], 0.25 ],  # "DecisionPillar14"
		[ global.intersection_list[14], 0.25 ],  # "DecisionPillar15"
		[ global.intersection_list[11], 0.25 ]   # "DecisionPillar12"
	],

	# Landmarks
	global.landmark_list[0]: [ # "Landmark"
		[ global.intersection_list[11], 0.50 ],  # "DecisionPillar12"
		[ global.intersection_list[13], 0.50 ]   # "DecisionPillar14"
	],
	global.landmark_list[1]: [ # "Landmark2"
		[ global.intersection_list[3],  1.00 ]   # "DecisionPillar4"
	],
	global.landmark_list[2]: [ # "Landmark3"
		[ global.intersection_list[5],  1.00 ]   # "DecisionPillar6"
	],
	global.landmark_list[3]: [ # "Landmark4"
		[ global.intersection_list[10], 1.00 ]   # "DecisionPillar11"
	],
	global.landmark_list[4]: [ # "Landmark6"
		[ global.intersection_list[10], 1.00 ]   # "DecisionPillar11"
	],
	global.landmark_list[5]: [ # "Landmark7"
		[ global.intersection_list[2],  1.00 ]   # "DecisionPillar3"
	],
	global.landmark_list[6]: [ # "Landmark8"
		[ global.intersection_list[8],  0.50 ]  # "DecisionPillar9"
	],
	global.landmark_list[7]: [ # "Landmark9"
		[ global.intersection_list[12], 1.00 ]   # "DecisionPillar13"
	],
	global.landmark_list[8]: [ # "Landmark10"
		[ global.intersection_list[12], 1.00 ]   # "DecisionPillar13"
	],
	global.landmark_list[9]: [ # "Landmark11
		[ global.intersection_list[0],  0.50 ],  # "DecisionPillar"
		[ global.intersection_list[15], 0.50 ]   # "DecisionPillar16"
	],
	global.landmark_list[10]: [ # "Landmark12
		[ global.intersection_list[5],  1.00 ]   # "DecisionPillar6"
	],
	global.landmark_list[11]: [ # "Landmark13
		[ global.intersection_list[5],  0.50 ],  # "DecisionPillar6"
		[ global.intersection_list[9],  0.50 ]   # "DecisionPillar10"
	]
}
	for extra in ["skeleton", "Orc", "Golem", "Hobgoblin", "goblin", "slime", "devil"]:
		if has_node("../" + extra):
			get_node("../" + extra).queue_free()
	if global.map >= 2:
		nodeDictionary = build_cave()
	var base = {}
	var positions = {}
	for n in nodeDictionary:
		by_name[String(n.name)] = n
		positions[String(n.name)] = n.global_position
		base[String(n.name)] = {}
		for e in nodeDictionary[n]:
			base[String(n.name)][String(e[0].name)] = e[1]
	brain.set_graph(base, positions)
	hud.checkpoints = positions
	hud.links = brain.links
	hud.fill()
	build_corridors()
	var tiles = get_node_or_null("../TileMap")
	if tiles:
		var spots = tiles.get_used_cells_by_id(0, 13).map(func(c): return tiles.to_global(tiles.map_to_local(c)))
		if global.map == 3:
			seed(hash("daily items " + global.daily_key()))
		field.scatter(spots)
		if global.mode != "bob":
			zones.player = player
			zones.bob = enemy
			zones.algo = self
			zones.top_level = true
			zones.z_index = 5
			zones.y_sort_enabled = true
			zones.setup(spots, brain.pos.values())
			get_parent().add_child.call_deferred(zones)
			field.zones = zones
	for kind in global.loadout:
		field.held[kind] += global.loadout[kind]
	global.loadout = {}
	if has_node("../desert house/CollisionShape2D"):
		field.exit = get_node("../desert house/CollisionShape2D").global_position
		minimap.exit = field.exit
	hud.exit_needs = min(5, global.intersection_list.size())
	for p in global.intersection_list:
		p.lit_up.connect(on_pillar_lit)
	if global.mode == "bob":
		start_hunt()
	else:
		story.setup(global.landmark_list.map(func(n): return n.global_position), field.exit, tiles)
		if tiles:
			story.furnish(tiles, brain.pos.values() + zones.shrines.map(func(s): return s.at) + ([field.exit] if field.exit != null else []))
		get_parent().add_child.call_deferred(story)
		tutor.tip("start")
	if FileAccess.file_exists(memory_path):
		var saved = JSON.parse_string(FileAccess.get_file_as_string(memory_path))
		if saved is Dictionary:
			brain.posterior = saved
	if global.map == 1:
		export_full_graph()
	for i in range(global.landmark_list.size()):
		var cb = Callable(self, "onNodeVisited")
		global.landmark_list[i].connect("landmarkNumber", cb)
	for i in range(global.intersection_list.size()): 
		var cb = Callable(self, "onNodeVisited")
		global.intersection_list[i].connect("whichIntersection", cb)
	

func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.keycode in [KEY_1, KEY_2, KEY_3, KEY_4]:
		global.map = {KEY_1: 1, KEY_2: 2, KEY_3: 3, KEY_4: 1}[event.keycode]
		global.mode = "bob" if event.keycode == KEY_4 else "run"
		get_tree().reload_current_scene()

# swaps the maze for a random cave
func build_cave() -> Dictionary:
	var tiles := get_node("../TileMap") as TileMap
	memory_path = ""
	var logger = get_node_or_null("../DataLogger")
	if logger and prediction.is_connected(logger.featureCompilation):
		prediction.disconnect(logger.featureCompilation)
	var count = [{}, {}]
	var box = Rect2i(tiles.get_used_cells_by_id(0, 13)[0], Vector2i.ONE)
	for layer in 2:
		for c in tiles.get_used_cells(layer):
			var key = [tiles.get_cell_source_id(layer, c), tiles.get_cell_atlas_coords(layer, c)]
			if layer == 0 and key[0] == 13:
				box = box.expand(c)
			else:
				count[layer][key] = count[layer].get(key, 0) + 1
	var grass = []
	var grass_odds = PackedFloat32Array()
	for key in count[0]:
		if count[0][key] > 500 and tiles.tile_set.get_source(key[0]).get_tile_data(key[1], 0).get_collision_polygons_count(0) > 0:
			grass.append(key)
			grass_odds.append(count[0][key])
	var growth = []
	var growth_odds = PackedFloat32Array()
	var litter = []
	for key in count[1]:
		if count[1][key] > 90:
			growth.append(key)
			growth_odds.append(count[1][key])
			if tiles.tile_set.get_source(key[0]).get_tile_data(key[1], 0).get_collision_polygons_count(0) == 0:
				litter.append(key)
	var density = float(tiles.get_used_cells(1).size()) / max(1, tiles.get_used_cells(0).size() - tiles.get_used_cells_by_id(0, 13).size())
	var w = min(box.size.x, 120)
	var h = min(box.size.y, 80)
	var rng = RandomNumberGenerator.new()
	if global.map == 3:
		rng.seed = hash("daily cave " + global.daily_key())
	var floor = Cave.generate(w, h, rng)
	var nodes = global.landmark_list + global.intersection_list
	var made = Cave.checkpoints(floor, nodes.size(), rng)
	var thin = Cave.corridors(floor, made, 9, rng)
	floor = thin.floor
	made.links = thin.links
	tiles.clear()
	var path_cells = []
	for y in range(-20, h + 20):
		for x in range(-20, w + 20):
			var c = box.position + Vector2i(x, y)
			if floor.has(Vector2i(x, y)):
				path_cells.append(c)
				if not litter.is_empty() and rng.randf() < 0.015:
					var loose = litter[rng.randi() % litter.size()]
					tiles.set_cell(1, c, loose[0], loose[1])
				continue
			var tile = grass[rng.rand_weighted(grass_odds)]
			tiles.set_cell(0, c, tile[0], tile[1])
			if rng.randf() < density:
				tile = growth[rng.rand_weighted(growth_odds)]
				tiles.set_cell(1, c, tile[0], tile[1])
	tiles.set_cells_terrain_connect(0, path_cells, 0, 0)
	var order = range(nodes.size())
	order.sort_custom(func(a, b): return made.links[a].size() < made.links[b].size())
	var node_of = {}
	for i in order.size():
		node_of[order[i]] = nodes[i]
		nodes[i].global_position = tiles.to_global(tiles.map_to_local(box.position + made.sites[order[i]]))
	var table = {}
	for i in node_of:
		table[node_of[i]] = made.links[i].keys().map(func(j): return [node_of[j], 1.0 / made.links[i].size()])
	player.global_position = nodes[0].global_position
	enemy.global_position = nodes[0].global_position
	var goal = nodes[0]
	for n in nodes:
		if n.global_position.distance_to(player.global_position) > enemy.global_position.distance_to(player.global_position):
			enemy.global_position = n.global_position
		if n in global.landmark_list and n.global_position.distance_to(player.global_position) > goal.global_position.distance_to(player.global_position):
			goal = n
	var door = get_node("../desert house/CollisionShape2D")
	get_node("../desert house").global_position += goal.global_position - door.global_position
	print("INFO: cave of ", floor.size(), " floor tiles, ", w, "x", h, ", ", grass.size(), " grass tiles, ", growth.size(), " kinds of growth, exit at ", goal.name)
	return table

const MAX_DETOUR = 3.0

# finds the real walking path between checkpoints
func build_corridors() -> void:
	var tiles := get_node_or_null("../TileMap") as TileMap
	if tiles == null:
		return
	var cells = tiles.get_used_cells_by_id(0, 13)
	if cells.is_empty():
		return
	var box = Rect2i(cells[0], Vector2i.ONE)
	for c in cells:
		box = box.expand(c)
	var grid = AStarGrid2D.new()
	grid.region = Rect2i(box.position, box.size + Vector2i.ONE)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region, true)
	for c in cells:
		grid.set_point_solid(c, false)
	var cell_of = {}
	for n in brain.pos:
		var want = tiles.local_to_map(tiles.to_local(brain.pos[n]))
		cell_of[n] = cells[0]
		for c in cells:
			if (c - want).length_squared() < (cell_of[n] - want).length_squared():
				cell_of[n] = c
	var traced = 0
	var edges = 0
	for a in brain.links:
		for b in brain.links[a]:
			if a < b:
				edges += 1
				var points = [brain.pos[a]]
				var walked = 0.0
				for c in grid.get_id_path(cell_of[a], cell_of[b]):
					points.append(tiles.to_global(tiles.map_to_local(c)))
					walked += points[-2].distance_to(points[-1])
				points.append(brain.pos[b])
				if points.size() > 2 and (global.map >= 2 or walked <= MAX_DETOUR * brain.pos[a].distance_to(brain.pos[b])):
					brain.set_corridor(a, b, points)
					traced += 1
	print("INFO: corridors traced for ", traced, " of ", edges, " edges from ", cells.size(), " path tiles")

# bob guesses the checkpoint you ran towards
func on_lost_player(seen_at: Vector2, heading: Vector2) -> void:
	sighting = seen_at
	sight_heading = heading
	sight_at = Time.get_ticks_msec() / 1000.0
	if lastNodeVisited == null:
		return
	var from = String(lastNodeVisited.name)
	var best = from
	for n in brain.links[from]:
		if heading.dot(seen_at.direction_to(brain.pos[n])) > heading.dot(seen_at.direction_to(brain.pos[best])):
			best = n
	enemy.path.append(brain.pos[best])
	field.say(lost_line % hud.bearing(heading).split(" ")[1], 3.0)
	tutor.tip("lost")

# reward for lighting a pillar
func on_pillar_lit(_pillar) -> void:
	player.health = min(player.health + PILLAR_HEAL, global.player_health_inc)
	player.sprint = 100
	global.global_light += TORCH_GROWTH
	var lit = global.intersection_list.filter(func(p): return p.lit).size()
	field.say(lit_line % [lit, hud.exit_needs] if lit <= hud.exit_needs else extra_lit_line, 3.0)
	tutor.tip("lit")

# sends bob a fake checkpoint
func decoy() -> bool:
	var picks = by_name.values().filter(func(n):
		var gap = n.global_position.distance_to(player.global_position)
		return gap > 300.0 and gap < 900.0)
	if picks.is_empty():
		return false
	fake = true
	onNodeVisited(picks.pick_random())
	fake = false
	return true

# noise gives away your nearest checkpoint
func overheard() -> void:
	var node = by_name[brain.nearest(player.global_position)]
	if node == lastNodeVisited:
		last_news = Time.get_ticks_msec() / 1000.0
		if not halt:
			plan()
		return
	fake = true
	onNodeVisited(node)
	fake = false

# hurting bob puts out your closest pillar
func on_bob_hurt() -> void:
	var lit = global.intersection_list.filter(func(p): return p.lit)
	if lit.is_empty():
		return
	lit.sort_custom(func(a, b): return a.global_position.distance_to(player.global_position) < b.global_position.distance_to(player.global_position))
	lit[0].snuff()
	field.note = put_out_note
	field.note_until = Time.get_ticks_msec() / 1000.0 + 2.0

# play as bob
func start_hunt() -> void:
	if ghost.ghost.is_empty():
		ghost.ghost = invent_run(player.global_position)
	memory_path = ""
	var logger = get_node_or_null("../DataLogger")
	if logger and prediction.is_connected(logger.featureCompilation):
		prediction.disconnect(logger.featureCompilation)
	for kind in field.held:
		if field.held[kind] > 0:
			global.loadout[kind] = field.held[kind]
		field.held[kind] = 0
	field.pickups.clear()
	ghost.hunting = true
	player.global_position = enemy.global_position
	enemy.set_physics_process(false)
	var body: AnimatedSprite2D = enemy.get_node("AnimatedSprite2D")
	enemy.remove_child(body)
	body.name = "BobBody"
	body.modulate = Color.WHITE
	body.offset = Vector2.ZERO
	player.get_node("AnimatedSprite2D").visible = false
	player.add_child(body)
	player.modulate = Color(1, 0.85, 0.85)
	enemy.queue_free()
	field.bob = ghost.prey
	hud.bob = ghost.prey
	hud.hunting = true
	field.say(hunt_line, 8.0)
	tutor.enabled = true
	tutor.tip("hunt")

const PREY_SPEED = 80.0

# makes up a runner if there is no saved run
func invent_run(start: Vector2) -> Array:
	var names = brain.pos.keys()
	var stops = [brain.nearest(start), names.pick_random(), names.pick_random(), brain.nearest(field.exit if field.exit != null else start)]
	var points = [start]
	for i in stops.size() - 1:
		points += brain.waypoints(brain.find_path(stops[i], stops[i + 1]))
	if field.exit != null:
		points.append(field.exit)
	var run = []
	var at: Vector2 = start
	for p in points:
		while at.distance_to(p) > 0.5:
			at = at.move_toward(p, PREY_SPEED * ghost.STEP)
			run.append([at.x, at.y])
	return run

# runs every time a checkpoint reports you
func onNodeVisited(node):
	var redundant = false
	if not fake:
		minimap.reveal(String(node.name))
	heard = (heard + [String(node.name)]).slice(-3)
	if lastNodeVisited != null and brain.prior[String(lastNodeVisited.name)].has(String(node.name)):
		var options = brain.prior[String(lastNodeVisited.name)]
		var surprised = brain.mean(String(lastNodeVisited.name), String(node.name), came_from) < SURPRISE / options.size()
		trust = lerp(trust, 0.0 if surprised else 1.0, 0.3)
		for to in brain.prior[String(lastNodeVisited.name)]:
			brain.observe(String(lastNodeVisited.name), to, 1.0 if to == String(node.name) else 0.0, came_from)
		if memory_path != "" and not fake:
			FileAccess.open(memory_path, FileAccess.WRITE).store_string(JSON.stringify(brain.posterior))

	var prev_feats = _features_for_origin(lastNodeVisited)
	emit_signal("prediction", lastNodeVisited, node, prev_feats, halt)
	var now = Time.get_ticks_msec() / 1000.0
	if lastNodeVisited != null and now > last_news:
		var hop = node.global_position - lastNodeVisited.global_position
		est_speed = clamp(lerp(est_speed, hop.length() / (now - last_news), 0.5), 40.0, 160.0)
		est_velocity = hop.normalized() * est_speed
	last_news = now
	if lastNodeVisited != null:
		came_from = String(lastNodeVisited.name)
	lastNodeVisited = node
	if not halt:
		totalPredictions += 1
		penaltyExploitReversal()
		plan()
		emit_signal("accuracy", lastNodeVisited, nextNodePredicted)

# predict and pick a route to send bob
func plan():
	if not is_instance_valid(enemy) or resting > 0.0 or enemy.search_on():
		return
	if trust < HEDGE_BELOW and enemy.stance == "stalk":
		field.note = lost_trail_note
		field.note_until = Time.get_ticks_msec() / 1000.0 + 3.0
		player.sprint = 100
	enemy.set_stance("lurk" if trust < HEDGE_BELOW else "stalk")
	tempNodeList.clear()
	var from = String(lastNodeVisited.name)
	nextNodePredicted = decidePath(lastNodeVisited)
	var chain = brain.likely_chain(String(nextNodePredicted.name), from, DEPTH)
	enemy.patrol_speed = lerp(enemy.PATROL_SPEED, enemy.SPRINT_SPEED, clamp(brain.mean(from, chain[0], came_from), 0.0, 1.0))
	var lead = []
	var start = brain.nearest(enemy.global_position)
	for i in enemy.path.size():
		var checkpoint = brain.pos.find_key(enemy.path[i])
		if checkpoint != null:
			lead = enemy.path.slice(0, i)
			start = checkpoint
			break
	var route
	if trust < HEDGE_BELOW:
		enemy.patrol_speed = enemy.PATROL_SPEED
		route = brain.find_path(start, brain.hedge_target(from, came_from))
	else:
		route = brain.intercept(start, chain, believed, enemy.patrol_speed, est_speed)
	enemy.path = lead + brain.waypoints(route)
	overlay.guess = chain.map(func(n): return brain.pos[n])
	minimap.guess = overlay.guess
	overdue_at = Time.get_ticks_msec() / 1000.0 + OVERDUE * brain.pos[from].distance_to(brain.pos[chain[0]]) / est_speed
	print(from, "->", chain, " Bob via ", route, " (hedging)" if trust < HEDGE_BELOW else "")
	

# scores each neighbour and takes the highest
func decidePath(node):
	var index = 0
	var predictedNode = null
	if nodeDictionary.has(node):
		var nodeList = nodeDictionary.get(node)
		for i in range(len(nodeList)):
			print(nodeList[i][0].name)
			tempNodeList.append([nodeList[i][0], 0, 0, 0, 0])

		nodeList = escapeWeightage(normalizeProbabilities(
			amountOfTimesVisistedWeightage(
			playerDistancerWeightage(
			playerVectorWeightage(
			posteriorWeightage(nodeList, node))))), node)
		
		var best = 0
		for i in range(1, nodeList.size()):
			if nodeList[i][1] > nodeList[best][1]:
				best = i
		return nodeList[best][0]
	return "Incorrect Node Given"
	
# boost for the way you ran (fades over 30 sec)
func escapeWeightage(nodeList: Array, origin: Node) -> Array:
	var age = Time.get_ticks_msec() / 1000.0 - sight_at
	if sight_at < 0.0 or age > ESCAPE_MEMORY or sight_heading == Vector2.ZERO:
		return nodeList
	var best = 0
	for i in nodeList.size():
		if origin.global_position.direction_to(nodeList[i][0].global_position).dot(sight_heading) > origin.global_position.direction_to(nodeList[best][0].global_position).dot(sight_heading):
			best = i
	nodeList[best][1] += 0.4 * (1.0 - age / ESCAPE_MEMORY)
	return normalizeProbabilities(nodeList)

# thompson sampling: one draw per option
func posteriorWeightage(nodeList: Array, origin: Node) -> Array:
	for i in range(len(nodeList)):
		nodeList[i][1] = brain.sample(String(origin.name), String(nodeList[i][0].name), came_from)
		tempNodeList[i][1] = nodeList[i][1]
	return normalizeProbabilities(nodeList)


func amountOfTimesVisistedWeightage(nodeList: Array):
	for i in range(len(nodeList)):
		if nodeList[i][0] in global.landmark_list:
			var index = global.landmark_list.find(nodeList[i][0])
			var visits = global.landmark_visited_count[index]
			if visits == null:
				visits = 0
			nodeList[i][1] -= visits * penalty
		elif nodeList[i][0] in global.intersection_list:
			var index = global.intersection_list.find(nodeList[i][0])
			var visits = global.interesection_visited_count[index]
			if visits == null:
				visits = 0
			nodeList[i][1] -= visits * penalty
		tempNodeList[i][4] = nodeList[i][1]
	return normalizeProbabilities(nodeList)


# boost for the closest checkpoint
func playerDistancerWeightage(nodeList: Array, data = false) -> Array:
	var index = 0
	for i in range(nodeList.size()):
		tempNodeList[i][3] = 1.0 / (1.0 + nodeList[i][0].global_position.distance_to(believed))
		if tempNodeList[i][3] > tempNodeList[index][3]:
			index = i
	nodeList[index][1] += 0.25
	return normalizeProbabilities(nodeList)


const LOOKAHEAD = 1.0
const AIM_NOISE = 12.0
const NOISE_GROWTH = 25.0
const MAX_DRIFT = 4.0
const OVERDUE = 1.5

# last known spot + speed * time with noise
func predictedPlayerPos() -> Vector2:
	var seen = sight_at > last_news
	var stale = Time.get_ticks_msec() / 1000.0 - (sight_at if seen else last_news)
	var sigma = AIM_NOISE + NOISE_GROWTH * stale
	var drift = (sight_heading * est_speed if seen else est_velocity) * (min(stale, MAX_DRIFT) + LOOKAHEAD)
	return (sighting if seen else lastNodeVisited.global_position) + drift + Vector2(randfn(0.0, sigma), randfn(0.0, sigma))

# boost for the checkpoint in your direction
func playerVectorWeightage(nodeList: Array) -> Array:
	var bob = enemy.global_position
	believed = predictedPlayerPos()
	var to_player = (believed - bob).normalized()
	var index = 0
	for i in range(nodeList.size()):
		tempNodeList[i][2] = (nodeList[i][0].global_position - bob).normalized().dot(to_player)
		if tempNodeList[i][2] > tempNodeList[index][2]:
			index = i
	nodeList[index][1] += 0.50
	return normalizeProbabilities(nodeList)


## If a Landmark, (dead end) is was just reached, 
#func recencyWeightageLandmark(node: Node, now_ms: int) -> void:
##	var now_ms = OS.get_ticks_msec()
#	for i in nodeDictionary.keys():
#		for j in nodeDictionary.get(i):
#			if j[0] in global.landmark_list:
#				var index = global.landmark_list.find(j[0])
#				if index >= 0:
#					var dt = (now_ms - last_visit_time[index]) / 1000.0
#					var decay = clamp(dt / 10.0, 0.1, 1.0)
#					j[1] *= decay
#		normalizeProbabilities(nodeDictionary.get(i))


#Takes the Nodes that are being pointed to to normalize them so that they add up to 1
func normalizeProbabilities(nodeList: Array) -> Array:
	var sum = 0
	for i in range(nodeList.size()):
		if nodeList[i][1] <= 0:
			nodeList[i][1] = 0.05
		sum += nodeList[i][1]
	
	for i in range(nodeList.size()):
		nodeList[i][1] = nodeList[i][1]/sum
	return nodeList

"""Function ideas: If player is coming from up, and worked their way down, it is less likely they will go up again.
	Second order Markov Chain, Monitoring Last Nodes
	Pattern Recognition -> Monitor which node PAIR interactions happen more frequently and boost them
	Machine learning -> Learn data over multiple play-throughs using current dimensions
	Check which nodes are referenced more and boost them, for example decision pillar 2 has a lot of nodes connecting to it, so boost that value more
	Figure out more ways to recognize patterns and player behaviour, making and training neural net, etc
	Make it able to guess 2 nodes/ 3 nodes in advance
	Use A* or Djistrika's for the enemy to simulate travel times"""
		
