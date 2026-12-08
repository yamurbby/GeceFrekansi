class_name GFDialogBox
extends CanvasLayer
## Ekranın altındaki diyalog kutusu. Açıkken sahnenin üstüne yarı saydam bir perde iner.
## Sadece konuşanın portresi görünür; tarafı diyalog verisindeki "speakers"tan gelir (sol, sağ ya da "none" = portresiz).
## Portre kutunun üst kenarına oturur. Konuşanın adı kutunun sol üst kenarının üstündeki etikette durur.
## Portresiz konuşanın (radyo) metni ortalanır.
## dialog_next (Enter, Keypad Enter, Space, sol tık) sonraki satıra geçer; "next" null ise kutu kapanır.
## E (interact) diyalogda hiçbir şey yapmaz; sadece dünyada diyalog başlatır.
## Diyalog açıldığı karedeki girdiler yok sayılır (açan tuş ilk satırı atlatmasın).
## Seçim düğümünde W/S ya da ↑/↓ (dialog_up/dialog_down) gezinir, dialog_next tuşları seçer.
## Fare: bir seçeneğin üstüne gelince o seçili olur, üstüne tıklayınca seçilir. Seçenek dışına tıklamak seçim
## düğümünde bir şey yapmaz (yanlışlıkla seçim olmasın diye). Seçili satır işaretli ve renkli.
## Düğümdeki "set" düğüm gösterilince, seçenekteki "set" seçilince GFMemory'ye yazılır.
## Düğümdeki "action": sfx düğüm gösterilince (şimdilik sadece print); fade_to ve end_night oyuncu satırı geçince
## GFFlow üzerinden çalışır. fade_to'da "start" doluysa diyalog yeni sahnede o düğümden, boşsa "next"ten sürer.

signal started
signal finished
signal sfx_requested(sfx_id: String)

const PORTRAIT_DIR := "res://assets/characters/"
const GROUP := &"dialog_box"
## Autoload'ların ağaçtaki yolları. Autoload adları --script/--check-only modlarında derlenmediği için
## global adla değil, düğüm olarak kullanılır.
const MEMORY_PATH := ^"/root/GFMemory"
const FLOW_PATH := ^"/root/GFFlow"

const ACTION_FADE_TO := "fade_to"
const ACTION_SFX := "sfx"
const ACTION_END_NIGHT := "end_night"

@export var settings: GFDialogSettings
@export var dim: ColorRect
@export var box: Panel
@export var content: VBoxContainer
@export var name_tag: Label
@export var text_label: Label
@export var choices_box: VBoxContainer
@export var portrait_left: TextureRect
@export var portrait_right: TextureRect

var _dialogue: GFDialogue = null
var _node: Dictionary = {}
var _node_id: String = ""
## Her seçenek için { "row": HBoxContainer, "marker": Label, "text": Label }
var _choice_rows: Array[Dictionary] = []
var _selected: int = 0
var _memory: Node = null
var _flow: Node = null
## Diyaloğun açıldığı kare; o karedeki girdiler yok sayılır.
var _opened_frame: int = -1


func _ready() -> void:
	add_to_group(GROUP)
	_memory = get_node(MEMORY_PATH)
	_flow = get_node(FLOW_PATH)
	_apply_layout()
	visible = false


func is_open() -> bool:
	return visible


func current_node_id() -> String:
	return _node_id


func selected_choice() -> int:
	return _selected


func choice_count() -> int:
	return _choice_rows.size()


## i. seçeneğin satır düğümleri: { "row", "marker", "text" } (testler için).
func choice_row(i: int) -> Dictionary:
	return _choice_rows[i]


## Diyaloğu node_id düğümünden başlatır.
func start(dialogue: GFDialogue, node_id: String) -> void:
	_dialogue = dialogue
	_opened_frame = Engine.get_process_frames()
	visible = true
	started.emit()
	_show_node(node_id)


## Metin düğümünde bir sonraki düğüme geçer; seçim düğümünde bir şey yapmaz.
func advance() -> void:
	if not is_open() or _has_choices():
		return
	_leave_node(_next_of(_node))


## Seçim düğümünde index'teki seçeneği seçer.
func choose(index: int) -> void:
	if not is_open() or not _has_choices():
		return
	var choice: Dictionary = _node["choices"][index]
	_apply_set(choice)
	_leave_node(_next_of(choice))


## Seçimi delta kadar kaydırır (kenarlarda durur).
func move_selection(delta: int) -> void:
	if not is_open() or not _has_choices():
		return
	_selected = clampi(_selected + delta, 0, _choice_rows.size() - 1)
	_refresh_choices()


func close() -> void:
	visible = false
	_node = {}
	_node_id = ""
	_clear_choices()
	finished.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open() or _flow.is_busy() or Engine.get_process_frames() == _opened_frame:
		return
	if event.is_action_pressed(&"dialog_next"):
		if not _has_choices():
			advance()
		elif not event is InputEventMouseButton:
			choose(_selected)
		# Seçim düğümünde seçenek dışına tıklama: bir şey yapma (satırların kendi tıklaması _on_choice_gui_input'ta).
	elif event.is_action_pressed(&"dialog_up"):
		move_selection(-1)
	elif event.is_action_pressed(&"dialog_down"):
		move_selection(1)
	else:
		return
	get_viewport().set_input_as_handled()


## Gösterilen düğümden ayrılır: düğümün geçiş aksiyonu varsa onu çalıştırır, yoksa next_id'ye geçer.
func _leave_node(next_id: String) -> void:
	var action: Dictionary = _node.get("action", {})
	match String(action.get("type", "")):
		ACTION_FADE_TO:
			var start: Variant = action.get("start")
			var continue_at := String(start) if start != null else next_id
			var dialogue := _dialogue
			close()
			_flow.go_to(String(action["target"]), dialogue, continue_at)
		ACTION_END_NIGHT:
			close()
			_flow.end_night(String(action["next_title"]))
		_:
			_show_node(next_id)


func _next_of(data: Dictionary) -> String:
	var next: Variant = data.get("next")
	return String(next) if next != null else ""


func _show_node(node_id: String) -> void:
	if node_id.is_empty():
		close()
		return
	if not _dialogue.has_node_id(node_id):
		push_error("GFDialogBox: '%s' düğümü yok." % node_id)
		close()
		return
	_node_id = node_id
	_node = _dialogue.get_node_data(node_id)
	_apply_set(_node)
	var speaker := String(_node.get("speaker", ""))
	var side := _dialogue.speaker_side(speaker)
	_show_name(_dialogue.speaker_name_key(speaker))
	_show_portrait(speaker, String(_node.get("portrait", "")), side)
	_clear_choices()
	if _has_choices():
		text_label.visible = false
		for choice: Dictionary in _node["choices"]:
			_choice_rows.append(_make_choice_row(String(choice["text"])))
		_selected = 0
		_refresh_choices()
		choices_box.visible = true
	else:
		choices_box.visible = false
		text_label.horizontal_alignment = (
			HORIZONTAL_ALIGNMENT_CENTER if side == GFDialogue.SIDE_NONE else HORIZONTAL_ALIGNMENT_LEFT
		)
		text_label.text = String(_node.get("text", ""))
		text_label.visible = true
	var action: Dictionary = _node.get("action", {})
	if String(action.get("type", "")) == ACTION_SFX:
		var sfx_id := String(action.get("id", ""))
		print("sfx: %s" % sfx_id)
		sfx_requested.emit(sfx_id)


func _has_choices() -> bool:
	return _node.has("choices")


func _apply_set(data: Dictionary) -> void:
	var flags: Dictionary = data.get("set", {})
	for flag: String in flags:
		_memory.set_flag(flag, flags[flag])


func _show_name(key: String) -> void:
	name_tag.text = key
	name_tag.reset_size()
	name_tag.position = Vector2(box.position.x + settings.name_tag_offset_x, box.position.y - name_tag.size.y)


func _show_portrait(speaker: String, portrait: String, side: String) -> void:
	portrait_left.visible = false
	portrait_right.visible = false
	if side == GFDialogue.SIDE_NONE:
		return
	var on_right := side == GFDialogue.SIDE_RIGHT
	var shown := portrait_right if on_right else portrait_left
	var path := PORTRAIT_DIR + speaker + "/" + portrait + ".png"
	if portrait.is_empty() or not ResourceLoader.exists(path):
		push_error("GFDialogBox: portre bulunamadı: %s" % path)
		return
	var texture: Texture2D = load(path)
	shown.texture = texture
	shown.size = texture.get_size()
	var x := _screen_size().x - shown.size.x if on_right else 0.0
	shown.position = Vector2(x, box.position.y - shown.size.y)
	shown.visible = true


func _clear_choices() -> void:
	for r in _choice_rows:
		choices_box.remove_child(r["row"])
		r["row"].queue_free()
	_choice_rows.clear()
	_selected = 0


func _refresh_choices() -> void:
	for i in _choice_rows.size():
		var is_selected := i == _selected
		var color := settings.choice_selected_color if is_selected else settings.choice_color
		var marker: Label = _choice_rows[i]["marker"]
		var text: Label = _choice_rows[i]["text"]
		marker.add_theme_color_override(&"font_color", color)
		# Seçili değilken işaret görünmez ama yerini korur; metinler hizalı kalır.
		marker.self_modulate.a = 1.0 if is_selected else 0.0
		text.add_theme_color_override(&"font_color", color)


func _make_choice_row(text_key: String) -> Dictionary:
	var index := _choice_rows.size()
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.mouse_entered.connect(_on_choice_hovered.bind(index))
	row.gui_input.connect(_on_choice_gui_input.bind(index))
	var marker := Label.new()
	marker.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	marker.text = settings.choice_marker
	marker.add_theme_font_size_override(&"font_size", settings.font_size)
	var text := Label.new()
	text.text = text_key
	text.add_theme_font_size_override(&"font_size", settings.font_size)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(marker)
	row.add_child(text)
	choices_box.add_child(row)
	return {"row": row, "marker": marker, "text": text}


func _on_choice_hovered(index: int) -> void:
	if not is_open() or not _has_choices() or index >= _choice_rows.size():
		return
	_selected = index
	_refresh_choices()


func _on_choice_gui_input(event: InputEvent, index: int) -> void:
	if not is_open() or not _has_choices() or _flow.is_busy() or Engine.get_process_frames() == _opened_frame:
		return
	if event.is_action_pressed(&"dialog_next") and event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		_selected = index
		choose(index)


func _screen_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func _apply_layout() -> void:
	var screen := _screen_size()
	dim.position = Vector2.ZERO
	dim.size = screen
	dim.color = settings.dim_color
	# Fare tıklamaları sadece seçenek satırlarında yakalanır; kutunun geri kalanı tıklamayı dialog_next'e bırakır.
	for c: Control in [dim, box, content, choices_box, name_tag, text_label, portrait_left, portrait_right]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var box_size := Vector2(settings.box_size)
	box.position = Vector2(roundf((screen.x - box_size.x) * 0.5), screen.y - box_size.y)
	box.size = box_size
	var style := StyleBoxFlat.new()
	style.bg_color = settings.box_color
	box.add_theme_stylebox_override(&"panel", style)

	var pad := Vector2(settings.padding, settings.padding)
	content.position = box.position + pad
	content.size = box_size - pad * 2.0
	content.add_theme_constant_override(&"separation", settings.line_gap)
	choices_box.add_theme_constant_override(&"separation", settings.line_gap)

	var tag_style := StyleBoxFlat.new()
	tag_style.bg_color = settings.name_tag_color
	tag_style.content_margin_left = settings.name_tag_padding.x
	tag_style.content_margin_right = settings.name_tag_padding.x
	tag_style.content_margin_top = settings.name_tag_padding.y
	tag_style.content_margin_bottom = settings.name_tag_padding.y
	name_tag.add_theme_stylebox_override(&"normal", tag_style)
	name_tag.add_theme_font_size_override(&"font_size", settings.font_size)
	name_tag.add_theme_color_override(&"font_color", settings.name_color)

	text_label.add_theme_font_size_override(&"font_size", settings.font_size)
	text_label.add_theme_color_override(&"font_color", settings.text_color)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for portrait: TextureRect in [portrait_left, portrait_right]:
		portrait.expand_mode = TextureRect.EXPAND_KEEP_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP
		portrait.visible = false
