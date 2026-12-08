extends CanvasLayer
## Autoload "GFSettings" (ui/settings_layer.tscn): oyuncu ayarları. Açılışta ayar dosyasını (ConfigFile) yükler ve
## uygular; her değişiklikte uygular, kaydeder ve changed yayar.
## Uyguladıkları: bus sesleri, pencere arkadayken susturma, pencere modu/boyutu, dikey senkron, kare sınırı,
## parlaklık (bu katmandaki karartma/açma perdeleri), dil, eylemlerin ana tuşları.
## Sadece saklananlar (henüz bir sistemi yok): ekran sarsıntısı, metin hızı, otomatik ilerleme, defter rehberi.
## Ana tuş: bir eylemin ilk klavye tuşu. Yedek tuşlar (oklar, Keypad Enter, Space) ve fare olduğu gibi kalır.
## class_name yok (autoload adıyla çakışmasın diye); başka script'ler get_node(^"/root/GFSettings") ile ulaşır.

signal changed(section: String, key: String)

const D := preload("res://scripts/core/gf_settings_defaults.gd")
const VIEWPORT_WIDTH_SETTING := "display/window/size/viewport_width"
const VIEWPORT_HEIGHT_SETTING := "display/window/size/viewport_height"
const MASTER_BUS := 0
## Yüzde değerlerini orana çevirir; parlaklıkta "değişiklik yok" değeri.
const PERCENT := 100

@export var defaults: GFSettingsDefaults
@export var darken: ColorRect
@export var lighten: ColorRect

## Ayar dosyasının yolu (testler başka bir dosya verir).
var file_path: String = ""
var _values: Dictionary = {}


func _ready() -> void:
	file_path = defaults.file_path
	for rect: ColorRect in [darken, lighten]:
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	lighten.material = add
	load_settings()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if bool(get_value(D.SEC_AUDIO, D.MUTE_UNFOCUSED)):
			AudioServer.set_bus_mute(MASTER_BUS, true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		AudioServer.set_bus_mute(MASTER_BUS, false)


# --- Değerler

func get_value(section: String, key: String) -> Variant:
	return _values[section][key]


func set_value(section: String, key: String, value: Variant) -> void:
	_values[section][key] = value
	_apply(section, key)
	save_settings()
	changed.emit(section, key)


## Bir bölümü varsayılanlarına döndürür (kontroller: bütün tuşlar projedeki hâline).
func reset_section(section: String) -> void:
	if section == D.SEC_CONTROLS:
		InputMap.load_from_project_settings()
		save_settings()
		changed.emit(section, "")
		return
	var base: Dictionary = defaults.values()[section]
	for key: String in base:
		_values[section][key] = base[key]
		_apply(section, key)
	save_settings()
	changed.emit(section, "")


## Metin hızı (harf/saniye); 0 = anında.
func text_speed() -> float:
	return defaults.text_speeds[int(get_value(D.SEC_GAME, D.TEXT_SPEED))]


## Diyalog kutusunun alfasıyla çarpılacak oran (1 = ayarlardaki alfa).
func dialog_opacity() -> float:
	return int(get_value(D.SEC_GAME, D.DIALOG_OPACITY)) / float(PERCENT)


## Etkileşim ipuçları gösterilsin mi.
func hints_visible() -> bool:
	return bool(get_value(D.SEC_GAME, D.HINTS))


# --- Tuşlar

## Eylemin ana tuşu (ilk klavye tuşunun fiziksel kodu); yoksa 0.
func primary_key(action: String) -> int:
	var ev := _primary_event(action)
	return int(ev.physical_keycode) if ev != null else 0


## Eylemin ana tuşunu değiştirir. Tuş başka bir atanabilir eylemin ana tuşuysa ikisi yer değiştirir; başka bir
## eylemin (ya da bu eylemin) yedek tuşuysa oradan silinir.
func set_primary_key(action: String, keycode: int) -> void:
	var codes := _key_codes(action)
	if codes.is_empty() or codes[0] == keycode:
		return
	var old := codes[0]
	for other: String in defaults.rebindable_actions:
		if other == action:
			continue
		var other_codes := _key_codes(other)
		if other_codes.is_empty():
			continue
		if other_codes[0] == keycode:
			other_codes[0] = old
		elif other_codes.has(keycode):
			other_codes.erase(keycode)
		else:
			continue
		_set_key_codes(other, other_codes)
	var rest := codes.slice(1).filter(func(c: int) -> bool: return c != keycode)
	_set_key_codes(action, [keycode] + rest)
	save_settings()
	changed.emit(D.SEC_CONTROLS, action)


func _primary_event(action: String) -> InputEventKey:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return ev
	return null


## Eylemin klavye tuşları, sırayla (ilki ana tuş).
func _key_codes(action: String) -> Array[int]:
	var codes: Array[int] = []
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			codes.append(int(ev.physical_keycode))
	return codes


func _set_key_codes(action: String, codes: Array) -> void:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			InputMap.action_erase_event(action, ev)
	for code in codes:
		var ev := InputEventKey.new()
		ev.physical_keycode = int(code) as Key
		InputMap.action_add_event(action, ev)


# --- Dosya

func load_settings() -> void:
	_values = defaults.values()
	InputMap.load_from_project_settings()
	var cfg := ConfigFile.new()
	if cfg.load(file_path) == OK:
		for section: String in _values:
			for key: String in _values[section]:
				_values[section][key] = cfg.get_value(section, key, _values[section][key])
		for action: String in defaults.rebindable_actions:
			if cfg.has_section_key(D.SEC_CONTROLS, action):
				_set_key_codes(action, cfg.get_value(D.SEC_CONTROLS, action))
	for section: String in _values:
		for key: String in _values[section]:
			_apply(section, key)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for section: String in _values:
		for key: String in _values[section]:
			cfg.set_value(section, key, _values[section][key])
	for action: String in defaults.rebindable_actions:
		cfg.set_value(D.SEC_CONTROLS, action, _key_codes(action))
	var err := cfg.save(file_path)
	if err != OK:
		push_error("GFSettings: %s kaydedilemedi (%d)." % [file_path, err])


# --- Uygulama

func _apply(section: String, key: String) -> void:
	var v: Variant = _values[section][key]
	match section:
		D.SEC_AUDIO:
			if defaults.buses.has(key):
				var bus := AudioServer.get_bus_index(String(defaults.buses[key]))
				if bus >= 0:
					AudioServer.set_bus_volume_linear(bus, int(v) / float(PERCENT))
		D.SEC_DISPLAY:
			match key:
				D.WINDOW_MODE, D.WINDOW_SCALE:
					_apply_window()
				D.VSYNC:
					if _has_window():
						DisplayServer.window_set_vsync_mode(
							DisplayServer.VSYNC_ENABLED if bool(v) else DisplayServer.VSYNC_DISABLED)
				D.BRIGHTNESS:
					_apply_brightness(int(v))
				D.FPS:
					Engine.max_fps = defaults.fps_options[int(v)]
		D.SEC_GAME:
			if key == D.LANGUAGE:
				TranslationServer.set_locale(defaults.languages[int(v)])


## Headless'ta pencere yok; pencere çağrıları atlanır.
func _has_window() -> bool:
	return DisplayServer.get_name() != "headless"


func _apply_window() -> void:
	if not _has_window():
		return
	if int(get_value(D.SEC_DISPLAY, D.WINDOW_MODE)) == 1:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	if OS.has_feature("web"):
		return
	var base := Vector2i(ProjectSettings.get_setting(VIEWPORT_WIDTH_SETTING),
		ProjectSettings.get_setting(VIEWPORT_HEIGHT_SETTING))
	var size := base * defaults.window_scales[int(get_value(D.SEC_DISPLAY, D.WINDOW_SCALE))]
	DisplayServer.window_set_size(size)
	var screen := DisplayServer.window_get_current_screen()
	var origin := DisplayServer.screen_get_position(screen)
	DisplayServer.window_set_position(origin + (DisplayServer.screen_get_size(screen) - size) / 2)


## PERCENT (100) = değişiklik yok. Altında siyah perde koyulaşır, üstünde beyaz (add) perde belirginleşir.
func _apply_brightness(percent: int) -> void:
	var t := 0.0
	if percent < PERCENT:
		t = float(PERCENT - percent) / float(PERCENT - defaults.brightness_min)
		darken.color = Color(0, 0, 0, t * defaults.brightness_overlay_alpha)
		lighten.color = Color(1, 1, 1, 0)
	else:
		t = float(percent - PERCENT) / float(defaults.brightness_max - PERCENT)
		lighten.color = Color(1, 1, 1, t * defaults.brightness_overlay_alpha)
		darken.color = Color(0, 0, 0, 0)
