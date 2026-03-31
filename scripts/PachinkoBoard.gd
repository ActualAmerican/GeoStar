@tool
extends Control

signal bucket_resolved(bucket_name: String)

const BUCKET_NAMES: Array[String] = ["Green", "Blue", "Purple", "Red", "Gold"]
const BUCKET_DISPLAY: Dictionary = {
	"Green": {"title": "Easy"},
	"Blue": {"title": "Balanced"},
	"Purple": {"title": "Global"},
	"Red": {"title": "Risk"},
	"Gold": {"title": "Wildcard"},
}
const CHIP_RADIUS: float = 13.5
const PEG_RADIUS: float = 14.0
const WALL_THICKNESS: float = 14.0
const DIVIDER_THICKNESS: float = 10.0
const SENSOR_HEIGHT: float = 92.0
const WALL_TOP_EXTENSION: float = 84.0
const CHIP_MASS: float = 0.78
const OUTRO_TIME: float = 0.95
const OUTRO_SETTLE_TIME: float = 0.12
const OUTRO_ZOOM_TIME: float = 0.42
const FLOOR_SETTLE_VELOCITY: float = 70.0
const FLOOR_SETTLE_Y_RATIO: float = 0.82
const IDLE_ZOOM: float = 1.0
const DROP_ZOOM: float = 1.12
const CHIP_BOUNCE: float = 0.14
const CHIP_FRICTION: float = 0.0
const BOARD_BOUNCE: float = 0.18
const BOARD_FRICTION: float = 0.0
const FLOOR_BOUNCE: float = 0.0
const FLOOR_FRICTION: float = 0.9
const LAUNCH_DOWNWARD_SPEED: float = 1.3
const PREVIEW_VELOCITY_INFLUENCE: float = 0.06
const INTERNAL_HEIGHT_MULTIPLIER: float = 3.35
const PREVIEW_SWEEP_SPEED: float = 1.15
const PREVIEW_EDGE_PADDING: float = 30.0
const INTRO_START_ZOOM: float = 1.22
const IDLE_OFFSET_RATIO: float = 0.08
const FOLLOW_OFFSET_RATIO: float = -0.56
const FOLLOW_LERP_SPEED: float = 8.5
const DROP_FOLLOW_LERP_SPEED: float = 7.5
const DROP_CAMERA_HONE_TIME: float = 0.18
const CHIP_GRAVITY_SCALE: float = 0.22
const CHIP_LINEAR_DAMP: float = 0.26
const CHIP_ANGULAR_DAMP: float = 0.30
const PEG_ROWS: int = 28
const STATE_INTRO_BUCKET_FOCUS: int = 0
const STATE_INTRO_REVEAL_BOARD: int = 1
const STATE_IDLE_READY: int = 2
const STATE_DROPPING: int = 3
const STATE_LANDING_OUTRO: int = 4
const STATE_LOCKED: int = 5
const OUTRO_PHASE_NONE: int = 0
const OUTRO_PHASE_SETTLE: int = 1
const OUTRO_PHASE_ZOOM_OUT: int = 2
const OUTRO_PHASE_CONSTELLATION: int = 3
const OUTRO_PHASE_DONE: int = 4
const LABEL_IDLE_BOB: float = 3.0
const LABEL_IDLE_SCALE: float = 0.035
const LABEL_IDLE_SPEED: float = 1.6

@onready var background: ColorRect = $BoardFrame/Background
@onready var editor_preview: Control = $BoardFrame/EditorPreview
@onready var board_viewport_container: SubViewportContainer = $BoardFrame/BoardViewportContainer
@onready var board_viewport: SubViewport = $BoardFrame/BoardViewportContainer/BoardViewport
@onready var world: Node2D = $BoardFrame/BoardViewportContainer/BoardViewport/World
@onready var board_camera: Camera2D = $BoardFrame/BoardViewportContainer/BoardViewport/World/BoardCamera
@onready var static_root: Node2D = $BoardFrame/BoardViewportContainer/BoardViewport/World/StaticRoot
@onready var sensor_root: Node2D = $BoardFrame/BoardViewportContainer/BoardViewport/World/SensorRoot
@onready var peg_fx_root: Node2D = $BoardFrame/BoardViewportContainer/BoardViewport/World/PegFxRoot
@onready var trace_root: Node2D = $BoardFrame/BoardViewportContainer/BoardViewport/World/TraceRoot
@onready var chip_root: Node2D = $BoardFrame/BoardViewportContainer/BoardViewport/World/ChipRoot
@onready var overlay: Control = $BoardFrame/Overlay
@onready var title_label: Label = $BoardFrame/Overlay/TitleLabel
@onready var dimmer: ColorRect = $BoardFrame/Overlay/Dimmer
@onready var bucket_green: Label = $BoardFrame/BoardViewportContainer/BoardViewport/World/ChamberLabels/BucketGreen
@onready var bucket_blue: Label = $BoardFrame/BoardViewportContainer/BoardViewport/World/ChamberLabels/BucketBlue
@onready var bucket_purple: Label = $BoardFrame/BoardViewportContainer/BoardViewport/World/ChamberLabels/BucketPurple
@onready var bucket_red: Label = $BoardFrame/BoardViewportContainer/BoardViewport/World/ChamberLabels/BucketRed
@onready var bucket_gold: Label = $BoardFrame/BoardViewportContainer/BoardViewport/World/ChamberLabels/BucketGold
@onready var badge_green: Panel = $BoardFrame/BoardViewportContainer/BoardViewport/World/ChamberLabels/BadgeGreen
@onready var badge_blue: Panel = $BoardFrame/BoardViewportContainer/BoardViewport/World/ChamberLabels/BadgeBlue
@onready var badge_purple: Panel = $BoardFrame/BoardViewportContainer/BoardViewport/World/ChamberLabels/BadgePurple
@onready var badge_red: Panel = $BoardFrame/BoardViewportContainer/BoardViewport/World/ChamberLabels/BadgeRed
@onready var badge_gold: Panel = $BoardFrame/BoardViewportContainer/BoardViewport/World/ChamberLabels/BadgeGold

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var board_locked: bool = false
var active_chip: RigidBody2D = null
var bucket_sent: bool = false
var pending_bucket_name: String = ""
var chamber_order: Array[String] = []
var bucket_centers: Array[float] = []
var bucket_labels: Array[Label] = []
var bucket_badges: Array[Panel] = []
var board_left: float = 0.0
var board_top: float = 0.0
var board_right: float = 0.0
var board_bottom: float = 0.0
var board_width: float = 0.0
var board_height: float = 0.0
var bucket_top: float = 0.0
var bucket_height: float = 0.0
var hit_trace_points: Array[Vector2] = []
var preview_chip: Node2D = null
var label_base_positions: Array[Vector2] = []
var badge_base_positions: Array[Vector2] = []
var preview_chip_x: float = 0.0
var preview_chip_velocity_x: float = 0.0
var preview_time: float = 0.0
var camera_target_scale: float = IDLE_ZOOM
var camera_target_offset: Vector2 = Vector2.ZERO
var current_camera_scale: float = IDLE_ZOOM
var current_camera_offset: Vector2 = Vector2.ZERO
var camera_tween: Tween = null
var preview_enabled: bool = false
var board_state: int = STATE_LOCKED
var intro_start_requested: bool = false
var drop_camera_elapsed: float = 0.0
var outro_phase: int = OUTRO_PHASE_NONE
var outro_camera_scale: float = IDLE_ZOOM
var outro_camera_offset: Vector2 = Vector2.ZERO
var outro_camera_zoom: Vector2 = Vector2.ONE
var outro_camera_position: Vector2 = Vector2.ZERO

func _ready() -> void:
	rng.randomize()
	editor_preview.visible = Engine.is_editor_hint()
	board_viewport_container.visible = not Engine.is_editor_hint()
	bucket_labels.clear()
	bucket_labels.append(bucket_green)
	bucket_labels.append(bucket_blue)
	bucket_labels.append(bucket_purple)
	bucket_labels.append(bucket_red)
	bucket_labels.append(bucket_gold)
	bucket_badges.clear()
	bucket_badges.append(badge_green)
	bucket_badges.append(badge_blue)
	bucket_badges.append(badge_purple)
	bucket_badges.append(badge_red)
	bucket_badges.append(badge_gold)
	label_base_positions.resize(bucket_labels.size())
	badge_base_positions.resize(bucket_badges.size())
	_style_bucket_labels()
	set_process(true)
	if not resized.is_connected(_rebuild_board):
		resized.connect(_rebuild_board)
	if Engine.is_editor_hint():
		call_deferred("_style_editor_preview")
		return
	call_deferred("_rebuild_board")
	call_deferred("reset_board")


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_update_preview_chip(delta)
	_update_camera_follow(delta)
	_update_bucket_settle()
	_update_bucket_label_idle(delta)


func is_busy() -> bool:
	return board_state != STATE_IDLE_READY


func reset_board() -> void:
	board_locked = false
	bucket_sent = false
	pending_bucket_name = ""
	preview_enabled = false
	board_state = STATE_LOCKED
	outro_phase = OUTRO_PHASE_NONE
	intro_start_requested = false
	dimmer.visible = false
	_clear_chip()
	_clear_trace()
	_clear_dynamic_nodes(peg_fx_root)
	_clear_preview_chip()
	if camera_tween != null:
		camera_tween.kill()
	camera_target_scale = IDLE_ZOOM
	camera_target_offset = Vector2.ZERO
	current_camera_scale = IDLE_ZOOM
	current_camera_offset = Vector2.ZERO
	preview_chip_velocity_x = 0.0
	drop_camera_elapsed = 0.0
	outro_camera_scale = IDLE_ZOOM
	outro_camera_offset = Vector2.ZERO
	outro_camera_zoom = Vector2.ONE
	outro_camera_position = Vector2.ZERO
	chamber_order = BUCKET_NAMES.duplicate()
	chamber_order.shuffle()
	_rebuild_board()
	call_deferred("_ensure_intro_started")


func drop_chip() -> bool:
	if board_state != STATE_IDLE_READY:
		return false
	if bucket_centers.is_empty():
		_rebuild_board()
	if bucket_centers.is_empty():
		return false
	board_locked = true
	board_state = STATE_DROPPING
	bucket_sent = false
	pending_bucket_name = ""
	dimmer.visible = false
	hit_trace_points.clear()
	_clear_trace()
	var start_x: float = preview_chip_x
	var start_velocity_x: float = preview_chip_velocity_x * PREVIEW_VELOCITY_INFLUENCE
	if preview_chip == null:
		start_x = 0.0
		start_velocity_x = 0.0
	_clear_preview_chip()
	drop_camera_elapsed = 0.0
	active_chip = _create_chip(start_x, start_velocity_x)
	chip_root.add_child(active_chip)
	camera_target_scale = DROP_ZOOM
	return true


func _rebuild_board() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	board_width = size.x * 0.88
	board_height = size.y * INTERNAL_HEIGHT_MULTIPLIER
	board_left = -board_width * 0.5
	board_top = -board_height * 0.18
	board_right = board_left + board_width
	board_bottom = board_top + board_height
	bucket_height = board_height * 0.10
	bucket_top = board_bottom - bucket_height
	_clear_dynamic_nodes(static_root)
	_clear_dynamic_nodes(sensor_root)
	_clear_dynamic_nodes(peg_fx_root)
	_clear_trace()
	_build_boundaries()
	_build_pegs()
	_build_buckets()
	_refresh_preview_chip()
	if not Engine.is_editor_hint() and not intro_start_requested and board_state == STATE_LOCKED:
		call_deferred("_ensure_intro_started")


func _style_editor_preview() -> void:
	if editor_preview == null:
		return
	var preview_chip_node: Label = editor_preview.get_node("PreviewInset/PreviewBoard/PreviewChip") as Label
	if preview_chip_node != null:
		preview_chip_node.add_theme_color_override("font_color", Color(0.98, 0.86, 0.34, 1.0))
	var peg_field: Control = editor_preview.get_node("PreviewInset/PreviewBoard/PreviewPegField") as Control
	if peg_field != null:
		for child in peg_field.get_children():
			var peg_label: Label = child as Label
			if peg_label != null:
				peg_label.add_theme_font_size_override("font_size", 34)
				peg_label.add_theme_color_override("font_color", Color(0.42, 0.78, 0.96, 0.95))
				peg_label.add_theme_color_override("font_outline_color", Color(0.03, 0.10, 0.18, 0.9))
				peg_label.add_theme_constant_override("outline_size", 3)
	var chamber_row: HBoxContainer = editor_preview.get_node("PreviewInset/PreviewBoard/PreviewChamberLabels") as HBoxContainer
	if chamber_row != null:
		var titles: Array[String] = ["Easy", "Balanced", "Global", "Risk", "Wildcard"]
		var accents: Array[Color] = [
			Color(0.48, 0.90, 0.56, 1.0),
			Color(0.44, 0.70, 0.98, 1.0),
			Color(0.78, 0.56, 0.96, 1.0),
			Color(0.96, 0.48, 0.48, 1.0),
			Color(0.98, 0.82, 0.38, 1.0),
		]
		for i in range(chamber_row.get_child_count()):
			var chamber: PanelContainer = chamber_row.get_child(i) as PanelContainer
			if chamber == null:
				continue
			var style: StyleBoxFlat = StyleBoxFlat.new()
			style.bg_color = Color(0.09, 0.12, 0.20, 0.92)
			style.border_color = accents[i]
			style.border_width_left = 2
			style.border_width_top = 2
			style.border_width_right = 2
			style.border_width_bottom = 2
			style.corner_radius_top_left = 9
			style.corner_radius_top_right = 9
			style.corner_radius_bottom_left = 9
			style.corner_radius_bottom_right = 9
			chamber.add_theme_stylebox_override("panel", style)
			var title: Label = chamber.get_node("Label") as Label
			if title != null:
				title.text = titles[i]
				title.add_theme_font_size_override("font_size", 18)
				title.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0, 1.0))
				title.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 0.95))
				title.add_theme_constant_override("outline_size", 4)


func _build_boundaries() -> void:
	var extended_wall_height: float = board_height + WALL_TOP_EXTENSION
	var extended_wall_center_y: float = board_top + board_height * 0.5 - WALL_TOP_EXTENSION * 0.5
	var roof_y: float = board_top - WALL_TOP_EXTENSION + WALL_THICKNESS * 0.5
	_add_static_rect(Vector2(0.0, roof_y), Vector2(board_width + WALL_THICKNESS * 2.0, WALL_THICKNESS), Color(0.84, 0.88, 0.98, 1.0))
	_add_static_rect(Vector2(board_left - WALL_THICKNESS * 0.5, extended_wall_center_y), Vector2(WALL_THICKNESS, extended_wall_height), Color(0.84, 0.88, 0.98, 1.0))
	_add_static_rect(Vector2(board_right + WALL_THICKNESS * 0.5, extended_wall_center_y), Vector2(WALL_THICKNESS, extended_wall_height), Color(0.84, 0.88, 0.98, 1.0))
	_add_static_rect_with_material(
		Vector2(0.0, board_bottom + WALL_THICKNESS * 0.5),
		Vector2(board_width + WALL_THICKNESS * 2.0, WALL_THICKNESS),
		Color(0.84, 0.88, 0.98, 1.0),
		FLOOR_BOUNCE,
		FLOOR_FRICTION
	)
	var bucket_width: float = board_width / 5.0
	for i in range(4):
		var divider_x: float = board_left + bucket_width * float(i + 1)
		_add_static_rect(Vector2(divider_x, bucket_top + bucket_height * 0.5), Vector2(DIVIDER_THICKNESS, bucket_height), Color(0.68, 0.74, 0.90, 1.0))


func _build_pegs() -> void:
	var top_y: float = board_top + board_height * 0.10
	var bottom_y: float = bucket_top - board_height * 0.05
	var usable_left: float = board_left + WALL_THICKNESS + PEG_RADIUS * 1.8
	var usable_right: float = board_right - WALL_THICKNESS - PEG_RADIUS * 1.8
	var span: float = usable_right - usable_left
	var peg_index: int = 0
	for row in range(PEG_ROWS):
		var t: float = float(row) / float(max(PEG_ROWS - 1, 1))
		var y: float = lerp(top_y, bottom_y, t)
		var peg_count: int = 6
		var spacing: float = span / 5.0
		var start_x: float = usable_left
		if row % 2 != 0:
			peg_count = 5
			spacing = span / 5.0
			start_x = usable_left + spacing * 0.5
		for col in range(peg_count):
			var peg_x: float = start_x + spacing * float(col)
			_add_peg(Vector2(peg_x, y), _peg_color(peg_index))
			peg_index += 1


func _refresh_preview_chip() -> void:
	if bucket_centers.is_empty():
		return
	if is_busy() or not preview_enabled:
		_clear_preview_chip()
		return
	if preview_chip == null:
		preview_chip = _create_preview_chip()
		chip_root.add_child(preview_chip)
	preview_chip.visible = true
	preview_chip.position.y = board_top + 40.0
	preview_chip_x = 0.0
	preview_chip_velocity_x = 0.0
	preview_chip.position.x = preview_chip_x


func _build_buckets() -> void:
	if chamber_order.size() != BUCKET_NAMES.size():
		chamber_order = BUCKET_NAMES.duplicate()
	bucket_centers.clear()
	var bucket_width: float = board_width / 5.0
	for i in range(5):
		var bucket_left_local: float = board_left + bucket_width * float(i)
		var center_x: float = bucket_left_local + bucket_width * 0.5
		bucket_centers.append(center_x)
		var bucket_name: String = chamber_order[i]
		var label: Label = bucket_labels[i]
		var badge: Panel = bucket_badges[i]
		label.text = _bucket_display_text(bucket_name)
		label.modulate = _bucket_color_for_name(bucket_name)
		var badge_size: Vector2 = Vector2(bucket_width - 12.0, 30.0)
		var badge_position: Vector2 = Vector2(bucket_left_local + 6.0, bucket_top + bucket_height - 38.0)
		badge.position = badge_position
		badge.size = badge_size
		label.position = badge_position + Vector2(0.0, -1.0)
		label.size = badge_size
		label.pivot_offset = label.size * 0.5
		badge.pivot_offset = badge.size * 0.5
		_style_badge(badge, bucket_name)
		label_base_positions[i] = label.position
		badge_base_positions[i] = badge.position
		var sensor: Area2D = Area2D.new()
		sensor.position = Vector2(center_x, bucket_top + bucket_height * 0.5)
		var sensor_shape: CollisionShape2D = CollisionShape2D.new()
		var rectangle: RectangleShape2D = RectangleShape2D.new()
		rectangle.size = Vector2(bucket_width - DIVIDER_THICKNESS, SENSOR_HEIGHT)
		sensor_shape.shape = rectangle
		sensor.add_child(sensor_shape)
		sensor.body_entered.connect(_on_bucket_sensor_entered.bind(bucket_name))
		sensor_root.add_child(sensor)


func _add_peg(center: Vector2, color: Color) -> void:
	var peg_body: StaticBody2D = StaticBody2D.new()
	peg_body.position = center
	var collider: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = PEG_RADIUS
	collider.shape = circle
	peg_body.add_child(collider)
	var glow: Polygon2D = Polygon2D.new()
	glow.name = "Glow"
	glow.polygon = _star_points(PEG_RADIUS * 1.85, PEG_RADIUS * 0.95, 5)
	glow.color = Color(color.r, color.g, color.b, 0.18)
	peg_body.add_child(glow)
	var star: Polygon2D = Polygon2D.new()
	star.name = "Star"
	star.polygon = _star_points(PEG_RADIUS * 1.35, PEG_RADIUS * 0.58, 5)
	star.color = color
	peg_body.add_child(star)
	var hit_area: Area2D = Area2D.new()
	hit_area.name = "HitArea"
	var hit_shape: CollisionShape2D = CollisionShape2D.new()
	var hit_circle: CircleShape2D = CircleShape2D.new()
	hit_circle.radius = PEG_RADIUS * 1.45
	hit_shape.shape = hit_circle
	hit_area.add_child(hit_shape)
	hit_area.body_entered.connect(_on_peg_area_entered.bind(peg_body))
	peg_body.add_child(hit_area)
	static_root.add_child(peg_body)


func _create_preview_chip() -> Node2D:
	var chip_preview: Node2D = Node2D.new()
	chip_preview.name = "PreviewChip"
	var halo: Polygon2D = Polygon2D.new()
	halo.polygon = _circle_points(CHIP_RADIUS * 1.45, 18)
	halo.color = Color(0.98, 0.90, 0.52, 0.18)
	chip_preview.add_child(halo)
	var body_fill: Polygon2D = Polygon2D.new()
	body_fill.polygon = _circle_points(CHIP_RADIUS, 18)
	body_fill.color = Color(0.98, 0.86, 0.34, 0.95)
	chip_preview.add_child(body_fill)
	return chip_preview


func _create_chip(start_x: float, launch_velocity_x: float) -> RigidBody2D:
	var chip: RigidBody2D = RigidBody2D.new()
	chip.name = "Chip"
	chip.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	chip.contact_monitor = true
	chip.max_contacts_reported = 8
	chip.lock_rotation = true
	chip.gravity_scale = CHIP_GRAVITY_SCALE
	chip.mass = CHIP_MASS
	chip.linear_damp = CHIP_LINEAR_DAMP
	chip.angular_damp = CHIP_ANGULAR_DAMP
	chip.physics_material_override = PhysicsMaterial.new()
	chip.physics_material_override.bounce = CHIP_BOUNCE
	chip.physics_material_override.friction = CHIP_FRICTION
	var clamped_launch_x: float = clamp(launch_velocity_x, -28.0, 28.0)
	chip.position = Vector2(start_x, board_top + 96.0)
	chip.linear_velocity = Vector2(clamped_launch_x, LAUNCH_DOWNWARD_SPEED)
	chip.angular_velocity = 0.0
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = CHIP_RADIUS
	shape.shape = circle
	chip.add_child(shape)
	var body_fill: Polygon2D = Polygon2D.new()
	body_fill.polygon = _circle_points(CHIP_RADIUS, 18)
	body_fill.color = Color(0.98, 0.86, 0.34, 1.0)
	chip.add_child(body_fill)
	return chip


func _on_peg_area_entered(body: Node, peg_body: StaticBody2D) -> void:
	if active_chip == null:
		return
	if body != active_chip:
		return
	_record_hit(peg_body.position)
	_pulse_peg(peg_body)


func _record_hit(hit_position: Vector2) -> void:
	if hit_trace_points.is_empty():
		hit_trace_points.append(hit_position)
		return
	var last_point: Vector2 = hit_trace_points[hit_trace_points.size() - 1]
	if last_point.distance_to(hit_position) > 8.0:
		hit_trace_points.append(hit_position)


func _pulse_peg(peg_body: StaticBody2D) -> void:
	var glow: Polygon2D = peg_body.get_node("Glow") as Polygon2D
	var star: Polygon2D = peg_body.get_node("Star") as Polygon2D
	if glow == null or star == null:
		return
	glow.scale = Vector2.ONE
	star.scale = Vector2.ONE
	glow.color.a = 0.42
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(glow, "scale", Vector2.ONE * 1.28, 0.12)
	tween.parallel().tween_property(star, "scale", Vector2.ONE * 1.12, 0.12)
	tween.parallel().tween_property(glow, "color:a", 0.84, 0.12)
	tween.tween_property(glow, "scale", Vector2.ONE, 0.24)
	tween.parallel().tween_property(star, "scale", Vector2.ONE, 0.24)
	tween.parallel().tween_property(glow, "color:a", 0.18, 0.24)


func _on_bucket_sensor_entered(body: Node, bucket_name: String) -> void:
	if active_chip == null:
		return
	if body != active_chip:
		return
	if pending_bucket_name != "":
		return
	pending_bucket_name = bucket_name


func _begin_finish_drop_sequence() -> void:
	if active_chip == null or not is_instance_valid(active_chip):
		return
	if board_state == STATE_LANDING_OUTRO or board_state == STATE_LOCKED:
		return
	board_state = STATE_LANDING_OUTRO
	outro_phase = OUTRO_PHASE_SETTLE
	if active_chip != null:
		active_chip.freeze = true
		active_chip.linear_velocity = Vector2.ZERO
		active_chip.angular_velocity = 0.0
	dimmer.visible = true
	outro_camera_scale = _get_full_board_scale()
	outro_camera_offset = _get_full_board_offset(outro_camera_scale)
	outro_camera_zoom = _get_full_board_zoom()
	outro_camera_position = _get_full_board_center()
	camera_target_scale = outro_camera_scale
	camera_target_offset = outro_camera_offset
	if camera_tween != null:
		camera_tween.kill()
	camera_tween = create_tween()
	camera_tween.set_trans(Tween.TRANS_CUBIC)
	camera_tween.set_ease(Tween.EASE_IN_OUT)
	camera_tween.tween_interval(OUTRO_SETTLE_TIME)
	camera_tween.tween_callback(_start_outro_zoom)


func _complete_outro() -> void:
	if camera_tween != null:
		camera_tween.kill()
	camera_tween = null
	_clear_chip()
	_clear_trace()
	drop_camera_elapsed = 0.0
	outro_phase = OUTRO_PHASE_DONE
	board_state = STATE_LOCKED
	if bucket_sent:
		return
	bucket_sent = true
	bucket_resolved.emit(pending_bucket_name)


func _draw_hit_trace() -> void:
	_clear_trace()
	if hit_trace_points.size() < 2:
		return
	var line: Line2D = Line2D.new()
	line.width = 2.0
	line.default_color = Color(0.78, 0.92, 1.0, 0.92)
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	for point in hit_trace_points:
		line.add_point(point)
	trace_root.add_child(line)
	var tween: Tween = create_tween()
	tween.tween_property(line, "modulate:a", 0.0, OUTRO_TIME)


func _start_outro_zoom() -> void:
	outro_phase = OUTRO_PHASE_ZOOM_OUT
	if camera_tween != null:
		camera_tween.kill()
	camera_tween = create_tween()
	camera_tween.set_trans(Tween.TRANS_CUBIC)
	camera_tween.set_ease(Tween.EASE_IN_OUT)
	camera_tween.tween_property(board_camera, "zoom", outro_camera_zoom, OUTRO_ZOOM_TIME)
	camera_tween.parallel().tween_property(board_camera, "position", outro_camera_position, OUTRO_ZOOM_TIME)
	camera_tween.tween_callback(_start_constellation_outro)


func _start_constellation_outro() -> void:
	outro_phase = OUTRO_PHASE_CONSTELLATION
	current_camera_scale = outro_camera_scale
	current_camera_offset = outro_camera_offset
	if board_camera != null:
		board_camera.zoom = outro_camera_zoom
		board_camera.position = outro_camera_position
	_draw_hit_trace()
	if camera_tween != null:
		camera_tween.kill()
	camera_tween = create_tween()
	camera_tween.tween_interval(OUTRO_TIME)
	camera_tween.finished.connect(_complete_outro)


func _update_bucket_settle() -> void:
	if board_state != STATE_DROPPING:
		return
	if pending_bucket_name == "":
		return
	if active_chip == null or not is_instance_valid(active_chip):
		return
	var settle_y: float = bucket_top + bucket_height * FLOOR_SETTLE_Y_RATIO
	var velocity_ok: bool = abs(active_chip.linear_velocity.y) <= FLOOR_SETTLE_VELOCITY
	if active_chip.position.y >= settle_y and velocity_ok:
		call_deferred("_begin_finish_drop_sequence")


func _update_preview_chip(delta: float) -> void:
	if preview_chip == null:
		return
	if is_busy() or not preview_enabled:
		preview_chip.visible = false
		return
	if board_width <= 0.0:
		return
	preview_time += delta * PREVIEW_SWEEP_SPEED
	var min_x: float = board_left + WALL_THICKNESS + CHIP_RADIUS + PREVIEW_EDGE_PADDING
	var max_x: float = board_right - WALL_THICKNESS - CHIP_RADIUS - PREVIEW_EDGE_PADDING
	var previous_x: float = preview_chip_x
	preview_chip_x = lerp(min_x, max_x, (sin(preview_time) + 1.0) * 0.5)
	preview_chip_velocity_x = (preview_chip_x - previous_x) / max(delta, 0.0001)
	preview_chip.position = Vector2(preview_chip_x, board_top + 40.0)
	preview_chip.visible = true


func _update_camera_follow(delta: float) -> void:
	var target_scale: float = camera_target_scale
	var target_offset: Vector2 = camera_target_offset
	if board_state == STATE_LANDING_OUTRO:
		return
	if board_state == STATE_DROPPING and active_chip != null and is_instance_valid(active_chip):
		drop_camera_elapsed += delta
		var fall_progress: float = inverse_lerp(board_top + 96.0, bucket_top, active_chip.position.y)
		fall_progress = clamp(fall_progress, 0.0, 1.0)
		target_scale = lerp(DROP_ZOOM, DROP_ZOOM * 1.04, fall_progress)
		var target_offset_drop: Vector2 = -active_chip.position * target_scale
		if drop_camera_elapsed < DROP_CAMERA_HONE_TIME:
			var hone_weight: float = clamp(delta * (DROP_FOLLOW_LERP_SPEED * 2.2), 0.0, 1.0)
			current_camera_scale = lerp(current_camera_scale, target_scale, hone_weight)
			current_camera_offset = current_camera_offset.lerp(target_offset_drop, hone_weight)
		else:
			current_camera_scale = target_scale
			current_camera_offset = target_offset_drop
		_apply_camera_state()
		return
	elif preview_chip != null and preview_chip.visible:
		target_offset.x = clamp(-preview_chip.position.x * 0.14, -48.0, 48.0)
	var weight: float = clamp(delta * FOLLOW_LERP_SPEED, 0.0, 1.0)
	current_camera_offset = current_camera_offset.lerp(target_offset, weight)
	current_camera_scale = lerp(current_camera_scale, target_scale, weight)
	_apply_camera_state()


func _apply_camera_state() -> void:
	if board_camera == null:
		return
	var safe_scale: float = max(current_camera_scale, 0.001)
	board_camera.zoom = Vector2.ONE / safe_scale
	board_camera.position = -current_camera_offset / safe_scale


func _add_static_rect(center: Vector2, body_size: Vector2, color: Color) -> void:
	_add_static_rect_with_material(center, body_size, color, BOARD_BOUNCE, BOARD_FRICTION)


func _add_static_rect_with_material(center: Vector2, body_size: Vector2, color: Color, bounce: float, friction: float) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.position = center
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.bounce = bounce
	body.physics_material_override.friction = friction
	var collider: CollisionShape2D = CollisionShape2D.new()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = body_size
	collider.shape = shape
	body.add_child(collider)
	var poly: Polygon2D = Polygon2D.new()
	poly.polygon = PackedVector2Array([
		Vector2(-body_size.x * 0.5, -body_size.y * 0.5),
		Vector2(body_size.x * 0.5, -body_size.y * 0.5),
		Vector2(body_size.x * 0.5, body_size.y * 0.5),
		Vector2(-body_size.x * 0.5, body_size.y * 0.5),
	])
	poly.color = color
	body.add_child(poly)
	static_root.add_child(body)


func _get_full_board_scale() -> float:
	var world_left: float = board_left - WALL_THICKNESS
	var world_right: float = board_right + WALL_THICKNESS
	var world_top: float = board_top - WALL_TOP_EXTENSION
	var world_bottom: float = board_bottom + WALL_THICKNESS
	var world_width: float = world_right - world_left
	var world_height: float = world_bottom - world_top
	var width_fit: float = (size.x * 0.96) / max(world_width, 1.0)
	var height_fit: float = (size.y * 0.96) / max(world_height, 1.0)
	return min(min(width_fit, height_fit), IDLE_ZOOM)


func _get_full_board_center() -> Vector2:
	var world_top: float = board_top - WALL_TOP_EXTENSION
	var world_bottom: float = board_bottom + WALL_THICKNESS
	return Vector2(0.0, (world_top + world_bottom) * 0.5)


func _get_full_board_zoom() -> Vector2:
	var safe_scale: float = max(_get_full_board_scale(), 0.001)
	return Vector2.ONE / safe_scale


func _get_full_board_offset(scale_value: float) -> Vector2:
	return -_get_full_board_center() * scale_value


func _clear_dynamic_nodes(root: Node) -> void:
	for child in root.get_children():
		child.queue_free()


func _clear_chip() -> void:
	if active_chip != null and is_instance_valid(active_chip):
		active_chip.queue_free()
	active_chip = null


func _clear_preview_chip() -> void:
	if preview_chip != null and is_instance_valid(preview_chip):
		preview_chip.queue_free()
	preview_chip = null
	preview_chip_velocity_x = 0.0


func _clear_trace() -> void:
	_clear_dynamic_nodes(trace_root)


func _ensure_intro_started() -> void:
	if intro_start_requested:
		return
	if size.x <= 0.0 or size.y <= 0.0 or board_height <= 0.0:
		return
	intro_start_requested = true
	_start_intro_sequence()


func _start_intro_sequence() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		intro_start_requested = false
		return
	if camera_tween != null:
		camera_tween.kill()
	board_state = STATE_INTRO_BUCKET_FOCUS
	preview_enabled = false
	preview_time = 0.0
	camera_target_scale = INTRO_START_ZOOM
	camera_target_offset = Vector2(0.0, -board_height * 0.56)
	current_camera_scale = INTRO_START_ZOOM
	current_camera_offset = camera_target_offset
	_apply_camera_state()
	camera_tween = create_tween()
	camera_tween.set_trans(Tween.TRANS_CUBIC)
	camera_tween.set_ease(Tween.EASE_IN_OUT)
	camera_tween.tween_interval(0.08)
	camera_tween.tween_callback(func() -> void:
		board_state = STATE_INTRO_REVEAL_BOARD
	)
	camera_tween.tween_property(self, "camera_target_scale", IDLE_ZOOM, 0.9)
	camera_tween.parallel().tween_property(self, "camera_target_offset", Vector2(0.0, board_height * IDLE_OFFSET_RATIO), 0.9)
	camera_tween.finished.connect(_finish_intro_sequence)


func _finish_intro_sequence() -> void:
	if camera_tween != null:
		camera_tween.kill()
	camera_tween = null
	preview_enabled = true
	board_state = STATE_IDLE_READY
	camera_target_scale = IDLE_ZOOM
	camera_target_offset = Vector2(0.0, board_height * IDLE_OFFSET_RATIO)
	_refresh_preview_chip()


func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i in range(segments):
		var angle: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points


func _star_points(outer_radius: float, inner_radius: float, points_per_star: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i in range(points_per_star * 2):
		var angle: float = -PI * 0.5 + PI * float(i) / float(points_per_star)
		var radius: float = outer_radius
		if i % 2 != 0:
			radius = inner_radius
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points


func _peg_color(index: int) -> Color:
	var colors: Array[Color] = [
		Color(0.30, 0.74, 0.60, 1.0),
		Color(0.34, 0.58, 0.94, 1.0),
		Color(0.70, 0.46, 0.88, 1.0),
		Color(0.90, 0.38, 0.38, 1.0),
		Color(0.96, 0.78, 0.34, 1.0),
	]
	return colors[index % colors.size()]


func _bucket_color_for_name(bucket_name: String) -> Color:
	match bucket_name:
		"Green":
			return Color(0.48, 0.90, 0.56, 1.0)
		"Blue":
			return Color(0.44, 0.70, 0.98, 1.0)
		"Purple":
			return Color(0.78, 0.56, 0.96, 1.0)
		"Red":
			return Color(0.96, 0.48, 0.48, 1.0)
		"Gold":
			return Color(0.98, 0.82, 0.38, 1.0)
	return Color(1.0, 1.0, 1.0, 1.0)


func _bucket_display_text(bucket_name: String) -> String:
	var display: Dictionary = BUCKET_DISPLAY.get(bucket_name, {"title": bucket_name}) as Dictionary
	return String(display["title"])


func _style_bucket_labels() -> void:
	var fancy_font: SystemFont = SystemFont.new()
	fancy_font.font_names = PackedStringArray(["Georgia", "Trebuchet MS", "Verdana", "Arial"])
	for label in bucket_labels:
		label.add_theme_font_override("font", fancy_font)
		label.add_theme_font_size_override("font_size", 22)
		label.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 0.98))
		label.add_theme_constant_override("outline_size", 5)
		label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.55))
		label.add_theme_constant_override("shadow_offset_x", 0)
		label.add_theme_constant_override("shadow_offset_y", 3)
		label.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0, 1.0))
		label.scale = Vector2.ONE


func _update_bucket_label_idle(_delta: float) -> void:
	if bucket_labels.is_empty():
		return
	var time: float = Time.get_ticks_msec() / 1000.0
	for i in range(bucket_labels.size()):
		var label: Label = bucket_labels[i]
		var badge: Panel = bucket_badges[i]
		if label == null:
			continue
		var phase: float = time * LABEL_IDLE_SPEED + float(i) * 0.55
		var bob: float = sin(phase) * LABEL_IDLE_BOB
		var pulse: float = 1.0 + sin(phase * 1.1) * LABEL_IDLE_SCALE
		var badge_pulse: float = 1.0 + sin(phase * 1.05) * (LABEL_IDLE_SCALE * 0.55)
		if badge != null:
			badge.position = badge_base_positions[i] + Vector2(0.0, bob)
			badge.scale = Vector2.ONE * badge_pulse
		label.position = label_base_positions[i] + Vector2(0.0, bob)
		label.scale = Vector2.ONE * pulse


func _style_badge(badge: Panel, bucket_name: String) -> void:
	var accent: Color = _bucket_color_for_name(bucket_name)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.12, 0.20, 0.88)
	style.border_color = accent.lightened(0.12)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.shadow_color = Color(accent.r, accent.g, accent.b, 0.18)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 2)
	badge.add_theme_stylebox_override("panel", style)
