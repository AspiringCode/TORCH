extends Node2D
# Records and replays ghost runs for daily cave and Play-as-Bob mode.

const STEP := 0.2
const CATCH := 20.0
var player: Node2D
var path := []
var ghost := []
var clock := 0.0
var since := 0.0
var prey := Node2D.new()
var hunting := false
var ended := ""

static func file() -> String:
	return "user://ghost_%s.json" % ("maze" if global.map == 1 else "daily_" + global.daily_key())

func _ready() -> void:
	add_to_group("ghost")
	prey.top_level = true
	add_child(prey)

# Load the saved ghost path from disk if present
func load_run() -> void:
	if global.map == 1 or global.map == 3:
		if global.testing:
			ghost = global.test_ghost
		elif FileAccess.file_exists(file()):
			var saved = JSON.parse_string(FileAccess.get_file_as_string(file()))
			if saved is Array:
				ghost = saved

func duration() -> float:
	return ghost.size() * STEP

# Sample the recorded ghost position at elapsed time t
func at(t: float) -> Vector2:
	var i := clampi(int(t / STEP), 0, ghost.size() - 1)
	var j := mini(i + 1, ghost.size() - 1)
	return Vector2(ghost[i][0], ghost[i][1]).lerp(Vector2(ghost[j][0], ghost[j][1]), clampf(t / STEP - i, 0.0, 1.0))

func _process(delta: float) -> void:
	if not is_instance_valid(player) or ended != "":
		return
	clock += delta
	since += delta
	if since >= STEP and not hunting:
		since -= STEP
		path.append([player.global_position.x, player.global_position.y])
	if ghost.is_empty():
		return
	prey.global_position = at(clock)
	if hunting:
		if player.global_position.distance_to(prey.global_position) < CATCH:
			end_hunt("caught")
		elif clock > duration():
			end_hunt("lost")
	queue_redraw()

func _draw() -> void:
	if ghost.is_empty() or clock > duration():
		return
	var p := prey.global_position
	if hunting:
		draw_circle(p, 5.0, Color(1, 0.9, 0.6))
		draw_circle(p + Vector2(0, -7), 2.5, Color.ORANGE)
	else:
		draw_circle(p, 5.0, Color(0.8, 0.9, 1, 0.3))
		draw_arc(p, 8.0, 0.0, TAU, 16, Color(0.8, 0.9, 1, 0.3), 1.0)

# Persist the current run's sampled positions for future ghost playback
func save_run() -> void:
	if global.testing or global.mode != "run" or not (global.map == 1 or global.map == 3):
		return
	if ghost.is_empty() or path.size() < ghost.size():
		FileAccess.open(file(), FileAccess.WRITE).store_string(JSON.stringify(path))

# Finish Play-as-Bob mode and transition to the matching ending
func end_hunt(how: String) -> void:
	ended = how
	global.ending = how
	if global.testing:
		return
	if how == "caught":
		global.bank(0, true)
		get_tree().change_scene_to_file("res://win_game!!.tscn")
	else:
		global.last_run = "It got away.  Now you know Bob has to guess too."
		get_tree().change_scene_to_file("res://Scenes/game_over.tscn")
