extends Node

@export var enemy_path: NodePath
@onready var enemy = get_node(enemy_path) as CharacterBody2D
@export var player_path: NodePath
@onready var player = get_node(player_path) as CharacterBody2D
@onready var player_vector = player.move_vector * player.speed
@onready var player_pos = player.global_position
@export var data_path: NodePath
@onready var data = get_node(data_path) as Node
var lastNodeVisited: Node =  null
var nextNodePredicted= null
var _accum_time: float = 0.0
var halt = false
var nodeDictionary = {}
var transition_counts = {}
var last_visit_time: Dictionary = {}
var totalPredictions = 0
var tempNodeList: Array = []


signal accuracy(lastNode, nextNode)

func _ready() -> void:
	enemy.connect("stop_snail", Callable(self, "in_snail_captive_zone"))
	enemy.connect("start_snail", Callable(self, "left_snail_captive_zone"))
	call_deferred("_on_data_ready")

signal prediction(node, tempNodeList)
const PENALTY = 0.07
const EXPLOIT = 0.03
const PREDICTIONS = 30

var penalty = PENALTY
var exploit = EXPLOIT

####----------------------------JSON MASK EXTRACT--------------------------------------------------
func node_to_id(n: Node, all_landmarks: Array, all_intersects: Array) -> int:
	if n in all_landmarks:
		return all_landmarks.find(n)
	else:
		return all_landmarks.size() + all_intersects.find(n)

func export_full_graph() -> void:
	var all_landmarks  = global.landmark_list
	var all_intersects = global.intersection_list
	var total_nodes    = all_landmarks.size() + all_intersects.size()
	var adj: Dictionary = {}

	# 1) init every ID → empty list
	for i in range(total_nodes):
		adj[str(i)] = []

	# 2) fill forward edges
	for from_node in nodeDictionary.keys():
		var from_id = node_to_id(from_node, all_landmarks, all_intersects)
		for entry in nodeDictionary[from_node]:
			var to_node = entry[0] if (typeof(entry) == TYPE_ARRAY) else entry
			var to_id   = node_to_id(to_node, all_landmarks, all_intersects)
			adj[str(from_id)].append(to_id)

	# 3) undirect + self-edges
	for key in adj.keys():
		var fid = int(key)
		for tid in adj[key]:
			if fid not in adj[str(tid)]:
				adj[str(tid)].append(fid)
		if fid not in adj[key]:
			adj[key].append(fid)
		adj[key].sort()

	# 4) write JSON
	var f = FileAccess.open("user://graph.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(adj, "  "))
	f.close()
	print("Exported full graph.json:", total_nodes, "nodes")
	
	
func _features_for_origin(origin: Node) -> Array:
	if origin == null or not nodeDictionary.has(origin):
		return []
	# copy base [target, base_prob]
	var node_list: Array = []
	var local_temp: Array = []
	for e in nodeDictionary[origin]:
		node_list.append([e[0], e[1]])
		local_temp.append([e[0], 0, 0, 0, 0]) # [node, freq, cos, dist, penalty]

	# run your same weighting pipeline, but writing into local_temp
	var old_ref = tempNodeList
	tempNodeList = local_temp
	node_list = normalizeProbabilities(
		amountOfTimesVisistedWeightage(
		playerDistancerWeightage(
		playerVectorWeightage(
		transitionFrequencyWeightage(node_list, origin)))))  # <- uses origin
	var result = tempNodeList
	tempNodeList = old_ref
	return result


####----------------------------MARKOVIAN MACHINE LEARNING-----------------------------------------

func penaltyExploitReversal():
	var t = float(totalPredictions) / float(PREDICTIONS)
	t = clamp(t, 0.0, 1.0)
	penalty = lerp(PENALTY, EXPLOIT, t)
	exploit = lerp(EXPLOIT, PENALTY, t)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	global.totalPredictions = totalPredictions

func in_snail_captive_zone():
	print("stop_snail")
	halt = true

func left_snail_captive_zone():
	print("start_snail")
	halt = false

func _on_data_ready():
	nodeDictionary = {
	# Decision Pillars
	global.intersection_list[0]: [  # "DecisionPillar"
		[ global.landmark_list[9],  0.33 ],  # "Landmark11
		[ global.intersection_list[1],  0.33 ],  # "DecisionPillar2"
		[ global.intersection_list[15], 0.33 ]   # "DecisionPillar16"
	],
	global.intersection_list[1]: [  # "DecisionPillar2"
		[ global.intersection_list[2],  0.25 ],  # "DecisionPillar3"
		[ global.intersection_list[7],  0.25 ],  # "DecisionPillar8"
		[ global.intersection_list[14], 0.25 ],  # "DecisionPillar15"
		[ global.intersection_list[0],  0.25 ]   # "DecisionPillar"
	],
	global.intersection_list[2]: [  # "DecisionPillar3"
		[ global.intersection_list[3],  0.33 ],  # "DecisionPillar4"
		[ global.landmark_list[5],       0.33 ],  # "Landmark7"
		[ global.intersection_list[1],  0.33 ]   # "DecisionPillar2"
	],
	global.intersection_list[3]: [  # "DecisionPillar4"
		[ global.landmark_list[1],       0.33 ],  # "Landmark2"
		[ global.intersection_list[4],  0.33 ],  # "DecisionPillar5"
		[ global.intersection_list[2],  0.33 ]   # "DecisionPillar3"
	],
	global.intersection_list[4]: [  # "DecisionPillar5"
		[ global.intersection_list[5],  0.33 ],  # "DecisionPillar6"
		[ global.intersection_list[14], 0.33 ],  # "DecisionPillar15"
		[ global.intersection_list[3],  0.33 ]   # "DecisionPillar4"
	],
	global.intersection_list[5]: [  # "DecisionPillar6"
		[ global.landmark_list[2],       0.20 ],  # "Landmark3"
		[ global.intersection_list[9],  0.20 ],  # "DecisionPillar10"
		[ global.landmark_list[10],      0.20 ],  # "Landmark12
		[ global.landmark_list[11],      0.20 ],  # "Landmark13
		[ global.intersection_list[4],  0.20 ]   # "DecisionPillar5"
	],
	global.intersection_list[6]: [  # "DecisionPillar7"
		[ global.intersection_list[14], 0.33 ],  # "DecisionPillar15"
		[ global.intersection_list[7],  0.33 ],  # "DecisionPillar8"
		[ global.intersection_list[9],  0.33 ]   # "DecisionPillar10"
	],
	global.intersection_list[7]: [  # "DecisionPillar8"
		[ global.intersection_list[1],  0.25 ],  # "DecisionPillar2"
		[ global.intersection_list[6],  0.25 ],  # "DecisionPillar7"
		[ global.intersection_list[8],  0.25 ]  # "DecisionPillar9"
	],
	global.intersection_list[8]: [  # "DecisionPillar9"
		[ global.intersection_list[7],  0.33 ],  # "DecisionPillar8"
		[ global.intersection_list[15], 0.33 ],  # "DecisionPillar16"
		[ global.landmark_list[6],       0.33 ]   # "Landmark8"
	],
	global.intersection_list[9]: [  # "DecisionPillar10"
		[ global.landmark_list[11],      0.25 ],  # "Landmark13
		[ global.intersection_list[10], 0.25 ],  # "DecisionPillar11"
		[ global.intersection_list[6],  0.25 ],  # "DecisionPillar7"
		[ global.intersection_list[5],  0.25 ]   # "DecisionPillar6"
	],
	global.intersection_list[10]: [ # "DecisionPillar11"
		[ global.intersection_list[9],  0.33 ],  # "DecisionPillar10"
		[ global.landmark_list[4],       0.33 ],  # "Landmark6"
		[ global.landmark_list[3],       0.33 ]   # "Landmark4"
	],
	global.intersection_list[11]: [ # "DecisionPillar12"
		[ global.intersection_list[15], 0.25 ],  # "DecisionPillar16"
		[ global.intersection_list[16], 0.25 ],  # "DecisionPillar17"
		[ global.intersection_list[13], 0.25 ],  # "DecisionPillar14"
		[ global.landmark_list[0],       0.25 ]   # "Landmark"
	],
	global.intersection_list[12]: [ # "DecisionPillar13"
		[ global.landmark_list[7],       0.33 ],  # "Landmark9"
		[ global.landmark_list[8],       0.33 ],  # "Landmark10"
		[ global.intersection_list[16],  0.33 ]   # "DecisionPillar17"
	],
	global.intersection_list[13]: [ # "DecisionPillar14"
		[ global.intersection_list[16], 0.33 ],  # "DecisionPillar17"
		[ global.intersection_list[11], 0.33 ],  # "DecisionPillar12"
		[ global.landmark_list[0],       0.33 ]   # "Landmark"
	],
	global.intersection_list[14]: [ # "DecisionPillar15"
		[ global.intersection_list[1],  0.25 ],  # "DecisionPillar2"
		[ global.intersection_list[6],  0.25 ],  # "DecisionPillar7"
		[ global.intersection_list[4],  0.25 ],  # "DecisionPillar5"
		[ global.intersection_list[16], 0.25 ]   # "DecisionPillar17"
	],
	global.intersection_list[15]: [ # "DecisionPillar16"
		[ global.intersection_list[8],  0.25 ],  # "DecisionPillar9"
		[ global.intersection_list[11], 0.25 ],  # "DecisionPillar12"
		[ global.intersection_list[0],  0.25 ],  # "DecisionPillar"
		[ global.landmark_list[9],       0.25 ]   # "Landmark11
	],
	global.intersection_list[16]: [ # "DecisionPillar17"
		[ global.intersection_list[12], 0.25 ],  # "DecisionPillar13"
		[ global.intersection_list[13], 0.25 ],  # "DecisionPillar14"
		[ global.intersection_list[14], 0.25 ],  # "DecisionPillar15"
		[ global.intersection_list[11], 0.25 ]   # "DecisionPillar12"
	],

	# Landmarks
	global.landmark_list[0]: [ # "Landmark"
		[ global.intersection_list[11], 0.50 ],  # "DecisionPillar12"
		[ global.intersection_list[13], 0.50 ]   # "DecisionPillar14"
	],
	global.landmark_list[1]: [ # "Landmark2"
		[ global.intersection_list[3],  1.00 ]   # "DecisionPillar4"
	],
	global.landmark_list[2]: [ # "Landmark3"
		[ global.intersection_list[5],  1.00 ]   # "DecisionPillar6"
	],
	global.landmark_list[3]: [ # "Landmark4"
		[ global.intersection_list[10], 1.00 ]   # "DecisionPillar11"
	],
	global.landmark_list[4]: [ # "Landmark6"
		[ global.intersection_list[10], 1.00 ]   # "DecisionPillar11"
	],
	global.landmark_list[5]: [ # "Landmark7"
		[ global.intersection_list[2],  1.00 ]   # "DecisionPillar3"
	],
	global.landmark_list[6]: [ # "Landmark8"
		[ global.intersection_list[8],  0.50 ]  # "DecisionPillar9"
	],
	global.landmark_list[7]: [ # "Landmark9"
		[ global.intersection_list[12], 1.00 ]   # "DecisionPillar13"
	],
	global.landmark_list[8]: [ # "Landmark10"
		[ global.intersection_list[12], 1.00 ]   # "DecisionPillar13"
	],
	global.landmark_list[9]: [ # "Landmark11
		[ global.intersection_list[0],  0.50 ],  # "DecisionPillar"
		[ global.intersection_list[15], 0.50 ]   # "DecisionPillar16"
	],
	global.landmark_list[10]: [ # "Landmark12
		[ global.intersection_list[5],  1.00 ]   # "DecisionPillar6"
	],
	global.landmark_list[11]: [ # "Landmark13
		[ global.intersection_list[5],  0.50 ],  # "DecisionPillar6"
		[ global.intersection_list[9],  0.50 ]   # "DecisionPillar10"
	]
}
	export_full_graph()
	for i in range(global.landmark_list.size()):
		var cb = Callable(self, "onNodeVisited")
		global.landmark_list[i].connect("landmarkNumber", cb)
	for i in range(global.intersection_list.size()): 
		var cb = Callable(self, "onNodeVisited")
		global.intersection_list[i].connect("whichIntersection", cb)
	

func onNodeVisited(node):
	var redundant = false
	if lastNodeVisited != null:
		#Populating transition_counts
		var from_dict = transition_counts.get(lastNodeVisited, {}) #Return the lastNodeVisited data or return a {} otherwise
		from_dict[node] = from_dict.get(node, 0) + 1 #Updating Transition Counts
		transition_counts[lastNodeVisited] = from_dict #Actual population
	
	var prev_feats = _features_for_origin(lastNodeVisited)
	emit_signal("prediction", lastNodeVisited, node, prev_feats, halt)
	tempNodeList.clear()
	lastNodeVisited = node
	if not halt:
#		last_visit_time[node] = OS.get_ticks_msec()
		totalPredictions += 1
		penaltyExploitReversal()
		nextNodePredicted = decidePath(lastNodeVisited)
		enemy.global_position = nextNodePredicted.global_position
		print(lastNodeVisited.name, "->", nextNodePredicted.name)
		emit_signal("accuracy", lastNodeVisited, nextNodePredicted)
	

func decidePath(node):
	var index = 0
	var predictedNode = null
	if nodeDictionary.has(node):
		var nodeList = nodeDictionary.get(node)
		for i in range(len(nodeList)):
			print(nodeList[i][0].name)
			tempNodeList.append([nodeList[i][0], 0, 0, 0, 0])

		nodeList = normalizeProbabilities(
			amountOfTimesVisistedWeightage(
			playerDistancerWeightage(
			playerVectorWeightage(
			transitionFrequencyWeightage(nodeList, node)))))
		
		var sum = 0
		var rng = RandomNumberGenerator.new()
		rng.randomize()
		var decider = rng.randf()
		for i in range(nodeList.size()):
			sum += nodeList[i][1]
			if decider <= sum:
				return nodeList[i][0]
		return nodeList[0][0]
	return "Incorrect Node Given"
	
## Basic Pattern Recognition
func transitionFrequencyWeightage(nodeList: Array, origin: Node) -> Array:
	var from_dict: Dictionary = transition_counts.get(origin, {})
	for i in range(len(nodeList)):
		var target = nodeList[i][0]
		var count  = from_dict.get(target, 0)
		nodeList[i][1] += count * exploit
		tempNodeList[i][1] = nodeList[i][1]
	return normalizeProbabilities(nodeList)


func amountOfTimesVisistedWeightage(nodeList: Array):
	for i in range(len(nodeList)):
		if nodeList[i][0] in global.landmark_list:
			var index = global.landmark_list.find(nodeList[i][0])
			var visits = global.landmark_visited_count[index]
			if visits == null:
				visits = 0
			nodeList[i][1] -= visits * penalty
		elif nodeList[i][0] in global.intersection_list:
			var index = global.intersection_list.find(nodeList[i][0])
			var visits = global.interesection_visited_count[index]
			if visits == null:
				visits = 0
			nodeList[i][1] -= visits * penalty
		tempNodeList[i][4] = nodeList[i][1]
	return normalizeProbabilities(nodeList)


func playerDistancerWeightage(nodeList: Array, data = false) -> Array:
	player_pos = player.global_position
	var distance = sqrt((nodeList[0][0].global_position.x - player_pos.x)**2 + (nodeList[0][0].global_position.y - player_pos.y)**2)
	var index = 0
	tempNodeList[0][3] = 1.0/(1.0+distance)
	for i in range(1, nodeList.size()):
		var distance2 = sqrt((nodeList[i][0].global_position.x - player_pos.x)**2 + (nodeList[i][0].global_position.y - player_pos.y)**2)
		tempNodeList[i][3] = 1.0/(1.0+distance2)
		if (distance2 < distance):
			distance = distance2
			index = i
	nodeList[index][1] += 0.25
	return normalizeProbabilities(nodeList)


##Using dot product formula where a * b = |a||b|cos(theta), assuming the following code in datalogger:
func playerVectorWeightage(nodeList: Array) -> Array:
	player_vector = player.move_vector * player.speed
	var lm_to_player_vector = (Vector2(nodeList[0][0].global_position.x, nodeList[0][0].global_position.y) - player_pos)
	var minimum_angle = ((player_vector.x * lm_to_player_vector.x) + (player_vector.y*lm_to_player_vector.y)) / (sqrt(player_vector.x ** 2 + player_vector.y ** 2) * sqrt(lm_to_player_vector.x ** 2 + lm_to_player_vector.y ** 2))
	minimum_angle = clamp(minimum_angle, -1.00, 1.00)
	tempNodeList[0][2] = minimum_angle if minimum_angle != null else 0
	minimum_angle = rad_to_deg(acos(minimum_angle))
	var index = 0
	for i in range(1, nodeList.size()):
		lm_to_player_vector = (Vector2(nodeList[i][0].global_position.x, nodeList[i][0].global_position.y) - player_pos)
		var current_angle = ((player_vector.x * lm_to_player_vector.x) + (player_vector.y*lm_to_player_vector.y)) / (sqrt(player_vector.x ** 2 + player_vector.y ** 2) * sqrt(lm_to_player_vector.x ** 2 + lm_to_player_vector.y ** 2))
		current_angle = clamp(current_angle, -1.00, 1.00)
		tempNodeList[i][2] = current_angle if current_angle != null else 0
		current_angle = rad_to_deg(acos(current_angle))
		if current_angle < minimum_angle:
			minimum_angle = current_angle
			index = i
	nodeList[index][1] += 0.50
	return normalizeProbabilities(nodeList)


## If a Landmark, (dead end) is was just reached, 
#func recencyWeightageLandmark(node: Node, now_ms: int) -> void:
##	var now_ms = OS.get_ticks_msec()
#	for i in nodeDictionary.keys():
#		for j in nodeDictionary.get(i):
#			if j[0] in global.landmark_list:
#				var index = global.landmark_list.find(j[0])
#				if index >= 0:
#					var dt = (now_ms - last_visit_time[index]) / 1000.0
#					var decay = clamp(dt / 10.0, 0.1, 1.0)
#					j[1] *= decay
#		normalizeProbabilities(nodeDictionary.get(i))


#Takes the Nodes that are being pointed to to normalize them so that they add up to 1
func normalizeProbabilities(nodeList: Array) -> Array:
	var sum = 0
	for i in range(nodeList.size()):
		if nodeList[i][1] <= 0:
			nodeList[i][1] = 0.05
		sum += nodeList[i][1]
	
	for i in range(nodeList.size()):
		nodeList[i][1] = nodeList[i][1]/sum
	return nodeList

"""Function ideas: If player is coming from up, and worked their way down, it is less likely they will go up again.
	Second order Markov Chain, Monitoring Last Nodes
	Pattern Recognition -> Monitor which node PAIR interactions happen more frequently and boost them
	Machine learning -> Learn data over multiple play-throughs using current dimensions
	Check which nodes are referenced more and boost them, for example decision pillar 2 has a lot of nodes connecting to it, so boost that value more
	Figure out more ways to recognize patterns and player behaviour, making and training neural net, etc
	Make it able to guess 2 nodes/ 3 nodes in advance
	Use A* or Djistrika's for the enemy to simulate travel times"""
		
