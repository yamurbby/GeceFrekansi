extends SceneTree
## Headless test: gece başlığı ekranı.
## Yıldızlar üst üçte ikide; başlık yavaşça belirir; satırlar harf harf yazılır; Enter anında tamamlar; ipucu sonra
## çıkar ve yanıp söner; Enter ile hedefe geçilir; "Anında" metin hızında yazı hemen biter; end_night -> "2. GECE"
## -> Enter -> ana menü.
## Çalıştırma: --headless --path . --script res://tests/test_night_title.gd

const NIGHT := "res://scenes/title/gece_baslik.tscn"
const TITLE := "res://scenes/title/baslik.tscn"
const VARIS := "res://scenes/street/cadde_varis.tscn"
const TEST_CFG := "user://test_ayarlar_night.cfg"
const D := preload("res://scripts/core/gf_settings_defaults.gd")
## Testin kayıt dosyası (oyuncunun gerçek kaydına dokunulmaz).
const TEST_SAVE := "user://test_kayit_gece_baslik.cfg"

var _fails := 0
var _flow: Node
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


func _wait_until(cond: Callable, timeout: float) -> bool:
	var end := Time.get_ticks_msec() + int(timeout * 1000.0)
	while not cond.call():
		if Time.get_ticks_msec() > end:
			return false
		await process_frame
	return true


func _scene_path() -> String:
	return current_scene.scene_file_path if current_scene != null else ""


func _open(title_key: String, target: String) -> GFNightTitle:
	_flow.reset()
	_flow.pending_night = {"title_key": title_key, "target": target, "entry": ""}
	change_scene_to_file(NIGHT)
	await scene_changed
	await _frames(2)
	return current_scene as GFNightTitle


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(40.0).timeout.connect(func() -> void:
		print("FAIL zaman aşımı")
		quit(1))
	_flow = root.get_node("GFFlow")
	root.get_node("GFSave").settings.path = TEST_SAVE
	root.get_node("GFSave").delete_save()
	_gf = root.get_node("GFSettings")
	_gf.file_path = TEST_CFG
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_CFG))
	_gf.load_settings()
	TranslationServer.set_locale("tr")

	_check(GFNightTitle.line_keys("NIGHT_2_TITLE") == ["NIGHT_2_LINE_1", "NIGHT_2_LINE_2"], "satır anahtarları türetiliyor")

	# --- Normal hız
	var night := await _open("NIGHT_1_TITLE", "cadde_varis")
	var s := night.settings
	_check(_gf.text_speed() == 40.0, "metin hızı Normal = 40 harf/sn")
	var all_top := true
	for p in night._stars:
		all_top = all_top and p.y < s.star_max_y
	_check(night._stars.size() == s.star_count and all_top, "%d yıldız, hepsi y < %d" % [night._stars.size(), s.star_max_y])
	_check(night.title_label.tr(night.title_label.text) == "1. GECE", "başlık 1. GECE")
	_check(night.title_label.get_theme_font_size(&"font_size") == 32, "başlık 32 px")
	_check(night.title_label.modulate.a < 0.5, "başlık başta saydam (belirecek)")
	var l1 := night.line_labels[0]
	var l2 := night.line_labels[1]
	_check(l1.tr(l1.text) == "Saat gece yarısını geçti." and l2.tr(l2.text) == "Radyo istasyonlar arasında dolaşıyor.",
		"anlatım satırları")
	_check(l1.visible_characters == 0 and not night.hint_label.visible, "başta yazı yok, ipucu yok")
	var ok := await _wait_until(func() -> bool: return night.title_label.modulate.a == 1.0, 2.0)
	_check(ok, "başlık belirdi")
	ok = await _wait_until(func() -> bool: return l1.visible_characters > 3, 2.0)
	_check(ok and l1.visible_characters < l1.get_total_character_count() and l2.visible_characters == 0,
		"satır harf harf yazılıyor (%d/%d)" % [l1.visible_characters, l1.get_total_character_count()])
	_check(not night.finished and not night.hint_label.visible, "yazı sürerken ipucu yok")
	await _press_key(KEY_SPACE)
	_check(night.finished and l1.visible_characters == -1 and l2.visible_characters == -1, "Space yazıyı tamamladı")
	_check(night.hint_label.visible and night.hint_label.tr(night.hint_label.text) == "Enter: Devam", "ipucu: Enter: Devam")
	_check(_scene_path() == NIGHT, "tamamlama geçiş yapmadı")
	var alphas := {}
	var end := Time.get_ticks_msec() + 1500
	while Time.get_ticks_msec() < end:
		alphas[snappedf(night.hint_label.modulate.a, 0.1)] = true
		await process_frame
	_check(alphas.size() > 3, "ipucu yanıp sönüyor")
	await _press_key(KEY_ENTER)
	_check(_flow.is_busy(), "Enter: kararma başladı")
	ok = await _wait_until(func() -> bool: return _scene_path() == VARIS and not _flow.is_busy(), 3.0)
	_check(ok, "hedefe (cadde_varis) geçildi")

	# --- Kendiliğinden tamamlanma (Normal hız) ve otomatik geçiş yok
	night = await _open("NIGHT_1_TITLE", "cadde_varis")
	ok = await _wait_until(func() -> bool: return night.finished, 5.0)
	_check(ok, "yazı kendiliğinden bitti")
	await _frames(30)
	_check(_scene_path() == NIGHT, "otomatik geçiş yok")

	# --- Anında
	_gf.set_value(D.SEC_GAME, D.TEXT_SPEED, 3)
	_check(_gf.text_speed() == 0.0, "metin hızı Anında")
	night = await _open("NIGHT_1_TITLE", "cadde_varis")
	ok = await _wait_until(func() -> bool: return night.title_label.modulate.a == 1.0, 2.0)
	await _frames(2)
	_check(ok and night.finished and night.line_labels[1].visible_characters == -1, "Anında: başlık belirir belirmez yazı tamam")
	_gf.set_value(D.SEC_GAME, D.TEXT_SPEED, 1)

	# --- end_night -> 2. GECE -> 2. gece (araba içi); bilinmeyen gece -> ana menü
	_flow.reset()
	_flow.end_night("NIGHT_2_TITLE")
	ok = await _wait_until(func() -> bool: return _scene_path() == NIGHT and not _flow.is_busy(), 3.0)
	_check(ok, "end_night gece başlığı ekranını açtı")
	night = current_scene as GFNightTitle
	_check(night.title_label.tr(night.title_label.text) == "2. GECE", "başlık 2. GECE")
	_check(night.line_labels[0].tr(night.line_labels[0].text) == "Parça bu gece gelecek.", "2. gecenin satırı")
	await _press_key(KEY_KP_ENTER)
	await _press_key(KEY_KP_ENTER)
	ok = await _wait_until(func() -> bool: return _scene_path() == "res://scenes/car/araba_ici.tscn" and not _flow.is_busy(), 3.0)
	_check(ok, "Enter ile 2. gece araba içinde başladı")
	_flow.reset()
	_memory_node().set_flag("elde_tasinan", "plak")
	_flow.end_night("NIGHT_9_TITLE")
	_check(_memory_node().get_flag("elde_tasinan") == "yok", "gece biterken elde bir şey kalmıyor (3. gece başı)")
	ok = await _wait_until(func() -> bool: return _scene_path() == NIGHT and not _flow.is_busy(), 3.0)
	_check(ok and (current_scene as GFNightTitle).target == "baslik", "night_starts'ta olmayan gece: sonra ana menü")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_CFG))
	root.get_node("GFSave").delete_save()
	print("SONUC: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


func _memory_node() -> Node:
	return root.get_node("GFMemory")
