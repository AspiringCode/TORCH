extends Area2D
@export var dialogue_resource: DialogueResource
@export var dialogue_start: String = "start"

#Handles the Diaologue manager library for all npcs

func action() -> void:
	DialogueManager.show_example_dialogue_balloon(dialogue_resource, dialogue_start)
	$PointLight2D.visible = true
