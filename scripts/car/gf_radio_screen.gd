class_name GFRadioScreen
extends Node2D
## Araba radyosunun camı: radyonun durumuna göre görsel tepki (ses yerine durum yazısı yok).
## Cızırtı: frekans yazısı jitter_pixels kadar rastgele titrer, camda noise_count parazit pikseli yanıp söner,
## camın ışığı hafifçe dalgalanır. Boş frekans (uğultu): titreme ve parazit durur, ışık sabit ve daha parlak.
## Işık ve parazit eklenerek (add) çizilir. Bütün sayılar GFCarRadioSettings'te.

const STATE_STATIC := "static"
const STATE_HUM := "hum"

@export var settings: GFCarRadioSettings
@export var frequency_label: Label

var state: String = STATE_STATIC
## Frekans yazısının titremesiz konumu ve şu anki kayması.
var label_base: Vector2 = Vector2.ZERO
var label_offset: Vector2i = Vector2i.ZERO
## Şu an yanan parazit pikselleri ve alfaları.
var noise_points: Array[Vector2i] = []
var noise_alphas: Array[float] = []

var _time: float = 0.0
var _jitter_timer: float = 0.0
var _noise_timer: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add


func set_state(new_state: String) -> void:
	state = new_state
	if state == STATE_HUM:
		label_offset = Vector2i.ZERO
		noise_points.clear()
		noise_alphas.clear()
		_apply_label()
	queue_redraw()


## Frekans yazısının titremesiz konumu (yazı değişince yeniden verilir).
func set_label_base(pos: Vector2) -> void:
	label_base = pos
	_apply_label()


## Camın şu anki ışık alfası.
func glow_alpha() -> float:
	if state == STATE_HUM:
		return settings.glow_hum_alpha
	return settings.glow_static_alpha + settings.glow_wave_amplitude * sin(TAU * settings.glow_wave_speed * _time)


func _process(delta: float) -> void:
	_time += delta
	if state == STATE_STATIC:
		_jitter_timer -= delta
		if _jitter_timer <= 0.0:
			_jitter_timer = settings.jitter_interval
			label_offset = Vector2i(_rng.randi_range(-settings.jitter_pixels, settings.jitter_pixels),
				_rng.randi_range(-settings.jitter_pixels, settings.jitter_pixels))
			_apply_label()
		_noise_timer -= delta
		if _noise_timer <= 0.0:
			_noise_timer = settings.noise_interval
			_new_noise()
	queue_redraw()


func _new_noise() -> void:
	var r := settings.screen_rect
	noise_points.clear()
	noise_alphas.clear()
	for i in settings.noise_count:
		noise_points.append(Vector2i(_rng.randi_range(r.position.x, r.end.x - 1), _rng.randi_range(r.position.y, r.end.y - 1)))
		noise_alphas.append(_rng.randf())


func _apply_label() -> void:
	if frequency_label != null:
		frequency_label.position = label_base + Vector2(label_offset)


func _draw() -> void:
	var glow := settings.glow_color
	glow.a = glow_alpha()
	draw_rect(Rect2(settings.screen_rect), glow)
	for i in noise_points.size():
		var c := settings.noise_color
		c.a *= noise_alphas[i]
		draw_rect(Rect2(Vector2(noise_points[i]), Vector2.ONE), c)
