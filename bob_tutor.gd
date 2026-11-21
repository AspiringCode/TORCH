extends CanvasLayer

const FONT = preload("res://Small Pixel Style/Tutorial/ARCADECLASSIC.TTF")
const TIPS = {
	"start": ["LIGHT FIVE PILLARS   THEN GET OUT",
		"You are lost in the Listening Wood, and Bob hunts here.\nThe way out, the gold ring, stays shut until five torch pillars are lit.\nArrows move.  Shift runs.  E swings your sword.  W lights pillars and talks.\nT shows what the stones told you about Bob.  N shows your map."],
	"pillar": ["A TORCH PILLAR",
		"Press W to light it.  A lit pillar heals you, refills your breath,\nmakes your torch reach further and draws this part of your map.\nBut from now on it tells Bob every time you walk past.  Dark pillars keep quiet."],
	"lit": ["THE WOOD HEARD THAT",
		"Count your pillars at the top of the screen.  Five open the way out.\nLight the ones you need, and leave the rest dark."],
	"item": ["YOU FOUND SOMETHING",
		"Items wait in the bar on the right (keys Z X C S D).\nThe number under each says how many you hold and how long it lasts.\nWhile one works, a bar under the top line counts it down."],
	"bob": ["THAT IS BOB",
		"He only sees as far as his ring.  White: he is guessing.  Purple: you fooled him.\nRed: he has you.  Get out of the ring and keep going: he will guess where you went,\nfrom the way you were running.  Do not run the way he expects."],
	"windup": ["HE IS CHARGING",
		"When he shakes and his ring turns orange he is about to dash in a straight line.\nStep sideways.  After the dash he is slow for a moment: hit him or run."],
	"lost": ["YOU SHOOK HIM OFF",
		"He saw which way you were running, so that is where he looks first.\nTurn a corner he does not expect."],
	"zone": ["A NEW PART OF THE WOOD",
		"Each part has a rule while its shrine stands.  The rule is under its name.\nThe shrine's warden can be fought to break the rule."],
	"shrine": ["A SHRINE",
		"Press W to challenge its warden.  A gate shuts behind you until one of you falls.\nWin and open the chest.  Bob hears the fight once it is over, and he comes."],
	"arena": ["THE WARDEN",
		"Its health is the bar at the top.  E swings the sword up close.\nF shoots an arrow from afar, if you have any.  Keep moving."],
	"exit": ["THE WAY OUT",
		"It opens for five lit pillars.  The count is at the top of the screen."],
	"npc": ["SOMEONE ELSE IS HERE",
		"Stand close and press W to talk."],
	"hunt": ["YOU ARE BOB NOW",
		"Somewhere in the dark a torchbearer is walking to the way out.\nYou cannot see them.  Press T: the stones tell you which one they passed\nand which way they left it.  Catch them before they get out."],
}
var queue := []
var box := PanelContainer.new()
var title := Label.new()
var body := Label.new()
var enabled := true
var shown := []

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.02, 0.02, 0.94)
	style.border_color = Color.ORANGE
	style.set_border_width_all(4)
	style.set_content_margin_all(28)
	box.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	for l in [title, body]:
		l.add_theme_font_override("font", FONT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color.ORANGE)
	body.add_theme_font_size_override("font_size", 28)
	var go := Label.new()
	go.text = "ENTER  OR  TAP  TO GO ON"
	go.add_theme_font_override("font", FONT)
	go.add_theme_font_size_override("font_size", 22)
	go.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	go.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(go)
	box.add_child(col)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.visible = false
	add_child(box)

func tip(key: String) -> void:
	if not enabled or global.tips_seen.has(key) or key in queue or key in shown:
		return
	shown.append(key)
	if global.testing:
		return
	global.tips_seen[key] = true
	global.save_progress()
	queue.append(key)
	if not box.visible:
		_next()

func _next() -> void:
	if queue.is_empty():
		box.visible = false
		get_tree().paused = false
		return
	var key: String = queue.pop_front()
	title.text = TIPS[key][0]
	body.text = TIPS[key][1]
	box.visible = true
	box.reset_size()
	box.position = (get_viewport().get_visible_rect().size - box.size) / 2.0
	get_tree().paused = true

func _input(event: InputEvent) -> void:
	if not box.visible:
		return
	var go: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER])
	if go:
		get_viewport().set_input_as_handled()
		_next()
