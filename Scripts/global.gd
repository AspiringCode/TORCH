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
