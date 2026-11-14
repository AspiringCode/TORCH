extends Node
# Put this on a node that can see your lists & snailAlgo
@export var algorithm_path: NodePath
@onready var snailAlgo = get_node(algorithm_path) as Node
const GRAPH_JSON_PATH := "user://graph.json"

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	export_graph_mask()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _node_to_id(n: Node) -> int:
	if n in global.landmark_list:
		return global.landmark_list.find(n)
	elif n in global.intersection_list:
		return global.landmark_list.size() + global.intersection_list.find(n)
	push_error("Node not found in landmark/intersection lists: %s" % n.name)
	return -1

func export_graph_mask(include_self: bool = true, undirected: bool = false) -> void:
	# 1) Build adjacency from your nodeDictionary
	#    Accept both [Node, weight, …] or Node entries.
	var adj: Dictionary = {}            # id(int) -> Array[int]
	var all_nodes: Array = []
	all_nodes.append_array(global.landmark_list)
	all_nodes.append_array(global.intersection_list)

	for from_node in all_nodes:
		var from_id := _node_to_id(from_node)
		if from_id < 0: continue
		var neigh_ids: Array[int] = []

		var raw_list = snailAlgo.nodeDictionary.get(from_node, [])
		for entry in raw_list:
			var to_node: Node = entry if typeof(entry) != TYPE_ARRAY else entry[0]
			var to_id := _node_to_id(to_node)
			if to_id >= 0:
				neigh_ids.append(to_id)

		if undirected:
			# ensure symmetry: if A lists B, add A to B too
			for to_id in neigh_ids:
				var back_list: Array = adj.get(to_id, [])
				if from_id not in back_list:
					back_list.append(from_id)
					adj[to_id] = back_list

		if include_self and from_id not in neigh_ids:
			neigh_ids.append(from_id)  # allow "stay" / halt

		# dedupe & sort to keep it tidy
		neigh_ids = neigh_ids.duplicate()
		neigh_ids = neigh_ids as Array
		neigh_ids.sort()
		adj[from_id] = neigh_ids

	# Ensure every node key exists even if it had no outgoing edges
	for n in all_nodes:
		var i := _node_to_id(n)
		if i >= 0 and not adj.has(i):
			adj[i] = [i] if include_self else []

	# 2) Write JSON (keys as strings is fine; Python will cast back to int)
	var f = FileAccess.open(GRAPH_JSON_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(adj, "  "))
	f.close()
	print("Wrote mask to: ", GRAPH_JSON_PATH)
