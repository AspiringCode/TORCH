extends Label
var custom_font = load("res://Small Pixel Style/Tutorial/ARCADECLASSIC.TTF")

# Called when the node enters the scene tree for the first time.
func _ready():
	pass
	
	


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	text=str(global.player_health_inc)
	add_theme_font_override("font", custom_font)
