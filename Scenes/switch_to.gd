extends Area2D  # Inherits from Area2D node in Godot

# Variable declaration
var entered = false  # Flag to track whether the player has entered the area
@onready var label = $Label  # Reference to the Label node that will display text

# Called when a physics body enters the Area2D
func _on_body_entered(body):
	if body.has_method("player"):  # Check if the entering body has a method named "player"
		entered = true  # Set entered flag to true
		label.visible = true  # Make the label visible when player enters

# Called when a physics body exits the Area2D
func _on_body_exited(body):
	entered = false  # Reset entered flag to false
	label.visible = false  # Hide the label when the player exits

# Process function called every frame
func _process(_delta):
	if entered:  # If the player is inside the area
		label.visible = true  # Ensure the label is visible
		if Input.is_action_just_pressed("interact"):  # Check if the interact action is just pressed
			get_tree().change_scene_to_file("res://win_game!!.tscn")
			
