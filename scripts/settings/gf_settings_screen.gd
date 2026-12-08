class_name GFSettingsScreen
extends CanvasLayer
## Ayarlar ekranı. Açan ekranın (başlık; ileride duraklatma menüsü) üstüne örnek olarak eklenir; Esc (menu_back)
## ile kapanır, closed yayar ve kendini siler, alttaki ekran olduğu gibi kalır.
## Q/E (tab_prev/tab_next) sekme değiştirir (uçlardan sarar). W/S ya da ↑/↓ (dialog_up/dialog_down) satır seçer.
## A/D ya da ←/→ (move_left/move_right) değeri değiştirir: kaydırıcı sınırda durur, seçenek uçlardan sarar.
## Enter (dialog_next): "Varsayılanlara dön" satırında bölümü sıfırlar; Kontroller'de tuş dinlemeye başlar —
## basılan klavye tuşu ana tuş olur, Esc iptal eder, fare yok sayılır.
## Fare: sekmeye tıklamak o sekmeye geçer; satırın üstünde hareket etmek satırı seçer (klavye seçimi fareyi takip
## eder, klavyeye dönünce oradan sürer); kaydırıcıya tıklamak değeri tıklanan yere getirir; "<" / ">" oklarına
## tıklamak değeri değiştirir; "Varsayılanlara dön"e tıklamak sıfırlar; Kontroller'de tuşa tıklamak dinlemeyi başlatır.
## Sekme çubuğunun iki yanında önceki/sonraki sekme tuşlarının simgeleri ("[Q]", "[E]") durur; tuş değişirse güncellenir.
## Değerler GFSettings'e (autoload) yazılır; o uygular ve kaydeder.

signal closed

const D := preload("res://scripts/core/gf_settings_defaults.gd")
const SETTINGS_PATH := ^"/root/GFSettings"
const HEADING_KEY := "SETTINGS_TITLE"
const FOOTER_KEY := "HINT_SETTINGS_KEYS"
const PRESS_KEY := "HINT_PRESS_KEY"
const TAB_KEYS: Array[String] = ["TAB_AUDIO", "TAB_DISPLAY", "TAB_GAME", "TAB_CONTROLS"]
const TAB_SECTIONS: Array[String] = [D.SEC_AUDIO, D.SEC_DISPLAY, D.SEC_GAME, D.SEC_CONTROLS]
const KIND_SLIDER := "slider"
const KIND_OPTION := "option"
const KIND_TOGGLE := "toggle"
const KIND_KEY := "key"
const KIND_RESET := "reset"
const WINDOW_SCALE_PREFIX := "x"
const TAB_PREV_ACTION := "tab_prev"
const TAB_NEXT_ACTION := "tab_next"

@export var settings: GFSettingsScreenSettings
@export var curtain: ColorRect
@export var heading: Label
@export var tabs_box: Control
@export var box: Panel
@export var rows_box: Control
@export var footer: Label

var tab_index: int = 0
var row_index: int = 0
## Gösterilen sekmenin satırları: { kind, label, section, key, ... }.
var rows: Array[Dictionary] = []
## Her satırın düğümleri: { hit, highlight, marker, name, value, bar, left, right } (olmayanlar null).
var row_nodes: Array[Dictionary] = []
## Tuş bekleyen eylem (boşsa dinlenmiyor).
var listening_action: String = ""
var _gf: Node = null
var _tab_labels: Array[Label] = []
## Sekme çubuğunun solundaki ve sağındaki tuş simgeleri.
var prev_key_label: Label
var next_key_label: Label


func _ready() -> void:
	_gf = get_node(SETTINGS_PATH)
	curtain.color = settings.curtain_color
	curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	heading.text = HEADING_KEY
	heading.position = Vector2(settings.heading_position)
	heading.add_theme_font_size_override(&"font_size", settings.heading_font_size)
	heading.add_theme_color_override(&"font_color", settings.heading_color)
	var style := StyleBoxFlat.new()
	style.bg_color = settings.box_color
	box.add_theme_stylebox_override(&"panel", style)
	box.position = Vector2(settings.box_rect.position)
	box.size = Vector2(settings.box_rect.size)
	footer.text = FOOTER_KEY
	footer.add_theme_color_override(&"font_color", settings.footer_color)
	prev_key_label = _key_icon()
	for i in TAB_KEYS.size():
		var label := Label.new()
		label.text = TAB_KEYS[i]
		label.mouse_filter = Control.MOUSE_FILTER_STOP
		label.gui_input.connect(_on_tab_gui_input.bind(i))
		label.add_theme_font_size_override(&"font_size", settings.tab_font_size)
		tabs_box.add_child(label)
		_tab_labels.append(label)
	next_key_label = _key_icon()
	_update_key_icons()
	_gf.changed.connect(_on_settings_changed)
	_show_tab(0)
	_layout_static.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_layout_static.call_deferred()
		_build_rows.call_deferred()


func _key_icon() -> Label:
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", settings.key_icon_font_size)
	label.add_theme_color_override(&"font_color", settings.key_icon_color)
	tabs_box.add_child(label)
	return label


## Tuş simgeleri o anki ana tuşları gösterir.
func _update_key_icons() -> void:
	prev_key_label.text = settings.key_icon_format % OS.get_keycode_string(_gf.primary_key(TAB_PREV_ACTION) as Key)
	next_key_label.text = settings.key_icon_format % OS.get_keycode_string(_gf.primary_key(TAB_NEXT_ACTION) as Key)


func _on_settings_changed(section: String, _key: String) -> void:
	if section == D.SEC_CONTROLS:
		_update_key_icons()
		_layout_static()


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if not listening_action.is_empty():
		_listen(event)
		return
	if event.is_action_pressed(&"menu_back"):
		close()
	elif event.is_action_pressed(&"tab_prev"):
		_show_tab(posmod(tab_index - 1, TAB_KEYS.size()))
	elif event.is_action_pressed(&"tab_next"):
		_show_tab(posmod(tab_index + 1, TAB_KEYS.size()))
	elif event.is_action_pressed(&"dialog_up"):
		_select_row(row_index - 1)
	elif event.is_action_pressed(&"dialog_down"):
		_select_row(row_index + 1)
	elif event.is_action_pressed(&"move_left"):
		change_value(-1)
	elif event.is_action_pressed(&"move_right"):
		change_value(1)
	elif event.is_action_pressed(&"dialog_next") and not event is InputEventMouseButton:
		activate_row()
	else:
		return
	get_viewport().set_input_as_handled()


## Tuş dinlerken: Esc iptal eder, başka bir klavye tuşu ana tuş olur; diğer girdiler yok sayılır.
func _listen(event: InputEvent) -> void:
	if not event is InputEventKey:
		if event is InputEventMouseButton:
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	var code := int(key.physical_keycode) if key.physical_keycode != KEY_NONE else int(key.keycode)
	if code != KEY_ESCAPE:
		_gf.set_primary_key(listening_action, code)
	listening_action = ""
	_build_rows()


# --- Değerler

## Seçili satırın değerini dir (-1 / 1) yönünde değiştirir.
func change_value(dir: int) -> void:
	if rows.is_empty():
		return
	var row: Dictionary = rows[row_index]
	match String(row["kind"]):
		KIND_SLIDER:
			var v := int(_gf.get_value(row["section"], row["key"]))
			var next := clampi(v + dir * int(row["step"]), int(row["min"]), int(row["max"]))
			if next != v:
				_gf.set_value(row["section"], row["key"], next)
		KIND_OPTION:
			var count: int = row["values"].size()
			var v := int(_gf.get_value(row["section"], row["key"]))
			_gf.set_value(row["section"], row["key"], posmod(v + dir, count))
		KIND_TOGGLE:
			_gf.set_value(row["section"], row["key"], not bool(_gf.get_value(row["section"], row["key"])))
		_:
			return
	_build_rows()


## Seçili satırda Enter: sıfırlama ya da tuş dinleme.
func activate_row() -> void:
	if rows.is_empty():
		return
	var row: Dictionary = rows[row_index]
	match String(row["kind"]):
		KIND_RESET:
			_gf.reset_section(row["section"])
			_build_rows()
		KIND_KEY:
			listening_action = row["action"]
			_build_rows()


## i. satırın değer yazısı (ekranda görünen, çevrilmiş).
func value_text(i: int) -> String:
	var row: Dictionary = rows[i]
	match String(row["kind"]):
		KIND_SLIDER:
			return settings.percent_format % int(_gf.get_value(row["section"], row["key"]))
		KIND_OPTION:
			return settings.option_left + _option_value(row) + settings.option_right
		KIND_TOGGLE:
			return settings.option_left + _option_value(row) + settings.option_right
		KIND_KEY:
			if listening_action == row["action"]:
				return tr(PRESS_KEY)
			return OS.get_keycode_string(_gf.primary_key(row["action"]) as Key)
	return ""


## Seçenek ya da aç/kapa satırının değeri (oklar olmadan, çevrilmiş).
func _option_value(row: Dictionary) -> String:
	if String(row["kind"]) == KIND_TOGGLE:
		var on := bool(_gf.get_value(row["section"], row["key"]))
		return tr(String(row["on"] if on else row["off"]))
	return tr(String(row["values"][int(_gf.get_value(row["section"], row["key"]))]))


## Kaydırıcıyı bar içindeki x'e (piksel, 0 = sol kenar) göre ayarlar: en yakın adım.
func set_slider_from_x(i: int, x: float) -> void:
	var row: Dictionary = rows[i]
	var lo := int(row["min"])
	var hi := int(row["max"])
	var step := int(row["step"])
	var t := clampf(x / _bar_width(), 0.0, 1.0)
	var v := clampi(lo + roundi(t * (hi - lo) / step) * step, lo, hi)
	if v != int(_gf.get_value(row["section"], row["key"])):
		_gf.set_value(row["section"], row["key"], v)
	_build_rows()


func _bar_width() -> float:
	var seg := settings.bar_segment_size.x + settings.bar_segment_gap
	return float(settings.bar_segments * seg - settings.bar_segment_gap)


## Kaydırıcının dolu parça sayısı.
func filled_segments(i: int) -> int:
	var row: Dictionary = rows[i]
	var v := int(_gf.get_value(row["section"], row["key"]))
	var span := int(row["max"]) - int(row["min"])
	return roundi(float(v - int(row["min"])) / float(span) * settings.bar_segments)


# --- Satır tabloları

func _rows_for(section: String) -> Array[Dictionary]:
	var d := settings.defaults
	var r: Array[Dictionary] = []
	match section:
		D.SEC_AUDIO:
			for pair in [[D.MASTER, "SET_MASTER"], [D.MUSIC, "SET_MUSIC"], [D.SFX, "SET_SFX"],
					[D.RADIO, "SET_RADIO"], [D.AMBIENCE, "SET_AMBIENCE"]]:
				r.append(_slider(pair[1], section, pair[0], d.volume_min, d.volume_max, d.volume_step))
			r.append(_toggle("SET_MUTE_UNFOCUSED", section, D.MUTE_UNFOCUSED, "VAL_ON", "VAL_OFF"))
		D.SEC_DISPLAY:
			r.append(_option("SET_WINDOW_MODE", section, D.WINDOW_MODE, ["VAL_WINDOWED", "VAL_FULLSCREEN"]))
			if not OS.has_feature("web"):
				var scales: Array = []
				for s in d.window_scales:
					scales.append(WINDOW_SCALE_PREFIX + str(s))
				r.append(_option("SET_WINDOW_SIZE", section, D.WINDOW_SCALE, scales))
			r.append(_toggle("SET_VSYNC", section, D.VSYNC, "VAL_ON", "VAL_OFF"))
			r.append(_slider("SET_BRIGHTNESS", section, D.BRIGHTNESS, d.brightness_min, d.brightness_max,
				d.brightness_step))
			r.append(_toggle("SET_SHAKE", section, D.SHAKE, "VAL_ON", "VAL_OFF"))
			var fps: Array = []
			for f in d.fps_options:
				fps.append(str(f) if f > 0 else "VAL_UNLIMITED")
			r.append(_option("SET_FPS", section, D.FPS, fps))
		D.SEC_GAME:
			r.append(_option("SET_LANGUAGE", section, D.LANGUAGE, d.language_name_keys))
			r.append(_option("SET_TEXT_SPEED", section, D.TEXT_SPEED, d.text_speed_keys))
			r.append(_toggle("SET_AUTO_ADVANCE", section, D.AUTO_ADVANCE, "VAL_ON", "VAL_OFF"))
			r.append(_toggle("SET_JOURNAL_GUIDE", section, D.JOURNAL_GUIDE, "VAL_ON", "VAL_OFF"))
			r.append(_slider("SET_DIALOG_OPACITY", section, D.DIALOG_OPACITY, d.dialog_opacity_min,
				d.dialog_opacity_max, d.dialog_opacity_step))
			r.append(_toggle("SET_HINTS", section, D.HINTS, "VAL_SHOW", "VAL_HIDE"))
		D.SEC_CONTROLS:
			for i in d.rebindable_actions.size():
				r.append({"kind": KIND_KEY, "label": d.action_name_keys[i], "section": section,
					"action": d.rebindable_actions[i]})
	r.append({"kind": KIND_RESET, "label": "SET_RESET", "section": section})
	return r


func _slider(label: String, section: String, key: String, lo: int, hi: int, step: int) -> Dictionary:
	return {"kind": KIND_SLIDER, "label": label, "section": section, "key": key, "min": lo, "max": hi, "step": step}


func _option(label: String, section: String, key: String, values: Array) -> Dictionary:
	return {"kind": KIND_OPTION, "label": label, "section": section, "key": key, "values": values}


func _toggle(label: String, section: String, key: String, on: String, off: String) -> Dictionary:
	return {"kind": KIND_TOGGLE, "label": label, "section": section, "key": key, "on": on, "off": off}


# --- Görünüş

func _show_tab(index: int) -> void:
	tab_index = index
	row_index = 0
	listening_action = ""
	rows = _rows_for(TAB_SECTIONS[index])
	_style_tabs()
	_build_rows()


func _select_row(index: int) -> void:
	var clamped := clampi(index, 0, rows.size() - 1)
	if clamped == row_index and row_nodes.size() == rows.size():
		return
	row_index = clamped
	_build_rows()


func _style_tabs() -> void:
	for i in _tab_labels.size():
		var label := _tab_labels[i]
		var style := StyleBoxFlat.new()
		style.bg_color = settings.tab_selected_bg if i == tab_index else Color(0, 0, 0, 0)
		style.content_margin_left = settings.tab_padding.x
		style.content_margin_right = settings.tab_padding.x
		style.content_margin_top = settings.tab_padding.y
		style.content_margin_bottom = settings.tab_padding.y
		label.add_theme_stylebox_override(&"normal", style)
		label.add_theme_color_override(&"font_color",
			settings.tab_selected_text if i == tab_index else settings.tab_text)


## Sekmeleri, ipucunu dizer (yazı genişlikleri dile göre değişir).
func _layout_static() -> void:
	var x := float(settings.tabs_position.x)
	var tab_h := 0.0
	for label in _tab_labels:
		label.reset_size()
		tab_h = maxf(tab_h, label.size.y)
	for label: Label in [prev_key_label] + _tab_labels + [next_key_label]:
		label.reset_size()
		label.position = Vector2(x, roundf(settings.tabs_position.y + (tab_h - label.size.y) * 0.5))
		x += label.size.x + (settings.key_icon_gap if label == prev_key_label or label == _tab_labels[-1] else settings.tab_gap)
	var screen := get_viewport().get_visible_rect().size
	footer.reset_size()
	footer.position = Vector2(settings.footer_x, screen.y - settings.footer_bottom - footer.size.y)


func _build_rows() -> void:
	for n in rows_box.get_children():
		rows_box.remove_child(n)
		n.queue_free()
	row_nodes.clear()
	var pad := float(settings.box_padding)
	var inner_w := settings.box_rect.size.x - pad * 2.0
	rows_box.position = Vector2(settings.box_rect.position) + Vector2(pad, pad)
	for i in rows.size():
		var y := float(i * settings.row_height)
		var is_selected := i == row_index
		var c := settings.row_selected_color if is_selected else settings.row_color
		# Fare için satırın tamamını kaplayan, görünmez alan (en altta; üstündekiler tıklanabilirse onlar alır).
		var hit := Control.new()
		hit.position = Vector2(0.0, y)
		hit.size = Vector2(inner_w, settings.row_height)
		hit.mouse_filter = Control.MOUSE_FILTER_STOP
		hit.gui_input.connect(_on_row_gui_input.bind(i))
		rows_box.add_child(hit)
		var highlight := ColorRect.new()
		highlight.color = settings.highlight_color
		highlight.position = Vector2(0.0, y)
		highlight.size = Vector2(inner_w, settings.row_height)
		highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
		highlight.visible = is_selected
		rows_box.add_child(highlight)
		var marker := _row_label(settings.marker, c, false)
		marker.self_modulate.a = 1.0 if is_selected else 0.0
		_place_in_row(marker, 0.0, y)
		var name_label := _row_label(String(rows[i]["label"]), c, true)
		_place_in_row(name_label, marker.size.x, y)
		var nodes := {"hit": hit, "highlight": highlight, "marker": marker, "name": name_label,
			"value": null, "bar": null, "left": null, "right": null}
		_value_nodes(i, c, nodes)
		row_nodes.append(nodes)


func _value_nodes(i: int, c: Color, nodes: Dictionary) -> void:
	var row: Dictionary = rows[i]
	var y := float(i * settings.row_height)
	var x := float(settings.value_column_x)
	match String(row["kind"]):
		KIND_RESET:
			return
		KIND_SLIDER:
			var bar := Control.new()
			bar.mouse_filter = Control.MOUSE_FILTER_STOP
			bar.gui_input.connect(_on_bar_gui_input.bind(i))
			var seg := Vector2(settings.bar_segment_size)
			var filled := filled_segments(i)
			for s in settings.bar_segments:
				var rect := ColorRect.new()
				rect.color = settings.bar_filled_color if s < filled else settings.bar_empty_color
				rect.position = Vector2(s * (seg.x + settings.bar_segment_gap), 0.0)
				rect.size = seg
				rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
				bar.add_child(rect)
			var bar_w := _bar_width()
			# Tıklama alanı satır yüksekliğinde; parçalar ortada.
			bar.position = Vector2(x, y)
			bar.size = Vector2(bar_w, settings.row_height)
			for rect in bar.get_children():
				rect.position.y = roundf((settings.row_height - seg.y) * 0.5)
			rows_box.add_child(bar)
			var pct := _row_label(value_text(i), c, false)
			_place_in_row(pct, x + bar_w + settings.bar_text_gap, y)
			nodes["bar"] = bar
			nodes["value"] = pct
		KIND_OPTION, KIND_TOGGLE:
			var left := _row_label(settings.option_left, c, false)
			_place_in_row(left, x, y)
			var value := _row_label(_option_value(row), c, false)
			_place_in_row(value, x + left.size.x, y)
			var right := _row_label(settings.option_right, c, false)
			_place_in_row(right, value.position.x + value.size.x, y)
			for pair in [[left, -1], [right, 1]]:
				var arrow: Label = pair[0]
				arrow.mouse_filter = Control.MOUSE_FILTER_STOP
				arrow.gui_input.connect(_on_arrow_gui_input.bind(i, int(pair[1])))
			nodes["left"] = left
			nodes["value"] = value
			nodes["right"] = right
		KIND_KEY:
			var key := _row_label(value_text(i), c, false)
			_place_in_row(key, x, y)
			key.mouse_filter = Control.MOUSE_FILTER_STOP
			key.gui_input.connect(_on_key_gui_input.bind(i))
			nodes["value"] = key


# --- Fare

func _is_click(event: InputEvent) -> bool:
	return event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT


func _on_tab_gui_input(event: InputEvent, index: int) -> void:
	if listening_action.is_empty() and _is_click(event):
		rows_box.accept_event()
		_show_tab(index)


## Satırın üstünde fare hareketi satırı seçer; satıra tıklamak "Varsayılanlara dön"de sıfırlar.
func _on_row_gui_input(event: InputEvent, index: int) -> void:
	if not listening_action.is_empty():
		return
	if event is InputEventMouseMotion:
		_select_row(index)
	elif _is_click(event):
		rows_box.accept_event()
		_select_row(index)
		if String(rows[index]["kind"]) == KIND_RESET:
			activate_row()


func _on_bar_gui_input(event: InputEvent, index: int) -> void:
	if not listening_action.is_empty():
		return
	if event is InputEventMouseMotion:
		_select_row(index)
	elif _is_click(event):
		rows_box.accept_event()
		row_index = index
		set_slider_from_x(index, (event as InputEventMouseButton).position.x)


func _on_arrow_gui_input(event: InputEvent, index: int, dir: int) -> void:
	if not listening_action.is_empty():
		return
	if event is InputEventMouseMotion:
		_select_row(index)
	elif _is_click(event):
		rows_box.accept_event()
		row_index = index
		change_value(dir)


func _on_key_gui_input(event: InputEvent, index: int) -> void:
	if not listening_action.is_empty():
		return
	if event is InputEventMouseMotion:
		_select_row(index)
	elif _is_click(event):
		rows_box.accept_event()
		row_index = index
		activate_row()


func _row_label(text: String, c: Color, translate: bool) -> Label:
	var label := Label.new()
	label.text = text
	if not translate:
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", settings.row_font_size)
	label.add_theme_color_override(&"font_color", c)
	rows_box.add_child(label)
	label.reset_size()
	return label


## Etiketi satırın içinde dikeyde ortalar.
func _place_in_row(label: Label, x: float, row_y: float) -> void:
	label.position = Vector2(x, roundf(row_y + (settings.row_height - label.size.y) * 0.5))
