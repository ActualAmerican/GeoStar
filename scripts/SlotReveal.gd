extends PanelContainer

signal reveal_complete(round_payload: Dictionary)

const SPIN_TICK_INTERVAL: float = 0.08
const BUCKET_RULES: Dictionary = {
	"Green": {
		"label": "Easy",
		"role": "Regional easy",
		"allowed_tags": ["us_major"],
		"min_delta": 4200.0,
		"max_delta": 20000.0,
		"min_pair_distance": 900.0,
		"max_pair_distance": 5200.0,
		"bonus_multiplier": 0.0,
	},
	"Blue": {
		"label": "Balanced",
		"role": "Continental balance",
		"allowed_tags": ["us_major", "world_capital"],
		"min_delta": 2400.0,
		"max_delta": 6200.0,
		"min_pair_distance": 1200.0,
		"max_pair_distance": 9000.0,
		"bonus_multiplier": 0.15,
	},
	"Purple": {
		"label": "Global",
		"role": "World capitals",
		"allowed_tags": ["world_capital", "familiar_world"],
		"min_delta": 1100.0,
		"max_delta": 2800.0,
		"min_pair_distance": 2200.0,
		"max_pair_distance": 12500.0,
		"bonus_multiplier": 0.35,
	},
	"Red": {
		"label": "Risk",
		"role": "Deceptive layouts",
		"allowed_tags": ["world_capital", "familiar_world"],
		"min_delta": 300.0,
		"max_delta": 1200.0,
		"min_pair_distance": 3200.0,
		"max_pair_distance": 12500.0,
		"bonus_multiplier": 0.60,
	},
	"Gold": {
		"label": "Wildcard",
		"role": "Curated tricky bonus",
		"allowed_tags": ["gold"],
		"min_delta": 900.0,
		"max_delta": 4200.0,
		"min_pair_distance": 1800.0,
		"max_pair_distance": 14000.0,
		"bonus_multiplier": 1.0,
	},
}
const CITIES: Array[Dictionary] = [
	{"name": "New York", "country": "United States", "lat": 40.7128, "lon": -74.0060, "tags": ["us_major", "familiar_world", "gold"]},
	{"name": "Los Angeles", "country": "United States", "lat": 34.0522, "lon": -118.2437, "tags": ["us_major", "familiar_world", "gold"]},
	{"name": "Chicago", "country": "United States", "lat": 41.8781, "lon": -87.6298, "tags": ["us_major"]},
	{"name": "Miami", "country": "United States", "lat": 25.7617, "lon": -80.1918, "tags": ["us_major"]},
	{"name": "London", "country": "United Kingdom", "lat": 51.5074, "lon": -0.1278, "tags": ["world_capital", "familiar_world", "gold"]},
	{"name": "Paris", "country": "France", "lat": 48.8566, "lon": 2.3522, "tags": ["world_capital", "familiar_world", "gold"]},
	{"name": "Tokyo", "country": "Japan", "lat": 35.6762, "lon": 139.6503, "tags": ["world_capital", "familiar_world", "gold"]},
	{"name": "Sydney", "country": "Australia", "lat": -33.8688, "lon": 151.2093, "tags": ["familiar_world", "gold"]},
	{"name": "Rio de Janeiro", "country": "Brazil", "lat": -22.9068, "lon": -43.1729, "tags": ["familiar_world", "gold"]},
	{"name": "Cape Town", "country": "South Africa", "lat": -33.9249, "lon": 18.4241, "tags": ["familiar_world"]},
	{"name": "Cairo", "country": "Egypt", "lat": 30.0444, "lon": 31.2357, "tags": ["world_capital", "familiar_world"]},
	{"name": "Moscow", "country": "Russia", "lat": 55.7558, "lon": 37.6173, "tags": ["world_capital", "familiar_world"]},
]
const SPIN_STATUS: Array[String] = [
	"Spinning route drums...",
	"Shuffling destination tiles...",
	"Locking travel cards...",
	"Settling long-haul reels...",
]
const FLAVOR_STRIPS: Dictionary = {
	"Green": ["Regional", "Close Call", "US Routes", "Familiar"],
	"Blue": ["Balanced", "Continental", "Cross-State", "Broader"],
	"Purple": ["Global", "Capitals", "Long Haul", "World"],
	"Red": ["Risk", "Deceptive", "Split Map", "Odd Angles"],
	"Gold": ["Wildcard", "Bonus", "Curated", "Tricky"],
}

@onready var header_label: Label = $RevealCardMargin/RevealVBox/HeaderLabel
@onready var summary_label: Label = $RevealCardMargin/RevealVBox/SummaryLabel
@onready var cabinet_status_label: Label = $RevealCardMargin/RevealVBox/CabinetPanel/CabinetMargin/CabinetVBox/CabinetStatusLabel
@onready var cabinet_header_label: Label = $RevealCardMargin/RevealVBox/CabinetPanel/CabinetMargin/CabinetVBox/MachineFrame/MachineMargin/MachineVBox/CabinetHeader
@onready var reel_left_value_label: Label = $RevealCardMargin/RevealVBox/CabinetPanel/CabinetMargin/CabinetVBox/MachineFrame/MachineMargin/MachineVBox/SharedReels/ReelLeft/Margin/VBox/Value
@onready var reel_middle_value_label: Label = $RevealCardMargin/RevealVBox/CabinetPanel/CabinetMargin/CabinetVBox/MachineFrame/MachineMargin/MachineVBox/SharedReels/ReelMiddle/Margin/VBox/Value
@onready var reel_right_value_label: Label = $RevealCardMargin/RevealVBox/CabinetPanel/CabinetMargin/CabinetVBox/MachineFrame/MachineMargin/MachineVBox/SharedReels/ReelRight/Margin/VBox/Value
@onready var pair_a_result_label: Label = $RevealCardMargin/RevealVBox/CabinetPanel/CabinetMargin/CabinetVBox/MachineFrame/MachineMargin/MachineVBox/ResultRow/PairAPanel/Margin/VBox/Value
@onready var pair_b_result_label: Label = $RevealCardMargin/RevealVBox/CabinetPanel/CabinetMargin/CabinetVBox/MachineFrame/MachineMargin/MachineVBox/ResultRow/PairBPanel/Margin/VBox/Value
@onready var spin_button: Button = $RevealCardMargin/RevealVBox/CabinetPanel/CabinetMargin/CabinetVBox/ControlsRow/SpinButton
@onready var stop_left_button: Button = $RevealCardMargin/RevealVBox/CabinetPanel/CabinetMargin/CabinetVBox/ControlsRow/StopLeftButton
@onready var stop_middle_button: Button = $RevealCardMargin/RevealVBox/CabinetPanel/CabinetMargin/CabinetVBox/ControlsRow/StopMiddleButton
@onready var stop_right_button: Button = $RevealCardMargin/RevealVBox/CabinetPanel/CabinetMargin/CabinetVBox/ControlsRow/StopRightButton
@onready var spin_timer: Timer = $SpinTimer

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var current_bucket_id: String = ""
var current_round: Dictionary = {}
var pair_a_candidates: Array[Dictionary] = []
var pair_b_candidates: Array[Dictionary] = []
var flavor_candidates: Array[String] = []
var reel_indices: Array[int] = [0, 0, 0]
var reel_locked: Array[bool] = [false, false, false]
var is_spinning: bool = false
var recent_location_names: Array[String] = []


func _ready() -> void:
	rng.randomize()
	spin_button.pressed.connect(_on_spin_pressed)
	stop_left_button.pressed.connect(_on_stop_pressed.bind(0))
	stop_middle_button.pressed.connect(_on_stop_pressed.bind(1))
	stop_right_button.pressed.connect(_on_stop_pressed.bind(2))
	spin_timer.timeout.connect(_on_spin_timer_timeout)
	reset_view()


func begin_reveal(bucket_id: String) -> void:
	current_bucket_id = bucket_id
	current_round.clear()
	pair_a_candidates = _build_candidate_pool(bucket_id)
	pair_b_candidates = _build_candidate_pool(bucket_id)
	flavor_candidates = _get_flavor_strip(bucket_id)
	reel_indices = [0, 0, 0]
	reel_locked = [false, false, false]
	is_spinning = false
	var rules: Dictionary = BUCKET_RULES.get(bucket_id, {}) as Dictionary
	header_label.text = "%s Slots" % String(rules.get("label", bucket_id))
	summary_label.text = String(rules.get("role", "Resolve the matchup"))
	cabinet_header_label.text = "%s MACHINE" % String(rules.get("label", bucket_id)).to_upper()
	cabinet_status_label.text = "Press Spin, then stop the three reels with timing."
	spin_button.disabled = false
	spin_button.text = "Spin"
	stop_left_button.disabled = true
	stop_middle_button.disabled = true
	stop_right_button.disabled = true
	reel_left_value_label.text = "Ready"
	reel_middle_value_label.text = "Pair A"
	reel_right_value_label.text = "Pair B"
	pair_a_result_label.text = "Spin to load Pair A"
	pair_b_result_label.text = "Spin to load Pair B"


func reset_view() -> void:
	spin_timer.stop()
	current_bucket_id = ""
	current_round.clear()
	pair_a_candidates.clear()
	pair_b_candidates.clear()
	flavor_candidates.clear()
	reel_indices = [0, 0, 0]
	reel_locked = [false, false, false]
	is_spinning = false
	header_label.text = "Route Slots"
	summary_label.text = "Awaiting pachinko result"
	cabinet_status_label.text = "Press Spin to resolve the matchup."
	cabinet_header_label.text = "BUCKET SLOT CABINET"
	spin_button.disabled = true
	spin_button.text = "Spin"
	stop_left_button.disabled = true
	stop_middle_button.disabled = true
	stop_right_button.disabled = true
	reel_left_value_label.text = "--"
	reel_middle_value_label.text = "--"
	reel_right_value_label.text = "--"
	pair_a_result_label.text = "Pair A pending"
	pair_b_result_label.text = "Pair B pending"


func get_pair_text(pair_key: String) -> String:
	if current_round.is_empty():
		return ""
	var pair: Array = current_round[pair_key] as Array
	return _format_pair(pair)


func _on_spin_pressed() -> void:
	if current_bucket_id == "" or pair_a_candidates.is_empty() or pair_b_candidates.is_empty():
		return
	reel_locked = [false, false, false]
	is_spinning = true
	spin_button.disabled = true
	spin_button.text = "Spinning..."
	cabinet_status_label.text = SPIN_STATUS[0]
	stop_left_button.disabled = false
	stop_middle_button.disabled = false
	stop_right_button.disabled = false
	pair_a_result_label.text = "Catching Pair A..."
	pair_b_result_label.text = "Catching Pair B..."
	spin_timer.start(SPIN_TICK_INTERVAL)


func _on_stop_pressed(reel_index: int) -> void:
	if not is_spinning or reel_locked[reel_index]:
		return
	reel_locked[reel_index] = true
	if reel_index == 0:
		stop_left_button.disabled = true
	elif reel_index == 1:
		stop_middle_button.disabled = true
	else:
		stop_right_button.disabled = true
	if reel_locked[1]:
		var pair_a_entry: Dictionary = pair_a_candidates[reel_indices[1]] as Dictionary
		pair_a_result_label.text = _format_pair(pair_a_entry["pair"] as Array)
	if reel_locked[2]:
		var pair_b_entry: Dictionary = pair_b_candidates[reel_indices[2]] as Dictionary
		pair_b_result_label.text = _format_pair(pair_b_entry["pair"] as Array)
	if reel_locked[0] and reel_locked[1] and reel_locked[2]:
		_finalize_spin()


func _on_spin_timer_timeout() -> void:
	var status_index: int = int(Time.get_ticks_msec() / 110) % SPIN_STATUS.size()
	cabinet_status_label.text = SPIN_STATUS[status_index]
	if not reel_locked[0]:
		reel_indices[0] = (reel_indices[0] + 1) % flavor_candidates.size()
		reel_left_value_label.text = flavor_candidates[reel_indices[0]]
	if not reel_locked[1]:
		reel_indices[1] = (reel_indices[1] + 1) % pair_a_candidates.size()
		var pair_a_entry: Dictionary = pair_a_candidates[reel_indices[1]] as Dictionary
		reel_middle_value_label.text = _format_pair(pair_a_entry["pair"] as Array)
	if not reel_locked[2]:
		reel_indices[2] = (reel_indices[2] + 1) % pair_b_candidates.size()
		var pair_b_entry: Dictionary = pair_b_candidates[reel_indices[2]] as Dictionary
		reel_right_value_label.text = _format_pair(pair_b_entry["pair"] as Array)


func _finalize_spin() -> void:
	spin_timer.stop()
	is_spinning = false
	var pair_a_entry: Dictionary = pair_a_candidates[reel_indices[1]] as Dictionary
	var pair_b_entry: Dictionary = pair_b_candidates[reel_indices[2]] as Dictionary
	var pair_a: Array = pair_a_entry["pair"] as Array
	var pair_b: Array = pair_b_entry["pair"] as Array
	var distance_a: float = float(pair_a_entry["distance"])
	var distance_b: float = float(pair_b_entry["distance"])
	var rules: Dictionary = BUCKET_RULES[current_bucket_id] as Dictionary
	var correct_choice: String = "B"
	if distance_a > distance_b:
		correct_choice = "A"
	current_round = {
		"bucket_id": current_bucket_id,
		"bucket_label": String(rules["label"]),
		"difficulty_band": String(rules["role"]),
		"source_tags": (rules["allowed_tags"] as Array).duplicate(),
		"bonus_multiplier": float(rules["bonus_multiplier"]),
		"pair_a": pair_a,
		"pair_b": pair_b,
		"pair_a_distance": distance_a,
		"pair_b_distance": distance_b,
		"correct_choice": correct_choice,
		"slot_flavor": flavor_candidates[reel_indices[0]],
	}
	spin_button.text = "Locked"
	stop_left_button.disabled = true
	stop_middle_button.disabled = true
	stop_right_button.disabled = true
	cabinet_status_label.text = "Machine locked. Choose your wager."
	pair_a_result_label.text = _format_pair(pair_a)
	pair_b_result_label.text = _format_pair(pair_b)
	reveal_complete.emit(current_round.duplicate(true))


func _build_candidate_pool(bucket: String) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	var attempts: int = 0
	while candidates.size() < 5 and attempts < 800:
		var round_candidate: Dictionary = _generate_round_for_bucket(bucket)
		var pair_key: String = _format_pair(round_candidate["pair_a"] as Array)
		var pair_distance: float = float(round_candidate["pair_a_distance"])
		var use_pair: Array = round_candidate["pair_a"] as Array
		if rng.randi_range(0, 1) == 1:
			pair_key = _format_pair(round_candidate["pair_b"] as Array)
			pair_distance = float(round_candidate["pair_b_distance"])
			use_pair = round_candidate["pair_b"] as Array
		var duplicate_found: bool = false
		for existing in candidates:
			var existing_dict: Dictionary = existing as Dictionary
			if String(existing_dict["key"]) == pair_key:
				duplicate_found = true
				break
		if not duplicate_found:
			candidates.append({
				"key": pair_key,
				"pair": use_pair,
				"distance": pair_distance,
			})
		attempts += 1
	if candidates.size() < 3:
		var fallback_round: Dictionary = _fallback_round(bucket, BUCKET_RULES[bucket] as Dictionary)
		candidates.append({"key": _format_pair(fallback_round["pair_a"] as Array), "pair": fallback_round["pair_a"], "distance": fallback_round["pair_a_distance"]})
		candidates.append({"key": _format_pair(fallback_round["pair_b"] as Array), "pair": fallback_round["pair_b"], "distance": fallback_round["pair_b_distance"]})
	return candidates


func _get_flavor_strip(bucket: String) -> Array[String]:
	var values: Array[String] = []
	var source: Array = FLAVOR_STRIPS.get(bucket, ["Route", "Route", "Route", "Route"]) as Array
	for entry in source:
		values.append(String(entry))
	return values


func _generate_round_for_bucket(bucket: String) -> Dictionary:
	var rules: Dictionary = BUCKET_RULES[bucket] as Dictionary
	var allowed_tags: Array = rules["allowed_tags"] as Array
	var min_delta: float = float(rules["min_delta"])
	var max_delta: float = float(rules["max_delta"])
	var min_pair_distance: float = float(rules["min_pair_distance"])
	var max_pair_distance: float = float(rules["max_pair_distance"])
	var bonus_multiplier: float = float(rules["bonus_multiplier"])
	var pool: Array[Dictionary] = _get_city_pool_for_tags(allowed_tags)
	var attempts: int = 0
	while attempts < 500:
		var picks: Array[Dictionary] = _pick_unique_cities(pool, 4)
		if picks.size() < 4:
			break
		var pair_a: Array = [picks[0], picks[1]]
		var pair_b: Array = [picks[2], picks[3]]
		var distance_a: float = _great_circle_km(pair_a[0], pair_a[1])
		var distance_b: float = _great_circle_km(pair_b[0], pair_b[1])
		var delta: float = abs(distance_a - distance_b)
		if distance_a < min_pair_distance or distance_b < min_pair_distance:
			attempts += 1
			continue
		if distance_a > max_pair_distance or distance_b > max_pair_distance:
			attempts += 1
			continue
		if delta < min_delta or delta > max_delta:
			attempts += 1
			continue
		if _round_uses_recent_locations(pair_a, pair_b) and attempts < 360:
			attempts += 1
			continue
		_register_recent_locations(pair_a, pair_b)
		var correct_choice: String = "B"
		if distance_a > distance_b:
			correct_choice = "A"
		return {
			"bucket_id": bucket,
			"bucket_label": String(rules["label"]),
			"difficulty_band": String(rules["role"]),
			"source_tags": allowed_tags.duplicate(),
			"bonus_multiplier": bonus_multiplier,
			"pair_a": pair_a,
			"pair_b": pair_b,
			"pair_a_distance": distance_a,
			"pair_b_distance": distance_b,
			"correct_choice": correct_choice,
		}
	return _fallback_round(bucket, rules)


func _fallback_round(bucket: String, rules: Dictionary) -> Dictionary:
	var distance_a: float = _great_circle_km(CITIES[0], CITIES[1])
	var distance_b: float = _great_circle_km(CITIES[2], CITIES[3])
	var correct_choice: String = "B"
	if distance_a > distance_b:
		correct_choice = "A"
	return {
		"bucket_id": bucket,
		"bucket_label": String(rules["label"]),
		"difficulty_band": String(rules["role"]),
		"source_tags": (rules["allowed_tags"] as Array).duplicate(),
		"bonus_multiplier": float(rules["bonus_multiplier"]),
		"pair_a": [CITIES[0], CITIES[1]],
		"pair_b": [CITIES[2], CITIES[3]],
		"pair_a_distance": distance_a,
		"pair_b_distance": distance_b,
		"correct_choice": correct_choice,
	}


func _pick_unique_cities(pool: Array[Dictionary], count: int) -> Array[Dictionary]:
	var available: Array[Dictionary] = pool.duplicate()
	var picks: Array[Dictionary] = []
	if available.size() < count:
		return picks
	for _unused in range(count):
		var pick_index: int = rng.randi_range(0, available.size() - 1)
		picks.append(available[pick_index])
		available.remove_at(pick_index)
	return picks


func _get_city_pool_for_tags(allowed_tags: Array) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for city in CITIES:
		var tags: Array = city["tags"] as Array
		for tag in allowed_tags:
			if tags.has(tag):
				pool.append(city)
				break
	return pool


func _round_uses_recent_locations(pair_a: Array, pair_b: Array) -> bool:
	var repeat_count: int = 0
	var combined: Array = pair_a + pair_b
	for city in combined:
		if recent_location_names.has(String(city["name"])):
			repeat_count += 1
	return repeat_count >= 2


func _register_recent_locations(pair_a: Array, pair_b: Array) -> void:
	var combined: Array = pair_a + pair_b
	for city in combined:
		recent_location_names.append(String(city["name"]))
	while recent_location_names.size() > 8:
		recent_location_names.remove_at(0)


func _format_pair(pair: Array) -> String:
	return "%s vs %s" % [pair[0]["name"], pair[1]["name"]]


func _great_circle_km(city_a: Dictionary, city_b: Dictionary) -> float:
	var lat1: float = deg_to_rad(float(city_a["lat"]))
	var lon1: float = deg_to_rad(float(city_a["lon"]))
	var lat2: float = deg_to_rad(float(city_b["lat"]))
	var lon2: float = deg_to_rad(float(city_b["lon"]))
	var dlat: float = lat2 - lat1
	var dlon: float = lon2 - lon1
	var hav: float = sin(dlat * 0.5) * sin(dlat * 0.5) + cos(lat1) * cos(lat2) * sin(dlon * 0.5) * sin(dlon * 0.5)
	var angular_distance: float = 2.0 * atan2(sqrt(hav), sqrt(1.0 - hav))
	return 6371.0 * angular_distance
