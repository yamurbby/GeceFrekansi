class_name GFTitleAmbience
extends Node2D
## Başlık ekranının canlılığı, arka plan görselinin üstüne kodla çizilir:
## - Yıldızlar: ayardaki noktalarda 1 px; her biri kendi süresi ve fazıyla yavaşça göz kırpar.
## - Kule ışığı: beacon_on_time yanık, beacon_off_time sönük bir nokta; her yanışta ring_time içinde genişleyip
##   solan 1 px'lik bir halka.

@export var settings: GFTitleSettings

var _time: float = 0.0
var _periods: Array[float] = []
var _phases: Array[float] = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = settings.star_seed
	for i in settings.stars.size():
		_periods.append(rng.randf_range(settings.star_period_min, settings.star_period_max))
		_phases.append(rng.randf() * TAU)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Kule ışığı şu an yanık mı.
func beacon_on() -> bool:
	return fmod(_time, settings.beacon_on_time + settings.beacon_off_time) < settings.beacon_on_time


## i. yıldızın şu anki alfası.
func star_alpha(i: int) -> float:
	var wave := 0.5 + 0.5 * sin(TAU * _time / _periods[i] + _phases[i])
	return lerpf(settings.star_min_alpha, 1.0, wave)


func _draw() -> void:
	for i in settings.stars.size():
		var c := settings.star_color
		c.a *= star_alpha(i)
		draw_rect(Rect2(Vector2(settings.stars[i]), Vector2.ONE), c)
	var phase := fmod(_time, settings.beacon_on_time + settings.beacon_off_time)
	var size := Vector2(settings.beacon_size, settings.beacon_size)
	var center := Vector2(settings.beacon_position)
	if phase < settings.beacon_on_time:
		draw_rect(Rect2(center - size * 0.5, size), settings.beacon_color)
	if phase < settings.ring_time:
		var t := phase / settings.ring_time
		var ring := settings.beacon_color
		ring.a = settings.ring_start_alpha * (1.0 - t)
		var radius := lerpf(settings.ring_start_radius, settings.ring_end_radius, t)
		draw_arc(center, radius, 0.0, TAU, ceili(TAU * settings.ring_end_radius), ring, 1.0)
