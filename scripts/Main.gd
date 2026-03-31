extends Control

const START_BANK: int = 100
const MAX_STRIKES: int = 3
const PAGE_TWEEN_TIME: float = 0.45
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
@onready var decision_page: Control = $Shell/RightStage/StageClip/StagePages/DecisionPage
@onready var cube_transition: Control = $Shell/RightStage/StageClip/CubeTransition
@onready var board: Node = $Shell/RightStage/StageClip/StagePages/PachinkoPage/PachinkoMargin/PachinkoVBox/BoardFrame/PachinkoBoard
@onready var drop_button: Button = $Shell/RightStage/StageClip/StagePages/PachinkoPage/PachinkoMargin/PachinkoVBox/DropControls/DropButton
@onready var slot_reveal: Node = $Shell/RightStage/StageClip/StagePages/RevealPage/RevealMargin/RevealVBox/SlotReveal
@onready var decision_scene: Node = $Shell/RightStage/StageClip/StagePages/DecisionPage/DecisionMargin/DecisionVBox/DecisionScene
@onready var stage_hud: Control = $Shell/RightStage/StageHud
@onready var stage_footer: Control = $Shell/RightStage/StageFooter
@onready var status_label: Label = $Shell/RightStage/StageFooter/FooterRow/StatusLabel
@onready var restart_button: Button = $Shell/RightStage/StageFooter/FooterRow/ActionButtons/RestartButton

var bank: int = START_BANK
var strikes: int = 0
var current_wager_amount: int = 0
var resolved_bucket: String = ""
var current_round: Dictionary = {}
var round_phase: String = "drop"
var current_page_index: int = 0
var page_tween: Tween = null
var pending_page_index: int = -1
var run_distance_km: float = 0.0
var personal_best_distance_km: float = 0.0


func _ready() -> void:
	set_process(true)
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
	restart_button.pressed.connect(_on_restart_pressed)
	stage_clip.resized.connect(_layout_pages)
	board.connect("bucket_resolved", Callable(self, "_on_board_bucket_resolved"))
	cube_transition.connect("transition_finished", Callable(self, "_on_cube_transition_finished"))
	slot_reveal.connect("reveal_complete", Callable(self, "_on_slot_reveal_complete"))
	decision_scene.connect("decision_complete", Callable(self, "_on_decision_complete"))


func _layout_pages() -> void:
	var stage_size: Vector2 = stage_clip.size
	if stage_size.x <= 0.0 or stage_size.y <= 0.0:
		return
	stage_pages.size = stage_size
	pachinko_page.position = Vector2.ZERO
	pachinko_page.size = stage_size
	reveal_page.position = Vector2.ZERO
	reveal_page.size = stage_size
	decision_page.position = Vector2.ZERO
	decision_page.size = stage_size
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
	resolved_bucket = ""
	current_round.clear()
	round_phase = "drop"
	slot_reveal.call("reset_view")
	decision_scene.call("reset_view")
	board.call("reset_board")


func _on_drop_pressed() -> void:
	if round_phase != "drop":
		print("DROP_BLOCKED phase=", round_phase)
		return
	var board_busy: bool = _board_is_busy()
	var drop_result: bool = bool(board.call("drop_chip"))
	print("DROP_ATTEMPT phase=", round_phase, " board_busy=", board_busy, " result=", drop_result)
	if drop_result:
		status_label.text = "Chip launched. Watch the board resolve the bucket."
		_refresh_ui()


func _on_board_bucket_resolved(bucket_name: String) -> void:
	if round_phase != "drop":
		return
	resolved_bucket = bucket_name
	round_phase = "revealing"
	status_label.text = "Bucket locked: %s. Spin pass 1 for Pair A, then spin pass 2 for Pair B." % _get_bucket_title(bucket_name)
	_show_page(1, true)
	slot_reveal.call("begin_reveal", bucket_name)
	_refresh_ui()


func _on_slot_reveal_complete(round_payload: Dictionary) -> void:
	if round_phase != "revealing":
		return
	current_round = round_payload.duplicate(true)
	round_phase = "decision"
	decision_scene.call("begin_decision", current_round, bank)
	status_label.text = "Route pairings locked for %s. Move to asteroid intercept." % _get_bucket_title(String(round_payload["bucket_id"]))
	_show_page(2, true)
	_refresh_ui()


func _on_decision_complete(result_payload: Dictionary) -> void:
	if round_phase != "decision":
		return
	var distance_a: float = float(current_round["pair_a_distance"])
	var distance_b: float = float(current_round["pair_b_distance"])
	var is_correct: bool = bool(result_payload["is_correct"])
	var correct_choice: String = String(result_payload["correct_choice"])
	var bank_change: int = int(result_payload["bank_delta"])
	var strike_change: int = int(result_payload["strike_delta"])
	var payout_bonus: int = int(result_payload.get("payout_bonus", 0))
	current_wager_amount = int(result_payload.get("wager_amount", 0))
	bank += bank_change
	strikes += strike_change
	run_distance_km += float(result_payload["distance_progress_delta"])
	personal_best_distance_km = max(personal_best_distance_km, run_distance_km)
	_update_distance_tracker()
	status_label.text = _build_resolution_text(is_correct, correct_choice, distance_a, distance_b, bank_change, strike_change, payout_bonus)
	if bank <= 0 or strikes >= MAX_STRIKES:
		round_phase = "game_over"
		current_wager_amount = 0
		var end_reason: String = "You reached three strikes."
		if bank <= 0:
			end_reason = "You ran out of bank."
		status_label.text += "\nGame over. %s Final bank: $%d." % [end_reason, max(bank, 0)]
		_refresh_ui()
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
	decision_scene.visible = round_phase == "decision"
	restart_button.visible = round_phase == "game_over"
	stage_footer.visible = round_phase == "game_over"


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
	if page_index == 1:
		return reveal_page
	return decision_page


func _apply_page_visibility(page_index: int) -> void:
	pachinko_page.visible = page_index == 0
	reveal_page.visible = page_index == 1
	decision_page.visible = page_index == 2


func _get_bucket_title(bucket_name: String) -> String:
	var display: Dictionary = BUCKET_DISPLAY.get(bucket_name, {"title": bucket_name}) as Dictionary
	return String(display["title"])


func _update_distance_tracker() -> void:
	distance_tracker.call("set_run_distance", run_distance_km)
	distance_tracker.call("set_personal_best", personal_best_distance_km)
