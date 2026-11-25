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
var interact_at = -100000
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
var square_seen = 0
var freed = false
var pages_read = {}
const ENDINGS = {"escaped": "You made it out and the gate shut behind you.  Bob is still in there going round the same paths.  Mara is still waiting by the gate.",
	"slain": "Bob is dead and the paths are quiet.  Mara would not come out.  She stayed to bury her brother beside his friends.",
	"led": "You held out your torch and he took it like he had forgotten how.  A boy stood there holding the light.  Holt and Aldo climbed out from under the shrines  and Mara walked home to Wick with her brother.",
	"caught": "Got them.  You dragged them to the edge of the wood  same as always.  You never could put out a torch."}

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
			story = int(saved.get("story", 0)) if saved.has("square") else 0
			pages_read = saved.get("pages", {})
			square_seen = int(saved.get("square", 0))
			freed = bool(saved.get("freed", false))

func save_progress() -> void:
	if not testing:
		FileAccess.open(SAVE, FileAccess.WRITE).store_string(JSON.stringify({"coins": player_coins, "visits": campfire_visits, "daily": daily_best, "tips": tips_seen, "story": story, "pages": pages_read, "square": square_seen, "freed": freed}))

func bank(lit: int, won: bool) -> void:
	var earned := lit + (5 if won else 0)
	if won and mode == "run":
		story += 1
		freed = freed or ending == "led"
	player_coins += earned
	var line: String = ENDINGS.get(ending, "You got out.") if won else "He caught you.  He dragged you to the edge of the wood and left you there  torch still lit."
	if won and map == 3:
		var secs := int(Time.get_ticks_msec() / 1000.0 - run_started)
		if secs < int(daily_best.get(daily_key(), 1 << 30)):
			daily_best[daily_key()] = secs
		line += "  Daily cave in %d s." % secs
	last_run = line + "  %d pillars lit,  %d coins earned." % [lit, earned]
	save_progress()
