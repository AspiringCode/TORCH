extends RefCounted

const KAPPA0 := 1.0
const ALPHA0 := 1.0
const BETA0 := 0.05

var prior := {}
var posterior := {}
var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.randomize()

func set_graph(base: Dictionary) -> void:
	prior = base

func _params(from: String, to: String) -> Array:
	var row: Dictionary = posterior.get_or_add(from, {})
	return row.get_or_add(to, [prior[from][to], KAPPA0, ALPHA0, BETA0])

func observe(from: String, to: String, x: float) -> void:
	var p := _params(from, to)
	var k1: float = p[1] + 1.0
	p[3] += p[1] * (x - p[0]) ** 2 / (2.0 * k1)
	p[0] = (p[1] * p[0] + x) / k1
	p[1] = k1
	p[2] += 0.5

func mean(from: String, to: String) -> float:
	return _params(from, to)[0]

func sample(from: String, to: String) -> float:
	var p := _params(from, to)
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
			if best == "" or mean(cur, to) > mean(cur, best):
				best = to
		if best == "":
			break
		prev = cur
		cur = best
		chain.append(cur)
	return chain
