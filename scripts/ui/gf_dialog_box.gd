class_name GFDialogBox
extends CanvasLayer
## Diyalog kutusu. Açıkken sahnenin üstüne yarı saydam bir perde iner.
## Düzen sahneye göre "layout"tan (GFDialogLayout) gelir:
## - Dış düzen (iç mekânlar): kutu altta; portre kutunun üst kenarına oturur, tarafı diyalog verisindeki
##   "speakers"tan gelir (sol, sağ ya da "none" = portresiz). Ad kutunun sol üst kenarının üstündeki etikette durur.
## - İç düzen (cadde): kutu üstte; portrenin hazır küçük sürümü (_kucuk.png) 1:1 kutunun içinde solda durur
##   (alt kenarı kutunun alt kenarında),
##   ad etiketi ve altında metin/seçenekler portrenin sağında başlar.
## Portresiz konuşanın (radyo) metni ortalanır.
## dialog_next (Enter, Keypad Enter, Space, sol tık) sonraki satıra geçer; "next" null ise kutu kapanır.
## E (interact) diyalogda hiçbir şey yapmaz; sadece dünyada diyalog başlatır.
## Diyalog açıldığı karedeki girdiler yok sayılır (açan tuş ilk satırı atlatmasın).
## Seçim düğümünde W/S ya da ↑/↓ (dialog_up/dialog_down) gezinir, dialog_next tuşları seçer.
## Fare: bir seçeneğin üstüne gelince o seçili olur, üstüne tıklayınca seçilir. Seçenek dışına tıklamak seçim
## düğümünde bir şey yapmaz (yanlışlıkla seçim olmasın diye). Seçili satır işaretli ve renkli.
## Düğümdeki "set" düğüm gösterilince, seçenekteki "set" seçilince GFMemory'ye yazılır.
## Düğümdeki "action": sfx düğüm gösterilince (şimdilik sadece print); fade_to ve end_night oyuncu satırı geçince
## GFFlow üzerinden çalışır. fade_to'da "start" doluysa diyalog yeni sahnede o düğümden, boşsa "next"ten sürer;
## "start_case" verilirse başlangıç düğümü verideki o hotspot_start girdisinden (bayraklara göre) seçilir.
## fade_to'daki "entry" yeni sahnenin girişidir (GFFlow.entry; örn. caddede nerede belirileceği).
## Düğümdeki "sfx" (aksiyondan bağımsız) düğüm gösterilince çalar (şimdilik sadece print).

signal started
signal finished
signal sfx_requested(sfx_id: String)
## Bir düğüm gösterildiğinde (bayrakları yazıldıktan sonra). Not defteri buna bağlanır.
signal node_shown(node_id: String)

const PORTRAIT_DIR := "res://assets/characters/"
## Küçük portre dosyasının adı: <portre><SMALL_PORTRAIT_SUFFIX>.png (örn. portre_ciddi_kucuk.png).
const SMALL_PORTRAIT_SUFFIX := "_kucuk"
const GROUP := &"dialog_box"
## Autoload'ların ağaçtaki yolları. Autoload adları --script/--check-only modlarında derlenmediği için
## global adla değil, düğüm olarak kullanılır.
const MEMORY_PATH := ^"/root/GFMemory"
const FLOW_PATH := ^"/root/GFFlow"
const SETTINGS_PATH := ^"/root/GFSettings"
const NOTEBOOK_PATH := ^"/root/GFNotebook"

const ACTION_FADE_TO := "fade_to"
const ACTION_SFX := "sfx"
## Düğümde aksiyondan bağımsız ses efekti.
const KEY_SFX := "sfx"
## fade_to: başlangıç düğümünü verideki bir hotspot_start girdisinden seç.
const KEY_START_CASE := "start_case"
## fade_to: yeni sahnenin girişi (GFFlow.entry).
const KEY_ENTRY := "entry"
const ACTION_END_NIGHT := "end_night"

@export var settings: GFDialogSettings
## Sahneye göre düzen (kutu üst/alt, portre ölçeği ve yeri). Sahnedeki DialogBox örneği kendi düzenini seçer.
@export var layout: GFDialogLayout
@export var dim: ColorRect
@export var box: Panel
@export var content: VBoxContainer
@export var name_tag: Label
@export var text_label: Label
@export var choices_box: GFChoiceList
@export var portrait_left: TextureRect
@export var portrait_right: TextureRect

var _dialogue: GFDialogue = null
var _node: Dictionary = {}
var _node_id: String = ""
var _memory: Node = null
var _flow: Node = null
var _gf: Node = null
## Kutunun zemini; alfası Ayarlar'daki diyalog kutusu opaklığıyla çarpılır.
var _box_style: StyleBoxFlat = null
## Diyaloğun açıldığı kare; o karedeki girdiler yok sayılır.
var _opened_frame: int = -1


func _ready() -> void:
	add_to_group(GROUP)
	_memory = get_node(MEMORY_PATH)
	_flow = get_node(FLOW_PATH)
	_gf = get_node(SETTINGS_PATH)
	var notebook := get_node_or_null(NOTEBOOK_PATH)
	if notebook != null:
		node_shown.connect(notebook.on_dialog_node_shown)
	_apply_layout()
	_gf.changed.connect(func(_section: String, _key: String) -> void: _apply_opacity())
	visible = false


func is_open() -> bool:
	return visible


func current_node_id() -> String:
	return _node_id


func selected_choice() -> int:
	return choices_box.selected()


func choice_count() -> int:
	return choices_box.count()


## i. seçeneğin satır düğümleri: { "row", "marker", "text" } (testler için).
func choice_row(i: int) -> Dictionary:
	return choices_box.row(i)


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
	choices_box.move(delta)


func close() -> void:
	visible = false
	_node = {}
	_node_id = ""
	choices_box.clear_items()
	finished.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open() or _flow.is_busy() or Engine.get_process_frames() == _opened_frame:
		return
	if event.is_action_pressed(&"dialog_next"):
		if not _has_choices():
			advance()
		elif not event is InputEventMouseButton:
			choose(choices_box.selected())
		# Seçim düğümünde seçenek dışına tıklama: bir şey yapma (satırların tıklaması _on_choice_clicked'te).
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
			if action.has(KEY_START_CASE):
				continue_at = _dialogue.start_node_for(String(action[KEY_START_CASE]), _memory)
			var dialogue := _dialogue
			close()
			_flow.go_to(String(action["target"]), dialogue, continue_at, String(action.get(KEY_ENTRY, "")))
		ACTION_END_NIGHT:
			close()
			_flow.end_night(String(action["next_title"]))
		_:
			_show_node(next_id)


## Düğümün sonraki düğümü; "next" koşulluysa ({ "cases", "else" }) bayraklara göre seçilir.
func _next_of(data: Dictionary) -> String:
	var next: Variant = data.get("next")
	if next == null:
		return ""
	if next is Dictionary:
		return _dialogue.resolve(next, _memory, _node_id)
	return String(next)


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
	var portrait_width := _show_portrait(speaker, String(_node.get("portrait", "")), side)
	_show_name(_dialogue.speaker_name_key(speaker), portrait_width)
	choices_box.clear_items()
	if _has_choices():
		text_label.visible = false
		var keys: Array = []
		for choice: Dictionary in _node["choices"]:
			keys.append(String(choice["text"]))
		choices_box.set_items(keys)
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
		_play_sfx(String(action.get("id", "")))
	if _node.has(KEY_SFX):
		_play_sfx(String(_node[KEY_SFX]))
	node_shown.emit(node_id)


## Ses efekti. Şimdilik ses yok: print ve sinyal.
func _play_sfx(sfx_id: String) -> void:
	print("sfx: %s" % sfx_id)
	sfx_requested.emit(sfx_id)


func _has_choices() -> bool:
	return _node.has("choices")


func _apply_set(data: Dictionary) -> void:
	var flags: Dictionary = data.get("set", {})
	for flag: String in flags:
		_memory.set_flag(flag, flags[flag])


## Ad etiketini yerleştirir. İç düzende etiket ve içerik, kutunun içinde portrenin (portrait_width) sağından başlar.
func _show_name(key: String, portrait_width: float) -> void:
	name_tag.text = key
	name_tag.reset_size()
	if not layout.portrait_inside_box:
		name_tag.position = Vector2(box.position.x + settings.name_tag_offset_x, box.position.y - name_tag.size.y)
		return
	var left := box.position.x + portrait_width + settings.padding
	var top := box.position.y + settings.padding
	name_tag.position = Vector2(left, top)
	content.position = Vector2(left, top + name_tag.size.y + settings.line_gap)
	var bottom_right := box.position + box.size - Vector2(settings.padding, settings.padding)
	content.size = bottom_right - content.position


## Konuşanın portresini 1:1 gösterir (ölçekleme yok); ekranda kapladığı genişliği (piksel) döner, portre yoksa 0.
## Düzen küçük portre istiyorsa <portre>_kucuk.png yüklenir; yoksa hata verilir, büyük portre küçültülmez.
func _show_portrait(speaker: String, portrait: String, side: String) -> float:
	portrait_left.visible = false
	portrait_right.visible = false
	if side == GFDialogue.SIDE_NONE:
		return 0.0
	var inside := layout.portrait_inside_box
	# İç düzende portre her zaman kutunun solunda durur.
	var on_right := side == GFDialogue.SIDE_RIGHT and not inside
	var shown := portrait_right if on_right else portrait_left
	var suffix := SMALL_PORTRAIT_SUFFIX if layout.use_small_portrait else ""
	var path := PORTRAIT_DIR + speaker + "/" + portrait + suffix + ".png"
	if portrait.is_empty() or not ResourceLoader.exists(path):
		push_error("GFDialogBox: portre bulunamadı: %s" % path)
		return 0.0
	var texture: Texture2D = load(path)
	shown.texture = texture
	shown.size = texture.get_size()
	var drawn := shown.size
	if inside:
		shown.position = Vector2(box.position.x, box.position.y + box.size.y - drawn.y)
	else:
		var x := _screen_size().x - drawn.x if on_right else 0.0
		shown.position = Vector2(x, box.position.y - drawn.y)
	shown.visible = true
	return drawn.x


func _on_choice_clicked(index: int) -> void:
	if not is_open() or not _has_choices() or _flow.is_busy() or Engine.get_process_frames() == _opened_frame:
		return
	choose(index)


func _screen_size() -> Vector2:
	return get_viewport().get_visible_rect().size


## Kutunun alfası = diyalog ayarlarındaki alfa × Ayarlar'daki opaklık.
func _apply_opacity() -> void:
	var c := settings.box_color
	c.a *= _gf.dialog_opacity()
	_box_style.bg_color = c


func _apply_layout() -> void:
	var screen := _screen_size()
	dim.position = Vector2.ZERO
	dim.size = screen
	dim.color = settings.dim_color
	# Fare tıklamaları sadece seçenek satırlarında yakalanır; kutunun geri kalanı tıklamayı dialog_next'e bırakır.
	for c: Control in [dim, box, content, name_tag, text_label, portrait_left, portrait_right]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var box_size := Vector2(settings.box_size)
	var box_y := 0.0 if layout.edge == GFDialogLayout.Edge.TOP else screen.y - box_size.y
	box.position = Vector2(roundf((screen.x - box_size.x) * 0.5), box_y)
	box.size = box_size
	_box_style = StyleBoxFlat.new()
	box.add_theme_stylebox_override(&"panel", _box_style)
	_apply_opacity()

	var pad := Vector2(settings.padding, settings.padding)
	content.position = box.position + pad
	content.size = box_size - pad * 2.0
	content.add_theme_constant_override(&"separation", settings.line_gap)
	choices_box.setup(settings.font_size, settings.choice_selected_color, settings.choice_color,
		settings.choice_marker, settings.line_gap, true)
	choices_box.clicked.connect(_on_choice_clicked)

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
