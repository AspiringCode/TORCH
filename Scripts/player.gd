extends CharacterBody2D
@export var joystick_left : VirtualJoystick
@export var joystick_right : VirtualJoystick
var move_vector := Vector2.ZERO
# Variables for tracking the attack range status and cooldown for various enemy types.
var enemy_inattack_range = false  # Indicates if any generic enemy is within attack range.
var enemy_attack_cooldown = true  # Indicates if the attack cooldown for generic enemies is active.
var slime_inattack_range = false  # Indicates if a slime enemy is within attack range.
var slime_attack_cooldown = true  # Indicates if the attack cooldown for slime enemies is active.
var skeleton_inattack_range = false  # Indicates if a skeleton enemy is within attack range.
var skeleton_attack_cooldown = true  # Indicates if the attack cooldown for skeleton enemies is active.
var orc_inattack_range = false  # Indicates if an orc enemy is within attack range.
var orc_attack_cooldown = true  # Indicates if the attack cooldown for orc enemies is active.
var golem_inattack_range = false  # Indicates if a golem enemy is within attack range.
var golem_attack_cooldown = true  # Indicates if the attack cooldown for golem enemies is active.
var goblin_inattack_range = false  # Indicates if a goblin enemy is within attack range.
var goblin_attack_cooldown = true  # Indicates if the attack cooldown for goblin enemies is active.
var hobgoblin_inattack_range = false  # Indicates if a hobgoblin enemy is within attack range.
var hobgoblin_attack_cooldown = true  # Indicates if the attack cooldown for hobgoblin enemies is active.
var devil_inattack_range = false  # Indicates if a devil enemy is within attack range.
var devil_attack_cooldown = true  # Indicates if the attack cooldown for devil enemies is active.
var dinosaur_inattack_range = false  # Indicates if a dinosaur enemy is within attack range.
var dinosaur_attack_cooldown = true  # Indicates if the attack cooldown for dinosaur enemies is active.
const TILE_SIZE  := Vector2(16, 16)
const HALF_TILE  := TILE_SIZE * 0.5  # Vector2(8,8)
const LAYER      := 0
const PATH_TILE_ID := 13  # your “forestPath” tile ID

# Player status variables.
var health = global.player_health_inc  # Player's current health, initialized from a global variable.
var player_alive = true  # Indicates if the player is alive.
var attack_ip = false  # Indicates if an attack is currently in progress.
var sprint = 100  # Player's sprint stamina, ranges from 0 to 100.
var sprspeed = 150  # Speed when the player is sprinting.
@export var speed : float = 90  # Normal movement speed of the player.
var current_dir = "none"  # Current direction of player movement.
var sprinting = true  # Indicates if the player is currently sprinting.
var movement = Vector2(0,0)  # Vector representing player movement.
var boost_until := 0.0
var slow := 1.0

# Node references, initialized when the scene is ready.
@export_node_path("TileMap") var path_tilemap_path : NodePath
@onready var path_tilemap: TileMap = get_parent().get_node("TileMap") as TileMap
@onready var sword = $sword  # Reference to the sword node.
@onready var actionable_finder: Area2D = $ActionableFinder  # Reference to the area node used for detecting interactable objects.
@onready var mobile_controls = $MobileControls

# Called when the node is added to the scene. Sets the player's animation to idle if the player is alive.
func _ready():
	mobile_controls.attack_button_pressed.connect(_on_attack_button_triggered)
	mobile_controls.sprint_button_pressed.connect(_on_sprint_button_triggered)
	mobile_controls.interact_button_pressed.connect(_on_interact_button_triggered)
	mobile_controls.sprint_button_released.connect(_on_sprint_button_released)
	mobile_controls.relocate_button_pressed.connect(relocate_to_nearest_path)
	if player_alive:
		$AnimatedSprite2D.play("front_idle")
		
func _on_attack_button_triggered():
	do_attack()

func _on_sprint_button_triggered():
	Input.action_press("sprint")

func _on_interact_button_triggered():
	Input.action_press("interact")

func _on_quit_button_triggered():
	Input.action_press("quit")

func _on_sprint_button_released():
	Input.action_release("sprint")


# Called every frame. Handles the player's state updates and interactions with the game world.
func _physics_process(delta):
	if global.global_light >= 1.5:
		global.global_light_grass = 5
	if player_alive:
		# Resets the player position upon death.
		if global.player_deaths > 0:
			position = global.grass_position
			global.player_deaths = 0
		# Quits the game if the quit action is pressed.
		if Input.is_action_just_pressed("quit"):
			get_tree().quit()
		# Update the sprint bar, handle movement, enemy attacks, player attacks, health, and other actions.
		_update_sprint_bar()
		player_movement(delta)
		enemy_attack()
		try_attack()
		update_health()
		increase_rad()
		_check_for_victory_light()
	# Handles the player's death when health drops to zero or below.
	if health <= 0 and player_alive:
		player_alive = false
		health = 0
		global.global_light = 1
		await on_death()
		global.grass_position = position
		global.player_deaths += 1
		get_tree().change_scene_to_file("res://Scenes/game_over.tscn")

func _check_for_victory_light():
	if global.win_game and not global.light_started:
		_start_light_expansion()

func _start_light_expansion():
	$PointLight2D.scale = Vector2.ZERO
	var tween = create_tween()
	tween.tween_property($PointLight2D, "scale", Vector2.ONE * 500, 5.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).connect("finished", Callable(self, "_on_victory_complete"))

func _on_victory_complete() -> void:
	if global.light_started:
		return
	global.light_started = true
	get_tree().change_scene_to_file("res://win_game!!.tscn")
	


# Handles the player's dashing mechanics, adjusting speed and sprint stamina.
func dash():
	if sprint > 0.5:
		speed = sprspeed  # Sets the speed to sprint speed.
		sprint -= 1.5  # Decreases sprint stamina.
		sprinting = true  # Sets sprinting status to true.
	else:
		speed = 90  # Resets speed to normal if not sprinting.
		if sprint < 100:
			sprint += 0.3  # Gradually regenerates sprint stamina.
		sprinting = false  # Sets sprinting status to false.

# Handles the player's movement and interactions.
func player_movement(delta):
	move_vector = Vector2.ZERO
	move_vector = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	position += move_vector * speed * (1.8 if Time.get_ticks_msec() / 1000.0 < boost_until else 1.0) * slow * delta
	# Rotation:
	#if joystick_right and joystick_right.is_pressed:
	#	rotation = joystick_right.output.angle()

	if Input.is_action_just_pressed("menu"):
		global.grass_position = position
	if Input.is_action_pressed("sprint"):
		dash()  # Calls dash function if the sprint action is pressed.
	else:
		speed = 90  # Resets speed to normal.
		if sprint < 100:
			sprint += 0.3  # Gradually regenerates sprint stamina.
		sprinting = false  # Sets sprinting status to false.

	# Handles interaction with actionable objects.
	if Input.is_action_just_pressed("interact"):
		var actionables = actionable_finder.get_overlapping_areas()
		if actionables.size() > 0:
			actionables[0].action()  # Performs the action of the first overlapping area.
			return
	movement = move_vector
	# Handles movement in the right direction.
	if movement.x > 0:
		current_dir = "right"
	elif movement.x < 0:  # Handles movement in the left direction.
		current_dir = "left"
	
	# Handles movement in the downward direction.
	if movement.y < 0:
		current_dir = "up"
	elif movement.y > 0:  # Handles movement in the upward direction.
		current_dir = "down"
	play_anim(movement)  # Plays the appropriate animation based on movement.
	move_and_slide()  # Moves the player and handles collisions.
			
# Plays the appropriate animation based on the player's movement direction and state.
func play_anim(movement: Vector2) -> void:
	var anim = $AnimatedSprite2D
	# Don’t interrupt attack animation
	if attack_ip:
		return
	# Are we moving far enough to count as “walk”?
	if movement.length() > 0.207:
		# Horizontal dominates
		if abs(movement.x) > abs(movement.y):
			if movement.x > 0:
				current_dir = "right"
			else:
				current_dir = "left"
			anim.flip_h = (current_dir == "left")
			anim.play("side_walk")
		else:
			if movement.y > 0:
				current_dir = "down"
			else:
				current_dir = "up"
			if current_dir == "down":
				anim.play("front_walk")
			else:
				anim.play("back_walk")
	else:
		# ZERO movement → idle in the last direction
		match current_dir:
			"right", "left":
				anim.flip_h = (current_dir == "left")
				anim.play("side_idle")
			"down":
				anim.play("front_idle")
			"up":
				anim.play("back_idle")
			_:
				# Fallback if current_dir ever got stuck:
				anim.play("front_idle")


# Placeholder function for player-related methods.
func player():
	pass

# Triggered when an enemy enters the player's hitbox, setting the corresponding attack range flag to true.
func _on_player_hitbox_body_entered(body):
	if body.has_method("enemy"):
		enemy_inattack_range = true
	if body.has_method("slime"):
		slime_inattack_range = true
	if body.has_method("skeleton"):
		skeleton_inattack_range = true
	if body.has_method("orc"):
		orc_inattack_range = true
	if body.has_method("golem"):
		golem_inattack_range = true
	if body.has_method("goblin"):
		goblin_inattack_range = true
	if body.has_method("hobgoblin"):
		hobgoblin_inattack_range = true
	if body.has_method("devil"):
		devil_inattack_range = true
	if body.has_method("dinosaur"):
		dinosaur_inattack_range = true

# Triggered when an enemy exits the player's hitbox, setting the corresponding attack range flag to false.
func _on_player_hitbox_body_exited(body):
	if body.has_method("enemy"):
		enemy_inattack_range = false
	if body.has_method("slime"):
		slime_inattack_range = false
	if body.has_method("skeleton"):
		skeleton_inattack_range = false
	if body.has_method("orc"):
		orc_inattack_range = false
	if body.has_method("golem"):
		golem_inattack_range = false
	if body.has_method("goblin"):
		goblin_inattack_range = false
	if body.has_method("hobgoblin"):
		hobgoblin_inattack_range = false
	if body.has_method("devil"):
		devil_inattack_range = false
	if body.has_method("dinosaur"):
		dinosaur_inattack_range = false

# Handles the player's health reduction when attacked by enemies within range.
func enemy_attack():
	if enemy_inattack_range and enemy_attack_cooldown:
		health -= 10
		speed += 4
		sprspeed += 12
		enemy_attack_cooldown = false
		$attack_cooldown.start()
	if slime_inattack_range and slime_attack_cooldown:
		health -= 10
		slime_attack_cooldown = false
		$attack_cooldown.start()
	if skeleton_inattack_range and skeleton_attack_cooldown:
		health -= 20
		skeleton_attack_cooldown = false
		$attack_cooldown.start()

	if orc_inattack_range and orc_attack_cooldown:
		health -= 25
		orc_attack_cooldown = false
		$attack_cooldown.start()

	if golem_inattack_range and golem_attack_cooldown:
		health -= 30
		golem_attack_cooldown = false
		$attack_cooldown.start()

	if goblin_inattack_range and goblin_attack_cooldown:
		health -= 12.5
		goblin_attack_cooldown = false
		$attack_cooldown.start()

	if hobgoblin_inattack_range and hobgoblin_attack_cooldown:
		health -= 25
		hobgoblin_attack_cooldown = false
		$attack_cooldown.start()

	if devil_inattack_range and devil_attack_cooldown:
		health -= 20
		devil_attack_cooldown = false
		$attack_cooldown.start()

	if dinosaur_inattack_range and dinosaur_attack_cooldown:
		health -= 45
		dinosaur_attack_cooldown = false
		$attack_cooldown.start()


# Resets all enemy attack cooldowns.
func _on_attack_cooldown_timeout():
	enemy_attack_cooldown = true
	slime_attack_cooldown = true
	skeleton_attack_cooldown = true
	orc_attack_cooldown = true
	golem_attack_cooldown = true
	goblin_attack_cooldown = true
	hobgoblin_attack_cooldown = true
	devil_attack_cooldown = true
	dinosaur_attack_cooldown = true

# Handles player attack animations and sword actions.
func try_attack():
	if Input.is_action_just_pressed("attack"):
		do_attack()

func do_attack():
	if not player_alive or attack_ip:
		return
	# 1) Figure out which way to attack:
	var dir = current_dir
	if joystick_right and joystick_right.is_pressed and joystick_right.output.length() > 0.1:
		var o = joystick_right.output
		if abs(o.x) > abs(o.y):
			if o.x > 0:
				dir = "right"
			else:
				dir = "left"
		else:
			if o.y > 0:
				dir = "down"
			else:
				dir = "up"

	# 2) Play the matching animation:
	var anim = $AnimatedSprite2D
	match dir:
		"right", "left":
			anim.flip_h = (dir == "left")
			anim.play("side_attack")
		"down":
			anim.play("front_attack")
		"up":
			anim.play("back_attack")
		_:
			anim.play("side_attack")  # fallback

	# 3) Mark “in‐progress” and start cooldown
	sword.play()
	global.player_current_attack = true
	attack_ip = true
	$deal_attack_timer.start()

	
# Stops the attack timer and resets attack in progress status.
func _on_deal_attack_timer_timeout():
	$deal_attack_timer.stop()
	global.player_current_attack = false
	attack_ip = false

# Updates the player's health bar.
func update_health():
	var healthBar = $player_health_bar
	healthBar.value = health
	if health >= 100:
		healthBar.visible = false
	else:
		healthBar.visible = true

# Handles health regeneration over time.
func _on_regen_timer_timeout():
	pass

# Plays the death animation and resets certain player attributes.
func on_death():
	global.player_damage = 15
	var change = preload("res://story_change.tscn").instantiate()
	add_child(change)
	await change.finished

# Increases the player's radius and other attributes when certain conditions are met.
func increase_rad():
	if global.slime_death:
		global.player_damage += 5
		global.player_health_inc += 10
		health += 10
		global.global_light += 0.05
		print(global.global_light, "Global Light Grass")
		global.player_coins += 1
		print(global.player_coins)
		global.slime_death = false
	
	if global.transport % 2 == 0:
		$PointLight2D.scale.x = global.global_light
		$PointLight2D.scale.y = global.global_light
	if global.win_game:
		$PointLight2D.scale.x += 10
		$PointLight2D.scale.y += 10


# Updates the player's sprint bar.
func _update_sprint_bar():
	var sprint_bar = $sprint_bar
	sprint_bar.value = sprint
	if sprint >= 100:
		sprint_bar.visible = false
	else:
		sprint_bar.visible = true

func relocate_to_nearest_path() -> void:
	if not path_tilemap:
		push_error("Relocate: no TileMap assigned!")
		return

	var origin = global_position
	var best_cell: Vector2i = Vector2i.ZERO
	var best_dist := INF

	# Only iterate walkable “forestPath” tiles on layer 0
	for cell in path_tilemap.get_used_cells_by_id(LAYER, PATH_TILE_ID):
		# Compute the world‐space center of that cell
		var local_center = path_tilemap.map_to_local(cell) + HALF_TILE
		var world_center = path_tilemap.to_global(local_center)
		var d = origin.distance_to(world_center)
		if d < best_dist:
			best_dist = d
			best_cell = cell

	if best_dist < INF:
		# Teleport to the center of the nearest path tile
		var local_center = path_tilemap.map_to_local(best_cell) + (HALF_TILE*1.25)
		global_position = path_tilemap.to_global(local_center)
		velocity = Vector2.ZERO
	else:
		push_warning("Relocate: no path tile (ID %d) found on layer %d" % [PATH_TILE_ID, LAYER])
