extends Control

const START_BANK: int = 100
const MAX_STRIKES: int = 3
const PAGE_TWEEN_TIME: float = 0.45
const WAGER_OPTIONS: Array[Dictionary] = [
	{"label": "10%", "fraction": 0.10},
	{"label": "25%", "fraction": 0.25},
	{"label": "50%", "fraction": 0.50},
	{"label": "100%", "fraction": 1.0},
]
const BUCKET_DISPLAY: Dictionary = {
	"Green": {"title": "Easy"},
	"Blue": {"title": "Balanced"},
	"Purple": {"title": "Global"},
	"Red": {"title": "Risk"},
	"Gold": {"title": "Wildcard"},
}
@onready var distance_tracker: Node = $Shell/LeftRail/DistanceTracker
@onready var bank_label: Label = $Shell/RightStage/StageHud/HudRow/BankLabel
@onready var strikes_label: Label = $Shell/RightStage/StageHud/HudRow/StrikesLabel
@onready var bucket_label: Label = $Shell/RightStage/StageHud/HudRow/BucketLabel
@onready var wager_label: Label = $Shell/RightStage/StageHud/HudRow/WagerLabel
@onready var stage_clip: Control = $Shell/RightStage/StageClip
@onready var stage_pages: Control = $Shell/RightStage/StageClip/StagePages
@onready var pachinko_page: Control = $Shell/RightStage/StageClip/StagePages/PachinkoPage
@onready var reveal_page: Control = $Shell/RightStage/StageClip/StagePages/RevealPage
@onready var cube_transition: Control = $Shell/RightStage/StageClip/CubeTransition
@onready var board: Node = $Shell/RightStage/StageClip/StagePages/PachinkoPage/PachinkoMargin/PachinkoVBox/BoardFrame/PachinkoBoard
@onready var drop_button: Button = $Shell/RightStage/StageClip/StagePages/PachinkoPage/PachinkoMargin/PachinkoVBox/DropControls/DropButton
@onready var slot_reveal: Node = $Shell/RightStage/StageClip/StagePages/RevealPage/RevealMargin/RevealVBox/SlotReveal
@onready var wager_section: VBoxContainer = $Shell/RightStage/StageClip/StagePages/RevealPage/RevealMargin/RevealVBox/WagerCard/WagerCardMargin/WagerVBox
@onready var wager_10_button: Button = $Shell/RightStage/StageClip/StagePages/RevealPage/RevealMargin/RevealVBox/WagerCard/WagerCardMargin/WagerVBox/WagerButtons/Wager10Button
@onready var wager_25_button: Button = $Shell/RightStage/StageClip/StagePages/RevealPage/RevealMargin/RevealVBox/WagerCard/WagerCardMargin/WagerVBox/WagerButtons/Wager25Button
@onready var wager_50_button: Button = $Shell/RightStage/StageClip/StagePages/RevealPage/RevealMargin/RevealVBox/WagerCard/WagerCardMargin/WagerVBox/WagerButtons/Wager50Button
@onready var wager_100_button: Button = $Shell/RightStage/StageClip/StagePages/RevealPage/RevealMargin/RevealVBox/WagerCard/WagerCardMargin/WagerVBox/WagerButtons/Wager100Button
@onready var decision_section: VBoxContainer = $Shell/RightStage/StageClip/StagePages/RevealPage/RevealMargin/RevealVBox/DecisionCard/DecisionCardMargin/DecisionVBox
@onready var decision_prompt_label: Label = $Shell/RightStage/StageClip/StagePages/RevealPage/RevealMargin/RevealVBox/DecisionCard/DecisionCardMargin/DecisionVBox/DecisionPromptLabel
@onready var pair_a_button: Button = $Shell/RightStage/StageClip/StagePages/RevealPage/RevealMargin/RevealVBox/DecisionCard/DecisionCardMargin/DecisionVBox/DecisionButtons/PairAButton
@onready var pair_b_button: Button = $Shell/RightStage/StageClip/StagePages/RevealPage/RevealMargin/RevealVBox/DecisionCard/DecisionCardMargin/DecisionVBox/DecisionButtons/PairBButton
@onready var stage_hud: Control = $Shell/RightStage/StageHud
@onready var stage_footer: Control = $Shell/RightStage/StageFooter
@onready var status_label: Label = $Shell/RightStage/StageFooter/FooterRow/StatusLabel
@onready var next_round_button: Button = $Shell/RightStage/StageFooter/FooterRow/ActionButtons/NextRoundButton
@onready var restart_button: Button = $Shell/RightStage/StageFooter/FooterRow/ActionButtons/RestartButton

var bank: int = START_BANK
var strikes: int = 0
var current_wager_amount: int = 0
var selected_wager_index: int = -1
var resolved_bucket: String = ""
var current_round: Dictionary = {}
var round_phase: String = "drop"
var current_page_index: int = 0
var page_tween: Tween = null
var pending_page_index: int = -1
var run_distance_km: float = 0.0
var personal_best_distance_km: float = 0.0
var wager_buttons: Array[Button] = []


func _ready() -> void:
	set_process(true)
	wager_buttons = [wager_10_button, wager_25_button, wager_50_button, wager_100_button]
	_connect_signals()
	call_deferred("_initialize_layout")
	_start_new_run(false)


func _process(_delta: float) -> void:
	if round_phase != "drop":
		return
	var should_disable: bool = _board_is_busy()
	if drop_button.disabled != should_disable:
		_refresh_ui()


func _initialize_layout() -> void:
	_layout_pages()
	_show_page(0, false)


func _connect_signals() -> void:
	drop_button.pressed.connect(_on_drop_pressed)
	wager_10_button.pressed.connect(_on_wager_selected.bind(0))
	wager_25_button.pressed.connect(_on_wager_selected.bind(1))
	wager_50_button.pressed.connect(_on_wager_selected.bind(2))
	wager_100_button.pressed.connect(_on_wager_selected.bind(3))
	pair_a_button.pressed.connect(_on_pair_selected.bind("A"))
	pair_b_button.pressed.connect(_on_pair_selected.bind("B"))
	next_round_button.pressed.connect(_on_next_round_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	stage_clip.resized.connect(_layout_pages)
	board.connect("bucket_resolved", Callable(self, "_on_board_bucket_resolved"))
	cube_transition.connect("transition_finished", Callable(self, "_on_cube_transition_finished"))
	slot_reveal.connect("reveal_complete", Callable(self, "_on_slot_reveal_complete"))


func _layout_pages() -> void:
	var stage_size: Vector2 = stage_clip.size
	if stage_size.x <= 0.0 or stage_size.y <= 0.0:
		return
	stage_pages.size = stage_size
	pachinko_page.position = Vector2.ZERO
	pachinko_page.size = stage_size
	reveal_page.position = Vector2.ZERO
	reveal_page.size = stage_size
	_apply_page_visibility(current_page_index)


func _show_page(page_index: int, animated: bool) -> void:
	var previous_index: int = current_page_index
	current_page_index = page_index
	_layout_pages()
	if page_tween != null:
		page_tween.kill()
	if not animated:
		pending_page_index = -1
		_apply_page_visibility(page_index)
		return
	if previous_index == page_index:
		pending_page_index = -1
		_apply_page_visibility(page_index)
		return
	pending_page_index = page_index
	_apply_page_visibility(-1)
	cube_transition.call("play_transition", _get_page(previous_index), _get_page(page_index), page_index > previous_index, PAGE_TWEEN_TIME)


func _start_new_run(animated_back: bool = true) -> void:
	bank = START_BANK
	strikes = 0
	run_distance_km = 0.0
	_prepare_round()
	_show_page(0, animated_back)
	status_label.text = "Watch the board intro, then drop a chip when the sweep begins."
	_update_distance_tracker()
	_refresh_ui()


func _prepare_round() -> void:
	current_wager_amount = 0
	selected_wager_index = -1
	resolved_bucket = ""
	current_round.clear()
	round_phase = "drop"
	decision_prompt_label.text = ""
	slot_reveal.call("reset_view")
	board.call("reset_board")


func _on_drop_pressed() -> void:
	if round_phase != "drop":
		return
	if bool(board.call("drop_chip")):
		status_label.text = "Chip launched. Watch the board resolve the bucket."
		_refresh_ui()


func _on_board_bucket_resolved(bucket_name: String) -> void:
	if round_phase != "drop":
		return
	resolved_bucket = bucket_name
	round_phase = "revealing"
	status_label.text = "Bucket locked: %s. Press Spin, then stop the reels to lock the matchup." % _get_bucket_title(bucket_name)
	_show_page(1, true)
	slot_reveal.call("begin_reveal", bucket_name)
	_refresh_ui()


func _on_slot_reveal_complete(round_payload: Dictionary) -> void:
	if round_phase != "revealing":
		return
	current_round = round_payload.duplicate(true)
	round_phase = "wager"
	status_label.text = "Pairs revealed for %s. Pick a wager to continue." % _get_bucket_title(String(round_payload["bucket_id"]))
	_refresh_ui()


func _on_wager_selected(index: int) -> void:
	if round_phase != "wager" and round_phase != "decision":
		return
	var amount: int = _get_wager_amount(index)
	if amount <= 0:
		return
	selected_wager_index = index
	current_wager_amount = amount
	round_phase = "decision"
	decision_prompt_label.text = "Choose the farther pair for $%d." % current_wager_amount
	status_label.text = "Wager locked at $%d. Make your decision." % current_wager_amount
	_refresh_ui()


func _on_pair_selected(choice: String) -> void:
	if round_phase != "decision" or current_round.is_empty() or current_wager_amount <= 0:
		return
	var distance_a: float = float(current_round["pair_a_distance"])
	var distance_b: float = float(current_round["pair_b_distance"])
	var chosen_distance: float = distance_b
	var other_distance: float = distance_a
	if choice == "A":
		chosen_distance = distance_a
		other_distance = distance_b
	var is_correct: bool = chosen_distance > other_distance
	var correct_choice: String = "B"
	if distance_a > distance_b:
		correct_choice = "A"
	var bonus_multiplier: float = float(current_round.get("bonus_multiplier", 0.0))
	var payout_bonus: int = int(round(current_wager_amount * bonus_multiplier))
	var bank_change: int = -current_wager_amount
	var strike_change: int = 1
	if is_correct:
		bank_change = current_wager_amount + payout_bonus
		strike_change = 0
	if is_correct:
		bank += bank_change
	else:
		bank -= current_wager_amount
		strikes += 1
	run_distance_km += max(distance_a, distance_b)
	personal_best_distance_km = max(personal_best_distance_km, run_distance_km)
	_update_distance_tracker()
	status_label.text = _build_resolution_text(is_correct, correct_choice, distance_a, distance_b, bank_change, strike_change, payout_bonus)
	if bank <= 0 or strikes >= MAX_STRIKES:
		round_phase = "game_over"
		selected_wager_index = -1
		current_wager_amount = 0
		var end_reason: String = "You reached three strikes."
		if bank <= 0:
			end_reason = "You ran out of bank."
		status_label.text += "\nGame over. %s Final bank: $%d." % [end_reason, max(bank, 0)]
	else:
		round_phase = "result"
	_refresh_ui()


func _on_next_round_pressed() -> void:
	if round_phase != "result":
		return
	_prepare_round()
	_show_page(0, true)
	status_label.text = "Watch the board intro, then drop a chip when the sweep begins."
	_refresh_ui()


func _on_restart_pressed() -> void:
	_start_new_run(true)


func _on_cube_transition_finished() -> void:
	_layout_pages()
	_apply_page_visibility(current_page_index)
	pending_page_index = -1


func _refresh_ui() -> void:
	bank_label.text = "Bank: $%d" % max(bank, 0)
	strikes_label.text = "Strikes: %d / %d" % [strikes, MAX_STRIKES]
	var bucket_text: String = "Pending"
	if resolved_bucket != "":
		bucket_text = _get_bucket_title(resolved_bucket)
	bucket_label.text = "Bucket: %s" % bucket_text
	wager_label.text = "Wager: $%d" % current_wager_amount
	wager_label.visible = round_phase == "wager" or round_phase == "decision" or round_phase == "result" or round_phase == "game_over"
	stage_hud.visible = false
	drop_button.disabled = round_phase != "drop" or _board_is_busy()
	var can_wager: bool = round_phase == "wager" or round_phase == "decision"
	wager_section.visible = round_phase == "wager" or round_phase == "decision" or round_phase == "result" or round_phase == "game_over"
	decision_section.visible = round_phase == "decision" or round_phase == "result" or round_phase == "game_over"
	for i in range(wager_buttons.size()):
		var wager_button: Button = wager_buttons[i]
		var option: Dictionary = WAGER_OPTIONS[i] as Dictionary
		var amount: int = _get_wager_amount(i)
		wager_button.text = "%s ($%d)" % [String(option["label"]), amount]
		wager_button.disabled = not can_wager or amount <= 0
		wager_button.button_pressed = selected_wager_index == i
	pair_a_button.disabled = round_phase != "decision"
	pair_b_button.disabled = round_phase != "decision"
	pair_a_button.text = "Pair A: %s" % String(slot_reveal.call("get_pair_text", "pair_a"))
	pair_b_button.text = "Pair B: %s" % String(slot_reveal.call("get_pair_text", "pair_b"))
	next_round_button.visible = round_phase == "result"
	restart_button.visible = round_phase == "game_over"
	stage_footer.visible = round_phase == "result" or round_phase == "game_over"


func _get_wager_amount(index: int) -> int:
	if bank <= 0:
		return 0
	var option: Dictionary = WAGER_OPTIONS[index] as Dictionary
	var fraction: float = float(option["fraction"])
	return int(round(bank * fraction))


func _build_resolution_text(is_correct: bool, correct_choice: String, distance_a: float, distance_b: float, bank_change: int, strike_change: int, payout_bonus: int) -> String:
	var result_text: String = "Wrong."
	if is_correct:
		result_text = "Correct."
	var bank_text: String = "-$%d" % abs(bank_change)
	if bank_change >= 0:
		bank_text = "+$%d" % bank_change
	var strike_text: String = "Strike change: +0"
	if strike_change > 0:
		strike_text = "Strike change: +%d" % strike_change
	var bonus_text: String = "Bonus: +$0"
	if payout_bonus > 0:
		bonus_text = "Bonus: +$%d" % payout_bonus
	return "%s Pair %s was farther. Pair A: %.0f km. Pair B: %.0f km. Bank change: %s. %s. %s" % [result_text, correct_choice, distance_a, distance_b, bank_text, bonus_text, strike_text]


func _board_is_busy() -> bool:
	return bool(board.call("is_busy"))


func _get_page(page_index: int) -> Control:
	if page_index == 0:
		return pachinko_page
	return reveal_page


func _apply_page_visibility(page_index: int) -> void:
	pachinko_page.visible = page_index == 0
	reveal_page.visible = page_index == 1


func _get_bucket_title(bucket_name: String) -> String:
	var display: Dictionary = BUCKET_DISPLAY.get(bucket_name, {"title": bucket_name}) as Dictionary
	return String(display["title"])


func _update_distance_tracker() -> void:
	distance_tracker.call("set_run_distance", run_distance_km)
	distance_tracker.call("set_personal_best", personal_best_distance_km)
