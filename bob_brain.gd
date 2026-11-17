extends RefCounted

const KAPPA0 := 1.0
const ALPHA0 := 1.0
const BETA0 := 0.05
const FORGET := 0.9

var prior := {}
var posterior := {}
var pos := {}
var links := {}
var corridor := {}
var corridor_len := {}
var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.randomize()

func set_graph(base: Dictionary, positions: Dictionary) -> void:
	prior = base
	pos = positions
	links = {}
	for a in base:
		for b in base[a]:
			links.get_or_add(a, {})[b] = true
			links.get_or_add(b, {})[a] = true

func set_corridor(a: String, b: String, points: Array) -> void:
	var back := points.duplicate()
	back.reverse()
	corridor[a + ">" + b] = points
	corridor[b + ">" + a] = back
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	total = max(total, pos[a].distance_to(pos[b]))
	corridor_len[a + ">" + b] = total
	corridor_len[b + ">" + a] = total

func cost(a: String, b: String) -> float:
	return corridor_len.get(a + ">" + b, pos[a].distance_to(pos[b]))

func waypoints(path: Array) -> Array:
	var out := []
	for i in path.size():
		if i == 0 or not corridor.has(path[i - 1] + ">" + path[i]):
			out.append(pos[path[i]])
		else:
			out.append_array(corridor[path[i - 1] + ">" + path[i]].slice(1))
	return out

func _params(from: String, to: String, came_from := "", create := false) -> Array:
	var row: Dictionary = posterior.get_or_add(from, {})
	var first: Array = row.get_or_add(to, [prior[from][to], KAPPA0, ALPHA0, BETA0])
	if came_from == "":
		return first
	var key := came_from + ">" + from
	if not posterior.get(key, {}).has(to):
		if not create:
			return first
		posterior.get_or_add(key, {})[to] = [first[0], KAPPA0, ALPHA0, BETA0]
	return posterior[key][to]

func observe(from: String, to: String, x: float, came_from := "") -> void:
	_update(_params(from, to), x)
	if came_from != "":
		_update(_params(from, to, came_from, true), x)

func _update(p: Array, x: float) -> void:
	p[1] *= FORGET
	p[2] = ALPHA0 + (p[2] - ALPHA0) * FORGET
	p[3] = BETA0 + (p[3] - BETA0) * FORGET
	var k1: float = p[1] + 1.0
	p[3] += p[1] * (x - p[0]) ** 2 / (2.0 * k1)
	p[0] = (p[1] * p[0] + x) / k1
	p[1] = k1
	p[2] += 0.5

func strongest(count: int) -> Array:
	var found := []
	for from in posterior:
		if ">" in from or posterior[from].size() < 3:
			continue
		for to in posterior[from]:
			var p: Array = posterior[from][to]
			if p[1] >= 3.0 and p[0] > 0.5:
				found.append([from, to, p[0]])
	found.sort_custom(func(a, b): return a[2] > b[2])
	return found.slice(0, count)

func mean(from: String, to: String, came_from := "") -> float:
	return _params(from, to, came_from)[0]

func sample(from: String, to: String, came_from := "") -> float:
	var p := _params(from, to, came_from)
	var precision: float = _gamma(p[2]) / p[3]
	return rng.randfn(p[0], 1.0 / sqrt(p[1] * precision))

func _gamma(a: float) -> float:
	var d := a - 1.0 / 3.0
	var c := 1.0 / sqrt(9.0 * d)
	while true:
		var x := rng.randfn()
		var v := (1.0 + c * x) ** 3
		if v > 0.0 and log(rng.randf()) < 0.5 * x * x + d - d * v + d * log(v):
			return d * v
	return d

func likely_chain(first: String, came_from: String, depth: int) -> Array:
	var chain := [first]
	var prev := came_from
	var cur := first
	for _i in depth - 1:
		var best := ""
		for to in prior.get(cur, {}):
			if to == prev and prior[cur].size() > 1:
				continue
			if best == "" or mean(cur, to, prev) > mean(cur, best, prev):
				best = to
		if best == "":
			break
		prev = cur
		cur = best
		chain.append(cur)
	return chain

func find_path(start: String, goal: String) -> Array:
	if start == goal:
		return [start]
	var ends := [start, goal]
	var g := [{start: 0.0}, {goal: 0.0}]
	var parent := [{}, {}]
	var open := [{start: true}, {goal: true}]
	var best := INF
	var meet := ""
	while not open[0].is_empty() and not open[1].is_empty():
		var top := [_cheapest(open[0], g[0], goal), _cheapest(open[1], g[1], start)]
		if top[0][1] >= best or top[1][1] >= best:
			break
		var s := 0 if top[0][1] <= top[1][1] else 1
		var n: String = top[s][0]
		open[s].erase(n)
		for m in links.get(n, {}):
			var reach: float = g[s][n] + cost(n, m)
			if reach < g[s].get(m, INF):
				g[s][m] = reach
				parent[s][m] = n
				open[s][m] = true
			if g[1 - s].has(m) and g[s][m] + g[1 - s][m] < best:
				best = g[s][m] + g[1 - s][m]
				meet = m
	if meet == "":
		return []
	var path := [meet]
	for s in 2:
		var n := meet
		while n != ends[s]:
			n = parent[s][n]
			if s == 0:
				path.push_front(n)
			else:
				path.append(n)
	return path

func _cheapest(open: Dictionary, g: Dictionary, target: String) -> Array:
	var best := ["", INF]
	for n in open:
		var f: float = g[n] + pos[n].distance_to(pos[target])
		if f < best[1]:
			best = [n, f]
	return best

func path_length(path: Array) -> float:
	var total := 0.0
	for i in range(1, path.size()):
		total += cost(path[i - 1], path[i])
	return total

func intercept(bob_at: String, chain: Array, player_pos: Vector2, bob_speed: float, player_speed: float) -> Array:
	var path := []
	var player_dist := 0.0
	var prev := ""
	for n in chain:
		player_dist += player_pos.distance_to(pos[n]) if prev == "" else cost(prev, n)
		prev = n
		path = find_path(bob_at, n)
		if path_length(path) / bob_speed <= player_dist / player_speed:
			break
	return path

func _share(from: String, to: String, came_from: String) -> float:
	var total := 0.0
	for t in prior[from]:
		total += max(mean(from, t, came_from), 0.0)
	return max(mean(from, to, came_from), 0.0) / total if total > 0.0 else 1.0 / prior[from].size()

func hedge_target(from: String, came_from: String) -> String:
	var where := {}
	for a in prior[from]:
		for b in prior.get(a, {}):
			where[b] = where.get(b, 0.0) + _share(from, a, came_from) * _share(a, b, from)
	var best := from
	var best_walk := INF
	for c in pos:
		var walk := 0.0
		for n in where:
			var path := find_path(c, n)
			walk += where[n] * (INF if path.is_empty() else path_length(path))
		if walk < best_walk:
			best_walk = walk
			best = c
	return best

func nearest(point: Vector2) -> String:
	var best := ""
	for n in pos:
		if best == "" or point.distance_squared_to(pos[n]) < point.distance_squared_to(pos[best]):
			best = n
	return best
