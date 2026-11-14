extends CharacterBody2D  # Inherits from the CharacterBody2D node in Godot

# Variable declarations
var speed = 30  # Movement speed of the character
var player_chase = false  # Flag to indicate if the player is being chased
var player = null  # Reference to the player character

var health = 100  # Health of the character
var player_inattack_zone = false  # Flag to indicate if the player is in attack range
var can_take_damage = true  # Flag to indicate if the character can take damage
var is_alive = true  # Flag to indicate if the character is alive

# Called every physics frame
func _physics_process(delta):
	update_health()  # Update the health bar
	deal_with_damage()  # Check and deal with damage
	
	if is_alive:  # If the character is alive
		if player_chase:  # If the character is chasing the player
			position += (player.position - position) / speed  # Move towards the player
			$AnimatedSprite2D.play("walk")  # Play the walk animation
			
			# Flip the sprite based on the direction of movement
			if (player.position.x - position.x) < 0:
				$AnimatedSprite2D.flip_h = true
			else:
				$AnimatedSprite2D.flip_h = false
		else:
			$AnimatedSprite2D.play("idle")  # Play the idle animation if not chasing
	else:  # If the character is not alive
		player = null  # Clear the player reference
		on_death()  # Handle death
		await get_tree().create_timer(1).timeout  # Wait for 1 second
		self.queue_free()  # Remove the character from the scene

# Called when a body enters the detection area
func _on_detection_area_body_entered(body):
	if is_alive:
		player = body  # Set the player reference
		player_chase = true  # Start chasing the player

# Called when a body exits the detection area
func _on_detection_area_body_exited(body):
	if is_alive:
		player = null  # Clear the player reference
		player_chase = false  # Stop chasing the player

func hobgoblin():
	pass  # Placeholder function

# Called when a body enters the enemy's hitbox
func _on_enemy_hitbox_body_entered(body):
	if body.has_method("player"):
		player_inattack_zone = true  # Mark player as in attack range

# Called when a body exits the enemy's hitbox
func _on_enemy_hitbox_body_exited(body):
	if body.has_method("player"):
		player_inattack_zone = false  # Mark player as out of attack range

# Handles damage taken by the character
func deal_with_damage():
	if is_alive:
		if player_inattack_zone and global.player_current_attack == true:
			if can_take_damage == true:
				print(global.player_damage)
				health -= global.player_damage  # Reduce health by the player's damage
				$take_damage_cooldown.start()  # Start the damage cooldown timer
				can_take_damage = false  # Prevent further damage until cooldown is over
				print("hobgoblin health = ", health)
				if health <= 0:
					is_alive = false  # Mark the character as dead
					global.slime_death = true  # Notify global state of the hobgoblin's death

# Updates the health bar visibility and value
func update_health():
	var healthBar = $enemy_health_bar
	healthBar.value = health  # Set the health bar value
	
	# Toggle the visibility of the health bar based on health
	if health >= 100:
		healthBar.visible = false
	else:
		healthBar.visible = true

# Called when the damage cooldown timer times out
func _on_take_damage_cooldown_timeout():
	can_take_damage = true  # Allow the character to take damage again

# Handles character death
func on_death():
	var anim = $AnimatedSprite2D
	anim.play("death")  # Play the death animation
	move_and_slide()  # Movement function to slide along surfaces
