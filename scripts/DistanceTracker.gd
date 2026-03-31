@tool
extends PanelContainer

const BAND_HEIGHT: float = 120.0
const EARTH_SECTION_HEIGHT: float = 112.0
const MARKER_WIDTH: float = 88.0
const MARKER_HEIGHT: float = 30.0
const KM_PER_SCROLL_STEP: float = 2200.0
const EDITOR_PREVIEW_DISTANCE: float = 12450.0
const EDITOR_PREVIEW_BEST: float = 38200.0

@onready var distance_label: Label = $TrackerMargin/TrackerVBox/DistanceLabel
@onready var best_label: Label = $TrackerMargin/TrackerVBox/BestLabel
@onready var track_clip: Control = $TrackerMargin/TrackerVBox/TrackFrame/TrackClip
@onready var band_a: ColorRect = $TrackerMargin/TrackerVBox/TrackFrame/TrackClip/BandA
@onready var band_b: ColorRect = $TrackerMargin/TrackerVBox/TrackFrame/TrackClip/BandB
@onready var band_c: ColorRect = $TrackerMargin/TrackerVBox/TrackFrame/TrackClip/BandC
@onready var band_d: ColorRect = $TrackerMargin/TrackerVBox/TrackFrame/TrackClip/BandD
@onready var atmosphere_high: ColorRect = $TrackerMargin/TrackerVBox/TrackFrame/TrackClip/AtmosphereHigh
@onready var atmosphere_low: ColorRect = $TrackerMargin/TrackerVBox/TrackFrame/TrackClip/AtmosphereLow
@onready var earth_glow: ColorRect = $TrackerMargin/TrackerVBox/TrackFrame/TrackClip/EarthGlow
@onready var star_label_a: Label = $TrackerMargin/TrackerVBox/TrackFrame/TrackClip/StarLabelA
@onready var star_label_b: Label = $TrackerMargin/TrackerVBox/TrackFrame/TrackClip/StarLabelB
@onready var ship_marker: PanelContainer = $TrackerMargin/TrackerVBox/TrackFrame/TrackClip/ShipMarker

var current_distance_km: float = 0.0
var personal_best_km: float = 0.0


func _ready() -> void:
	if not track_clip.resized.is_connected(_update_visuals):
		track_clip.resized.connect(_update_visuals)
	call_deferred("_update_visuals")


func set_run_distance(value: float) -> void:
	current_distance_km = max(value, 0.0)
	_update_visuals()


func set_personal_best(value: float) -> void:
	personal_best_km = max(value, 0.0)
	_update_visuals()


func _update_visuals() -> void:
	if not is_node_ready():
		return
	var track_size: Vector2 = track_clip.size
	if track_size.x <= 0.0 or track_size.y <= 0.0:
		return
	var shown_distance: float = current_distance_km
	var shown_best: float = personal_best_km
	if Engine.is_editor_hint() and shown_distance <= 0.0 and shown_best <= 0.0:
		shown_distance = EDITOR_PREVIEW_DISTANCE
		shown_best = EDITOR_PREVIEW_BEST
	distance_label.text = "Distance %.0f km" % shown_distance
	best_label.text = "PB %.0f km" % shown_best
	var width: float = track_size.x
	var height: float = track_size.y
	var top_space_height: float = max(height - EARTH_SECTION_HEIGHT, 1.0)
	var band_nodes: Array = [band_a, band_b, band_c, band_d]
	var scroll_offset: float = fmod(shown_distance / KM_PER_SCROLL_STEP * BAND_HEIGHT, BAND_HEIGHT * band_nodes.size())
	var total_band_height: float = BAND_HEIGHT * band_nodes.size()
	for i in range(band_nodes.size()):
		var band: ColorRect = band_nodes[i] as ColorRect
		band.size = Vector2(width, BAND_HEIGHT + 2.0)
		var band_y: float = top_space_height - total_band_height + i * BAND_HEIGHT + scroll_offset
		while band_y > top_space_height:
			band_y -= total_band_height
		band.position = Vector2(0.0, band_y)
	atmosphere_high.size = Vector2(width, 58.0)
	atmosphere_high.position = Vector2(0.0, height - EARTH_SECTION_HEIGHT)
	atmosphere_low.size = Vector2(width, 44.0)
	atmosphere_low.position = Vector2(0.0, height - 54.0)
	earth_glow.size = Vector2(width, 32.0)
	earth_glow.position = Vector2(0.0, height - 24.0)
	star_label_a.size = Vector2(width, 24.0)
	star_label_a.position = Vector2(0.0, 34.0 + fmod(scroll_offset * 0.35, 90.0))
	star_label_b.size = Vector2(width, 24.0)
	star_label_b.position = Vector2(0.0, 122.0 + fmod(scroll_offset * 0.28, 100.0))
	ship_marker.size = Vector2(MARKER_WIDTH, MARKER_HEIGHT)
	var marker_min_y: float = 54.0
	var marker_max_y: float = height - EARTH_SECTION_HEIGHT - MARKER_HEIGHT * 0.5
	var marker_progress: float = min(shown_distance / (KM_PER_SCROLL_STEP * 4.0), 1.0)
	var marker_y: float = lerp(marker_max_y, marker_min_y, marker_progress)
	ship_marker.position = Vector2((width - MARKER_WIDTH) * 0.5, marker_y)
