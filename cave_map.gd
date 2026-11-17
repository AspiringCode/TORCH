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

static func corridors(floor: Dictionary, made: Dictionary, extra: int, rng: RandomNumberGenerator) -> Dictionary:
	var sites: Array = made.sites
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.12
	var routes := []
	for a in sites.size():
		var from := {sites[a]: sites[a]}
		var dist := {sites[a]: 0}
		var buckets := [[sites[a]]]
		var d := 0
		while d < buckets.size():
			for c in buckets[d]:
				if dist[c] != d:
					continue
				for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var n: Vector2i = c + step
					var cost: int = d + 1 + int(12.0 * clamp(noise.get_noise_2d(n.x, n.y) + 0.5, 0.0, 1.0))
					if floor.has(n) and cost < dist.get(n, 1 << 30):
						dist[n] = cost
						from[n] = c
						while buckets.size() <= cost:
							buckets.append([])
						buckets[cost].append(n)
			d += 1
		for b in made.links[a]:
			if a < b:
				var cells := [sites[b]]
				while cells[-1] != sites[a]:
					cells.append(from[cells[-1]])
				routes.append([cells.size(), a, b, cells])
	routes.sort_custom(func(x, y): return x[0] < y[0])
	var group := range(sites.size())
	var links := {}
	for i in sites.size():
		links[i] = {}
	var kept := {}
	var spare := []
	for r in routes:
		if group[r[1]] == group[r[2]]:
			spare.append(r)
			continue
		var old = group[r[2]]
		for i in group.size():
			if group[i] == old:
				group[i] = group[r[1]]
		spare.append(null)
		for c in r[3]:
			kept[c] = true
		links[r[1]][r[2]] = true
		links[r[2]][r[1]] = true
	for r in spare:
		if r != null and extra > 0:
			extra -= 1
			for c in r[3]:
				kept[c] = true
			links[r[1]][r[2]] = true
			links[r[2]][r[1]] = true
	var out := {}
	for c in kept:
		var reach := 1 + int(noise.get_noise_2d(c.x * 2.0 + 500.0, c.y * 2.0) > -0.1) + int(noise.get_noise_2d(c.x * 2.0 + 500.0, c.y * 2.0) > 0.35)
		for dy in range(-(reach / 2), reach - reach / 2 + 1):
			for dx in range(-(reach / 2), reach - reach / 2 + 1):
				out[c + Vector2i(dx, dy)] = true
	for s in sites:
		for dy in range(-1, 3):
			for dx in range(-1, 3):
				out[s + Vector2i(dx, dy)] = true
	return {"floor": out, "links": links}
