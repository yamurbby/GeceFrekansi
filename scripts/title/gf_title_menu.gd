class_name GFTitleMenu
extends Control
## Başlık ekranının menüsü: alt alta satırlar ("> " işareti + çeviri anahtarlı metin) ve bir satırın altında
## açılan kayıt kartı. Kartın satırı seçiliyken kart açılır, alttaki satırlar aşağı kayar; başka bir satıra geçince
## kart kapanır ve satırlar yukarı toplanır (ikisi de card_anim_time sürer). Kartın üstündeki ve altındaki boşluk
## eşittir (card_gap); genişliği içindeki en uzun yazı + iki yanda card_padding.
## Fare bir satırın üstünde hareket edince o satır seçilir (sadece gerçek fare hareketiyle; satırlar kayarken
## altlarına giren fare seçimi değiştirmez); sol tıklanınca clicked(index) yayılır.

signal clicked(index: int)
signal selection_changed(index: int)

var settings: GFTitleSettings
## Her satır için { "row": HBoxContainer, "marker": Label, "text": Label }.
var rows: Array[Dictionary] = []
## Kartın kutusu, soldaki çizgisi ve satır etiketleri.
var card: Panel
var card_line: ColorRect
var card_labels: Array[Label] = []
## Kartın hangi satırın altında olduğu (-1: kart yok).
var card_index: int = -1
## Kartın açıklığı: 0 kapalı, 1 açık.
var openness: float = 0.0:
	set(value):
		openness = value
		_place()

var _selected: int = 0
var _tween: Tween = null


func setup(title_settings: GFTitleSettings) -> void:
	settings = title_settings
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	card = Panel.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = settings.card_bg_color
	card.add_theme_stylebox_override(&"panel", style)
	card_line = ColorRect.new()
	card_line.color = settings.card_line_color
	card_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(card_line)
	card.visible = false
	add_child(card)


## Satırları çeviri anahtarlarından kurar; ilk satır seçili olur.
func set_items(text_keys: Array) -> void:
	for r in rows:
		r["row"].queue_free()
	rows.clear()
	for key in text_keys:
		rows.append(_make_row(String(key), rows.size()))
	_selected = 0
	_refresh()
	_snap_card()


## Kartı index'teki satırın altına koyar. lines: [{ "text": String, "color": Color, "translate": bool }].
func set_card(index: int, lines: Array) -> void:
	for l in card_labels:
		l.queue_free()
	card_labels.clear()
	card_index = index
	for line: Dictionary in lines:
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.text = String(line["text"])
		if not bool(line.get("translate", true)):
			label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.add_theme_font_size_override(&"font_size", settings.card_font_size)
		label.add_theme_color_override(&"font_color", line["color"])
		card.add_child(label)
		card_labels.append(label)
	_snap_card()


func count() -> int:
	return rows.size()


func selected() -> int:
	return _selected


func row(i: int) -> Dictionary:
	return rows[i]


func select(index: int) -> void:
	if rows.is_empty():
		return
	var clamped := clampi(index, 0, rows.size() - 1)
	if clamped == _selected:
		return
	_selected = clamped
	_refresh()
	_animate_card()
	selection_changed.emit(_selected)


func move(delta: int) -> void:
	select(_selected + delta)


## Kart açık mı (açılıyor ya da tamamen açık).
func card_target_open() -> bool:
	return card_index >= 0 and _selected == card_index


## Kart açıkken alttaki satırların kayma miktarı (piksel).
func card_shift() -> float:
	return settings.card_gap * 2.0 + card.size.y - settings.row_gap


## Yazıların boyutları değişince (dil) satırları ve kartı yeniden dizer.
func relayout() -> void:
	_place()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		relayout.call_deferred()


func _snap_card() -> void:
	if _tween != null:
		_tween.kill()
	openness = 1.0 if card_target_open() else 0.0


func _animate_card() -> void:
	var target := 1.0 if card_target_open() else 0.0
	if is_equal_approx(openness, target):
		return
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, ^"openness", target, settings.card_anim_time)


func _place() -> void:
	if settings == null:
		return
	_size_card()
	var y := 0.0
	var width := 0.0
	for i in rows.size():
		var r: HBoxContainer = rows[i]["row"]
		r.reset_size()
		r.position = Vector2(0.0, roundf(y))
		width = maxf(width, r.size.x)
		y += r.size.y + settings.row_gap
		if i == card_index:
			card.position = Vector2(_text_x(), roundf(r.position.y + r.size.y + settings.card_gap))
			y += card_shift() * openness
	card.visible = card_index >= 0 and openness > 0.0
	card.modulate.a = openness
	size = Vector2(width, maxf(y - settings.row_gap, 0.0))


func _size_card() -> void:
	var pad := float(settings.card_padding)
	var w := 0.0
	var y := pad
	for l in card_labels:
		l.reset_size()
		l.position = Vector2(pad, y)
		w = maxf(w, l.size.x)
		y += l.size.y + settings.card_line_gap
	if not card_labels.is_empty():
		y -= settings.card_line_gap
	card.size = Vector2(w + pad * 2.0, y + pad)
	card_line.position = Vector2.ZERO
	card_line.size = Vector2(settings.card_line_width, card.size.y)


## Satır metninin başladığı x (işaretin genişliği kadar içeride).
func _text_x() -> float:
	if rows.is_empty():
		return 0.0
	var marker: Label = rows[0]["marker"]
	return marker.get_combined_minimum_size().x


func _refresh() -> void:
	for i in rows.size():
		var is_selected := i == _selected
		var c := settings.selected_color if is_selected else settings.color
		var marker: Label = rows[i]["marker"]
		var text: Label = rows[i]["text"]
		marker.add_theme_color_override(&"font_color", c)
		marker.self_modulate.a = 1.0 if is_selected else 0.0
		text.add_theme_color_override(&"font_color", c)


func _make_row(text_key: String, index: int) -> Dictionary:
	var r := HBoxContainer.new()
	r.add_theme_constant_override(&"separation", 0)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	r.gui_input.connect(_on_row_gui_input.bind(index))
	var marker := Label.new()
	marker.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	marker.text = settings.marker
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.add_theme_font_size_override(&"font_size", settings.menu_font_size)
	var text := Label.new()
	text.text = text_key
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_font_size_override(&"font_size", settings.menu_font_size)
	r.add_child(marker)
	r.add_child(text)
	add_child(r)
	return {"row": r, "marker": marker, "text": text}


func _on_row_gui_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseMotion:
		select(index)
	elif event is InputEventMouseButton and event.is_action_pressed(&"dialog_next"):
		get_viewport().set_input_as_handled()
		select(index)
		clicked.emit(index)
