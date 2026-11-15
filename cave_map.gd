extends RefCounted

const FILL = 0.45
const STEPS = 5
const MIN_FLOOR = 0.3

static func generate(w: int, h: int, rng: RandomNumberGenerator) -> Dictionary:
	var best := {}
	for _try in 10:
		var wall := {}
		for y in h:
			for x in w:
				wall[Vector2i(x, y)] = x == 0 or y == 0 or x == w - 1 or y == h - 1 or rng.randf() < FILL
		for _s in STEPS:
			var next := {}
			for c in wall:
				var around := 0
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						if (dx != 0 or dy != 0) and wall.get(c + Vector2i(dx, dy), true):
							around += 1
				next[c] = around > 4 or (around == 4 and wall[c])
			wall = next
		var seen := {}
		for c in wall:
			if wall[c] or seen.has(c):
				continue
			var pocket := {c: true}
			var todo := [c]
			while not todo.is_empty():
				var at: Vector2i = todo.pop_back()
				for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					if not wall.get(at + d, true) and not pocket.has(at + d):
						pocket[at + d] = true
						todo.append(at + d)
			seen.merge(pocket)
			if pocket.size() > best.size():
				best = pocket
		if best.size() >= MIN_FLOOR * w * h:
			break
	return best

static func checkpoints(floor: Dictionary, count: int, rng: RandomNumberGenerator) -> Dictionary:
	var cells := floor.keys()
	var sites := [cells[rng.randi() % cells.size()]]
	var gap := {}
	while sites.size() < count:
		var far: Vector2i = cells[0]
		for c in cells:
			gap[c] = min(gap.get(c, INF), (c - sites[-1]).length_squared())
			if gap[c] > gap[far]:
				far = c
		sites.append(far)
	var owner := {}
	var todo := []
	for i in sites.size():
		owner[sites[i]] = i
		todo.append(sites[i])
	var at := 0
	while at < todo.size():
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = todo[at] + d
			if floor.has(n) and not owner.has(n):
				owner[n] = owner[todo[at]]
				todo.append(n)
		at += 1
	var links := {}
	for i in sites.size():
		links[i] = {}
	for c in owner:
		for d in [Vector2i.RIGHT, Vector2i.DOWN]:
			if owner.has(c + d) and owner[c + d] != owner[c]:
				links[owner[c]][owner[c + d]] = true
				links[owner[c + d]][owner[c]] = true
	return {"sites": sites, "links": links}
