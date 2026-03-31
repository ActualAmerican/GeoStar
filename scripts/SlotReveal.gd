extends Control

signal reveal_complete(round_payload: Dictionary)

const SPIN_TICK_INTERVAL: float = 0.08
const PASS_COUNT: int = 2
const CANDIDATE_COUNT: int = 5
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

@onready var bucket_label: Label = $MachineFrame/MachineVBox/BucketLabel
@onready var machine_body: PanelContainer = $MachineFrame/MachineVBox/MachineBody
@onready var reel_window: PanelContainer = $MachineFrame/MachineVBox/MachineBody/BodyMargin/BodyVBox/ReelWindow
@onready var pair_a_panel: PanelContainer = $MachineFrame/MachineVBox/MachineBody/BodyMargin/BodyVBox/ResultPanels/PairAPanel
@onready var pair_b_panel: PanelContainer = $MachineFrame/MachineVBox/MachineBody/BodyMargin/BodyVBox/ResultPanels/PairBPanel
@onready var top_lights: HBoxContainer = $MachineFrame/MachineVBox/MachineBody/TopLights
@onready var bottom_lights: HBoxContainer = $MachineFrame/MachineVBox/MachineBody/BottomLights
@onready var left_neon: ColorRect = $MachineFrame/MachineVBox/MachineBody/LeftNeon
@onready var right_neon: ColorRect = $MachineFrame/MachineVBox/MachineBody/RightNeon
@onready var pass_label: Label = $MachineFrame/MachineVBox/MachineBody/BodyMargin/BodyVBox/PassLabel
@onready var status_label: Label = $MachineFrame/MachineVBox/MachineBody/BodyMargin/BodyVBox/StatusLabel
@onready var footer_label: Label = $MachineFrame/MachineVBox/FooterLabel
@onready var reel_left_value_label: Label = $MachineFrame/MachineVBox/MachineBody/BodyMargin/BodyVBox/ReelWindow/ReelWindowMargin/ReelRow/ReelLeft/Margin/VBox/Value
@onready var reel_middle_value_label: Label = $MachineFrame/MachineVBox/MachineBody/BodyMargin/BodyVBox/ReelWindow/ReelWindowMargin/ReelRow/ReelMiddle/Margin/VBox/Value
@onready var reel_right_value_label: Label = $MachineFrame/MachineVBox/MachineBody/BodyMargin/BodyVBox/ReelWindow/ReelWindowMargin/ReelRow/ReelRight/Margin/VBox/Value
@onready var pair_a_result_label: Label = $MachineFrame/MachineVBox/MachineBody/BodyMargin/BodyVBox/ResultPanels/PairAPanel/Margin/VBox/Value
@onready var pair_b_result_label: Label = $MachineFrame/MachineVBox/MachineBody/BodyMargin/BodyVBox/ResultPanels/PairBPanel/Margin/VBox/Value
@onready var spin_button: Button = $MachineFrame/MachineVBox/MachineBody/BodyMargin/BodyVBox/ControlsRow/SpinButton
@onready var stop_left_button: Button = $MachineFrame/MachineVBox/MachineBody/BodyMargin/BodyVBox/ControlsRow/StopLeftButton
@onready var stop_middle_button: Button = $MachineFrame/MachineVBox/MachineBody/BodyMargin/BodyVBox/ControlsRow/StopMiddleButton
@onready var stop_right_button: Button = $MachineFrame/MachineVBox/MachineBody/BodyMargin/BodyVBox/ControlsRow/StopRightButton
@onready var reticle: Control = $Reticle
@onready var reticle_ring: Label = $Reticle/Ring
@onready var spin_timer: Timer = $SpinTimer

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var current_bucket_id: String = ""
var current_bucket_label: String = ""
var current_round: Dictionary = {}
var current_pass: int = 0
var resolved_pair_a: Dictionary = {}
var resolved_pair_b: Dictionary = {}
var pass_candidates: Array[Dictionary] = []
var flavor_candidates: Array[String] = []
var reel_indices: Array[int] = [0, 0, 0]
var reel_locked: Array[bool] = [false, false, false]
var is_spinning: bool = false
var recent_location_names: Array[String] = []
var light_nodes: Array[ColorRect] = []
var light_colors: Array[Color] = [
	Color(1.0, 0.86, 0.26, 1.0),
	Color(0.34, 1.0, 0.50, 1.0),
	Color(0.30, 0.78, 1.0, 1.0),
	Color(1.0, 0.34, 0.70, 1.0),
]


func _ready() -> void:
	rng.randomize()
	set_process(true)
	_collect_lights()
	_apply_machine_styles()
	spin_button.pressed.connect(_on_spin_pressed)
	stop_left_button.pressed.connect(_on_stop_pressed.bind(0))
	stop_middle_button.pressed.connect(_on_stop_pressed.bind(1))
	stop_right_button.pressed.connect(_on_stop_pressed.bind(2))
	spin_timer.timeout.connect(_on_spin_timer_timeout)
	reset_view()


func _process(_delta: float) -> void:
	if reticle == null:
		return
	reticle.position = get_local_mouse_position() - reticle.size * 0.5
	_animate_lights()


func begin_reveal(bucket_id: String) -> void:
	current_bucket_id = bucket_id
	current_bucket_label = _get_bucket_label(bucket_id)
	current_round.clear()
	resolved_pair_a.clear()
	resolved_pair_b.clear()
	flavor_candidates = _get_flavor_strip(bucket_id)
	current_pass = 1
	bucket_label.text = current_bucket_label
	footer_label.text = "Bucket pool active: %s" % current_bucket_label
	pair_a_result_label.text = "Awaiting pass 1"
	pair_b_result_label.text = "Awaiting pass 2"
	_prepare_pass()


func reset_view() -> void:
	spin_timer.stop()
	current_bucket_id = ""
	current_bucket_label = ""
	current_round.clear()
	resolved_pair_a.clear()
	resolved_pair_b.clear()
	pass_candidates.clear()
	flavor_candidates.clear()
	current_pass = 0
	reel_indices = [0, 0, 0]
	reel_locked = [false, false, false]
	is_spinning = false
	bucket_label.text = "Route Slot"
	pass_label.text = "PASS --"
	status_label.text = "Awaiting pachinko bucket."
	footer_label.text = "Bucket route console online"
	reticle_ring.modulate = Color(0.85, 0.34, 0.94, 0.9)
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


func _collect_lights() -> void:
	light_nodes.clear()
	for node in top_lights.get_children():
		var light: ColorRect = node as ColorRect
		if light != null:
			light_nodes.append(light)
	for node in bottom_lights.get_children():
		var light: ColorRect = node as ColorRect
		if light != null:
			light_nodes.append(light)


func _apply_machine_styles() -> void:
	var cabinet_style: StyleBoxFlat = StyleBoxFlat.new()
	cabinet_style.bg_color = Color(0.56, 0.10, 0.08, 0.96)
	cabinet_style.border_color = Color(0.98, 0.70, 0.24, 1.0)
	cabinet_style.border_width_left = 4
	cabinet_style.border_width_top = 4
	cabinet_style.border_width_right = 4
	cabinet_style.border_width_bottom = 4
	cabinet_style.corner_radius_top_left = 12
	cabinet_style.corner_radius_top_right = 12
	cabinet_style.corner_radius_bottom_left = 12
	cabinet_style.corner_radius_bottom_right = 12
	cabinet_style.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	cabinet_style.shadow_size = 10
	machine_body.add_theme_stylebox_override("panel", cabinet_style)

	var reel_style: StyleBoxFlat = StyleBoxFlat.new()
	reel_style.bg_color = Color(0.03, 0.04, 0.07, 0.96)
	reel_style.border_color = Color(0.18, 0.36, 1.0, 1.0)
	reel_style.border_width_left = 4
	reel_style.border_width_top = 4
	reel_style.border_width_right = 4
	reel_style.border_width_bottom = 4
	reel_style.corner_radius_top_left = 10
	reel_style.corner_radius_top_right = 10
	reel_style.corner_radius_bottom_left = 10
	reel_style.corner_radius_bottom_right = 10
	reel_window.add_theme_stylebox_override("panel", reel_style)

	var result_style: StyleBoxFlat = StyleBoxFlat.new()
	result_style.bg_color = Color(0.05, 0.06, 0.11, 0.94)
	result_style.border_color = Color(0.24, 0.92, 0.48, 0.95)
	result_style.border_width_left = 2
	result_style.border_width_top = 2
	result_style.border_width_right = 2
	result_style.border_width_bottom = 2
	result_style.corner_radius_top_left = 8
	result_style.corner_radius_top_right = 8
	result_style.corner_radius_bottom_left = 8
	result_style.corner_radius_bottom_right = 8
	pair_a_panel.add_theme_stylebox_override("panel", result_style)
	pair_b_panel.add_theme_stylebox_override("panel", result_style)

	var button_style: StyleBoxFlat = StyleBoxFlat.new()
	button_style.bg_color = Color(0.10, 0.12, 0.18, 0.96)
	button_style.border_color = Color(0.98, 0.72, 0.28, 1.0)
	button_style.border_width_left = 2
	button_style.border_width_top = 2
	button_style.border_width_right = 2
	button_style.border_width_bottom = 2
	button_style.corner_radius_top_left = 8
	button_style.corner_radius_top_right = 8
	button_style.corner_radius_bottom_left = 8
	button_style.corner_radius_bottom_right = 8
	for button in [spin_button, stop_left_button, stop_middle_button, stop_right_button]:
		button.add_theme_stylebox_override("normal", button_style)
		button.add_theme_stylebox_override("hover", button_style)
		button.add_theme_stylebox_override("pressed", button_style)
		button.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0, 1.0))


func _animate_lights() -> void:
	var pulse_time: float = Time.get_ticks_msec() / 180.0
	for i in range(light_nodes.size()):
		var light: ColorRect = light_nodes[i]
		var color_index: int = int(fposmod(float(i) + floor(pulse_time), float(light_colors.size())))
		var intensity: float = 0.72 + 0.28 * sin((Time.get_ticks_msec() / 1000.0) * 5.0 + float(i) * 0.8)
		light.color = light_colors[color_index].lerp(Color.WHITE, clamp(intensity - 0.72, 0.0, 0.25))
	left_neon.modulate.a = 0.72 + 0.28 * sin(Time.get_ticks_msec() / 420.0)
	right_neon.modulate.a = 0.72 + 0.28 * sin(Time.get_ticks_msec() / 420.0 + 0.9)


func get_pair_text(pair_key: String) -> String:
	if current_round.is_empty():
		return ""
	var pair: Array = current_round[pair_key] as Array
	return _format_pair(pair)


func _on_spin_pressed() -> void:
	if current_bucket_id == "" or pass_candidates.is_empty():
		return
	reel_locked = [false, false, false]
	is_spinning = true
	spin_button.disabled = true
	spin_button.text = "Spinning..."
	reticle_ring.modulate = Color(0.98, 0.74, 0.26, 0.95)
	status_label.text = "Pass %d live. Stop the reels to lock the route." % current_pass
	stop_left_button.disabled = false
	stop_middle_button.disabled = false
	stop_right_button.disabled = false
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
	if reel_locked[0] and reel_locked[1] and reel_locked[2]:
		_finalize_spin()


func _on_spin_timer_timeout() -> void:
	var status_index: int = int(Time.get_ticks_msec() / 110) % SPIN_STATUS.size()
	status_label.text = "%s Pass %d rolling..." % [SPIN_STATUS[status_index], current_pass]
	if not reel_locked[0]:
		reel_indices[0] = (reel_indices[0] + 1) % flavor_candidates.size()
		reel_left_value_label.text = flavor_candidates[reel_indices[0]]
	if not reel_locked[1]:
		reel_indices[1] = (reel_indices[1] + 1) % pass_candidates.size()
		var pair_entry_a: Dictionary = pass_candidates[reel_indices[1]] as Dictionary
		var pair_a: Array = pair_entry_a["pair"] as Array
		reel_middle_value_label.text = String(pair_a[0]["name"])
	if not reel_locked[2]:
		reel_indices[2] = (reel_indices[2] + 1) % pass_candidates.size()
		var pair_entry_b: Dictionary = pass_candidates[reel_indices[2]] as Dictionary
		var pair_b: Array = pair_entry_b["pair"] as Array
		reel_right_value_label.text = String(pair_b[1]["name"])


func _finalize_spin() -> void:
	spin_timer.stop()
	is_spinning = false
	var pair_entry: Dictionary = _build_pair_from_reels()
	if current_pass == 1:
		resolved_pair_a = pair_entry.duplicate(true)
		pair_a_result_label.text = _format_pair(resolved_pair_a["pair"] as Array)
		current_pass = 2
		reticle_ring.modulate = Color(0.50, 0.92, 0.56, 0.92)
		status_label.text = "Pair A locked. Spin again for Pair B."
		_prepare_pass()
		return
	resolved_pair_b = pair_entry.duplicate(true)
	pair_b_result_label.text = _format_pair(resolved_pair_b["pair"] as Array)
	stop_left_button.disabled = true
	stop_middle_button.disabled = true
	stop_right_button.disabled = true
	spin_button.text = "Locked"
	spin_button.disabled = true
	reticle_ring.modulate = Color(0.50, 0.92, 0.56, 0.92)
	status_label.text = "Both route pairs locked. Choose your wager."
	current_round = _build_round_payload()
	reveal_complete.emit(current_round.duplicate(true))


func _build_candidate_pool(bucket: String) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	var attempts: int = 0
	while candidates.size() < CANDIDATE_COUNT and attempts < 800:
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


func _prepare_pass() -> void:
	pass_candidates = _build_candidate_pool(current_bucket_id)
	reel_indices = [0, 0, 0]
	reel_locked = [false, false, false]
	is_spinning = false
	pass_label.text = "PASS %d / %d" % [current_pass, PASS_COUNT]
	spin_button.disabled = false
	spin_button.text = "Spin"
	reticle_ring.modulate = Color(0.85, 0.34, 0.94, 0.9)
	stop_left_button.disabled = true
	stop_middle_button.disabled = true
	stop_right_button.disabled = true
	if flavor_candidates.is_empty():
		flavor_candidates = _get_flavor_strip(current_bucket_id)
	reel_left_value_label.text = "Ready"
	reel_middle_value_label.text = "--"
	reel_right_value_label.text = "--"
	if current_pass == 1:
		status_label.text = "Press Spin to load Pair A."
	else:
		status_label.text = "Press Spin to load Pair B."


func _build_pair_from_reels() -> Dictionary:
	var left_entry: Dictionary = pass_candidates[reel_indices[1]] as Dictionary
	var right_entry: Dictionary = pass_candidates[reel_indices[2]] as Dictionary
	var left_pair: Array = left_entry["pair"] as Array
	var right_pair: Array = right_entry["pair"] as Array
	var built_pair: Array = [left_pair[0], right_pair[1]]
	var built_key: String = _format_pair(built_pair)
	for candidate in pass_candidates:
		var candidate_dict: Dictionary = candidate as Dictionary
		if String(candidate_dict["key"]) == built_key:
			return {
				"pair": built_pair,
				"distance": float(candidate_dict["distance"]),
				"style": flavor_candidates[reel_indices[0]],
			}
	var distance_value: float = _great_circle_km(built_pair[0], built_pair[1])
	return {
		"pair": built_pair,
		"distance": distance_value,
		"style": flavor_candidates[reel_indices[0]],
	}


func _build_round_payload() -> Dictionary:
	var rules: Dictionary = BUCKET_RULES[current_bucket_id] as Dictionary
	var pair_a: Array = resolved_pair_a["pair"] as Array
	var pair_b: Array = resolved_pair_b["pair"] as Array
	var distance_a: float = float(resolved_pair_a["distance"])
	var distance_b: float = float(resolved_pair_b["distance"])
	var correct_choice: String = "B"
	if distance_a > distance_b:
		correct_choice = "A"
	return {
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
		"slot_flavor_a": String(resolved_pair_a.get("style", "")),
		"slot_flavor_b": String(resolved_pair_b.get("style", "")),
	}


func _get_bucket_label(bucket_id: String) -> String:
	var rules: Dictionary = BUCKET_RULES.get(bucket_id, {}) as Dictionary
	return String(rules.get("label", bucket_id))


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
