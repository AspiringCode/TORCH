extends Node

@export var player_path: NodePath
@export var enemy_path: NodePath
@export var algorithm_path: NodePath

@onready var player = get_node(player_path) as CharacterBody2D
@onready var enemy = get_node(enemy_path)  as CharacterBody2D
@onready var snailAlgo = get_node(algorithm_path) as Node


const OUTFILE = "user://player_data.csv"
const OUTFILE2 = "user://gru_test_data.csv"
const LM_GROUP = "Landmark"
const ITS_GROUP = "Intersections"
const K_TURNS = 3  # same as Python SEQ_LEN

var seq_window  : Array = []      # last SEQ_LEN prev node IDs
var feat_window : Array = []      # last SEQ_LEN feature vectors (Array[float] length 5)
var _accum_time = 0
var file_accessor
var gru_access
var landmarks = []
var visited_flags = []
var intersections = []
var intersections_visited = []
var predictedNode = null
var append = false
var featureList = ""
var last_k_nodes = ""
var counter = 0
var sliding_window = []
var sliding_features = []

func _write_csv_line(arr: Array, sep: String = ",", file_access: FileAccess = file_accessor) -> void:
	var line = ""
	for i in range(arr.size()):
		line += str(arr[i])
		if i < arr.size() - 1:
			line += sep
	file_access.store_line(line)

func calculateAccuracy(lastNode, nextNode):
	if predictedNode == lastNode:
		global.correctPredictions += 1
	print(global.correctPredictions, global.totalPredictions)
	predictedNode = nextNode

func featureCompilation(lastNode, nodeVisited, nodeListVals, halt):
	if lastNode != null:
		print("in feat comp, visited = " + nodeVisited.name)
		var list = []
		for i in range(len(nodeListVals)):
			list.append(nodeListVals[i][0])
		var index = list.find(nodeVisited)
		print(index)
		var x = nodeListVals[index][0]
		last_k_nodes += (x.name.replace("Landmark", "") if "Landmark" in x else str(int(x.name.replace("DecisionPillar", "")) + len(landmarks))) + ("" if sliding_window.size() == 2 else ",")
		var tempList = ""
		for i in range(1,5):
			tempList += (str(nodeListVals[index][i])+ ",")
		tempList += "1" if halt else "0"
		tempList += "" if sliding_window.size() == 2 else ","
		featureList += tempList
		
		sliding_window.append((x.name.replace("Landmark", "") if "Landmark" in x else str(int(x.name.replace("DecisionPillar", "")) + len(landmarks))))
		sliding_features.append(tempList)
		
		if sliding_window.size() == K_TURNS:
			_write_csv_line([
			'"' + last_k_nodes  + '"',
 			'"' + featureList    + '"',
			nodeVisited.name.replace("Landmark", "") if "Landmark" in x else str(int(nodeVisited.name.replace("DecisionPillar", "")) + len(landmarks))
			], ",", gru_access)
			last_k_nodes = "" + sliding_window[1] + "," + sliding_window[2] + ","
			featureList = "" + sliding_features[1] + "," + sliding_features[2] + ","
			sliding_window.pop_front()
			sliding_features.pop_front()
	if lastNode == null:
		var x = nodeVisited
		last_k_nodes += (x.name.replace("Landmark", "") if "Landmark" in x else str(int(x.name.replace("DecisionPillar", "")) + len(landmarks))) + ","
		featureList += "0,0,0,0,0,"
		sliding_window.append(last_k_nodes)
		sliding_features.append(featureList)


func _ready() -> void:
	snailAlgo.connect("accuracy", Callable(self, "calculateAccuracy"))
	snailAlgo.connect("prediction", Callable(self, "featureCompilation"))
	file_accessor = FileAccess.open(OUTFILE, FileAccess.WRITE)
	var exists = FileAccess.file_exists(OUTFILE2)
	# READ_WRITE fails (null) when the file does not exist yet, i.e. on a fresh install
	gru_access = FileAccess.open(OUTFILE2, FileAccess.READ_WRITE if exists else FileAccess.WRITE)
	if exists:
		# move the write-head to EOF so we append new lines
		gru_access.seek_end() 
	else:
		# first run: write the header
		var gru_header = ["node_seq", "feat_seq", "label"]
		_write_csv_line(gru_header, ",", gru_access)

	
	# gather & sort landmarks
	landmarks = get_tree().get_nodes_in_group(LM_GROUP)
	intersections = get_tree().get_nodes_in_group(ITS_GROUP)
	landmarks.sort_custom(func(a, b):
		return a.name.naturalnocasecmp_to(b.name) < 0)
	intersections.sort_custom(func(a, b):
		return a.name.naturalnocasecmp_to(b.name) < 0)
	visited_flags.resize(landmarks.size())
	intersections_visited.resize(intersections.size())
	global.landmark_list = landmarks
	global.intersection_list = intersections
	global.interesection_visited_count = intersections_visited
	global.landmark_visited_count = visited_flags

	var header = [
		"PlayerX", "PlayerY",
		"PlayerVelX", "PlayerVelY",
		"EnemyDistanceFromPlayer"
	]
	for i in range(landmarks.size()):
		var nm = landmarks[i].name
		header.append("LandmarkVisited_%d_%s" % [i+1, nm])
		header.append("DistFromLandmark_%d"   % (i+1))
		var cb = Callable(self, "_on_landmark_visited").bind(i)
		landmarks[i].connect("visited", cb)

	for i in range(intersections.size()):
		var nm = intersections[i].name
		header.append("IntersectionVisited_%d_%s"    % [i+1, nm])
		header.append("DistFromIntersection_%d"      % (i+1))
		var cb1 = Callable(self, "_on_intersection_visited").bind(i)
		intersections[i].connect("intersectionVisited", cb1)
	header.append("Correct")
	header.append("Total")
	_write_csv_line(header)


func _on_landmark_visited(index: int) -> void:
	if not visited_flags[index]:
		visited_flags[index] = 1
	else:
		visited_flags[index] += 1
	global.landmark_visited_count = visited_flags


func _on_intersection_visited(index: int) -> void:
	if not intersections_visited[index]:
		intersections_visited[index] = 1
	else:
		intersections_visited[index] += 1
	global.interesection_visited_count = intersections_visited


func _physics_process(delta: float) -> void:
	_accum_time += delta
	if _accum_time >= 1:
		_accum_time -= 1 
		if not player or not is_instance_valid(enemy):
			return

		# player pos & vel
		var pos = player.global_position
		var vel = player.move_vector * player.speed

		# enemy‑player distance
		var enemy_pos = enemy.global_position
		var dx = pos.x - enemy_pos.x
		var dy = pos.y - enemy_pos.y
		var enemy_dist = sqrt(dx*dx + dy*dy)

		# build row
		var row = []
		row.append(pos.x)
		row.append(pos.y)
		row.append(vel.x)
		row.append(vel.y)
		row.append(enemy_dist)

		# landmarks
		for i in range(landmarks.size()):
			var lm_pos = (landmarks[i] as Node2D).global_position
			var manh = abs(pos.x - lm_pos.x) + abs(pos.y - lm_pos.y)
			row.append(visited_flags[i])
			row.append(manh)

		# intersections
		for i in range(intersections.size()):
			var ipos = (intersections[i] as Node2D).global_position
			var imanh = abs(pos.x - ipos.x) + abs(pos.y - ipos.y)
			row.append(intersections_visited[i])
			row.append(imanh)
		row.append(global.correctPredictions)
		row.append(global.totalPredictions)
		
		_write_csv_line(row)
