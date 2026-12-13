extends SceneTree
## Headless test: başlık ekranı, gerçek tuş/fare olaylarıyla.
## Görünüş değerleri, menü gezinme (W/S, ↑/↓) ve sınırlar, fare, kayıt yokken Devam Et'in gizli olması, sahte
## kayıtla kayıt kartının açılıp kapanması, Ayarlar'ın açılıp Esc ile dönmesi, kule ışığı, Yeni Oyun -> "1. GECE"
## ekranı -> araba içi (kadran aktif).
## Çalıştırma: --headless --path . --script res://tests/test_title.gd

const TITLE := "res://scenes/title/baslik.tscn"
const NIGHT := "res://scenes/title/gece_baslik.tscn"
const CAR := "res://scenes/car/araba_ici.tscn"
const TEST_CFG := "user://test_ayarlar_title.cfg"
## Testin kayıt dosyası (oyuncunun gerçek kaydına dokunulmaz).
const TEST_SAVE := "user://test_kayit_baslik.cfg"

var _fails := 0
var _flow: Node
var _memory: Node
var _gf: Node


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


func _wait_until(cond: Callable, timeout: float) -> bool:
	var end := Time.get_ticks_msec() + int(timeout * 1000.0)
	while not cond.call():
		if Time.get_ticks_msec() > end:
			return false
		await process_frame
	return true


func _scene_path() -> String:
	return current_scene.scene_file_path if current_scene != null else ""


func _open_title() -> GFTitleScreen:
	change_scene_to_file(TITLE)
	await scene_changed
	await _frames(3)
	return current_scene as GFTitleScreen


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(40.0).timeout.connect(func() -> void:
		print("FAIL zaman aşımı")
		quit(1))
	_flow = root.get_node("GFFlow")
	root.get_node("GFSave").settings.path = TEST_SAVE
	root.get_node("GFSave").delete_save()
	_memory = root.get_node("GFMemory")
	_gf = root.get_node("GFSettings")
	_gf.file_path = TEST_CFG
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_CFG))
	_gf.load_settings()
	_memory.clear()
	_flow.reset()
	_check(ProjectSettings.get_setting("application/run/main_scene") == TITLE, "ana sahne başlık ekranı")

	var title := await _open_title()
	var s := title.settings
	var menu := title.menu
	await _test_look(title)
	await _test_menu(title)
	await _test_ambience(title)
	await _test_settings(title)

	# --- Kayıtla kayıt kartı ve Devam Et
	_memory.set_flag("gece", 2)
	_memory.set_flag("usta_radyo", "saka")
	root.get_node("GFSave").save_game(2, "NIGHT_2_TITLE", "araba_ici", "gece2", "PLACE_TAMIRHANE")
	_memory.clear()
	title = await _open_title()
	await _test_card(title)
	title = await _open_title()
	await _test_continue(title)
	root.get_node("GFSave").delete_save()

	# --- Yeni Oyun -> 1. GECE -> araba içi
	title = await _open_title()
	menu = title.menu
	_check(menu.selected() == 0 and title.items[0] == "MENU_NEW_GAME", "Yeni Oyun seçili")
	await _press_key(KEY_ENTER)
	_check(_flow.is_busy(), "Yeni Oyun: geçiş başladı")
	await _press_key(KEY_S)
	_check(menu.selected() == 0, "geçiş sürerken menü gezinmiyor")
	var ok := await _wait_until(func() -> bool: return _scene_path() == NIGHT and not _flow.is_busy(), 3.0)
	_check(ok, "gece başlığı ekranı açıldı")
	var night := current_scene as GFNightTitle
	_check(night.title_label.tr(night.title_label.text) == "1. GECE", "'1. GECE'")
	await _press_key(KEY_ENTER)
	_check(night.finished, "Enter yazıyı tamamladı")
	await _press_key(KEY_ENTER)
	ok = await _wait_until(func() -> bool: return _scene_path() == CAR and not _flow.is_busy(), 3.0)
	_check(ok, "araba_ici açıldı")
	_check(_flow.entry == "acilis", "giriş: acilis")
	var car := current_scene as GFCarInterior
	var box := get_first_node_in_group(GFDialogBox.GROUP) as GFDialogBox
	_check(car.dial_enabled, "kadran aktif")
	_check(box.is_open() and box.current_node_id() == "radyo_bas", "radyo_bas açık (%s)" % box.current_node_id())

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_CFG))
	root.get_node("GFSave").delete_save()
	print("SONUC: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


func _test_look(title: GFTitleScreen) -> void:
	var s := title.settings
	_check(title.title_label.tr(title.title_label.text) == "GECE FREKANSI", "oyun adı çevriliyor")
	_check(title.title_label.get_theme_font_size(&"font_size") == 32, "oyun adı 32 px")
	_check(title.title_label.get_theme_color(&"font_color") == Color8(255, 150, 200), "oyun adı pembe (255,150,200)")
	_check(title.title_label.position == Vector2(40, 60), "oyun adı (40, 60)")
	_check(title.title_label.get_theme_constant(&"shadow_offset_x") == 2 and title.title_label.get_theme_constant(&"shadow_offset_y") == 2,
		"gölge 2 px aşağı-sağa")
	_check(title.glow_label.position == title.title_label.position and title.glow_label.get_theme_constant(&"outline_size") > 0,
		"parıltı başlığın arkasında")
	_check(title.get_children().find(title.glow_label) < title.get_children().find(title.title_label), "parıltı başlıktan önce çiziliyor")
	_check(title.frequency_label.text == "~ 103.4 MHz ~" and title.frequency_label.get_theme_font_size(&"font_size") == 8,
		"frekans yazısı 8 px")
	_check(title.frequency_label.position.y == title.title_label.position.y + title.title_label.size.y + s.frequency_gap,
		"frekans yazısı başlığın altında")
	_check(title.version_label.text == "v0.1.0", "sürüm v0.1.0 (%s)" % title.version_label.text)
	_check(title.keys_label.tr(title.keys_label.text) == "Enter: Seç   Esc: Geri", "tuş ipucu")
	_check(title.keys_label.position.y + title.keys_label.size.y == 360 - s.footer_bottom and title.keys_label.position.x == s.footer_x,
		"tuş ipucu alt solda")
	_check(title.version_label.position.y < title.keys_label.position.y, "sürüm ipucunun üstünde")


func _test_menu(title: GFTitleScreen) -> void:
	var menu := title.menu
	var quit_shown := not OS.has_feature("web")
	var expected: Array[String] = ["MENU_NEW_GAME", "MENU_SETTINGS"]
	if quit_shown:
		expected.append("MENU_QUIT")
	_check(title.items == expected, "kayıt yok: Devam Et yok (%s)" % [title.items])
	_check(not title.has_save(), "has_save() false")
	_check(not menu.card.visible, "kart gizli")
	_check(menu.selected() == 0, "başta Yeni Oyun seçili")
	_check(menu.row(0)["marker"].self_modulate.a == 1.0 and menu.row(1)["marker"].self_modulate.a == 0.0,
		"işaret sadece seçili satırda")
	_check(menu.row(0)["text"].get_theme_color(&"font_color") == Color8(255, 150, 200)
		and menu.row(1)["text"].get_theme_color(&"font_color") == Color8(200, 185, 210), "seçili pembe, diğerleri soluk")
	_check(menu.row(0)["text"].get_theme_font_size(&"font_size") == 16, "menü 16 px")
	_check(menu.position == Vector2(40, 130), "menü (40, 130)")
	await _press_key(KEY_W)
	_check(menu.selected() == 0, "üst sınırda W bir şey yapmıyor")
	await _press_key(KEY_S)
	_check(menu.selected() == 1, "S ile aşağı")
	await _press_key(KEY_DOWN)
	var last := menu.count() - 1
	_check(menu.selected() == last, "↓ ile aşağı")
	await _press_key(KEY_DOWN)
	_check(menu.selected() == last, "alt sınırda ↓ bir şey yapmıyor")
	await _press_key(KEY_UP)
	_check(menu.selected() == last - 1, "↑ ile yukarı")
	await _mouse_move(menu.row(0)["row"].get_global_rect().get_center())
	_check(menu.selected() == 0, "fare Yeni Oyun'un üstünde: seçili")
	await _mouse_move(menu.row(1)["row"].get_global_rect().get_center())
	_check(menu.selected() == 1, "fare Ayarlar'ın üstünde: seçili")


func _test_ambience(title: GFTitleScreen) -> void:
	var amb := title.get_node("Ambience") as GFTitleAmbience
	var s := title.settings
	_check(s.stars.size() > 0, "yıldızlar ayardan (%d)" % s.stars.size())
	var a0 := amb.star_alpha(0)
	var states := {}
	var alphas := {}
	var end := Time.get_ticks_msec() + 2500
	while Time.get_ticks_msec() < end:
		states[amb.beacon_on()] = true
		alphas[snappedf(amb.star_alpha(0), 0.05)] = true
		await process_frame
	_check(states.size() == 2, "kule ışığı yanıp sönüyor")
	_check(alphas.size() > 3 and a0 >= s.star_min_alpha, "yıldız göz kırpıyor")


func _test_settings(title: GFTitleScreen) -> void:
	var menu := title.menu
	menu.select(1)
	await _press_key(KEY_ENTER)
	var screen := title.settings_screen as GFSettingsScreen
	_check(screen != null, "Ayarlar açıldı")
	await _press_key(KEY_S)
	_check(menu.selected() == 1, "ayarlar açıkken başlık menüsü gezinmiyor")
	await _press_key(KEY_ESCAPE)
	await _frames(2)
	_check(title.settings_screen == null and not is_instance_valid(screen), "Esc ile ayarlar kapandı")
	_check(menu.selected() == 1 and current_scene == title, "başlığa dönüldü, seçim korundu")
	await _press_key(KEY_W)
	_check(menu.selected() == 0, "menü yine gezinebiliyor")
	# Fareyle: Ayarlar'ın üstüne gel, tıkla
	await _mouse_click(menu.row(1)["row"].get_global_rect().get_center())
	_check(menu.selected() == 1 and title.settings_screen != null, "fareyle tıklama: Ayarlar açıldı")
	await _press_key(KEY_ESCAPE)
	await _frames(2)
	_check(title.settings_screen == null, "Esc ile kapandı")
	await _press_key(KEY_W)
	_check(menu.selected() == 0, "fareden sonra klavye kaldığı yerden sürüyor")


## Devam Et: hafıza kayıttakiyle değişir, "2. GECE" ekranı, sonra kayıttaki yer (araba içi, gece2).
func _test_continue(title: GFTitleScreen) -> void:
	_memory.set_flag("baska", true)
	_check(title.menu.selected() == 0 and title.items[0] == "MENU_CONTINUE", "Devam Et seçili")
	await _press_key(KEY_ENTER)
	var ok := await _wait_until(func() -> bool: return _scene_path() == NIGHT and not _flow.is_busy(), 3.0)
	_check(ok, "Devam Et: gece başlığı ekranı")
	var night := current_scene as GFNightTitle
	_check(night.title_label.tr(night.title_label.text) == "2. GECE" and night.target == "araba_ici", "kayıttaki gece: 2. GECE, sonra araba içi")
	_check(_memory.get_flag("usta_radyo") == "saka" and _memory.get_flag("gece") == 2 and _memory.get_flag("baska") == null,
		"hafıza kayıttakiyle değişti")
	await _press_key(KEY_ENTER)
	await _press_key(KEY_ENTER)
	ok = await _wait_until(func() -> bool: return _scene_path() == CAR and not _flow.is_busy(), 3.0)
	_check(ok and _flow.entry == "gece2", "kayıttaki yere geçildi (araba içi, gece2)")
	_memory.clear()


func _test_card(title: GFTitleScreen) -> void:
	var menu := title.menu
	var s := title.settings
	_check(title.items[0] == "MENU_CONTINUE" and title.has_save(), "kayıt var: Devam Et ilk sırada")
	_check(menu.selected() == 0 and menu.card.visible and menu.openness == 1.0, "Devam Et seçili, kart açık")
	var texts: Array[String] = []
	for l in menu.card_labels:
		texts.append(l.tr(l.text))
	var when := String(root.get_node("GFSave").read()["zaman"])
	_check(texts.size() == 3 and texts[0] == "2. GECE" and texts[1] == "Tamirhane" and texts[2] == when,
		"kart satırları: gece, yer, kayıt saati (%s)" % [texts])
	var reg := RegEx.create_from_string("^\\d\\d\\.\\d\\d\\.\\d{4} \\d\\d:\\d\\d$")
	_check(reg.search(when) != null, "kayıt saati gün.ay.yıl saat:dakika (%s)" % when)
	_check(menu.card_labels[0].get_theme_color(&"font_color") == s.card_night_color
		and menu.card_labels[2].get_theme_color(&"font_color") == s.card_time_color, "kart renkleri")
	var r0: Control = menu.row(0)["row"]
	var r1: Control = menu.row(1)["row"]
	var gap_above := menu.card.position.y - (r0.position.y + r0.size.y)
	var gap_below := r1.position.y - (menu.card.position.y + menu.card.size.y)
	_check(gap_above == gap_below and gap_above == s.card_gap, "kartın üstü ve altı eşit (%.0f / %.0f)" % [gap_above, gap_below])
	var widest := 0.0
	for l in menu.card_labels:
		widest = maxf(widest, l.size.x)
	_check(menu.card.size.x == widest + 2 * s.card_padding, "kart genişliği en uzun yazı + 12 (%.0f)" % menu.card.size.x)
	_check(menu.card_line.size == Vector2(1, menu.card.size.y), "solda 1 px çizgi")
	var closed_y := r0.position.y + r0.size.y + s.row_gap
	await _press_key(KEY_S)
	_check(menu.selected() == 1 and menu.openness > 0.0, "Yeni Oyun'a geçildi, kart kapanıyor (yumuşak)")
	var ok := await _wait_until(func() -> bool: return menu.openness == 0.0, 1.0)
	_check(ok and not menu.card.visible, "kart kapandı")
	_check(r1.position.y == closed_y, "satırlar yukarı toplandı (%.0f)" % r1.position.y)
	await _press_key(KEY_W)
	ok = await _wait_until(func() -> bool: return menu.openness == 1.0, 1.0)
	_check(ok and menu.card.visible and r1.position.y == menu.card.position.y + menu.card.size.y + s.card_gap,
		"Devam Et'e dönünce kart yeniden açıldı")
	# Fareyle: Yeni Oyun'un üstüne gelince kart kapanır, Devam Et'in üstüne gelince açılır
	await _mouse_move(r1.get_global_rect().get_center())
	_check(menu.selected() == 1, "fare Yeni Oyun'da: seçili")
	ok = await _wait_until(func() -> bool: return menu.openness == 0.0, 1.0)
	_check(ok and not menu.card.visible, "fareyle kart kapandı")
	await _mouse_move(r0.get_global_rect().get_center())
	ok = await _wait_until(func() -> bool: return menu.openness == 1.0, 1.0)
	_check(ok and menu.selected() == 0 and menu.card.visible, "fare Devam Et'te: kart açıldı")
