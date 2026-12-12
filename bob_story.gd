extends Node2D
# Places story props, ruined houses, signs, and handles dialogue/shop state.

const NPCS = {"knight": "res://Scenes/knight.tscn", "gnome": "res://Scenes/gnome.tscn",
	"thief": "res://Scenes/theif.tscn", "centaur": "res://Scenes/centaur.tscn", "princess": "res://Scenes/pwincess.tscn"}
const TALK = "res://dialogue/wood/%s.dialogue"
const Card = preload("res://sign_card.gd")
const NEAR := 30.0
const HOUSES = ["res://Art/generated/shack_a.png", "res://Art/generated/shack_b.png"]
const SIGN = "res://Art/generated/sign_post.png"
const PAGES := 7
const HOUSE_COUNT := 3
const SIGN_COUNT := 6
@export_multiline var signs_say: Array[String] = []
@export var prices := {}
@export_group("Words")
@export var talk_prompt := ""
@export var sign_prompt := ""
@export var house_prompt := ""
@export var paper_prompt := ""
@export var outside_prompt := ""
@export var bought_line := ""
@export var snuffed_line := ""
@export var gate_line := ""

var algo: Node
var player: Node2D
var people := {}
var signs := []
var houses := []
var talking := false
var was_paused := false
var shack := preload("res://bob_shack.gd").new()
var said := ""
var chapter := 0
var tiles: TileMap

func setup(dead_ends: Array, exit, world: TileMap = null) -> void:
	tiles = world
	chapter = min(global.story, 4)
	var ends := dead_ends.duplicate()
	var brain = algo.brain
	var start: String = brain.nearest(player.global_position)
	var walk := {}
	for p in ends:
		walk[p] = brain.path_length(brain.find_path(start, brain.nearest(p)))
	ends.sort_custom(func(a, b): return walk[a] < walk[b])
	if exit != null:
		ends = ends.filter(func(p): return p.distance_to(exit) > 60.0)
	var spots := {}
	if not ends.is_empty():
		spots["knight"] = ends.pop_front()
	ends.shuffle()
	for who in ["gnome", "thief", "centaur"]:
		if not ends.is_empty():
			spots[who] = ends.pop_front()
	if exit != null:
		spots["princess"] = beside(exit, 90.0)
	for who in spots:
		var npc = load(NPCS[who]).instantiate()
		npc.collision_layer = 0
		npc.collision_mask = 0
		npc.position = (spots[who] if who == "princess" else beside(spots[who], 28.0)) + Vector2(0, -6)
		npc.z_index = 2
		add_child(npc)
		people[who] = npc

func beside(p: Vector2, gap: float) -> Vector2:
	if tiles == null:
		return p + Vector2(0, gap)
	var pillars: Array = (global.landmark_list + global.intersection_list).map(func(n): return n.global_position)
	var best := p + Vector2(0, gap)
	var best_d := INF
	var c0 := tiles.local_to_map(tiles.to_local(p))
	var r := int(gap / 16.0) + 4
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var c := c0 + Vector2i(dx, dy)
			if tiles.get_cell_source_id(0, c) != 13:
				continue
			var q := tiles.to_global(tiles.map_to_local(c))
			var d := q.distance_to(p)
			if d < gap:
				continue
			if tiles.get_surrounding_cells(c).any(func(n): return tiles.get_cell_source_id(0, n) != 13):
				d += 1000.0
			if d < best_d and pillars.all(func(o): return o.distance_to(q) >= 36.0):
				best = q
				best_d = d
	return best

# Populate the maze with ruined houses and readable signs
func furnish(tiles: TileMap, avoid: Array) -> void:
	var path := {}
	for c in tiles.get_used_cells_by_id(0, 13):
		path[c] = true
	var at := func(c: Vector2i) -> Vector2: return tiles.to_global(tiles.map_to_local(c))
	var taken: Array = avoid.duplicate() + people.values().map(func(n): return n.position)
	var free := func(p: Vector2, gap: float) -> bool: return taken.all(func(q): return q.distance_to(p) > gap)
	var cells := path.keys()
	cells.shuffle()
	var unread := range(PAGES).filter(func(i): return not global.pages_read.has(str(i)))
	unread.shuffle()
	var pages: Array = unread + range(PAGES).filter(func(i): return not (i in unread))
	for c in cells:
		if houses.size() >= HOUSE_COUNT:
			break
		var p: Vector2 = at.call(c)
		if not free.call(p, 160.0) or range(-2, 3).any(func(dx): return range(-4, 0).any(func(dy): return path.has(c + Vector2i(dx, dy)))):
			continue
		var house := Sprite2D.new()
		house.texture = load(HOUSES[houses.size() % HOUSES.size()])
		house.offset.y = -house.texture.get_height() / 2.0
		house.position = p + Vector2(0, -4)
		house.z_index = 2
		add_child(house)
		taken.append(p)
		houses.append([p, pages[houses.size()]])
	if not houses.is_empty():
		shack.story = self
		add_child(shack)
	var order: Array = cells.filter(func(c): return not path.has(c + Vector2i.LEFT) or not path.has(c + Vector2i.RIGHT))
	order.sort_custom(func(a, b): return at.call(a).distance_to(player.global_position) < at.call(b).distance_to(player.global_position))
	var first: int = (global.story * 2) % signs_say.size()
	for i in SIGN_COUNT:
		for c in order.slice(order.size() * (i + 1) / (SIGN_COUNT + 1)):
			var p: Vector2 = at.call(c)
			if not free.call(p, 70.0):
				continue
			var post := Sprite2D.new()
			post.texture = load(SIGN)
			post.scale = Vector2.ONE * 0.75
			post.offset.y = -12
			post.position = p + Vector2(-6 if not path.has(c + Vector2i.LEFT) else 6, 3)
			post.z_index = 2
			add_child(post)
			taken.append(p)
			signs.append([p, signs_say[(first + i) % signs_say.size()]])
			break

func _process(_delta: float) -> void:
	if talking or not is_instance_valid(player):
		return
	var here := player.global_position
	for who in people:
		if people[who].global_position.distance_to(here) < NEAR:
			algo.tutor.tip("npc")
			_hint(talk_prompt)
			if Input.is_action_just_pressed("interact"):
				talk(who)
			return
	for s in signs:
		if s[0].distance_to(here) < NEAR:
			algo.tutor.tip("sign")
			_hint(sign_prompt)
			if Input.is_action_just_pressed("interact"):
				Card.open(self, s[1])
			return
	for h in houses:
		if h[0].distance_to(here) < NEAR:
			algo.tutor.tip("house")
			_hint(house_prompt)
			if Input.is_action_just_pressed("interact"):
				shack.enter(h[1], h[0])
			return

func _hint(text: String) -> void:
	global.hint = text
	global.hint_until = Time.get_ticks_msec() / 1000.0 + 0.2

func read_house(page: int) -> void:
	global.pages_read[str(page)] = true
	global.save_progress()
	talk("houses", "page_%d" % page)

# Open a Dialogue Manager balloon for the given dialogue file and title
func talk(file: String, title := "start", states := []) -> void:
	if global.testing:
		return
	var res = load(TALK % file)
	if res == null:
		return
	talking = true
	was_paused = get_tree().paused
	get_tree().paused = true
	DialogueManager.process_mode = Node.PROCESS_MODE_ALWAYS
	DialogueManager.show_dialogue_balloon_scene("res://ui/balloon.tscn", res, title, [self] + states)
	DialogueManager.dialogue_ended.connect(_ended, CONNECT_ONE_SHOT)

func _ended(_res) -> void:
	talking = false
	get_tree().paused = was_paused

func _input(event: InputEvent) -> void:
	if talking and event is InputEventScreenTouch:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = event.pressed
		click.position = event.position
		click.global_position = event.position
		Input.parse_input_event(click)


func coins() -> int:
	return global.player_coins

func buy(kind: String) -> void:
	if global.player_coins < prices[kind]:
		said = "not enough"
		return
	global.player_coins -= prices[kind]
	global.save_progress()
	algo.field.held[kind] += algo.field.QUIVER if kind == "ARROWS" else 1
	said = "bought " + kind
	algo.field.say(bought_line % kind)

func snuff_all() -> void:
	for p in global.intersection_list:
		if p.lit:
			p.snuff()
	algo.trust = 0.0
	algo.lastNodeVisited = null
	if is_instance_valid(algo.enemy):
		algo.enemy.give_up()
		algo.enemy.path = []
	said = "snuffed"
	algo.field.say(snuffed_line, 4.0)

func pay(n: int) -> bool:
	if global.player_coins < n:
		return false
	global.player_coins -= n
	global.save_progress()
	return true

func point_the_way() -> void:
	if algo.field.exit == null or not pay(2):
		said = "no"
		return
	said = "pointed"
	algo.field.say(gate_line % algo.hud.bearing(algo.field.exit - player.global_position), 6.0)

func lit() -> int:
	return global.intersection_list.filter(func(p): return p.lit).size()

func shrines_standing() -> int:
	return algo.zones.shrines.filter(func(s): return not s.broken).size()
