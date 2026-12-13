class_name GFCarInterior
extends Node2D
## Araba içi: arabanın iç görseli tam ekran; ön camın (görselin saydam kısmı) arkasında gece gökyüzü ve caddenin
## uzak şehir katmanı görünür. Uzak katman, dış sahnenin (araba ortada) gösterdiği dilimle aynı yerde durur.
##
## Radyo: GFFlow.entry "acilis" ise (başlık ekranından gelindiyse) kadran aktiftir: açılış verisi yüklenir,
## "araba_ici_basla" olayının düğümü başlar; diyalog kapanınca A/D ya da ←/→ (move_left/move_right) kadranı çevirir.
## Diyalog açıkken ya da geçiş sürerken kadran durur. Boş frekansta listen_seconds kalınca "bos_frekans_bulundu"
## olayı başlar ve kadran kilitlenir; diyalog sonundaki fade_to cadde_varis'a götürür.
## Başka yoldan gelindiyse (1. gece kapanışı) kadran ve ipucu kapalıdır; camda son frekans yazar.
## Giriş radio_settings.entry_dialogues'ta varsa (2. gecenin başı) o verinin "araba_ici_basla" olayı başlar.
## Torpido (radio_settings.glovebox_rect): fareyle tıklanınca ya da E (interact) ile not defteri açılır; diyalog
## açıkken ya da geçiş sürerken açılmaz. Fare üstündeyken HINT_NOTEBOOK ipucu torpidonun üstünde çıkar.

const FLOW_PATH := ^"/root/GFFlow"
const MEMORY_PATH := ^"/root/GFMemory"
const SETTINGS_PATH := ^"/root/GFSettings"
const ENTRY_OPENING := "acilis"
const EVENT_START := "araba_ici_basla"
const EVENT_FOUND := "bos_frekans_bulundu"
## Açılışta bulunan frekansın GFMemory'deki adı.
const MEMORY_FREQUENCY := "radyo_frekans"
const HINT_KEY := "HINT_TUNE"
const GLOVEBOX_HINT_KEY := "HINT_NOTEBOOK"
const NOTEBOOK_PATH := ^"/root/GFNotebook"
## Radyonun durumları: cızırtı ya da boş frekansın uğultusu (ses ve radyo ekranının tepkisi bunlara göre).
const SOUND_STATIC := GFRadioScreen.STATE_STATIC
const SOUND_HUM := GFRadioScreen.STATE_HUM

@export var street_settings: GFStreetSettings
@export var radio_settings: GFCarRadioSettings
@export var far_layer: Sprite2D
## Caddenin yerleşim dosyası (arabanın park yeri için).
@export_file("*.json") var street_layout_path: String = ""
@export var dialog_box: GFDialogBox
@export var frequency_label: Label
## Radyonun ekranı: cızırtıda titreme, parazit ve dalgalanan ışık; boş frekansta sabit, parlak ışık.
@export var radio_screen: GFRadioScreen
@export var tune_hint: Label
## Fare torpidonun üstündeyken çıkan ipucu.
@export var glovebox_hint: Label

var dial := GFRadioDial.new()
var dialogue := GFDialogue.new()
## Kadran bu sahnede kullanılabilir mi (açılış).
var dial_enabled: bool = false
var _flow: Node = null
var _memory: Node = null
var _gf: Node = null
var _sound_state: String = ""
var _notebook: Node = null


func _ready() -> void:
	add_to_group(GFNotes.SCENE_GROUP)
	tune_hint.add_to_group(GFNotes.HINT_GROUP)
	glovebox_hint.add_to_group(GFNotes.HINT_GROUP)
	_flow = get_node(FLOW_PATH)
	_notebook = get_node_or_null(NOTEBOOK_PATH)
	_memory = get_node(MEMORY_PATH)
	_gf = get_node(SETTINGS_PATH)
	var left := GFParkedView.camera_left(street_layout_path, get_viewport_rect().size.x,
		street_settings.car_texture.get_width())
	far_layer.position = Vector2(GFParkedView.layer_screen_x(left, street_settings.far_parallax_ratio), 0.0)
	dialogue.load_file(radio_settings.dialogue_path)
	dial.setup(dialogue.radio_data(), radio_settings.start_mhz, radio_settings.repeat_delay,
		radio_settings.repeat_rate)
	_setup_labels()
	dial_enabled = String(_flow.entry) == ENTRY_OPENING
	if dial_enabled:
		dialog_box.start(dialogue, dialogue.event_node(EVENT_START))
	else:
		var last: Variant = _memory.get_flag(MEMORY_FREQUENCY)
		dial.set_frequency(float(last) if last != null else dial.empty_frequency())
		var entry_path := String(radio_settings.entry_dialogues.get(String(_flow.entry), ""))
		if not entry_path.is_empty():
			var entry_dialogue := GFDialogue.new()
			if entry_dialogue.load_file(entry_path):
				dialog_box.start(entry_dialogue, entry_dialogue.event_node(EVENT_START))
	_show_frequency()
	_on_radio_state(_sound_for_dial())
	_update_hint()


## Kadran şu an çevrilebilir mi: açılış, boş frekans henüz bulunmadı, diyalog kapalı, geçiş yok.
func can_tune() -> bool:
	return dial_enabled and not dial.is_found() and not dialog_box.is_open() and not _flow.is_busy()


## Torpido şu an defteri açabilir mi: diyalog kapalı, geçiş yok, defter açılabilir.
func can_use_glovebox() -> bool:
	return _notebook != null and not dialog_box.is_open() and not _flow.is_busy() and _notebook.can_open()


func _unhandled_input(event: InputEvent) -> void:
	if _glovebox_input(event):
		get_viewport().set_input_as_handled()
		return
	if not can_tune() or event.is_echo():
		return
	var dir := 0
	if event.is_action_pressed(&"move_left"):
		dir = -1
	elif event.is_action_pressed(&"move_right"):
		dir = 1
	else:
		return
	if dial.tap(dir):
		_on_dial_changed()
	get_viewport().set_input_as_handled()


## E ya da torpidoya sol tık defteri açar. Girdiyi kullandıysa true.
func _glovebox_input(event: InputEvent) -> bool:
	if not can_use_glovebox():
		return false
	var pressed := event.is_action_pressed(&"interact") and not event.is_echo()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = is_over_glovebox((event as InputEventMouseButton).position)
	if pressed:
		_notebook.open()
	return pressed


## Ekrandaki nokta torpidonun üstünde mi.
func is_over_glovebox(point: Vector2) -> bool:
	return Rect2(radio_settings.glovebox_rect).has_point(point)


func _process(delta: float) -> void:
	_update_hint()
	_update_glovebox_hint()
	if not can_tune():
		return
	var held := int(Input.is_action_pressed(&"move_right")) - int(Input.is_action_pressed(&"move_left"))
	var before := dial.frequency_text()
	var found := dial.update(delta, held)
	if dial.frequency_text() != before:
		_on_dial_changed()
	if found:
		_on_empty_found()


func _on_dial_changed() -> void:
	_show_frequency()
	_on_radio_state(_sound_for_dial())


func _on_empty_found() -> void:
	_memory.set_flag(MEMORY_FREQUENCY, dial.frequency())
	print("GFCarInterior: boş frekans bulundu (%s)" % dial.frequency_text())
	_update_hint()
	dialog_box.start(dialogue, dialogue.event_node(EVENT_FOUND))


func _sound_for_dial() -> String:
	return SOUND_HUM if dial.is_on_empty() else SOUND_STATIC


## Radyonun durumu değişince: ses ve radyo ekranının tepkisi.
func _on_radio_state(state: String) -> void:
	if state == _sound_state:
		return
	_sound_state = state
	_update_radio_sound(state)
	radio_screen.set_state(state)


## Radyonun sesi. Şimdilik ses yok: durum değişince print. Ses buraya eklenecek.
func _update_radio_sound(state: String) -> void:
	print("GFCarInterior: radyo sesi -> %s" % state)


func _show_frequency() -> void:
	frequency_label.text = dial.frequency_text()
	_place_centered(frequency_label, radio_settings.frequency_center)
	radio_screen.set_label_base(frequency_label.position)


## İpucu kadran çevrilebilirken görünür (Ayarlar'da etkileşim ipuçları gizli değilse).
func _update_hint() -> void:
	var show: bool = can_tune() and _gf.hints_visible()
	if tune_hint.visible != show:
		tune_hint.visible = show
		if show:
			_place_hint()


## Fare torpidonun üstündeyse (ve defter açılabiliyorsa, ipuçları gizli değilse) ipucunu torpidonun üstünde gösterir.
func _update_glovebox_hint() -> void:
	var show: bool = can_use_glovebox() and _gf.hints_visible() 		and is_over_glovebox(get_viewport().get_mouse_position())
	glovebox_hint.visible = show
	if show:
		var r := radio_settings.glovebox_rect
		glovebox_hint.reset_size()
		glovebox_hint.position = Vector2(roundf(r.position.x + (r.size.x - glovebox_hint.size.x) * 0.5),
			r.position.y - radio_settings.glovebox_hint_gap - glovebox_hint.size.y)


func _setup_labels() -> void:
	# Frekans bir sayı: çevrilmez.
	frequency_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	frequency_label.add_theme_font_size_override(&"font_size", radio_settings.font_size)
	frequency_label.add_theme_color_override(&"font_color", radio_settings.frequency_color)
	tune_hint.text = HINT_KEY
	tune_hint.add_theme_font_size_override(&"font_size", radio_settings.font_size)
	var box := StyleBoxFlat.new()
	box.bg_color = radio_settings.hint_bg_color
	box.content_margin_left = radio_settings.hint_padding.x
	box.content_margin_right = radio_settings.hint_padding.x
	box.content_margin_top = radio_settings.hint_padding.y
	box.content_margin_bottom = radio_settings.hint_padding.y
	tune_hint.add_theme_stylebox_override(&"normal", box)
	tune_hint.visible = false
	glovebox_hint.text = GLOVEBOX_HINT_KEY
	glovebox_hint.add_theme_font_size_override(&"font_size", radio_settings.font_size)
	glovebox_hint.add_theme_stylebox_override(&"normal", box)
	glovebox_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glovebox_hint.visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_place_hint.call_deferred()


## Etiketi ortası center'a gelecek şekilde, tam piksele koyar.
func _place_centered(label: Label, center: Vector2i) -> void:
	label.reset_size()
	label.position = (Vector2(center) - label.size * 0.5).round()


## İpucunu yatayda ortalar, alt kenarı ekranın altından hint_bottom_margin yukarıda.
func _place_hint() -> void:
	var screen := get_viewport_rect().size
	tune_hint.reset_size()
	tune_hint.position = Vector2(roundf((screen.x - tune_hint.size.x) * 0.5),
		screen.y - radio_settings.hint_bottom_margin - tune_hint.size.y)
