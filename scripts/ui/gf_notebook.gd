extends CanvasLayer
## Autoload "GFNotebook" (ui/notebook.tscn): oyuncunun not defteri, köşedeki defter simgesi ve küçük not.
## class_name yok (autoload adıyla çakışmasın diye). Kurallar ve veri GFNotes'ta; bu düğüm onları gösterir.
##
## Köşe (sadece GFNotes.SCENE_GROUP'taki sahnelerde):
## - Defter simgesi (icon_texture, 1:1) ve solunda defter tuşu ("J"): her zaman görünür; diyalog açıkken, defter
##   açıkken ve sinematik anlarda gizli. Sinematik: sahne geçişi (GFFlow) ya da sahnenin is_cinematic() true dönmesi.
## - Küçük not: yeni ana not (ya da güncel notun açık hâli) gelince sağ üstte corner_fade_in_seconds'ta belirir,
##   corner_show_seconds görünür, corner_fade_out_seconds'ta solar; bu sürede simge gizlidir. Sonra simge geri gelir ve
##   icon_blink_count kez yanıp söner. Not köşe gizliyken geldiyse (diyalog vb.) köşe tekrar görünebilir olunca
##   gösterilir; gösterilirken köşe gizlenirse sonra baştan gösterilir.
## Defter: notebook eylemi (J) açar/kapatır; açıkken oyun duraklar (get_tree().paused), Esc (menu_back) ve J kapatır.
## Açıkken altta HINT_NOTEBOOK_CLOSE ipucu görünür; sahnenin GFNotes.HINT_GROUP'taki ipuçları gizlenir ve kapanınca
## eski görünürlüklerine döner.
## Görsel ekranda ortalanır; sol sayfada ana notlar (en yenisi üstte, eskilerin üstü çizili), sağ sayfada kenar
## notları. Yazı alanları ayarlardaki layout_path'ten (görselin kendi koordinatlarında) okunur.
## Notlar her kare GFMemory'ye göre güncellenir; diyalog kutusu gösterdiği düğümleri on_dialog_node_shown ile bildirir.

signal opened
signal closed

const MEMORY_PATH := ^"/root/GFMemory"
const FLOW_PATH := ^"/root/GFFlow"
const SETTINGS_PATH := ^"/root/GFSettings"
const DIALOG_BOX_GROUP := &"dialog_box"
const LAYOUT_LEFT := "left_page_text"
const LAYOUT_RIGHT := "right_page_text"
const CLOSE_HINT_KEY := "HINT_NOTEBOOK_CLOSE"
const NOTEBOOK_ACTION := "notebook"
## Sahne kökünde varsa çağrılır: true dönerse simge ve küçük not gizlenir.
const CINEMATIC_METHOD := &"is_cinematic"

@export var settings: GFNotebookSettings
@export var corner: Label
@export var icon: TextureRect
@export var icon_key: Label
@export var book: Control
@export var dim: ColorRect
@export var book_bg: TextureRect
@export var left_page: VBoxContainer
@export var right_page: VBoxContainer
@export var close_hint: Label

var notes := GFNotes.new()
var _memory: Node = null
var _flow: Node = null
var _gf: Node = null
var _open: bool = false
## Köşede gösterilmiş en son metin (güncel ana not + açık hâli); değişince küçük not gösterilir.
var _corner_text: String = ""
## Gösterilmeyi bekleyen küçük not var mı.
var _popup_pending: bool = false
## Küçük not şu an gösteriliyor mu (belirme, bekleme, solma).
var _popup_running: bool = false
var _popup_tween: Tween = null
var _blink_tween: Tween = null
## Defter açılırken gizlenen sahne ipuçları ve eski görünürlükleri.
var _hidden_hints: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_memory = get_node(MEMORY_PATH)
	_flow = get_node(FLOW_PATH)
	_gf = get_node(SETTINGS_PATH)
	notes.load_file(settings.data_path)
	_setup_corner()
	_setup_icon()
	_setup_book()
	_setup_close_hint()
	book.visible = false
	corner.visible = false
	icon.visible = false
	icon_key.visible = false
	# Defter tuşu Ayarlar'dan değişirse simgenin yanındaki yazı da değişir.
	_gf.changed.connect(func(_section: String, _key: String) -> void: _update_icon_key())


## Notları başka bir tanım dosyasından yükler (testler için).
func load_notes(path: String) -> bool:
	_corner_text = ""
	_stop_popup()
	_popup_pending = false
	return notes.load_file(path)


func is_open() -> bool:
	return _open


func is_popup_running() -> bool:
	return _popup_running


## Defter şu an açılabilir mi: defter sahnesindeyiz, geçiş yok, defter kapalı.
func can_open() -> bool:
	return not _open and in_notebook_scene() and not _flow.is_busy()


func in_notebook_scene() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.is_in_group(GFNotes.SCENE_GROUP)


## Sinematik an: sahne geçişi ya da sahnenin kendi is_cinematic()'i.
func is_cinematic() -> bool:
	if _flow.is_busy():
		return true
	var scene := get_tree().current_scene
	return scene != null and scene.has_method(CINEMATIC_METHOD) and bool(scene.call(CINEMATIC_METHOD))


func open() -> void:
	if not can_open():
		return
	_open = true
	notes.update(_memory)
	_fill_pages()
	_hide_scene_hints()
	book.visible = true
	_hide_corner()
	get_tree().paused = true
	opened.emit()


func close() -> void:
	if not _open:
		return
	_open = false
	book.visible = false
	_restore_scene_hints()
	get_tree().paused = false
	closed.emit()


## Diyalog kutusu bir düğümü gösterince çağırır.
func on_dialog_node_shown(node_id: String) -> void:
	notes.record_node(_memory, node_id)
	notes.update(_memory)


func _process(delta: float) -> void:
	if _open:
		return
	notes.update(_memory)
	var active: bool = in_notebook_scene() and not _flow.is_busy()
	if active:
		notes.add_time(_memory, delta, settings.open_hint_seconds)
	_update_corner(active and not _dialog_open() and not is_cinematic())


func _unhandled_input(event: InputEvent) -> void:
	if _open:
		if event.is_action_pressed(&"notebook") or event.is_action_pressed(&"menu_back"):
			close()
		# Defter açıkken hiçbir girdi oyuna geçmez.
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"notebook") and can_open():
		get_viewport().set_input_as_handled()
		open()


func _dialog_open() -> bool:
	var box := get_tree().get_first_node_in_group(DIALOG_BOX_GROUP) as GFDialogBox
	return box != null and box.is_open()


## Köşedeki küçük notun metni: en son ana not ve açıldıysa açık hâli.
func corner_text() -> String:
	var latest := notes.latest_main(_memory)
	if latest.is_empty():
		return ""
	var text := tr(String(latest["text"]))
	if latest.has("open") and notes.is_open_unlocked(_memory, String(latest["id"])):
		text += "\n" + tr(String(latest["open"]))
	return text


## allowed: köşe şu an görünebilir mi (defter sahnesi, geçiş yok, diyalog kapalı, sinematik değil).
func _update_corner(allowed: bool) -> void:
	var text := corner_text()
	if text != _corner_text:
		_corner_text = text
		_popup_pending = not text.is_empty()
		if _popup_running:
			_stop_popup()
	if not allowed:
		if _popup_running:
			# Yarıda kalan not köşe tekrar görünebilir olunca baştan gösterilir.
			_stop_popup()
			_popup_pending = true
		_hide_corner()
		return
	if _popup_pending and not _popup_running:
		_start_popup()
	elif not _popup_running and not icon.visible:
		_show_icon(false)


func _hide_corner() -> void:
	corner.visible = false
	icon.visible = false
	icon_key.visible = false
	if _blink_tween != null:
		_blink_tween.kill()
		_blink_tween = null
	icon.modulate.a = 1.0


## Küçük notu gösterir: belirir, bekler, solar; sonra simge yanıp sönerek geri gelir.
func _start_popup() -> void:
	_popup_pending = false
	_popup_running = true
	_hide_corner()
	_layout_corner()
	corner.visible = true
	corner.modulate.a = 0.0
	_popup_tween = create_tween()
	_popup_tween.tween_property(corner, ^"modulate:a", 1.0, settings.corner_fade_in_seconds)
	_popup_tween.tween_interval(settings.corner_show_seconds)
	_popup_tween.tween_property(corner, ^"modulate:a", 0.0, settings.corner_fade_out_seconds)
	_popup_tween.tween_callback(_on_popup_finished)


func _on_popup_finished() -> void:
	_popup_tween = null
	_popup_running = false
	corner.visible = false
	_show_icon(true)


func _stop_popup() -> void:
	if _popup_tween != null:
		_popup_tween.kill()
		_popup_tween = null
	_popup_running = false
	corner.visible = false


## Simgeyi gösterir; blink true ise icon_blink_count kez yanıp söner.
func _show_icon(blink: bool) -> void:
	_update_icon_key()
	icon.visible = true
	icon_key.visible = true
	icon.modulate.a = 1.0
	if not blink or settings.icon_blink_count <= 0:
		return
	_blink_tween = create_tween()
	var half := settings.icon_blink_seconds * 0.5
	for i in settings.icon_blink_count:
		_blink_tween.tween_property(icon, ^"modulate:a", settings.icon_blink_min_alpha, half)
		_blink_tween.tween_property(icon, ^"modulate:a", 1.0, half)


## Küçük notu metne göre boyutlar (en fazla corner_max_width, uzun metin alt satıra kayar) ve sağ üste koyar.
func _layout_corner() -> void:
	corner.text = _corner_text
	var font := corner.get_theme_font(&"font")
	var widest := 0.0
	for line in _corner_text.split("\n"):
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, settings.corner_font_size).x)
	var width := minf(ceilf(widest) + settings.corner_padding.x * 2, settings.corner_max_width)
	corner.custom_minimum_size = Vector2(width, 0.0)
	corner.size = Vector2(width, 0.0)
	corner.size = Vector2(width, corner.get_minimum_size().y)
	var screen := get_viewport().get_visible_rect().size
	corner.position = Vector2(screen.x - settings.corner_margin.x - width, settings.corner_margin.y)


func _setup_corner() -> void:
	# Metin zaten çevrilmiş olarak yazılır.
	corner.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var box := StyleBoxFlat.new()
	box.bg_color = settings.dialog_settings.box_color
	box.content_margin_left = settings.corner_padding.x
	box.content_margin_right = settings.corner_padding.x
	box.content_margin_top = settings.corner_padding.y
	box.content_margin_bottom = settings.corner_padding.y
	corner.add_theme_stylebox_override(&"normal", box)
	corner.add_theme_font_size_override(&"font_size", settings.corner_font_size)
	corner.add_theme_color_override(&"font_color", settings.corner_text_color)


## Simge sağ üste 1:1, tuş yazısı solunda dikeyde ortalı.
func _setup_icon() -> void:
	icon.texture = settings.icon_texture
	icon.expand_mode = TextureRect.EXPAND_KEEP_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex_size := settings.icon_texture.get_size()
	icon.size = tex_size
	var screen := get_viewport().get_visible_rect().size
	icon.position = Vector2(screen.x - settings.icon_margin.x - tex_size.x, settings.icon_margin.y)
	# Tuş adı çevrilmez.
	icon_key.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	icon_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_key.add_theme_font_size_override(&"font_size", settings.icon_key_font_size)
	icon_key.add_theme_color_override(&"font_color", settings.icon_key_color)
	_update_icon_key()


## Simgenin yanındaki yazı: defter eyleminin ana tuşu.
func _update_icon_key() -> void:
	icon_key.text = OS.get_keycode_string(_gf.primary_key(NOTEBOOK_ACTION) as Key)
	icon_key.reset_size()
	icon_key.position = Vector2(icon.position.x - settings.icon_key_gap - icon_key.size.x,
		roundf(icon.position.y + (icon.size.y - icon_key.size.y) * 0.5))


func _setup_close_hint() -> void:
	close_hint.text = CLOSE_HINT_KEY
	close_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close_hint.add_theme_font_size_override(&"font_size", settings.close_hint_font_size)
	var box := StyleBoxFlat.new()
	box.bg_color = settings.close_hint_bg_color
	box.content_margin_left = settings.close_hint_padding.x
	box.content_margin_right = settings.close_hint_padding.x
	box.content_margin_top = settings.close_hint_padding.y
	box.content_margin_bottom = settings.close_hint_padding.y
	close_hint.add_theme_stylebox_override(&"normal", box)
	_place_close_hint()


## Kapatma ipucu yatayda ortalı, alt kenarı ekranın altından close_hint_bottom_margin yukarıda.
func _place_close_hint() -> void:
	var screen := get_viewport().get_visible_rect().size
	close_hint.reset_size()
	close_hint.position = Vector2(roundf((screen.x - close_hint.size.x) * 0.5),
		screen.y - settings.close_hint_bottom_margin - close_hint.size.y)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_place_close_hint.call_deferred()


func _hide_scene_hints() -> void:
	_hidden_hints.clear()
	for n in get_tree().get_nodes_in_group(GFNotes.HINT_GROUP):
		var c := n as CanvasItem
		if c != null:
			_hidden_hints[c] = c.visible
			c.visible = false


func _restore_scene_hints() -> void:
	for c: CanvasItem in _hidden_hints:
		if is_instance_valid(c):
			c.visible = _hidden_hints[c]
	_hidden_hints.clear()


func _setup_book() -> void:
	var screen := get_viewport().get_visible_rect().size
	book.position = Vector2.ZERO
	book.size = screen
	book.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.position = Vector2.ZERO
	dim.size = screen
	dim.color = settings.dim_color
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex_size := settings.book_texture.get_size()
	book_bg.texture = settings.book_texture
	book_bg.size = tex_size
	book_bg.position = ((screen - tex_size) * 0.5).floor()
	book_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(settings.layout_path))
	if not parsed is Dictionary:
		push_error("GFNotebook: %s okunamadı." % settings.layout_path)
		return
	_place_page(left_page, parsed[LAYOUT_LEFT])
	_place_page(right_page, parsed[LAYOUT_RIGHT])


## Sayfanın yazı alanını görselin koordinatlarından ekrana yerleştirir: [sol, üst, sağ, alt].
func _place_page(page: VBoxContainer, rect: Array) -> void:
	page.position = book_bg.position + Vector2(rect[0], rect[1])
	page.size = Vector2(float(rect[2]) - float(rect[0]), float(rect[3]) - float(rect[1]))
	page.clip_contents = true
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_theme_constant_override(&"separation", settings.note_gap)


## Sayfaları doldurur: solda ana notlar (en yenisi üstte, eskilerin üstü çizili; açık hâli en yeninin altında),
## sağda kenar notları (eklenme sırasıyla).
func _fill_pages() -> void:
	for page: VBoxContainer in [left_page, right_page]:
		for c in page.get_children():
			page.remove_child(c)
			c.queue_free()
	var main := notes.main_notes(_memory)
	for i in range(main.size() - 1, -1, -1):
		var d := main[i]
		var newest := i == main.size() - 1
		left_page.add_child(_note_label(tr(String(d["text"])), not newest))
		if newest and d.has("open") and notes.is_open_unlocked(_memory, String(d["id"])):
			left_page.add_child(_note_label(tr(String(d["open"])), false))
	for d in notes.side_notes(_memory):
		right_page.add_child(_note_label(tr(String(d["text"])), false))


func _note_label(text: String, struck: bool) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"normal_font_size", settings.font_size)
	label.add_theme_color_override(&"default_color", settings.ink_color)
	var safe := text.replace("[", "[lb]")
	label.text = "[s]%s[/s]" % safe if struck else safe
	return label


## Defter açıkken sayfalardaki yazılar (testler için).
func page_texts(left: bool) -> Array[String]:
	var out: Array[String] = []
	for c in (left_page if left else right_page).get_children():
		out.append((c as RichTextLabel).text)
	return out
