extends CanvasLayer

const FONT = preload("res://Small Pixel Style/Tutorial/ARCADECLASSIC.TTF")
const ARRIVE := 14.0

var bob: Node2D
var player: Node2D
var checkpoints := {}
var bob_at := ""
var moved_at := -1.0
var panel := PanelContainer.new()
var cells: Array[Label] = []

const HUNT_MUSIC = preload("res://audio/RedStone128 - The Final Battle (8-bit Epic).wav")
const GLOW_FAR := 380.0
const GLOW_NEAR := 120.0
const HUNT_ON := 300.0
const HUNT_OFF := 420.0
const SILENT := -60.0
const FADE := 45.0
const GLOW := """
shader_type canvas_item;
uniform float danger = 0.0;
void fragment() {
	float edge = smoothstep(0.35, 0.75, distance(UV, vec2(0.5)));
	COLOR = vec4(0.8, 0.0, 0.0, edge * danger * (0.65 + 0.15 * sin(TIME * 6.0)));
}
"""
var music: Node
var calm_db := 0.0
var hunted := false
var glow := ColorRect.new()
var hunt := AudioStreamPlayer.new()

func _ready() -> void:
	layer = 10
	var box := VBoxContainer.new()
	box.add_child(_label("BOBS LAST MOVE"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 40)
	for text in ["FROM", "TO", "AGO", "-", "-", "-"]:
		cells.append(_label(text))
		grid.add_child(cells[-1])
	box.add_child(grid)
	panel.add_child(box)
	panel.position = Vector2(24, 24)
	panel.visible = false
	add_child(panel)

	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.material = ShaderMaterial.new()
	glow.material.shader = Shader.new()
	glow.material.shader.code = GLOW
	add_child(glow)
	move_child(glow, 0)
	hunt.stream = HUNT_MUSIC
	hunt.volume_db = SILENT
	hunt.finished.connect(hunt.play)
	add_child(hunt)
	if music:
		calm_db = music.volume_db

func _danger(dist: float, delta: float) -> void:
	glow.material.set_shader_parameter("danger", clamp((GLOW_FAR - dist) / (GLOW_FAR - GLOW_NEAR), 0.0, 1.0))
	if dist < HUNT_ON:
		hunted = true
	elif dist > HUNT_OFF:
		hunted = false
	if hunted and not hunt.playing:
		hunt.play()
	hunt.volume_db = move_toward(hunt.volume_db, 0.0 if hunted else SILENT, FADE * delta)
	if not hunted and hunt.volume_db <= SILENT:
		hunt.stop()
	if music:
		music.volume_db = move_toward(music.volume_db, SILENT if hunted else calm_db, FADE * delta)

func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", 28)
	return l

func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.keycode == KEY_T:
		panel.visible = not panel.visible

func _process(_delta: float) -> void:
	if not is_instance_valid(bob):
		_danger(INF, _delta)
		return
	_danger(bob.global_position.distance_to(player.global_position), _delta)
	var now := Time.get_ticks_msec() / 1000.0
	for n in checkpoints:
		if n != bob_at and bob.global_position.distance_to(checkpoints[n]) < ARRIVE:
			if bob_at != "":
				cells[3].text = pretty(bob_at)
				cells[4].text = pretty(n)
				moved_at = now
			bob_at = n
	if moved_at >= 0.0:
		cells[5].text = "%ds" % int(now - moved_at)

static func pretty(n: String) -> String:
	var num := n.trim_prefix("DecisionPillar").trim_prefix("Landmark")
	return ("Pillar " if n.begins_with("Decision") else "Landmark ") + (num if num != "" else "1")
