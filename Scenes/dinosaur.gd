extends CharacterBody2D

# Speed at which the dinosaur chases the player
var speed = 90
# Flag indicating if the dinosaur should chase the player
var player_chase = false
# Reference to the player node
var player = null

# Health of the dinosaur
var health = 500
# Flag indicating if the player is in the attack zone
var player_inattack_zone = false
# Flag indicating if the dinosaur can take damage
var can_take_damage = true
# Flag indicating if the dinosaur is alive
var is_alive = true

# Called every frame, handles movement, animations, and checks for health and damage
func _physics_process(delta):
	update_health()  # Update the dinosaur's health bar
	deal_with_damage()  # Handle damage dealt to the dinosaur
	
	if not is_alive:
		player = null
		on_death()  # Play death animation
		await get_tree().create_timer(1).timeout  # Wait for 1 second
		global.win_game = true
		self.queue_free()
		return
	
	if is_alive:
		if player_chase:
			# Move the dinosaur towards the player's position
			position += (player.position - position) / speed
			$AnimatedSprite2D.play("walk")  # Play walking animation
			
			# Flip the sprite based on the direction of movement
			if (player.position.x - position.x) < 0:
				$AnimatedSprite2D.flip_h = true
			else:
				$AnimatedSprite2D.flip_h = false
		else:
			$AnimatedSprite2D.play("idle")  # Play idle animation if not chasing
		

# Called when a body enters the detection area, starts chasing the player
func _on_detection_area_body_entered(body):
	if is_alive:
		player = body
		player_chase = true

# Called when a body exits the detection area, stops chasing the player
func _on_detection_area_body_exited(body):
	if is_alive:
		player = null
		player_chase = false

# Placeholder function for dinosaur-related methods
func dinosaur():
	pass

# Handles damage taken by the dinosaur
func deal_with_damage():
	if is_alive:
		if player_inattack_zone and global.player_current_attack == true:
			if can_take_damage == true:
				health -= global.player_damage  # Decrease health by player's damage
				$take_damage_cooldown.start()  # Start the cooldown for taking damage
				can_take_damage = false  # Set flag to prevent immediate further damage
				print("BOSS health =", health)
				if health <= 0:
					player_chase = false
					$detection_area.monitoring = false
					$dinosaur_hitbox.monitoring = false
					is_alive = false  # Set dinosaur as dead
					global.slime_death = true  # Trigger global slime death event

# Updates the dinosaur's health bar
func update_health():
	var healthBar = $dinosaur_health_bar
	healthBar.value = health
	if health >= 500:
		healthBar.visible = false  # Hide the health bar if health is full
	else:
		healthBar.visible = true  # Show the health bar if health is not full

# Plays the death animation for the dinosaur and handles clean-up
func on_death():
	var anim = $AnimatedSprite2D
	anim.play("death")
	move_and_slide()
	can_take_damage = false

# Called when a body enters the dinosaur's hitbox, checks if it's the player
func _on_dinosaur_hitbox_body_entered(body):
	if body.has_method("player"):
		player_inattack_zone = true

# Called when a body exits the dinosaur's hitbox, checks if it's the player
func _on_dinosaur_hitbox_body_exited(body):
	if body.has_method("player"):
		player_inattack_zone = false

# Called when the damage cooldown timer expires, allows the dinosaur to take damage again
func _on_take_damage_cooldown_timeout():
	can_take_damage = true
