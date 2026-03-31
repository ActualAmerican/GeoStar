extends Control

signal decision_complete(result_payload: Dictionary)

const FEEDBACK_TIME: float = 1.15
const WAGER_OPTIONS: Array[Dictionary] = [
	{"label": "10%", "fraction": 0.10},
	{"label": "25%", "fraction": 0.25},
	{"label": "50%", "fraction": 0.50},
	{"label": "100%", "fraction": 1.0},
]

@onready var prompt_label: Label = $StageMargin/StageVBox/PromptLabel
@onready var asteroid_panel: PanelContainer = $StageMargin/StageVBox/AsteroidPanel
@onready var asteroid_label: Label = $StageMargin/StageVBox/AsteroidPanel/AsteroidMargin/AsteroidLabel
@onready var wager_panel: PanelContainer = $StageMargin/StageVBox/WagerPanel
@onready var wager_title_label: Label = $StageMargin/StageVBox/WagerPanel/WagerMargin/WagerVBox/WagerLabel
@onready var wager_10_button: Button = $StageMargin/StageVBox/WagerPanel/WagerMargin/WagerVBox/WagerButtons/Wager10Button
@onready var wager_25_button: Button = $StageMargin/StageVBox/WagerPanel/WagerMargin/WagerVBox/WagerButtons/Wager25Button
@onready var wager_50_button: Button = $StageMargin/StageVBox/WagerPanel/WagerMargin/WagerVBox/WagerButtons/Wager50Button
@onready var wager_100_button: Button = $StageMargin/StageVBox/WagerPanel/WagerMargin/WagerVBox/WagerButtons/Wager100Button
@onready var pair_a_button: Button = $StageMargin/StageVBox/ChoiceRow/PairAButton
@onready var pair_b_button: Button = $StageMargin/StageVBox/ChoiceRow/PairBButton
@onready var outcome_label: Label = $StageMargin/StageVBox/FeedbackPanel/FeedbackMargin/FeedbackVBox/OutcomeLabel
@onready var distances_label: Label = $StageMargin/StageVBox/FeedbackPanel/FeedbackMargin/FeedbackVBox/DistancesLabel
@onready var result_timer: Timer = $ResultTimer

var current_payload: Dictionary = {}
var pending_result: Dictionary = {}
var bank_amount: int = 0
var selected_wager_index: int = -1
var selected_wager_amount: int = 0
var wager_buttons: Array[Button] = []


func _ready() -> void:
	wager_buttons = [wager_10_button, wager_25_button, wager_50_button, wager_100_button]
	wager_10_button.pressed.connect(_on_wager_pressed.bind(0))
	wager_25_button.pressed.connect(_on_wager_pressed.bind(1))
	wager_50_button.pressed.connect(_on_wager_pressed.bind(2))
	wager_100_button.pressed.connect(_on_wager_pressed.bind(3))
	pair_a_button.pressed.connect(_on_choice_pressed.bind("A"))
	pair_b_button.pressed.connect(_on_choice_pressed.bind("B"))
	result_timer.timeout.connect(_emit_pending_result)
	_apply_styles()
	reset_view()


func begin_decision(payload: Dictionary, bank_value: int) -> void:
	current_payload = payload.duplicate(true)
	bank_amount = max(bank_value, 0)
	pending_result.clear()
	selected_wager_index = -1
	selected_wager_amount = 0
	result_timer.stop()
	prompt_label.text = "Which pair is farther apart?"
	asteroid_label.text = "INCOMING ASTEROID"
	_refresh_wager_buttons()
	pair_a_button.disabled = true
	pair_b_button.disabled = true
	pair_a_button.text = "Pair A\n%s" % _format_pair(current_payload["pair_a"] as Array)
	pair_b_button.text = "Pair B\n%s" % _format_pair(current_payload["pair_b"] as Array)
	outcome_label.text = "Pick a wager, then choose left or right to resolve the impact."
	distances_label.text = "Pair A: -- km\nPair B: -- km"


func reset_view() -> void:
	current_payload.clear()
	pending_result.clear()
	result_timer.stop()
	bank_amount = 0
	selected_wager_index = -1
	selected_wager_amount = 0
	prompt_label.text = "Which pair is farther apart?"
	asteroid_label.text = "INCOMING ASTEROID"
	pair_a_button.disabled = true
	pair_b_button.disabled = true
	pair_a_button.text = "Pair A"
	pair_b_button.text = "Pair B"
	outcome_label.text = "Awaiting targeting solution"
	distances_label.text = "Pair A: -- km\nPair B: -- km"
	for i in range(wager_buttons.size()):
		wager_buttons[i].button_pressed = false
		wager_buttons[i].disabled = true


func _on_wager_pressed(index: int) -> void:
	if current_payload.is_empty():
		return
	var amount: int = _get_wager_amount(index)
	if amount <= 0:
		return
	selected_wager_index = index
	selected_wager_amount = amount
	for i in range(wager_buttons.size()):
		wager_buttons[i].button_pressed = i == selected_wager_index
	pair_a_button.disabled = false
	pair_b_button.disabled = false
	outcome_label.text = "Wager locked at $%d. Choose left or right to resolve the impact." % selected_wager_amount


func _on_choice_pressed(choice: String) -> void:
	if current_payload.is_empty() or selected_wager_amount <= 0:
		return
	var distance_a: float = float(current_payload["pair_a_distance"])
	var distance_b: float = float(current_payload["pair_b_distance"])
	var correct_choice: String = String(current_payload["correct_choice"])
	var is_correct: bool = choice == correct_choice
	var bonus_multiplier: float = float(current_payload.get("bonus_multiplier", 0.0))
	var payout_bonus: int = int(round(selected_wager_amount * bonus_multiplier))
	var bank_delta: int = -selected_wager_amount
	var strike_delta: int = 1
	if is_correct:
		bank_delta = selected_wager_amount + payout_bonus
		strike_delta = 0
	pending_result = {
		"player_choice": choice,
		"is_correct": is_correct,
		"bank_delta": bank_delta,
		"strike_delta": strike_delta,
		"distance_progress_delta": max(distance_a, distance_b),
		"pair_a_distance": distance_a,
		"pair_b_distance": distance_b,
		"correct_choice": correct_choice,
		"payout_bonus": payout_bonus,
		"wager_amount": selected_wager_amount,
	}
	for button in wager_buttons:
		button.disabled = true
	pair_a_button.disabled = true
	pair_b_button.disabled = true
	if is_correct:
		asteroid_label.text = "ASTEROID DESTROYED"
		outcome_label.text = "Correct. Pair %s was farther. Bank +$%d." % [correct_choice, bank_delta]
	else:
		asteroid_label.text = "DIRECT HIT"
		outcome_label.text = "Wrong. Pair %s was farther. Bank -$%d. Strike +1." % [correct_choice, selected_wager_amount]
	distances_label.text = "Pair A: %.0f km\nPair B: %.0f km" % [distance_a, distance_b]
	result_timer.start(FEEDBACK_TIME)


func _emit_pending_result() -> void:
	if pending_result.is_empty():
		return
	decision_complete.emit(pending_result.duplicate(true))


func _format_pair(pair: Array) -> String:
	return "%s vs %s" % [pair[0]["name"], pair[1]["name"]]


func _apply_styles() -> void:
	var asteroid_style: StyleBoxFlat = StyleBoxFlat.new()
	asteroid_style.bg_color = Color(0.28, 0.16, 0.10, 0.92)
	asteroid_style.border_color = Color(0.98, 0.58, 0.18, 1.0)
	asteroid_style.border_width_left = 3
	asteroid_style.border_width_top = 3
	asteroid_style.border_width_right = 3
	asteroid_style.border_width_bottom = 3
	asteroid_style.corner_radius_top_left = 10
	asteroid_style.corner_radius_top_right = 10
	asteroid_style.corner_radius_bottom_left = 10
	asteroid_style.corner_radius_bottom_right = 10
	asteroid_panel.add_theme_stylebox_override("panel", asteroid_style)

	var button_style: StyleBoxFlat = StyleBoxFlat.new()
	button_style.bg_color = Color(0.08, 0.10, 0.18, 0.96)
	button_style.border_color = Color(0.36, 0.72, 1.0, 1.0)
	button_style.border_width_left = 2
	button_style.border_width_top = 2
	button_style.border_width_right = 2
	button_style.border_width_bottom = 2
	button_style.corner_radius_top_left = 8
	button_style.corner_radius_top_right = 8
	button_style.corner_radius_bottom_left = 8
	button_style.corner_radius_bottom_right = 8
	for button in [pair_a_button, pair_b_button]:
		button.add_theme_stylebox_override("normal", button_style)
		button.add_theme_stylebox_override("hover", button_style)
		button.add_theme_stylebox_override("pressed", button_style)
		button.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0, 1.0))
	for button in [wager_10_button, wager_25_button, wager_50_button, wager_100_button]:
		button.add_theme_stylebox_override("normal", button_style)
		button.add_theme_stylebox_override("hover", button_style)
		button.add_theme_stylebox_override("pressed", button_style)
		button.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0, 1.0))


func _refresh_wager_buttons() -> void:
	wager_title_label.text = "Choose Wager"
	for i in range(wager_buttons.size()):
		var amount: int = _get_wager_amount(i)
		var option: Dictionary = WAGER_OPTIONS[i] as Dictionary
		wager_buttons[i].text = "%s ($%d)" % [String(option["label"]), amount]
		wager_buttons[i].disabled = amount <= 0
		wager_buttons[i].button_pressed = false


func _get_wager_amount(index: int) -> int:
	if bank_amount <= 0:
		return 0
	var option: Dictionary = WAGER_OPTIONS[index] as Dictionary
	return int(round(bank_amount * float(option["fraction"])))
