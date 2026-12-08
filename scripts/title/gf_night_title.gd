class_name GFNightTitle
extends Node2D
## Gece başlığı ekranı (açılışta "1. GECE", gece sonunda "2. GECE"). GFFlow.start_night / end_night açar.
## Koyu gece moru zemin, üst kısımda yavaşça göz kırpan rastgele yıldızlar; ortada NIGHT_n_TITLE yavaşça belirir;
## altında NIGHT_n_LINE_1 ve NIGHT_n_LINE_2 harf harf yazılır (hız: GFSettings'teki metin hızı; 0 = anında).
## dialog_next (Enter, Keypad Enter, Space, tıklama) yazıyı anında tamamlar. Yazı bitince alt ortada HINT_CONTINUE
## yanıp söner; dialog_next ile GFFlow kararıp bekleyen hedefe geçer. Otomatik geçiş yok.

const FLOW_PATH := ^"/root/GFFlow"
const SETTINGS_PATH := ^"/root/GFSettings"
const HINT_KEY := "HINT_CONTINUE"
const TITLE_SUFFIX := "_TITLE"
const LINE_SUFFIXES: Array[String] = ["_LINE_1", "_LINE_2"]

@export var settings: GFNightTitleSettings
@export var title_label: Label
@export var glow_label: Label
@export var line_labels: Array[Label] = []
@export var hint_label: Label

## Yazı bitti mi (ipucu görünür, Enter geçer).
var finished: bool = false
var title_key: String = ""
var target: String = ""
var entry: String = ""
var _flow: Node = null
var _gf: Node = null
var _time: float = 0.0
var _title_alpha: float = 0.0
## Yazılan harf sayısı (bütün satırlar birlikte, satır arası beklemeler harf cinsinden değil, ayrı tutulur).
var _line: int = 0
var _chars: float = 0.0
var _pause: float = 0.0
var _leaving: bool = false
var _stars: Array[Vector2] = []
var _periods: Array[float] = []
var _phases: Array[float] = []


func _ready() -> void:
	_flow = get_node(FLOW_PATH)
	_gf = get_node(SETTINGS_PATH)
	var pending: Dictionary = _flow.pending_night
	title_key = String(pending.get("title_key", settings.fallback_title_key))
	target = String(pending.get("target", settings.fallback_target))
	entry = String(pending.get("entry", settings.fallback_entry))
	_setup_stars()
	_setup_labels()
	_layout.call_deferred()


## Anlatım satırlarının anahtarları: NIGHT_n_TITLE -> NIGHT_n_LINE_1, NIGHT_n_LINE_2.
static func line_keys(night_title_key: String) -> Array[String]:
	var base := night_title_key.trim_suffix(TITLE_SUFFIX)
	var keys: Array[String] = []
	for suffix in LINE_SUFFIXES:
		keys.append(base + suffix)
	return keys


func _setup_stars() -> void:
	var screen := get_viewport_rect().size
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in settings.star_count:
		_stars.append(Vector2(rng.randi_range(0, int(screen.x) - 1), rng.randi_range(0, settings.star_max_y - 1)))
		_periods.append(rng.randf_range(settings.star_period_min, settings.star_period_max))
		_phases.append(rng.randf() * TAU)


func _setup_labels() -> void:
	for label: Label in [title_label, glow_label]:
		label.text = title_key
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override(&"font_size", settings.title_font_size)
	title_label.add_theme_color_override(&"font_color", settings.title_color)
	glow_label.add_theme_color_override(&"font_color", Color(settings.glow_color, 0.0))
	glow_label.add_theme_color_override(&"font_outline_color", settings.glow_color)
	glow_label.add_theme_constant_override(&"outline_size", settings.glow_size)
	var keys := line_keys(title_key)
	for i in line_labels.size():
		var label := line_labels[i]
		label.text = keys[i]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		# Yazılırken satır yerinden oynamasın: harfler şekillendirmeden sonra gizlenir.
		label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		label.visible_characters = 0
		label.add_theme_font_size_override(&"font_size", settings.line_font_size)
		label.add_theme_color_override(&"font_color", settings.line_color)
	hint_label.text = HINT_KEY
	hint_label.add_theme_font_size_override(&"font_size", settings.hint_font_size)
	hint_label.add_theme_color_override(&"font_color", settings.hint_color)
	hint_label.visible = false
	_set_title_alpha(0.0)


func _layout() -> void:
	var screen := get_viewport_rect().size
	for label: Label in [title_label, glow_label]:
		label.reset_size()
		label.size.x = screen.x
		label.position = Vector2(0.0, roundf(settings.title_center_y - label.size.y * 0.5))
	for i in line_labels.size():
		var label := line_labels[i]
		label.reset_size()
		label.size.x = screen.x
		label.position = Vector2(0.0, settings.line_tops[i])
	hint_label.reset_size()
	hint_label.position = Vector2(roundf((screen.x - hint_label.size.x) * 0.5),
		screen.y - settings.hint_bottom - hint_label.size.y)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_layout.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if finished:
		var wave := 0.5 + 0.5 * cos(TAU * _time / settings.hint_period)
		hint_label.modulate.a = lerpf(settings.hint_min_alpha, 1.0, wave)
		return
	if _flow.is_busy():
		return
	if _title_alpha < 1.0:
		_set_title_alpha(minf(1.0, _title_alpha + delta / settings.title_fade_time))
		return
	_type(delta)


## Satırları sırayla, metin hızına göre harf harf yazar.
func _type(delta: float) -> void:
	var speed: float = _gf.text_speed()
	if speed <= 0.0:
		complete()
		return
	if _pause > 0.0:
		_pause -= delta
		return
	var label := line_labels[_line]
	_chars += delta * speed
	var total := label.get_total_character_count()
	label.visible_characters = mini(int(_chars), total)
	if _chars >= total:
		_line += 1
		_chars = 0.0
		if _line >= line_labels.size():
			_finish()
		else:
			_pause = settings.line_pause


## Başlığı ve satırları hemen tamamlar.
func complete() -> void:
	_set_title_alpha(1.0)
	for label in line_labels:
		label.visible_characters = -1
	_line = line_labels.size()
	_finish()


func _finish() -> void:
	finished = true
	hint_label.visible = true
	_time = 0.0


func _set_title_alpha(a: float) -> void:
	_title_alpha = a
	title_label.modulate.a = a
	glow_label.modulate.a = a


func _unhandled_input(event: InputEvent) -> void:
	if _leaving or _flow.is_busy() or not event.is_action_pressed(&"dialog_next"):
		return
	get_viewport().set_input_as_handled()
	if not finished:
		complete()
		return
	_leaving = true
	_flow.go_to(target, null, "", entry)


func _draw() -> void:
	draw_rect(get_viewport_rect(), settings.bg_color)
	for i in _stars.size():
		var c := settings.star_color
		c.a *= lerpf(settings.star_min_alpha, 1.0, 0.5 + 0.5 * sin(TAU * _time / _periods[i] + _phases[i]))
		draw_rect(Rect2(_stars[i], Vector2.ONE), c)
