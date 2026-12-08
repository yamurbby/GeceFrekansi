class_name GFChoiceList
extends VBoxContainer
## Alt alta seçenek listesi: her satırda bir işaret ("> ") ve çeviri anahtarlı metin.
## Seçili satırın işareti görünür ve iki yazı da seçili renkte; diğerlerinde işaret görünmez ama yerini korur
## (metinler hizalı kalsın diye), yazılar soluk renkte.
## Fare bir satırın üstüne gelince o satır seçili olur; satıra sol tıklanınca clicked(index) yayılır.
## Seçimi gerçekten yapmak (ve ne zaman izin verileceği) listeyi kullanan düğüme kalır.
## Diyalog kutusunun seçimleri bunu kullanır.

signal clicked(index: int)
signal selection_changed(index: int)

var _font_size: int = 0
var _selected_color: Color = Color.WHITE
var _color: Color = Color.WHITE
var _marker: String = ""
var _wrap: bool = false
## Her satır için { "row": HBoxContainer, "marker": Label, "text": Label }
var _rows: Array[Dictionary] = []
var _selected: int = 0


## Biçimi ayarlar. wrap: metin satıra sığmazsa alt satıra kaysın mı (genişlik listeden gelir).
func setup(font_size: int, selected_color: Color, color: Color, marker: String, gap: int, wrap: bool) -> void:
	_font_size = font_size
	_selected_color = selected_color
	_color = color
	_marker = marker
	_wrap = wrap
	add_theme_constant_override(&"separation", gap)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Satırları çeviri anahtarlarından kurar; ilk satır seçili olur.
func set_items(text_keys: Array) -> void:
	clear_items()
	for key in text_keys:
		_rows.append(_make_row(String(key), _rows.size()))
	_selected = 0
	_refresh()


func clear_items() -> void:
	for r in _rows:
		remove_child(r["row"])
		r["row"].queue_free()
	_rows.clear()
	_selected = 0


func count() -> int:
	return _rows.size()


func selected() -> int:
	return _selected


## i. satırın düğümleri: { "row", "marker", "text" }.
func row(i: int) -> Dictionary:
	return _rows[i]


func select(index: int) -> void:
	if _rows.is_empty():
		return
	var clamped := clampi(index, 0, _rows.size() - 1)
	if clamped == _selected:
		return
	_selected = clamped
	_refresh()
	selection_changed.emit(_selected)


## Seçimi delta kadar kaydırır (kenarlarda durur).
func move(delta: int) -> void:
	select(_selected + delta)


func _refresh() -> void:
	for i in _rows.size():
		var is_selected := i == _selected
		var color := _selected_color if is_selected else _color
		var marker: Label = _rows[i]["marker"]
		var text: Label = _rows[i]["text"]
		marker.add_theme_color_override(&"font_color", color)
		marker.self_modulate.a = 1.0 if is_selected else 0.0
		text.add_theme_color_override(&"font_color", color)


func _make_row(text_key: String, index: int) -> Dictionary:
	var r := HBoxContainer.new()
	r.add_theme_constant_override(&"separation", 0)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	r.mouse_entered.connect(select.bind(index))
	r.gui_input.connect(_on_row_gui_input.bind(index))
	var marker := Label.new()
	marker.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	marker.text = _marker
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.add_theme_font_size_override(&"font_size", _font_size)
	var text := Label.new()
	text.text = text_key
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_font_size_override(&"font_size", _font_size)
	if _wrap:
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(marker)
	r.add_child(text)
	add_child(r)
	return {"row": r, "marker": marker, "text": text}


func _on_row_gui_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.is_action_pressed(&"dialog_next"):
		get_viewport().set_input_as_handled()
		select(index)
		clicked.emit(index)
