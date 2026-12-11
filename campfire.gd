extends Control
# Campfire hub between runs: sage dossier, item shop, and mode/map selection.

const Brain = preload("res://bob_brain.gd")
const Hud = preload("res://bob_hud.gd")
const MEMORY = "user://bob_memory.json"
const ZOOM := 5.0
const BOARD := 800.0

@export_multiline var lessons: Array[String] = []
@export var prices := {}
@export_group("Words")
@export var dossier_line := "From %s you usually go to %s. He is %d percent sure."
@export var dossier_empty := "He doesn't know you yet."
@export var next_line := "NEXT   %s"
@export var daily_best := "   TODAY'S BEST %d S"
@export var purse_line := "COINS  %d"
@export var bag_line := "PACKED   %s"
@export var bag_empty := "NOTHING"

var taps: Array = []
var clock := 0.0
@onready var fire: Sprite2D = $Fire
@onready var light: PointLight2D = $Light
@onready var sage: Sprite2D = $Sage
@onready var cam: Camera2D = $Camera
@onready var said: Control = $Front/SageBoard
@onready var purse: Label = $Front/Side/Box/Purse
@onready var bag: Label = $Front/Side/Box/Bag
@onready var next: Label = $Front/Side/Box/Next
@onready var run_buttons: Array = $Front/Side/Box/Runs.get_children()

func _ready() -> void:
	global.campfire_visits += 1
	global.save_progress()
	var town: Node = load("res://Scenes/town.tscn").instantiate()
	var tiles: TileMap = town.get_node("TileMap")
	town.remove_child(tiles)
	town.free()
	add_child(tiles)
	move_child(tiles, 0)
	var view := get_viewport_rect().size
	var spot: Vector2 = $Ring.position
	cam.position = spot + Vector2(BOARD / 2.0 / ZOOM, -12)
	if view.x - BOARD < 500.0:
		cam.position.x = spot.x + (view.x / 2.0 - 260.0) / ZOOM
	cam.zoom = Vector2.ONE * ZOOM
	cam.make_current()
	$Front/SageBoard/Column/Lesson.text = lessons[(global.campfire_visits - 1) % lessons.size()] if not lessons.is_empty() else ""
	$Front/Side/Box/LastRun.text = global.last_run
	$Front/Side/Box/LastRun.visible = global.last_run != ""
	$Front/Side/Box/Dossier.text = "\n".join(PackedStringArray(dossier()))
	for b in $Front/Side/Box/Shop.get_children():
		b.text = "%s  %d" % [b.name, prices.get(String(b.name), 0)]
		_tap(b, buy.bind(String(b.name)))
	for b in run_buttons:
		_tap(b, choose.bind(b.get_meta("map", 1), b.get_meta("mode", "run")))
	_tap($Front/Side/Box/Enter, enter)
	_hang_over_sage.call_deferred()
	refresh()

func _tap(b: Button, pressed: Callable) -> void:
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	taps.append([b, pressed])

func _hang_over_sage() -> void:
	await get_tree().process_frame
	said.reset_size()
	var view := get_viewport_rect().size
	var head := (sage.position + Vector2(0, -14) - cam.position) * ZOOM + view / 2.0
	said.position = Vector2(clampf(head.x - said.size.x + 60.0, 30.0, maxf(30.0, view.x - BOARD - said.size.x)), maxf(30.0, head.y - said.size.y - 40.0))

func _process(delta: float) -> void:
	clock += delta
	fire.region_rect.position.x = 16 + 16 * (int(clock * 8.0) % 4)
	sage.frame = int(clock * 3.0) % 4
	light.energy = 0.85 + 0.1 * sin(clock * 11.0) + 0.06 * sin(clock * 23.0)
	light.texture_scale = 7.0 + 0.2 * sin(clock * 6.0)

# Summarize Bob's learned habits and accuracy for the sage view
func dossier() -> Array:
	var brain = Brain.new()
	if FileAccess.file_exists(MEMORY):
		var saved = JSON.parse_string(FileAccess.get_file_as_string(MEMORY))
		if saved is Dictionary:
			brain.posterior = saved
	var lines := []
	for habit in brain.strongest(3):
		lines.append(dossier_line % [Hud.pretty(habit[0]), Hud.pretty(habit[1]), int(habit[2] * 100)])
	return lines if not lines.is_empty() else [dossier_empty]

# Purchase an item with saved coins and refresh the shop UI
func buy(kind: String) -> void:
	if global.player_coins >= prices[kind]:
		global.player_coins -= prices[kind]
		global.loadout[kind] = global.loadout.get(kind, 0) + (5 if kind == "ARROWS" else 1)
		global.save_progress()
		refresh()

func choose(map: int, mode: String) -> void:
	global.map = map
	global.mode = mode
	refresh()

func refresh() -> void:
	for b in run_buttons:
		var picked: bool = b.get_meta("map", 1) == global.map and b.get_meta("mode", "run") == global.mode
		b.self_modulate = Color.WHITE if picked else Color(0.5, 0.5, 0.5)
		if picked:
			var best = global.daily_best.get(global.daily_key())
			next.text = next_line % b.get_meta("about", "") + (daily_best % best if b.get_meta("map", 1) == 3 and best != null else "")
	purse.text = purse_line % global.player_coins
	var packed := []
	for kind in global.loadout:
		packed.append("%s %d" % [kind, global.loadout[kind]])
	bag.text = bag_line % (bag_empty if packed.is_empty() else "   ".join(PackedStringArray(packed)))

func enter() -> void:
	get_tree().change_scene_to_file("res://Scenes/new_world.tscn")

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		for tap in taps:
			if tap[0].get_global_rect().has_point(event.position):
				ButtonFeel.flash(tap[0])
				tap[1].call()
				return
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_ENTER, KEY_SPACE]:
		enter()
