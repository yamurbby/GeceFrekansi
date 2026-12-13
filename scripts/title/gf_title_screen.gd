class_name GFTitleScreen
extends Node2D
## Başlık ekranı: arka plan görseli, üstünde göz kırpan yıldızlar ve kule ışığı (GFTitleAmbience), sol üstte oyunun
## adı (gölge ve parıltıyla) ve frekans yazısı, altında menü (GFTitleMenu), alt solda sürüm ve tuş ipuçları.
## Menü: W/S ya da ↑/↓ (dialog_up/dialog_down) gezinir; dialog_next (Enter, Keypad Enter, Space) seçer; fare
## üstünde hareket edince seçili olur, tıklayınca seçer.
## Devam Et sadece kayıt varsa (GFSave) görünür; seçiliyken altında kayıt kartı (gece, yer, kayıt saati) açılır.
## Devam Et: GFFlow.continue_game (kayıttaki gecenin başlık ekranı, sonra kayıttaki yer).
## Yeni Oyun: hafıza temizlenir, GFFlow.start_night ile "1. GECE" ekranı, sonra araba içi (açılış). Ayarlar: ayarlar sahnesi üstte
## açılır, kapanınca buraya dönülür. Çık: oyunu kapatır (Web'de gizli).

const ITEM_CONTINUE := "MENU_CONTINUE"
const ITEM_NEW_GAME := "MENU_NEW_GAME"
const ITEM_SETTINGS := "MENU_SETTINGS"
const ITEM_QUIT := "MENU_QUIT"
const TITLE_KEY := "TITLE_GAME"
const KEYS_HINT := "HINT_TITLE_KEYS"
const NIGHT_TITLE_KEY := "NIGHT_1_TITLE"
const START_TARGET := "araba_ici"
const START_ENTRY := "acilis"
const VERSION_SETTING := "application/config/version"
const VERSION_PREFIX := "v"
const FLOW_PATH := ^"/root/GFFlow"
const SAVE_PATH := ^"/root/GFSave"
const MEMORY_PATH := ^"/root/GFMemory"

@export var settings: GFTitleSettings
@export var title_label: Label
@export var glow_label: Label
@export var frequency_label: Label
@export var menu: GFTitleMenu
@export var version_label: Label
@export var keys_label: Label

## Menüdeki seçeneklerin anahtarları, gösterilen sırayla.
var items: Array[String] = []
## Açık ayarlar ekranı (yoksa null).
var settings_screen: Node = null
var _flow: Node = null
var _starting: bool = false


func _ready() -> void:
	_flow = get_node(FLOW_PATH)
	_setup_title()
	_setup_footer()
	menu.setup(settings)
	items.clear()
	if has_save():
		items.append(ITEM_CONTINUE)
	items.append_array([ITEM_NEW_GAME, ITEM_SETTINGS])
	if not OS.has_feature("web"):
		items.append(ITEM_QUIT)
	menu.set_items(items)
	if has_save():
		menu.set_card(items.find(ITEM_CONTINUE), _save_card_lines())
	menu.clicked.connect(_activate)
	# Yerleşmeden önce satırlar (0, 0)'da üst üste durur; fare oradaysa yanlış satır seçilmesin diye gizli.
	menu.visible = false
	_layout.call_deferred()


## Kayıt var mı.
func has_save() -> bool:
	return get_node(SAVE_PATH).has_save()


## Kayıt kartının satırları: gece, yer, son kayıt saati.
func _save_card_lines() -> Array:
	var save := get_node(SAVE_PATH)
	var data: Dictionary = save.read()
	return [
		{"text": String(data[save.KEY_TITLE]), "color": settings.card_night_color},
		{"text": String(data[save.KEY_PLACE]), "color": settings.card_place_color},
		{"text": String(data[save.KEY_TIME]), "color": settings.card_time_color, "translate": false},
	]


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_layout.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if _starting or settings_screen != null or _flow.is_busy():
		return
	if event.is_action_pressed(&"dialog_up"):
		menu.move(-1)
	elif event.is_action_pressed(&"dialog_down"):
		menu.move(1)
	elif event.is_action_pressed(&"dialog_next") and not event is InputEventMouseButton:
		_activate(menu.selected())
	else:
		return
	get_viewport().set_input_as_handled()


func _activate(index: int) -> void:
	if _starting or settings_screen != null or _flow.is_busy():
		return
	match items[index]:
		ITEM_CONTINUE:
			_starting = true
			if not _flow.continue_game():
				_starting = false
		ITEM_NEW_GAME:
			_starting = true
			get_node(MEMORY_PATH).clear()
			_flow.start_night(NIGHT_TITLE_KEY, START_TARGET, START_ENTRY)
		ITEM_SETTINGS:
			open_settings()
		ITEM_QUIT:
			get_tree().quit()


func open_settings() -> void:
	settings_screen = settings.settings_scene.instantiate()
	settings_screen.closed.connect(_on_settings_closed)
	add_child(settings_screen)


func _on_settings_closed() -> void:
	settings_screen = null


func _setup_title() -> void:
	for label: Label in [title_label, glow_label]:
		label.text = TITLE_KEY
		label.add_theme_font_size_override(&"font_size", settings.title_font_size)
		label.position = Vector2(settings.title_position)
	title_label.add_theme_color_override(&"font_color", settings.title_color)
	title_label.add_theme_color_override(&"font_shadow_color", settings.shadow_color)
	title_label.add_theme_constant_override(&"shadow_offset_x", settings.shadow_offset.x)
	title_label.add_theme_constant_override(&"shadow_offset_y", settings.shadow_offset.y)
	# Parıltı: yazısı saydam, sadece geniş ve soluk pembe kenarı görünen ikinci etiket.
	glow_label.add_theme_color_override(&"font_color", Color(settings.glow_color, 0.0))
	glow_label.add_theme_color_override(&"font_outline_color", settings.glow_color)
	glow_label.add_theme_constant_override(&"outline_size", settings.glow_size)
	frequency_label.text = settings.frequency_text
	frequency_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	frequency_label.add_theme_font_size_override(&"font_size", settings.frequency_font_size)
	frequency_label.add_theme_color_override(&"font_color", settings.frequency_color)


func _setup_footer() -> void:
	version_label.text = VERSION_PREFIX + String(ProjectSettings.get_setting(VERSION_SETTING, ""))
	version_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	keys_label.text = KEYS_HINT
	for label: Label in [version_label, keys_label]:
		label.add_theme_font_size_override(&"font_size", settings.footer_font_size)
		label.add_theme_color_override(&"font_color", settings.footer_color)


## Yazı genişlikleri dile göre değiştiği için yeniden dizilir.
func _layout() -> void:
	var screen := get_viewport_rect().size
	for label: Label in [title_label, glow_label, frequency_label, version_label, keys_label]:
		label.reset_size()
	frequency_label.position = Vector2(settings.title_position.x,
		title_label.position.y + title_label.size.y + settings.frequency_gap)
	keys_label.position = Vector2(settings.footer_x, screen.y - settings.footer_bottom - keys_label.size.y)
	version_label.position = Vector2(settings.footer_x,
		keys_label.position.y - settings.footer_line_gap - version_label.size.y)
	menu.position = Vector2(settings.menu_position)
	menu.relayout()
	menu.visible = true
