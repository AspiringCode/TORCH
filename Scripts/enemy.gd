extends CharacterBody2D

# Speed at which the enemy chases the player
var speed = 70
# Flag indicating if the enemy should chase the player
var player_chase = false
# Reference to the player node
var player = null

# Health of the enemy
var health = 75
# Flag indicating if the player is in the attack zone
var player_inattack_zone = false
# Flag indicating if the enemy can take damage
var can_take_damage = true
# Flag indicating if the enemy is alive
var is_alive = true
var visibility = false 
var path: Array = []
const PATROL_SPEED = 110.0
const SPRINT_SPEED = 150.0
const CHASE_SPEED = 60.0
const CHASE_MAX = 140.0
const SEARCH_SPEED = 70.0
var patrol_speed = PATROL_SPEED

const CHASE_TIME = 3.0
const WINDUP = 0.9
const LUNGE_TIME = 0.4
const LUNGE_SPEED = 240.0
const RECOVER = 1.0
const RECOVER_SPEED = 35.0
const DROOP = 2.5
var chase_clock := 0.0
const DEN_CHASE_TIME = 2.0
var chase_time := CHASE_TIME
const STAGGER = 0.6
const KNOCKBACK = 28.0
var shrines_total := 0
var shrines_left := 0
var max_health := 75
var fed := 1.0
signal hurt
var lunge_dir := Vector2.ZERO
var frozen_until := 0.0
const GRACE = 0.8
var lost_for := -1.0
var last_seen := Vector2.ZERO
var last_heading := Vector2.ZERO
var lost_at := -100.0
const SEARCH_MAX = 6.0
var searching := false
var base_scale := Vector2.ONE
var dust := CPUParticles2D.new()

# Footstep audio synthesis and stride tracking
const HEARD_FROM = 420.0
const STRIDE = 22.0
var step := AudioStreamPlayer2D.new()
var stride := 0.0
var stood := Vector2.ZERO

const LOOK = {"stalk": Color.WHITE, "lurk": Color(0.75, 0.6, 1.0), "rest": Color(0.65, 0.75, 0.65)}
const STEP = {"stalk": [22.0, 1.0], "lurk": [30.0, 0.8], "rest": [26.0, 0.9]}
const TURN = 0.5
var stance := "stalk"
var pause_for := 0.0
var blind_until := 0.0

func look() -> void:
	for body in $detection_area.get_overlapping_bodies():
		_on_detection_area_body_entered(body)

func give_up() -> void:
	player = null
	player_chase = false
	lost_for = -1.0
	searching = false

const TREES = 1
const SCENT_STEP = 10.0
var scent: Array = []
var stuck_for := 0.0
var wedged := false

func sniff() -> void:
	if scent.is_empty() or scent[-1].distance_to(player.global_position) > SCENT_STEP:
		scent.append(player.global_position)

func clear_to(to: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(global_position, to, TREES)
	q.exclude = [get_rid(), player.get_rid()] if is_instance_valid(player) else [get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()

func toward_player() -> Vector2:
	if clear_to(player.global_position):
		scent = [player.global_position]
		return player.global_position
	while scent.size() > 1 and (global_position.distance_to(scent[0]) < 4.0 or clear_to(scent[1])):
		scent.pop_front()
	return scent[0] if not scent.is_empty() else player.global_position

func walk(to: Vector2, dist: float) -> void:
	var want := global_position.direction_to(to) * minf(dist, global_position.distance_to(to))
	var from := global_position
	wedged = wedged and test_move(global_transform, Vector2.ZERO)
	if wedged:
		global_position += want
		return
	var c := move_and_collide(want)
	if c:
		move_and_collide(c.get_remainder().slide(c.get_normal()))
	stuck_for = stuck_for + get_physics_process_delta_time() if global_position.distance_to(from) < 0.1 * want.length() else 0.0
	if stuck_for > 0.6 and test_move(global_transform, Vector2.ZERO):
		global_position = from + want

func search_on() -> bool:
	return searching and Time.get_ticks_msec() / 1000.0 - lost_at < SEARCH_MAX

func set_stance(to: String) -> void:
	if to != stance:
		stance = to
		pause_for = TURN
		$AnimatedSprite2D.flip_h = not $AnimatedSprite2D.flip_h

signal stop_snail
signal start_snail
signal lost_player(seen_at, heading)

func _ready() -> void:
	$PointLight2D.visible = false
	base_scale = $AnimatedSprite2D.scale
	dust.amount = 24
	dust.lifetime = 0.5
	dust.emitting = false
	dust.spread = 30.0
	dust.initial_velocity_min = 30.0
	dust.initial_velocity_max = 70.0
	dust.gravity = Vector2.ZERO
	dust.scale_amount_min = 1.5
	dust.scale_amount_max = 3.0
	dust.color = Color(0.85, 0.75, 0.6, 0.8)
	add_child(dust)
	add_to_group("bob")
	collision_mask = TREES
	var wav := AudioStreamWAV.new()
	# Synthesize a short procedural thud WAV for Bob's footsteps
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(2200 * 2)
	for i in 2200:
		var t := i / 2200.0
		data.encode_s16(i * 2, int(32767 * (0.8 * sin(i * 0.043 * (1.0 - 0.5 * t)) + 0.1 * randf_range(-1, 1)) * (1.0 - t) * (1.0 - t)))
	wav.data = data
	step.stream = wav
	step.max_distance = HEARD_FROM
	add_child(step)

func vision() -> float:
	return $detection_area/PlayerExit.shape.radius * $detection_area/PlayerExit.global_scale.x

func phase() -> String:
	if Time.get_ticks_msec() / 1000.0 < frozen_until:
		return "frozen"
	if not player_chase:
		return stance
	var t = fmod(chase_clock, chase_time + WINDUP + LUNGE_TIME + RECOVER)
	if t < chase_time:
		return "chase"
	if t < chase_time + WINDUP:
		return "windup"
	return "lunge" if t < chase_time + WINDUP + LUNGE_TIME else "recover"

# Returns normalized lunge charge progress
func charge() -> float:
	if phase() != "windup":
		return 0.0
	return clamp((fmod(chase_clock, chase_time + WINDUP + LUNGE_TIME + RECOVER) - chase_time) / WINDUP, 0.0, 1.0)

func pose() -> void:
	var sprite = $AnimatedSprite2D
	var now := Time.get_ticks_msec() / 1000.0
	var c := charge()
	var p := phase()
	sprite.offset = Vector2(randf_range(-1.5, 1.5), randf_range(-1, 1)) * c * 2.0
	if p == "windup":
		sprite.scale = base_scale * Vector2(1.0 + 0.25 * c, 1.0 - 0.3 * c)
		sprite.modulate = Color(1.0, 0.7, 0.7).lerp(Color(1.0, 0.45, 0.1), c * (0.6 + 0.4 * sin(now * 30.0)))
	elif p == "lunge":
		sprite.scale = base_scale * Vector2(1.35, 0.8)
		sprite.modulate = Color(1.0, 0.3, 0.2)
	elif not player_chase and not search_on() and now - lost_at < DROOP:
		sprite.scale = base_scale * Vector2(1.05, 0.85)
		sprite.modulate = LOOK[stance].darkened(0.35)
	else:
		sprite.scale = base_scale
	dust.emitting = p in ["windup", "lunge"]
	dust.direction = -lunge_dir if lunge_dir != Vector2.ZERO else Vector2.UP

# Called every frame, handles movement, animations, and checks for health and damage
func _physics_process(delta):
	# Play a footstep every stride, pitched up while chasing
	stride += global_position.distance_to(stood)
	stood = global_position
	if stride > (STRIDE if player_chase else STEP[stance][0]):
		stride = 0.0
		step.pitch_scale = 1.3 if player_chase else STEP[stance][1]
		step.play()
	$AnimatedSprite2D.modulate = Color(1.0, 0.7, 0.7) if player_chase else LOOK[stance]
	pose()
	update_health()  # Update the enemy's health bar
	deal_with_damage()  # Handle damage dealt to the enemy
	
	if is_alive:
		if blind_until > 0.0 and Time.get_ticks_msec() / 1000.0 >= blind_until:
			blind_until = 0.0
			look()
		if lost_for >= 0.0:
			lost_for += delta
			if lost_for > GRACE:
				lost_at = Time.get_ticks_msec() / 1000.0
				path = scent.duplicate() if not scent.is_empty() else [last_seen]
				patrol_speed = SEARCH_SPEED
				player = null
				player_chase = false
				lost_for = -1.0
				searching = true
				lost_player.emit(last_seen, last_heading)
		$CollisionShape2D.disabled = phase() == "frozen"
		if phase() == "frozen":
			$AnimatedSprite2D.play("idle")
		elif player_chase:
			chase_clock += delta
			if player_inattack_zone and phase() == "chase":
				chase_clock = chase_time + WINDUP + LUNGE_TIME
			var gap = position.distance_to(player.position)
			sniff()
			match phase():
				"windup":
					lunge_dir = global_position.direction_to(toward_player())
				"lunge":
					walk(global_position + lunge_dir * 100.0, LUNGE_SPEED * delta)
				"recover":
					walk(toward_player(), RECOVER_SPEED * delta)
				_:
					walk(toward_player(), clamp(gap / speed, CHASE_SPEED * delta, CHASE_MAX * delta))
			$AnimatedSprite2D.play("idle" if phase() == "windup" else "walk")
			
			# Flip the sprite based on the direction of movement
			if (player.position.x - position.x) < 0:
				$AnimatedSprite2D.flip_h = true
			else:
				$AnimatedSprite2D.flip_h = false
		elif pause_for > 0.0:
			pause_for -= delta
			$AnimatedSprite2D.play("idle")
		elif not path.is_empty():
			$AnimatedSprite2D.flip_h = path[0].x < global_position.x
			var slump := 0.6 if not search_on() and Time.get_ticks_msec() / 1000.0 - lost_at < DROOP else 1.0
			var step: float = patrol_speed * fed * slump * delta
			var near := global_position.distance_to(path[0]) < 10.0
			if not search_on() or (stuck_for > 1.0 and not near):
				global_position = global_position.move_toward(path[0], step)
			else:
				walk(path[0], step)
			if global_position.distance_to(path[0]) < 0.5 or (near and stuck_for > 0.1):
				path.pop_front()
				stuck_for = 0.0
				if path.is_empty():
					searching = false
			$AnimatedSprite2D.play("walk")
		else:
			$AnimatedSprite2D.play("idle")  # Play idle animation if not chasing
	else:
		player = null
		on_death()  # Play death animation
		await get_tree().create_timer(1).timeout  # Wait for 1 second
		self.queue_free()  # Remove the enemy from the scene

# Called when a body enters the detection area, starts chasing the player
func _on_detection_area_body_entered(body):
	if is_alive and body.has_method("player") and Time.get_ticks_msec() / 1000.0 >= blind_until:
		$PointLight2D.visible = true
		searching = false
		if not player_chase:
			global.correctPredictions += 1
			chase_clock = 0.0
			scent = []
			wedged = true
		add_collision_exception_with(body)
		player = body
		player_chase = true
		lost_for = -1.0


# Called when a body exits the detection area, stops chasing the player
func _on_detection_area_body_exited(body):
	if is_alive and body.has_method("player") and player_chase:
		lost_for = 0.0
		last_seen = body.global_position
		last_heading = body.move_vector.normalized()
		if last_heading == Vector2.ZERO:
			last_heading = global_position.direction_to(last_seen)

# Placeholder function for enemy-related methods
func enemy():
	pass

# Called when a body enters the enemy's hitbox, checks if it's the player
func _on_enemy_hitbox_body_entered(body):
	if body.has_method("player"):
		player_inattack_zone = true

# Called when a body exits the enemy's hitbox, checks if it's the player
func _on_enemy_hitbox_body_exited(body):
	if body.has_method("player"):
		player_inattack_zone = false

# Handles damage taken by the enemy
func deal_with_damage():
	if not (is_alive and player_inattack_zone and global.player_current_attack and can_take_damage):
		return
	$take_damage_cooldown.start()
	can_take_damage = false
	struck(global.player_damage)

# Apply melee/arrow damage to Bob and trigger hit feedback
func struck(damage: int) -> void:
	if not is_alive:
		return
	var hitter = get_parent().get_node_or_null("player")
	if hitter:
		move_and_collide(hitter.global_position.direction_to(global_position) * KNOCKBACK)
	if shrines_left > 0:
		frozen_until = max(frozen_until, Time.get_ticks_msec() / 1000.0 + STAGGER)
		return
	health -= damage * (2 if phase() in ["recover", "frozen"] else 1)
	hurt.emit()
	if health <= 0:
		is_alive = false
		global.slime_death = true

# Updates the enemy's health bar
func update_health():
	var healthBar = $enemy_health_bar
	healthBar.max_value = max_health
	healthBar.value = health
	healthBar.visible = health < max_health or (shrines_total > 0 and shrines_left == 0)

# Called when the damage cooldown timer expires, allows the enemy to take damage again
func _on_take_damage_cooldown_timeout():
	can_take_damage = true

# Plays the death animation for the enemy
func on_death():
	var anim = $AnimatedSprite2D
	anim.play("death")


func _on_player_captive_body_entered(body: Node2D) -> void:
	if body.has_method("player"):
		emit_signal("stop_snail")

func _on_player_captive_body_exited(body: Node2D) -> void:
	$PointLight2D.visible = false
	if body.has_method("player"):
		emit_signal("start_snail")
		speed -= 3
		if $player_captive/CollisionShape2D.shape.radius > $detection_area/PlayerExit.shape.radius + 0.3:
			$detection_area/PlayerExit.shape.radius += 0.3
		else:
			$detection_area/PlayerExit.shape.radius = $player_captive/CollisionShape2D.shape.radius
		
