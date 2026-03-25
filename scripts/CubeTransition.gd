extends Control

signal transition_finished

const BASE_DURATION_MULTIPLIER: float = 1.9

@onready var shadow: ColorRect = $Shadow
@onready var canvas_root: Node2D = $CanvasRoot
@onready var from_quad: Polygon2D = $CanvasRoot/FromQuad
@onready var to_quad: Polygon2D = $CanvasRoot/ToQuad

var active_tween: Tween = null
var _progress: float = 0.0
var progress: float:
	set = _set_progress
var is_forward: bool = true
var capture_token: int = 0


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func play_transition(from_page: Control, to_page: Control, forward: bool, duration: float) -> void:
	capture_token += 1
	var token: int = capture_token
	if from_page == null or to_page == null:
		return
	if active_tween != null:
		active_tween.kill()
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	from_page.visible = true
	to_page.visible = false
	await RenderingServer.frame_post_draw
	if token != capture_token:
		return
	var from_texture: Texture2D = _capture_stage_texture()
	from_page.visible = false
	to_page.visible = true
	await RenderingServer.frame_post_draw
	if token != capture_token:
		return
	var to_texture: Texture2D = _capture_stage_texture()
	from_page.visible = false
	to_page.visible = false
	if from_texture == null or to_texture == null:
		to_page.visible = true
		transition_finished.emit()
		return
	is_forward = forward
	progress = 0.0
	from_quad.texture = from_texture
	to_quad.texture = to_texture
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	shadow.color.a = 0.0
	_update_quads()
	var transition_time: float = duration * BASE_DURATION_MULTIPLIER
	active_tween = create_tween()
	active_tween.set_trans(Tween.TRANS_SINE)
	active_tween.set_ease(Tween.EASE_IN_OUT)
	active_tween.tween_property(self, "progress", 1.0, transition_time)
	active_tween.parallel().tween_method(_set_shadow_alpha, 0.0, 0.32, transition_time * 0.5)
	active_tween.parallel().tween_method(_set_shadow_alpha, 0.32, 0.0, transition_time * 0.5).set_delay(transition_time * 0.5)
	active_tween.finished.connect(_finish_transition.bind(to_page))


func _capture_stage_texture() -> Texture2D:
	var viewport_texture: ViewportTexture = get_viewport().get_texture()
	if viewport_texture == null:
		return null
	var image: Image = viewport_texture.get_image()
	if image == null or image.is_empty():
		return null
	image.flip_y()
	var rect: Rect2 = get_global_rect()
	var crop_left: int = maxi(0, int(round(rect.position.x)))
	var crop_top: int = maxi(0, int(round(rect.position.y)))
	var crop_width: int = mini(int(round(rect.size.x)), image.get_width() - crop_left)
	var crop_height: int = mini(int(round(rect.size.y)), image.get_height() - crop_top)
	if crop_width <= 0 or crop_height <= 0:
		return null
	var cropped: Image = Image.create(crop_width, crop_height, false, image.get_format())
	cropped.blit_rect(image, Rect2i(crop_left, crop_top, crop_width, crop_height), Vector2i.ZERO)
	return ImageTexture.create_from_image(cropped)


func _set_progress(value: float) -> void:
	_progress = value
	_update_quads()


func _update_quads() -> void:
	var width: float = size.x
	var height: float = size.y
	if width <= 0.0 or height <= 0.0:
		return
	var p: float = clamp(_progress, 0.0, 1.0)
	var from_progress: float = sin(p * PI * 0.5)
	var to_progress: float = 1.0 - cos(p * PI * 0.5)
	var depth_curve: float = sin(p * PI)
	var inset: float = height * (0.035 + depth_curve * 0.10)
	var min_width: float = width * 0.10
	var side_slide: float = width * 0.018 * depth_curve
	var from_points: PackedVector2Array
	var to_points: PackedVector2Array
	if is_forward:
		var from_right: float = lerp(width, min_width, from_progress)
		var from_inset: float = inset * from_progress
		from_points = PackedVector2Array([
			Vector2(side_slide, 0.0),
			Vector2(from_right, from_inset),
			Vector2(from_right, height - from_inset),
			Vector2(side_slide, height),
		])
		var to_left: float = lerp(width - min_width * 0.55, 0.0, to_progress)
		var to_inset: float = inset * (1.0 - to_progress) * 0.55
		to_points = PackedVector2Array([
			Vector2(to_left, to_inset),
			Vector2(width - side_slide, 0.0),
			Vector2(width - side_slide, height),
			Vector2(to_left, height - to_inset),
		])
	else:
		var from_left: float = lerp(0.0, width - min_width, from_progress)
		var from_inset_back: float = inset * from_progress
		from_points = PackedVector2Array([
			Vector2(from_left, from_inset_back),
			Vector2(width - side_slide, 0.0),
			Vector2(width - side_slide, height),
			Vector2(from_left, height - from_inset_back),
		])
		var to_right: float = lerp(min_width * 0.55, width, to_progress)
		var to_inset_back: float = inset * (1.0 - to_progress) * 0.55
		to_points = PackedVector2Array([
			Vector2(side_slide, 0.0),
			Vector2(to_right, to_inset_back),
			Vector2(to_right, height - to_inset_back),
			Vector2(side_slide, height),
		])
	from_quad.polygon = from_points
	to_quad.polygon = to_points
	var uv_rect: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(width, 0.0),
		Vector2(width, height),
		Vector2(0.0, height),
	])
	from_quad.uv = uv_rect
	to_quad.uv = uv_rect
	from_quad.color = Color(lerp(1.0, 0.58, from_progress), lerp(1.0, 0.60, from_progress), lerp(1.0, 0.68, from_progress), 1.0)
	to_quad.color = Color(lerp(0.72, 1.0, to_progress), lerp(0.74, 1.0, to_progress), lerp(0.80, 1.0, to_progress), 1.0)


func _set_shadow_alpha(value: float) -> void:
	shadow.color.a = value


func _finish_transition(to_page: Control) -> void:
	active_tween = null
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	from_quad.texture = null
	to_quad.texture = null
	if to_page != null:
		to_page.visible = true
	transition_finished.emit()
