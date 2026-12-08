extends SceneTree
## Headless test: GFSettings ve Ayarlar ekranı, gerçek tuş olaylarıyla.
## Bus'lar; sekmeler (Q/E, uçlardan sarma); W/S satır; A/D değer (kaydırıcı sınırda durur, seçenek sarar);
## değerlerin etkisi (bus sesi, parlaklık, kare sınırı, dil, diyalog opaklığı, ipuçları); varsayılanlara dönme;
## kaydetme ve yükleme; tuş atama (Enter -> tuş, Esc iptal, çakışmada yer değiştirme, yedek tuşun silinmesi);
## Esc ile kapanma.
## Gerçek user://ayarlar.cfg'ye dokunmaz.
## Çalıştırma: --headless --path . --script res://tests/test_settings.gd

const SCREEN := "res://scenes/settings/ayarlar.tscn"
const ROOM := "res://scenes/interiors/tamirhane.tscn"
const TEST_CFG := "user://test_ayarlar_settings.cfg"
const D := preload("res://scripts/core/gf_settings_defaults.gd")

var _fails := 0
var _gf: Node
var _screen: GFSettingsScreen
var _closed: bool = false


func _check(ok: bool, msg: String) -> void:
	print(("OK   " if ok else "FAIL ") + msg)
	if not ok:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _press_key(keycode: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = keycode
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(2)


func _mouse_move(pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	root.push_input(ev, true)
	await _frames(2)


func _mouse_click(pos: Vector2) -> void:
	await _mouse_move(pos)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = pos
		ev.global_position = pos
		ev.pressed = pressed
		root.push_input(ev, true)
		await _frames(2)


func _center(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func _initialize() -> void:
	_run.call_deferred()


## Gösterilen sekmede label anahtarlı satıra W/S ile gider.
func _go_to_row(label: String) -> void:
	var target := -1
	for i in _screen.rows.size():
		if _screen.rows[i]["label"] == label:
			target = i
	while _screen.row_index < target:
		await _press_key(KEY_S)
	while _screen.row_index > target:
		await _press_key(KEY_W)


func _value() -> String:
	return _screen.value_text(_screen.row_index)


func _run() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		print("FAIL zaman aşımı")
		quit(1))
	_gf = root.get_node("GFSettings")
	_gf.file_path = TEST_CFG
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_CFG))
	_gf.load_settings()
	_check(not FileAccess.file_exists(TEST_CFG), "yüklemek dosya yazmıyor")

	var names: Array[String] = []
	for i in AudioServer.bus_count:
		names.append(AudioServer.get_bus_name(i))
	_check(names == ["Master", "Muzik", "Efekt", "Radyo", "Ortam"], "bus'lar (%s)" % [names])
	_check(TranslationServer.get_locale().begins_with("tr"), "varsayılan dil Türkçe")

	change_scene_to_file(SCREEN)
	await scene_changed
	await _frames(3)
	_screen = current_scene as GFSettingsScreen
	_screen.closed.connect(func() -> void: _closed = true)
	_check(_screen.heading.tr(_screen.heading.text) == "AYARLAR", "başlık AYARLAR")
	await _test_tabs()
	await _test_audio()
	await _test_display()
	await _test_game()
	await _test_controls()
	await _test_save_load()
	await _test_mouse()

	await _press_key(KEY_ESCAPE)
	await _frames(2)
	_check(_closed and not is_instance_valid(_screen), "Esc ile kapandı")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_CFG))
	print("SONUC: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


func _tab_bg(i: int) -> Color:
	var style := _screen._tab_labels[i].get_theme_stylebox(&"normal") as StyleBoxFlat
	return style.bg_color


func _test_tabs() -> void:
	_check(_screen.tab_index == 0 and _screen._tab_labels.size() == 4, "4 sekme, Ses seçili")
	_check(_tab_bg(0) == _screen.settings.tab_selected_bg and _tab_bg(1).a == 0.0, "seçili sekme pembe zeminli")
	await _press_key(KEY_E)
	_check(_screen.tab_index == 1, "E: Görüntü")
	await _press_key(KEY_Q)
	await _press_key(KEY_Q)
	_check(_screen.tab_index == 3, "Q uçtan sarıyor: Kontroller")
	await _press_key(KEY_E)
	_check(_screen.tab_index == 0 and _tab_bg(0) == _screen.settings.tab_selected_bg, "E uçtan sarıyor: Ses")


func _test_audio() -> void:
	var labels: Array[String] = []
	for r in _screen.rows:
		labels.append(r["label"])
	_check(labels == ["SET_MASTER", "SET_MUSIC", "SET_SFX", "SET_RADIO", "SET_AMBIENCE", "SET_MUTE_UNFOCUSED", "SET_RESET"],
		"Ses satırları")
	var n: Dictionary = _screen.row_nodes[0]
	_check(n["highlight"].visible and n["marker"].self_modulate.a == 1.0 and not _screen.row_nodes[1]["highlight"].visible,
		"seçili satırda vurgu ve işaret")
	_check(_value() == "%100" and _screen.filled_segments(0) == 10, "Genel ses %100, 10 parça dolu")
	await _press_key(KEY_D)
	_check(_value() == "%100", "kaydırıcı %100'de duruyor")
	await _press_key(KEY_A)
	_check(_value() == "%90" and _screen.filled_segments(0) == 9, "A: %90, 9 parça")
	_check(is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.9), "Master bus 0.9")
	await _press_key(KEY_S)
	await _press_key(KEY_LEFT)
	await _press_key(KEY_LEFT)
	_check(is_equal_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Muzik")), 0.8), "← ile Müzik %80")
	await _go_to_row("SET_MUTE_UNFOCUSED")
	_check(_value() == "< Açık >", "Pencere arkadayken: Açık")
	await _press_key(KEY_D)
	_check(_value() == "< Kapalı >" and not bool(_gf.get_value(D.SEC_AUDIO, D.MUTE_UNFOCUSED)), "D: Kapalı")
	await _go_to_row("SET_RESET")
	await _press_key(KEY_ENTER)
	_check(int(_gf.get_value(D.SEC_AUDIO, D.MASTER)) == 100 and int(_gf.get_value(D.SEC_AUDIO, D.MUSIC)) == 100
		and bool(_gf.get_value(D.SEC_AUDIO, D.MUTE_UNFOCUSED)), "Varsayılanlara dön")
	_check(is_equal_approx(AudioServer.get_bus_volume_linear(0), 1.0), "Master bus yine 1.0")
	await _press_key(KEY_W)
	await _press_key(KEY_W)
	await _press_key(KEY_W)
	await _press_key(KEY_W)
	await _press_key(KEY_W)
	await _press_key(KEY_W)
	await _press_key(KEY_W)
	_check(_screen.row_index == 0, "W üst sınırda duruyor")
	await _press_key(KEY_A)
	_check(int(_gf.get_value(D.SEC_AUDIO, D.MASTER)) == 90, "kaydetme testi için Genel ses %90")


func _test_display() -> void:
	await _press_key(KEY_E)
	var labels: Array[String] = []
	for r in _screen.rows:
		labels.append(r["label"])
	_check(labels == ["SET_WINDOW_MODE", "SET_WINDOW_SIZE", "SET_VSYNC", "SET_BRIGHTNESS", "SET_SHAKE", "SET_FPS", "SET_RESET"],
		"Görüntü satırları")
	_check(_value() == "< Pencere >", "Ekran: Pencere")
	await _press_key(KEY_S)
	_check(_value() == "< x2 >", "Pencere boyutu x2")
	await _press_key(KEY_A)
	await _press_key(KEY_A)
	_check(_value() == "< x4 >", "seçenek uçtan sarıyor: x1 -> x4")
	await _go_to_row("SET_BRIGHTNESS")
	_check(_value() == "%100" and _screen.filled_segments(_screen.row_index) == 5, "Parlaklık %100, 5 parça")
	await _press_key(KEY_A)
	_check(_value() == "%90" and _gf.darken.color.a > 0.0 and _gf.lighten.color.a == 0.0, "Parlaklık %90: karartma")
	for i in 7:
		await _press_key(KEY_D)
	_check(_value() == "%150" and _gf.lighten.color.a > 0.0 and _gf.darken.color.a == 0.0, "Parlaklık %150 (sınır): açma")
	await _go_to_row("SET_SHAKE")
	await _press_key(KEY_D)
	_check(not bool(_gf.get_value(D.SEC_DISPLAY, D.SHAKE)), "Ekran sarsıntısı Kapalı (saklandı)")
	await _go_to_row("SET_FPS")
	_check(_value() == "< 60 >" and Engine.max_fps == 60, "Kare sınırı 60")
	await _press_key(KEY_D)
	_check(_value() == "< Sınırsız >" and Engine.max_fps == 0, "Kare sınırı Sınırsız")
	await _go_to_row("SET_RESET")
	await _press_key(KEY_ENTER)
	_check(Engine.max_fps == 60 and int(_gf.get_value(D.SEC_DISPLAY, D.WINDOW_SCALE)) == 1 and _gf.lighten.color.a == 0.0,
		"Görüntü varsayılanları")


func _test_game() -> void:
	await _press_key(KEY_E)
	_check(_screen.tab_index == 2, "Oyun sekmesi")
	var labels: Array[String] = []
	for r in _screen.rows:
		labels.append(r["label"])
	_check(labels == ["SET_LANGUAGE", "SET_TEXT_SPEED", "SET_AUTO_ADVANCE", "SET_JOURNAL_GUIDE", "SET_DIALOG_OPACITY", "SET_HINTS", "SET_RESET"],
		"Oyun satırları")
	_check(_value() == "< Türkçe >", "Dil Türkçe")
	await _press_key(KEY_D)
	await _frames(2)
	_check(TranslationServer.get_locale().begins_with("en") and _value() == "< English >", "D: English")
	_check(_screen.heading.tr(_screen.heading.text) == "SETTINGS", "başlık İngilizce")
	_check(_screen.row_nodes[0]["name"].tr(_screen.row_nodes[0]["name"].text) == "Language", "satırlar İngilizce")
	await _press_key(KEY_A)
	await _frames(2)
	_check(TranslationServer.get_locale().begins_with("tr"), "A: Türkçe")
	await _press_key(KEY_S)
	_check(_value() == "< Normal >", "Metin hızı Normal")
	await _press_key(KEY_D)
	_check(_value() == "< Hızlı >" and _gf.text_speed() == 80.0, "Metin hızı Hızlı = 80")

	# Diyalog kutusu opaklığı: açık bir diyalog kutusuna hemen uygulanır.
	var box: GFDialogBox = load("res://ui/dialog_box.tscn").instantiate()
	root.add_child(box)
	await _frames(1)
	var style := box.box.get_theme_stylebox(&"panel") as StyleBoxFlat
	_check(is_equal_approx(style.bg_color.a, box.settings.box_color.a), "opaklık %100 = ayardaki alfa")
	await _go_to_row("SET_DIALOG_OPACITY")
	await _press_key(KEY_A)
	await _press_key(KEY_A)
	_check(_value() == "%80" and is_equal_approx(style.bg_color.a, box.settings.box_color.a * 0.8),
		"opaklık %%80: kutu alfası %.3f" % style.bg_color.a)
	box.queue_free()

	await _go_to_row("SET_HINTS")
	_check(_value() == "< Göster >", "ipuçları Göster")
	await _press_key(KEY_D)
	_check(_value() == "< Gizle >" and not _gf.hints_visible(), "ipuçları Gizle")

	await _go_to_row("SET_AUTO_ADVANCE")
	await _press_key(KEY_D)
	_check(bool(_gf.get_value(D.SEC_GAME, D.AUTO_ADVANCE)), "Otomatik ilerleme Açık (saklandı)")


func _test_controls() -> void:
	await _press_key(KEY_E)
	_check(_screen.tab_index == 3 and _screen.rows.size() == 7, "Kontroller: 6 eylem + sıfırlama")
	_check(_value() == "A" and _gf.primary_key("move_left") == KEY_A, "Sola yürü: A")
	await _press_key(KEY_ENTER)
	_check(_screen.listening_action == "move_left" and _value() == "Bir tuşa bas (Esc: iptal)", "Enter: tuş bekleniyor")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	await _frames(2)
	_check(_screen.listening_action == "move_left", "fare yok sayıldı")
	await _press_key(KEY_K)
	_check(_screen.listening_action.is_empty() and _gf.primary_key("move_left") == KEY_K, "K atandı")
	var left := InputEventKey.new()
	left.physical_keycode = KEY_LEFT
	var kev := InputEventKey.new()
	kev.physical_keycode = KEY_K
	var aev := InputEventKey.new()
	aev.physical_keycode = KEY_A
	_check(InputMap.action_has_event("move_left", kev) and not InputMap.action_has_event("move_left", aev),
		"move_left artık K ile, A ile değil")
	_check(InputMap.event_is_action(left, "move_left"), "yedek tuş ← duruyor")
	_check(is_instance_valid(_screen), "ekran açık")

	await _press_key(KEY_ENTER)
	await _press_key(KEY_ESCAPE)
	_check(_screen.listening_action.is_empty() and _gf.primary_key("move_left") == KEY_K and is_instance_valid(_screen),
		"Esc dinlemeyi iptal etti, ekran kapanmadı")

	# Çakışma: Sağa yürü'ye K -> Sola yürü D'yi alır.
	await _press_key(KEY_S)
	await _press_key(KEY_ENTER)
	await _press_key(KEY_K)
	_check(_gf.primary_key("move_right") == KEY_K and _gf.primary_key("move_left") == KEY_D, "çakışma: yer değiştirdi (sol D, sağ K)")
	# Yedek tuş: Etkileşim'e ← -> Sola yürü'den silinir.
	await _press_key(KEY_S)
	await _press_key(KEY_ENTER)
	await _press_key(KEY_LEFT)
	_check(_gf.primary_key("interact") == KEY_LEFT and not InputMap.event_is_action(left, "move_left"),
		"yedek tuş diğer eylemden silindi")
	_check(_gf.primary_key("move_left") == KEY_D, "Sola yürü'nün ana tuşu kaldı")


func _test_save_load() -> void:
	var cfg := ConfigFile.new()
	_check(cfg.load(TEST_CFG) == OK, "ayar dosyası yazıldı")
	_check(int(cfg.get_value(D.SEC_AUDIO, D.MASTER)) == 90 and int(cfg.get_value(D.SEC_GAME, D.DIALOG_OPACITY)) == 80,
		"dosyada Genel ses 90, opaklık 80")
	# Bellekteki değerleri bozup dosyadan geri yükle.
	_gf._values[D.SEC_AUDIO][D.MASTER] = 10
	InputMap.load_from_project_settings()
	_gf.load_settings()
	_check(int(_gf.get_value(D.SEC_AUDIO, D.MASTER)) == 90 and is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.9),
		"yüklenince Genel ses 90 ve uygulandı")
	_check(not _gf.hints_visible() and _gf.text_speed() == 80.0 and bool(_gf.get_value(D.SEC_GAME, D.AUTO_ADVANCE)),
		"oyun ayarları yüklendi")
	_check(_gf.primary_key("move_left") == KEY_D and _gf.primary_key("move_right") == KEY_K
		and _gf.primary_key("interact") == KEY_LEFT, "tuşlar yüklendi")

	# Kontrolleri sıfırla
	await _go_to_row("SET_RESET")
	await _press_key(KEY_ENTER)
	_check(_gf.primary_key("move_left") == KEY_A and _gf.primary_key("move_right") == KEY_D
		and _gf.primary_key("interact") == KEY_E, "Kontroller varsayılanlara döndü")
	var left := InputEventKey.new()
	left.physical_keycode = KEY_LEFT
	_check(InputMap.event_is_action(left, "move_left"), "← yine Sola yürü'de")

	# İpuçları gizliyken odada etiket görünmez, açılınca görünür.
	change_scene_to_file(ROOM)
	await scene_changed
	await _frames(2)
	var room := current_scene as GFRoom
	room.player.position.x = 670
	await _frames(3)
	_check(not room.hint.visible, "ipuçları gizli: odada [E] etiketi yok")
	_gf.set_value(D.SEC_GAME, D.HINTS, true)
	await _frames(2)
	_check(room.hint.visible, "ipuçları açılınca etiket göründü")

	# Ekrana geri dön (Esc testi için)
	change_scene_to_file(SCREEN)
	await scene_changed
	await _frames(3)
	_screen = current_scene as GFSettingsScreen
	_screen.closed.connect(func() -> void: _closed = true)


func _test_mouse() -> void:
	var st := _screen.settings
	_check(_screen.footer.tr(_screen.footer.text).contains("W/S: Gez"), "ipucunda 'W/S: Gez'")
	# Tuş simgeleri
	_check(_screen.prev_key_label.text == "[Q]" and _screen.next_key_label.text == "[E]", "sekme tuş simgeleri [Q] ve [E]")
	_check(_screen.prev_key_label.get_theme_font_size(&"font_size") == 8
		and _screen.prev_key_label.get_theme_color(&"font_color") == st.key_icon_color, "simgeler 8 px, soluk")
	var first := _screen._tab_labels[0]
	var last := _screen._tab_labels[-1]
	_check(_screen.prev_key_label.position.x + _screen.prev_key_label.size.x < first.position.x
		and _screen.next_key_label.position.x > last.position.x + last.size.x, "simgeler sekmelerin solunda ve sağında")
	_gf.set_primary_key("tab_prev", KEY_Z)
	await _frames(1)
	_check(_screen.prev_key_label.text == "[Z]", "tuş değişince simge güncellendi ([Z])")
	_gf.reset_section(D.SEC_CONTROLS)
	await _frames(1)
	_check(_screen.prev_key_label.text == "[Q]", "sıfırlayınca yine [Q]")

	# Sekmeye tıklama
	await _mouse_click(_center(_screen._tab_labels[2]))
	_check(_screen.tab_index == 2, "tıklama: Oyun sekmesi")
	await _mouse_click(_center(_screen._tab_labels[0]))
	_check(_screen.tab_index == 0, "tıklama: Ses sekmesi")

	# Üstüne gelme satırı seçer; klavye oradan sürer
	await _mouse_move(_center(_screen.row_nodes[3]["hit"]))
	_check(_screen.row_index == 3, "fare 4. satırda: seçili")
	_check(_screen.row_nodes[3]["highlight"].visible and not _screen.row_nodes[0]["highlight"].visible, "vurgu fareyi takip ediyor")
	await _press_key(KEY_S)
	_check(_screen.row_index == 4, "klavye kaldığı yerden sürüyor (S -> 5. satır)")
	await _mouse_move(_center(_screen.row_nodes[1]["name"]))
	_check(_screen.row_index == 1, "fare 2. satırın yazısında: seçili")

	# Kaydırıcıya tıklama: değer tıklanan yere gelir
	var bar: Control = _screen.row_nodes[0]["bar"]
	var r := bar.get_global_rect()
	await _mouse_click(Vector2(r.position.x + r.size.x * 0.5, r.get_center().y))
	_check(int(_gf.get_value(D.SEC_AUDIO, D.MASTER)) == 50 and _screen.row_index == 0, "çubuğun ortası: %%50 (%d)" % int(_gf.get_value(D.SEC_AUDIO, D.MASTER)))
	bar = _screen.row_nodes[0]["bar"]
	r = bar.get_global_rect()
	await _mouse_click(Vector2(r.end.x - 1, r.get_center().y))
	_check(int(_gf.get_value(D.SEC_AUDIO, D.MASTER)) == 100, "çubuğun sağ ucu: %100")
	bar = _screen.row_nodes[0]["bar"]
	r = bar.get_global_rect()
	await _mouse_click(Vector2(r.position.x + 1, r.get_center().y))
	_check(int(_gf.get_value(D.SEC_AUDIO, D.MASTER)) == 0, "çubuğun sol ucu: %0")
	_check(is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.0), "Master bus 0")

	# Oklara tıklama
	var mute := bool(_gf.get_value(D.SEC_AUDIO, D.MUTE_UNFOCUSED))
	await _mouse_click(_center(_screen.row_nodes[5]["right"]))
	_check(bool(_gf.get_value(D.SEC_AUDIO, D.MUTE_UNFOCUSED)) != mute and _screen.row_index == 5, "'>' okuna tıklama değiştirdi")
	await _mouse_click(_center(_screen.row_nodes[5]["left"]))
	_check(bool(_gf.get_value(D.SEC_AUDIO, D.MUTE_UNFOCUSED)) == mute, "'<' okuna tıklama geri aldı")
	await _mouse_click(_center(_screen.row_nodes[5]["value"]))
	_check(bool(_gf.get_value(D.SEC_AUDIO, D.MUTE_UNFOCUSED)) == mute, "değerin kendisine tıklama bir şey yapmıyor")

	# Varsayılanlara dön'e tıklama
	await _mouse_click(_center(_screen.row_nodes[6]["name"]))
	_check(int(_gf.get_value(D.SEC_AUDIO, D.MASTER)) == 100, "'Varsayılanlara dön'e tıklama sıfırladı")

	# Görüntü: pencere boyutu oku
	await _mouse_click(_center(_screen._tab_labels[1]))
	var scale := int(_gf.get_value(D.SEC_DISPLAY, D.WINDOW_SCALE))
	await _mouse_click(_center(_screen.row_nodes[1]["right"]))
	_check(int(_gf.get_value(D.SEC_DISPLAY, D.WINDOW_SCALE)) == scale + 1, "pencere boyutu '>' ile arttı")

	# Kontroller: tuşa tıklama yeniden atamayı başlatır
	await _mouse_click(_center(_screen._tab_labels[3]))
	await _mouse_click(_center(_screen.row_nodes[2]["value"]))
	_check(_screen.listening_action == "interact", "tuşa tıklama: Etkileşim için tuş bekleniyor")
	await _mouse_click(_center(_screen._tab_labels[0]))
	_check(_screen.tab_index == 3 and _screen.listening_action == "interact", "dinlerken fare yok sayılıyor")
	await _press_key(KEY_ESCAPE)
	_check(_screen.listening_action.is_empty() and _gf.primary_key("interact") == KEY_E, "Esc iptal etti")
