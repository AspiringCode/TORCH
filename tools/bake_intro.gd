extends SceneTree
# Editor/CLI helper script that renders the six intro story panels.

const OUT = "res://Art/story/panel_%d.png"
const SIZE := Vector2i(1920, 1080)

func _initialize() -> void:
	await process_frame
	var g = root.get_node("global")
	g.testing = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://Art/story"))
	await stage(1, 5, Color(1.0, 0.92, 0.8), Vector2(544, 470), 3.2, func(t): t.get_node("Tuller").global_position = Vector2(600, 500))
	await stage(2, 5, Color(1.0, 0.9, 0.72), Vector2(544, 262), 5.5, func(t): walker(t.get_node("Mara"), Vector2(544, 250), "idle"))
	await stage(3, 5, Color(0.4, 0.34, 0.5), Vector2(544, 440), 4.0, func(t):
		t.get_node("Square/Fire").visible = false
		t.get_node("Square/PointLight2D").enabled = false
		walker(t.get_node("player"), Vector2(544, 410), "back_idle")
		t.get_node("Tuller").global_position = Vector2(590, 500))
	await stage(4, 0, Color(0.26, 0.24, 0.36), Vector2(544, 460), 2.4, func(_t): pass)
	cut_painting(5, "res://Art/generated/end_caught.png", Rect2(0.0, 0.0, 1.0, 0.72))
	await stage(6, 0, Color(0.32, 0.3, 0.44), Vector2(570, 730), 4.0, func(t):
		walker(t.get_node("player"), t.get_node("Sea/Boat").global_position + Vector2(0, -4), "back_idle"))
	print("baked")
	quit()

# Set up lighting, camera, and actors for a single intro panel
func stage(n: int, lights: int, dusk: Color, at: Vector2, zoom: float, dress: Callable) -> void:
	var g = root.get_node("global")
	g.story = lights
	g.freed = false
	g.campfire_visits = 1
	change_scene_to_file("res://Scenes/town.tscn")
	await create_timer(0.6).timeout
	var t: Node = current_scene
	for layer in t.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	t.get_node("Mara").visible = false
	t.get_node("player").visible = false
	t.get_node("player").process_mode = Node.PROCESS_MODE_DISABLED
	t.get_node("Dusk").color = dusk
	dress.call(t)
	var cam := Camera2D.new()
	cam.position = at
	cam.zoom = Vector2.ONE * zoom
	t.add_child(cam)
	cam.make_current()
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_NEAREST)
	img.save_png(OUT % n)
	print("panel ", n)

func walker(who: Node2D, at: Vector2, anim: String) -> void:
	who.visible = true
	who.process_mode = Node.PROCESS_MODE_DISABLED
	who.global_position = at
	var s: AnimatedSprite2D = who.get_node("AnimatedSprite2D")
	if s.sprite_frames.has_animation(anim):
		s.animation = anim
	s.frame = 0

func cut_painting(n: int, path: String, part: Rect2) -> void:
	var img: Image = load(path).get_image()
	var w := img.get_width()
	var h := img.get_height()
	var r := Rect2i(int(part.position.x * w), int(part.position.y * h), int(part.size.x * w), int(part.size.y * h))
	var target := float(SIZE.x) / SIZE.y
	if float(r.size.x) / r.size.y > target:
		var keep := int(r.size.y * target)
		r.position.x += (r.size.x - keep) / 2
		r.size.x = keep
	else:
		var keep := int(r.size.x / target)
		r.position.y += (r.size.y - keep) / 2
		r.size.y = keep
	var cut := img.get_region(r)
	cut.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	cut.save_png(OUT % n)
	print("panel ", n)
