extends CanvasLayer
## Autoload "GFNotebook" (ui/notebook.tscn): oyuncunun not defteri ve sağ üstteki harita/defter ikonları.
## class_name yok (autoload adıyla çakışmasın diye). Kurallar ve veri GFNotes'ta; bu düğüm onları gösterir.
##
## İkonlar (sadece GFNotes.SCENE_GROUP'taki sahnelerde): sağ üstte yan yana harita (solda) ve defter. Sahne boştayken
## görünür; diyalog açıkken, defter açıkken, sahne geçişinde (GFFlow) ve sahnenin is_cinematic() true döndüğü
## anlarda gizlidir. Fareyle tıklanır: defter ikonu defteri açar; harita ikonu ve harita eylemi (M) şimdilik sadece
## map_requested sinyalini verir (harita ekranı ayrı bir adımda).
## Rozet: yeni ana not, kenar notu ya da açık hâl eklenince okunmamış sayısı (GFNotes, GFMemory'de) artar; defter
## ikonunun üstünde sayı görünür ve ikon hafifçe parlar. Defter açılınca sayı sıfırlanır, parlama durur.
## Defter: notebook eylemi (N) açar/kapatır; açıkken oyun duraklar (get_tree().paused), Esc (menu_back) da kapatır.
## Açıkken altta HINT_NOTEBOOK_CLOSE ipucu görünür; sahnenin GFNotes.HINT_GROUP'taki ipuçları gizlenir ve kapanınca
## eski görünürlüklerine döner.
## Görsel ekranda ortalanır. Her gecenin kendi sayfası var: sol sayfada o gecenin ana notları (eklenme sırasıyla; en
## sonuncusu dışındakilerin üstü çizili), sağ sayfada kenar notları. Sol sayfada polaroidin yanında gece başlığı ve
## (ayarlarda varsa) o gecenin polaroidi. Notlar maddelidir (nokta, notlar arasında note_gap); açık hâli asıl notun
## hemen altında ayrı renkte bir ek satırdır. Bir gecenin notları sığmazsa o gece için gerektiği kadar sayfa açılır;
## yazı hiçbir zaman sayfadan taşmaz. Defter o gecenin son sayfasıyla açılır; A/D (←/→) ya da köşedeki oklarla
## geri ve ileri çevrilir. Yazı alanları ve okların yeri ayarlardaki layout_path'ten (görselin koordinatlarında) okunur.
## Notlar her kare GFMemory'ye göre güncellenir; diyalog kutusu gösterdiği düğümleri on_dialog_node_shown ile bildirir.

signal opened
signal closed
## Harita istendi (harita ikonu ya da M). Harita ekranı henüz yok; dinleyen yok.
signal map_requested

const MEMORY_PATH := ^"/root/GFMemory"
const FLOW_PATH := ^"/root/GFFlow"
const SETTINGS_PATH := ^"/root/GFSettings"
const DIALOG_BOX_GROUP := &"dialog_box"
const LAYOUT_LEFT := "left_page_text"
const LAYOUT_RIGHT := "right_page_text"
const LAYOUT_TITLE := "night_title"
const LAYOUT_POLAROID := "polaroid"
const LAYOUT_PREV := "prev_arrow"
const LAYOUT_NEXT := "next_arrow"
## Defter açıkken sayfa çeviren eylemler (A/D ve ←/→).
const PREV_ACTION := &"move_left"
const NEXT_ACTION := &"move_right"
const CLOSE_HINT_KEY := "HINT_NOTEBOOK_CLOSE"
const NOTEBOOK_ACTION := &"notebook"
const MAP_ACTION := &"map"
## Sahne kökünde varsa çağrılır: true dönerse ikonlar gizlenir.
const CINEMATIC_METHOD := &"is_cinematic"

@export var settings: GFNotebookSettings
@export var icons: Control
@export var icon: TextureRect
@export var badge: Label
@export var map_icon: Label
@export var book: Control
@export var dim: ColorRect
@export var book_bg: TextureRect
@export var left_page: VBoxContainer
@export var right_page: VBoxContainer
@export var close_hint: Label
@export var night_title: Label
@export var polaroid: TextureRect
@export var prev_arrow: Label
@export var next_arrow: Label

var notes := GFNotes.new()
var _memory: Node = null
var _flow: Node = null
var _gf: Node = null
var _open: bool = false
var _glow_tween: Tween = null
## Rozette en son yazılan sayı (değişince rozet yeniden boyutlanır).
var _badge_count: int = -1
## Defter açılırken gizlenen sahne ipuçları ve eski görünürlükleri.
var _hidden_hints: Dictionary = {}
## Defterin sayfaları (her açılışta kurulur), sırayla: {"night": int, "left": Array, "right": Array}. Bir not:
## {"text": String, "struck": bool, "open": String (açık hâli; yoksa boş)}.
var _spreads: Array[Dictionary] = []
## Görünen sayfa (_spreads'te).
var _spread: int = 0
## Yazı yüksekliğini ölçmek için görünmez etiket.
var _measure: RichTextLabel = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_memory = get_node(MEMORY_PATH)
	_flow = get_node(FLOW_PATH)
	_gf = get_node(SETTINGS_PATH)
	notes.load_file(settings.data_path)
	_setup_icons()
	_setup_badge()
	_setup_book()
	_setup_close_hint()
	book.visible = false
	icons.visible = false
	# Harita tuşu Ayarlar'dan değişirse yer tutucudaki harf de değişir.
	_gf.changed.connect(func(_section: String, _key: String) -> void: _update_map_label())


## Notları başka bir tanım dosyasından yükler (testler için).
func load_notes(path: String) -> bool:
	return notes.load_file(path)


func is_open() -> bool:
	return _open


func icons_visible() -> bool:
	return icons.visible


func is_glowing() -> bool:
	return _glow_tween != null


## Okunmamış not sayısı (rozetteki sayı).
func unread() -> int:
	return notes.unread(_memory)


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
	notes.mark_read(_memory)
	_build_spreads()
	_spread = _last_spread_of(int(_flow.current_night()))
	_show_spread()
	_hide_scene_hints()
	book.visible = true
	_set_icons_visible(false)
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
	_set_icons_visible(active and not _dialog_open() and not is_cinematic())
	_update_badge()


func _unhandled_input(event: InputEvent) -> void:
	if _open:
		if event.is_action_pressed(NOTEBOOK_ACTION) or event.is_action_pressed(&"menu_back"):
			close()
		elif event.is_action_pressed(PREV_ACTION):
			turn_page(-1)
		elif event.is_action_pressed(NEXT_ACTION):
			turn_page(1)
		# Defter açıkken hiçbir girdi oyuna geçmez.
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(NOTEBOOK_ACTION) and can_open():
		get_viewport().set_input_as_handled()
		open()
	elif event.is_action_pressed(MAP_ACTION) and in_notebook_scene():
		get_viewport().set_input_as_handled()
		map_requested.emit()


func _dialog_open() -> bool:
	var box := get_tree().get_first_node_in_group(DIALOG_BOX_GROUP) as GFDialogBox
	return box != null and box.is_open()


func _set_icons_visible(show: bool) -> void:
	if icons.visible != show:
		icons.visible = show
	if not show:
		_stop_glow()


## Rozet: okunmamış sayısı; 0 ise gizli. Okunmamış varken ve ikonlar görünürken defter ikonu parlar.
func _update_badge() -> void:
	var count := notes.unread(_memory)
	if count != _badge_count:
		_badge_count = count
		badge.visible = count > 0
		if count > 0:
			badge.text = str(count) if count <= settings.badge_max else "%d+" % settings.badge_max
			_place_badge()
	if count > 0 and icons.visible:
		_start_glow()
	else:
		_stop_glow()


func _start_glow() -> void:
	if _glow_tween != null:
		return
	var half := settings.glow_seconds * 0.5
	var bright := Color(settings.glow_brightness, settings.glow_brightness, settings.glow_brightness)
	_glow_tween = create_tween().set_loops()
	_glow_tween.tween_property(icon, ^"modulate", bright, half).set_trans(Tween.TRANS_SINE)
	_glow_tween.tween_property(icon, ^"modulate", Color.WHITE, half).set_trans(Tween.TRANS_SINE)


func _stop_glow() -> void:
	if _glow_tween != null:
		_glow_tween.kill()
		_glow_tween = null
	icon.modulate = Color.WHITE


## Defter ikonu sağ üste 1:1; harita yer tutucusu solunda icon_gap boşlukla, dikeyde ortalı.
func _setup_icons() -> void:
	var screen := get_viewport().get_visible_rect().size
	icons.position = Vector2.ZERO
	icons.size = screen
	icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = settings.icon_texture
	icon.expand_mode = TextureRect.EXPAND_KEEP_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_STOP
	var tex_size := settings.icon_texture.get_size()
	icon.size = tex_size
	icon.position = Vector2(screen.x - settings.icon_margin.x - tex_size.x, settings.icon_margin.y)
	icon.gui_input.connect(_on_icon_input.bind(false))

	var size := Vector2(settings.map_placeholder_size)
	map_icon.custom_minimum_size = size
	map_icon.size = size
	map_icon.position = Vector2(icon.position.x - settings.icon_gap - size.x,
		roundf(icon.position.y + (tex_size.y - size.y) * 0.5))
	map_icon.mouse_filter = Control.MOUSE_FILTER_STOP
	# Tuş adı çevrilmez.
	map_icon.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	map_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var box := StyleBoxFlat.new()
	box.bg_color = settings.map_placeholder_color
	map_icon.add_theme_stylebox_override(&"normal", box)
	map_icon.add_theme_font_size_override(&"font_size", settings.map_placeholder_font_size)
	map_icon.add_theme_color_override(&"font_color", settings.map_placeholder_text_color)
	map_icon.gui_input.connect(_on_icon_input.bind(true))
	_update_map_label()


## Yer tutucudaki yazı: harita eyleminin ana tuşu.
func _update_map_label() -> void:
	map_icon.text = OS.get_keycode_string(_gf.primary_key(String(MAP_ACTION)) as Key)


func _on_icon_input(event: InputEvent, is_map: bool) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	get_viewport().set_input_as_handled()
	if is_map:
		map_requested.emit()
	else:
		open()


func _setup_badge() -> void:
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var box := StyleBoxFlat.new()
	box.bg_color = settings.badge_color
	box.set_corner_radius_all(int(settings.badge_size / 2.0))
	badge.add_theme_stylebox_override(&"normal", box)
	badge.add_theme_font_size_override(&"font_size", settings.badge_font_size)
	badge.add_theme_color_override(&"font_color", settings.badge_text_color)
	badge.custom_minimum_size = Vector2(settings.badge_size, settings.badge_size)


## Rozetin merkezi defter ikonunun sağ üst köşesi + badge_offset.
func _place_badge() -> void:
	badge.reset_size()
	var center := icon.position + Vector2(icon.size.x, 0.0) + Vector2(settings.badge_offset)
	badge.position = (center - badge.size * 0.5).round()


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
	_setup_title(parsed[LAYOUT_TITLE])
	_setup_polaroid(parsed[LAYOUT_POLAROID])
	_setup_arrow(prev_arrow, settings.arrow_prev_text, parsed[LAYOUT_PREV], -1)
	_setup_arrow(next_arrow, settings.arrow_next_text, parsed[LAYOUT_NEXT], 1)
	_measure = _text_label("", false, settings.font_size, settings.ink_color)
	_measure.visible = false
	book.add_child(_measure)


## Görselin koordinatlarındaki [sol, üst, sağ, alt] dikdörtgeni ekran koordinatlarına çevirir.
func _book_rect(rect: Array) -> Rect2:
	return Rect2(book_bg.position + Vector2(rect[0], rect[1]),
		Vector2(float(rect[2]) - float(rect[0]), float(rect[3]) - float(rect[1])))


## Sayfanın yazı alanını görselin koordinatlarından ekrana yerleştirir: [sol, üst, sağ, alt].
func _place_page(page: VBoxContainer, rect: Array) -> void:
	var r := _book_rect(rect)
	page.position = r.position
	page.size = r.size
	page.clip_contents = true
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_theme_constant_override(&"separation", settings.note_gap)


func _setup_title(rect: Array) -> void:
	var r := _book_rect(rect)
	night_title.position = r.position
	night_title.size = r.size
	night_title.clip_text = true
	night_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	night_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	night_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	night_title.add_theme_font_size_override(&"font_size", settings.title_font_size)
	night_title.add_theme_color_override(&"font_color", settings.title_color)


func _setup_polaroid(rect: Array) -> void:
	var r := _book_rect(rect)
	polaroid.position = r.position
	polaroid.size = r.size
	polaroid.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	polaroid.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	polaroid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	polaroid.visible = false


## Sayfa çevirme oku: sol üstü görselin koordinatlarında [x, y]; tıklanınca step kadar çevirir.
func _setup_arrow(arrow: Label, text: String, pos: Array, step: int) -> void:
	arrow.text = text
	arrow.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	arrow.mouse_filter = Control.MOUSE_FILTER_STOP
	arrow.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	arrow.add_theme_font_size_override(&"font_size", settings.arrow_font_size)
	arrow.add_theme_color_override(&"font_color", settings.arrow_color)
	arrow.reset_size()
	arrow.position = book_bg.position + Vector2(pos[0], pos[1])
	arrow.gui_input.connect(_on_arrow_input.bind(step))


func _on_arrow_input(event: InputEvent, step: int) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	get_viewport().set_input_as_handled()
	turn_page(step)


## Defteri step sayfa ileri (+) ya da geri (-) çevirir; ilk ve son sayfada durur.
func turn_page(step: int) -> void:
	var target := clampi(_spread + step, 0, maxi(_spreads.size() - 1, 0))
	if target != _spread:
		_spread = target
		_show_spread()


## Görünen sayfanın sırası ve sayfa sayısı, gecesi (testler için).
func page_index() -> int:
	return _spread


func page_count() -> int:
	return _spreads.size()


func page_night() -> int:
	return int(_spreads[_spread]["night"]) if not _spreads.is_empty() else 0


## Sayfaları kurar: 1. geceden şimdiki geceye (ya da notu olan son geceye) kadar her gece için o gecenin notları;
## sığmayan notlar aynı gecenin yeni sayfasına geçer. Notu olmayan gecenin de bir (boş) sayfası olur.
func _build_spreads() -> void:
	_spreads.clear()
	var main := notes.main_notes(_memory)
	var side := notes.side_notes(_memory)
	var last_night := int(_flow.current_night())
	for d in main + side:
		last_night = maxi(last_night, GFNotes.night_of(d))
	for night in range(GFNotes.FIRST_NIGHT, last_night + 1):
		var left: Array = []
		for i in main.size():
			var d := main[i]
			if GFNotes.night_of(d) != night:
				continue
			var open_text := ""
			if d.has("open") and notes.is_open_unlocked(_memory, String(d["id"])):
				open_text = tr(String(d["open"]))
			left.append({"text": tr(String(d["text"])), "struck": i < main.size() - 1, "open": open_text})
		var right: Array = []
		for d in side:
			if GFNotes.night_of(d) == night:
				right.append({"text": tr(String(d["text"])), "struck": false, "open": ""})
		var left_pages := _paginate(left, left_page.size)
		var right_pages := _paginate(right, right_page.size)
		for p in maxi(maxi(left_pages.size(), right_pages.size()), 1):
			_spreads.append({"night": night,
				"left": left_pages[p] if p < left_pages.size() else [],
				"right": right_pages[p] if p < right_pages.size() else []})


## Gecenin son sayfası (gecenin sayfası yoksa en son sayfa).
func _last_spread_of(night: int) -> int:
	for i in range(_spreads.size() - 1, -1, -1):
		if int(_spreads[i]["night"]) == night:
			return i
	return maxi(_spreads.size() - 1, 0)


## Notları sırayla sayfalara böler: bir not sayfanın kalanına sığmıyorsa yeni sayfaya geçer.
func _paginate(items: Array, area: Vector2) -> Array:
	var pages: Array = []
	var page: Array = []
	var y := 0.0
	for item: Dictionary in items:
		var h := note_height(item, area.x)
		var bottom := h if page.is_empty() else y + settings.note_gap + h
		if not page.is_empty() and bottom > area.y:
			pages.append(page)
			page = []
			bottom = h
		page.append(item)
		y = bottom
	if not page.is_empty():
		pages.append(page)
	return pages


## Bir notun (açık hâli dahil) width genişliğindeki sayfada kapladığı yükseklik.
func note_height(item: Dictionary, width: float) -> float:
	var text_width := width - settings.bullet_width
	var h := _text_height(String(item["text"]), text_width, settings.font_size)
	if not String(item["open"]).is_empty():
		h += settings.open_gap + _text_height(String(item["open"]), text_width, settings.open_font_size)
	return h


func _text_height(text: String, width: float, font_size: int) -> float:
	_measure.add_theme_font_size_override(&"normal_font_size", font_size)
	_measure.text = text.replace("[", "[lb]")
	_measure.size = Vector2(width, 0.0)
	return float(_measure.get_content_height())


## Görünen sayfayı çizer: notlar, gece başlığı, polaroid ve oklar.
func _show_spread() -> void:
	for page: VBoxContainer in [left_page, right_page]:
		for c in page.get_children():
			page.remove_child(c)
			c.queue_free()
	if _spreads.is_empty():
		return
	var spread := _spreads[_spread]
	for item: Dictionary in spread["left"]:
		left_page.add_child(_note_block(item))
	for item: Dictionary in spread["right"]:
		right_page.add_child(_note_block(item))
	var night := int(spread["night"])
	night_title.text = tr(settings.night_title_key_format % night)
	var tex: Texture2D = settings.night_polaroids.get(night)
	polaroid.texture = tex
	polaroid.visible = tex != null
	prev_arrow.visible = _spread > 0
	next_arrow.visible = _spread < _spreads.size() - 1


## Bir madde: solda nokta, yanında not; açık hâli varsa hemen altında, notla aynı hizada, ayrı renkte.
func _note_block(item: Dictionary) -> VBoxContainer:
	var block := VBoxContainer.new()
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_theme_constant_override(&"separation", settings.open_gap)
	var struck := bool(item["struck"])
	block.add_child(_bullet_row(_text_label(String(item["text"]), struck, settings.font_size, settings.ink_color), true))
	if not String(item["open"]).is_empty():
		block.add_child(_bullet_row(
			_text_label(String(item["open"]), struck, settings.open_font_size, settings.open_color), false))
	return block


## Madde satırı: bullet_width genişliğinde sütun (with_dot ise içinde nokta) ve yanında yazı.
func _bullet_row(label: RichTextLabel, with_dot: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 0)
	var gutter := Control.new()
	gutter.custom_minimum_size = Vector2(settings.bullet_width, 0.0)
	gutter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if with_dot:
		var dot := ColorRect.new()
		dot.color = settings.ink_color
		dot.position = Vector2(settings.bullet_offset)
		dot.size = Vector2(settings.bullet_size)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gutter.add_child(dot)
	row.add_child(gutter)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	return row


func _text_label(text: String, struck: bool, font_size: int, color: Color) -> RichTextLabel:
	var label := RichTextLabel.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"normal_font_size", font_size)
	label.add_theme_color_override(&"default_color", color)
	var safe := text.replace("[", "[lb]")
	label.text = "[s]%s[/s]" % safe if struck else safe
	return label


## Görünen sayfadaki notların yazıları (testler için; üstü çizililer [s]…[/s]).
func page_texts(left: bool) -> Array[String]:
	var out: Array[String] = []
	for block in (left_page if left else right_page).get_children():
		out.append(_block_label(block, 0).text)
	return out


## Görünen sayfadaki notların açık hâlleri, notlarla aynı sırada (yoksa boş; testler için).
func page_open_texts(left: bool) -> Array[String]:
	var out: Array[String] = []
	for block in (left_page if left else right_page).get_children():
		out.append(_block_label(block, 1).text if block.get_child_count() > 1 else "")
	return out


## Bir maddenin row'uncu satırındaki yazı etiketi (0: not, 1: açık hâli).
func _block_label(block: Node, row: int) -> RichTextLabel:
	return block.get_child(row).get_child(1) as RichTextLabel
