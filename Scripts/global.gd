extends Node  # Inherits from the Node class in Godot

# Global variables
var player_current_attack = false  # Indicates if the player is currently attacking
var slime_death = false  # Indicates if a slime has died
var transport = 0  # Variable to keep track of transport state
var global_light_grass = 1  # Represents the global light grass level
var global_light = 1
var global_player_pos = 0  # Stores the global position of the player
var npc1 = 0  # Represents the state or status of the first NPC
var grass_position = null  # Stores the position of the grass (could be a Vector2)
var player_deaths = 0  # Tracks the number of times the player has died
var player_coins = 0  # Tracks the number of coins the player has collected
var player_damage = 15  # The damage value the player can inflict
var player_health_inc = 100  # The amount of health increase for the player
var end_anim = false  # Indicates if the end animation has played
var win_game = false
var light_started = false
var landmark_list = []
var intersection_list = []
var landmark_visited_count = []
var interesection_visited_count = []
var snail_distance = 100000
var lastNodeVisited: Node = null
var nextNodePredicted: Node = null
var actualNodeVisited: Node = null
var correctPredictions = 0
var totalPredictions = 0
var hint = ""
var hint_until = 0.0
var caught = {}
var map = 1

const SAVE = "user://bob_save.json"
var testing = false
var loadout = {}
var campfire_visits = 0
var last_run = ""
var mode = "run"
var ending = ""
var run_started = 0.0
var daily_best = {}
var test_ghost = []
var tips_seen = {}
var story = 0
const ENDINGS = {"escaped": "You got out.  Behind you the wood went on listening, and Bob went on looking.",
	"slain": "Bob is gone.  His sister took your torch and carried it back into the wood, to find what was left of him.",
	"led": "You waited, and gave him your light.  Bob walked out of the wood beside you, and his sister was there.",
	"caught": "You caught the torchbearer.  Now you know how Bob feels."}

# Returns YYYY-MM-DD key used to seed the daily cave run
func daily_key() -> String:
	return Time.get_date_string_from_system()

func _ready() -> void:
	if FileAccess.file_exists(SAVE):
		var saved = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if saved is Dictionary:
			player_coins = int(saved.get("coins", 0))
			campfire_visits = int(saved.get("visits", 0))
			daily_best = saved.get("daily", {})
			tips_seen = saved.get("tips", {})
			story = int(saved.get("story", 0))

func save_progress() -> void:
	if not testing:
		FileAccess.open(SAVE, FileAccess.WRITE).store_string(JSON.stringify({"coins": player_coins, "visits": campfire_visits, "daily": daily_best, "tips": tips_seen, "story": story}))

func bank(lit: int, won: bool) -> void:
	var earned := lit + (5 if won else 0)
	story += 1
	player_coins += earned
	var line: String = ENDINGS.get(ending, "You got out.") if won else "He caught you."
	if won and map == 3:
		var secs := int(Time.get_ticks_msec() / 1000.0 - run_started)
		if secs < int(daily_best.get(daily_key(), 1 << 30)):
			daily_best[daily_key()] = secs
		line += "  Daily cave in %d s." % secs
	last_run = line + "  %d pillars lit,  %d coins earned." % [lit, earned]
	save_progress()
