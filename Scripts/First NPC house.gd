extends Area2D  # Inherits from the Area2D class in Godot

# Variable declarations
var entered = false  # Flag to indicate if a body has entered the area
@onready var label = $Label  # Reference to a Label node in the scene, initialized when the scene is ready

# Called when a body enters the area
func _on_body_entered(body):
	if body.has_method("player"):  # Check if the entering body has a method named "player"
		entered = true  # Set the entered flag to true
		label.visible = true  # Make the label visible

# Called when a body exits the area
func _on_body_exited(body):
	entered = false  # Set the entered flag to false
	label.visible = false  # Make the label invisible

# Called every frame
func _process(delta):
	if entered == true:  # If a body has entered the area
		label.visible = true  # Ensure the label is visible
		if Input.is_action_just_pressed("interact"):  # If the "interact" action is just pressed
			if global.npc1 % 2 == 0:  # Check if npc1 global variable is even
				get_tree().change_scene_to_file("res://Scenes/npc1.tscn")  # Change to the npc1 scene
			if global.npc1 % 2 == 1:  # Check if npc1 global variable is odd
				get_tree().change_scene_to_file("res://Scenes/new_world.tscn")  # Change to the new_world scene
			global.npc1 += 1  # Increment the npc1 global variable
