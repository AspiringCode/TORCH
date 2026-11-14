extends PointLight2D

# Called when the node enters the scene tree for the first time.
func _ready():
	self.transform.scaled(Vector2(global.lightlevel, global.lightlevel))
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	self.transform.scaled(Vector2(global.lightlevel, global.lightlevel))
	
