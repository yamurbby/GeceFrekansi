extends SceneTree
## Headless test: araba içindeki radyo kadranı.
## Bölüm 1: GFRadioDial mantığı (sınırlar, dokunma, basılı tutma, boş frekans sayacı).
## Bölüm 2: araba_ici açılışta (entry "acilis"): diyalog açıkken kadran dönmez, A/D ile çevrilir, boş frekansta
## bos_frekans_bulundu başlar, diyalog sonunda cadde_varis'a geçilir.
## Bölüm 3: başka girişle (kapanış) kadran pasif.
## Çalıştırma: --headless --path . --script res://tests/test_radio.gd

const CAR := "res://scenes/car/araba_ici.tscn"
const VARIS := "res://scenes/street/cadde_varis.tscn"
const DATA := "res://data/dialogues/gece1_acilis.json"
const FRAME := 1.0 / 60.0
## Testin kayıt dosyası (oyuncunun gerçek kaydına dokunulmaz).
const TEST_SAVE := "user://test_kayit_radyo.cfg"

var _fails := 0
var _flow: Node
var _memory: Node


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


func _box() -> GFDialogBox:
	return get_first_node_in_group(GFDialogBox.GROUP) as GFDialogBox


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
	TranslationServer.set_locale("tr")
	_test_dial()
	await _test_opening()
	await _test_closing()
	root.get_node("GFSave").delete_save()
	print("SONUC: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


func _new_dial() -> GFRadioDial:
	var d := GFDialogue.new()
	d.load_file(DATA)
	var dial := GFRadioDial.new()
	dial.setup(d.radio_data(), 98.6, 0.3, 10.0)
	return dial


func _test_dial() -> void:
	var dial := _new_dial()
	_check(dial.frequency_text() == "98.6", "başlangıç 98.6")
	_check(dial.tap(1) and dial.frequency_text() == "98.7", "dokunma = 1 adım (98.7)")
	_check(dial.tap(-1) and dial.frequency_text() == "98.6", "geri 1 adım (98.6)")
	dial.set_frequency(88.0)
	_check(not dial.tap(-1) and dial.frequency_text() == "88.0", "88.0'da aşağı durur")
	dial.set_frequency(108.0)
	_check(not dial.tap(1) and dial.frequency_text() == "108.0", "108.0'da yukarı durur")
	dial.set_frequency(50.0)
	_check(dial.frequency_text() == "88.0", "aralık dışı değer sınıra çekilir")

	# Basılı tutma: 0.3 sn'den önce dönmez, sonra saniyede ~10 adım.
	dial.set_frequency(90.0)
	var t := 0.0
	while t < 0.25:
		dial.update(FRAME, 1)
		t += FRAME
	_check(dial.frequency_text() == "90.0", "0.3 sn dolmadan basılı tutma dönmüyor")
	while t < 1.3:
		dial.update(FRAME, 1)
		t += FRAME
	var steps := roundi((dial.frequency() - 90.0) / 0.1)
	_check(steps >= 9 and steps <= 11, "0.3 sn sonra 1 sn'de ~10 adım (%d)" % steps)
	dial.update(FRAME, 0)
	var held_stop := dial.frequency_text()
	dial.update(0.5, 0)
	_check(dial.frequency_text() == held_stop, "bırakınca durur")
	dial.set_frequency(107.9)
	for i in 120:
		dial.update(FRAME, 1)
	_check(dial.frequency_text() == "108.0", "basılı tutarken de 108.0'da durur")

	# Boş frekans: 103.4 ± 0.2, 2 sn.
	dial = _new_dial()
	dial.set_frequency(103.2)
	_check(dial.is_on_empty(), "103.2 bandın içinde")
	dial.set_frequency(103.6)
	_check(dial.is_on_empty(), "103.6 bandın içinde")
	dial.set_frequency(103.7)
	_check(not dial.is_on_empty(), "103.7 bandın dışında")
	dial.set_frequency(103.1)
	_check(not dial.is_on_empty(), "103.1 bandın dışında")
	_check(not dial.update(5.0, 0), "bant dışında bulunmuyor")
	dial.set_frequency(103.4)
	_check(not dial.update(1.5, 0), "1.5 sn: henüz değil")
	dial.tap(1)
	dial.tap(1)
	dial.tap(1)
	_check(dial.frequency_text() == "103.7", "banttan çıkıldı (103.7)")
	_check(not dial.update(0.1, 0), "bant dışında sayaç sıfırlandı")
	dial.tap(-1)
	_check(not dial.update(1.5, 0), "geri dönünce 1.5 sn: henüz değil (sayaç baştan)")
	_check(dial.update(0.6, 0), "2 sn dolunca bulundu")
	_check(dial.is_found() and not dial.update(5.0, 0), "bir kez tetiklenir")


func _test_opening() -> void:
	_memory.clear()
	_flow.reset()
	_flow.entry = "acilis"
	change_scene_to_file(CAR)
	await scene_changed
	await _frames(3)
	var car := current_scene as GFCarInterior
	var box := _box()
	_check(car.dial_enabled, "açılışta kadran aktif")
	_check(box.is_open() and box.current_node_id() == "radyo_bas", "araba_ici_basla -> radyo_bas")
	_check(not car.has_node("Status"), "durum yazısı yok")
	await _check_static(car)
	_check(not car.tune_hint.visible, "diyalog açıkken ipucu gizli")
	await _press_key(KEY_D)
	_check(car.frequency_label.text == "98.6", "diyalog açıkken D kadranı çevirmiyor")
	await _press_key(KEY_ENTER)
	_check(not box.is_open(), "radyo_bas kapandı")
	await _frames(2)
	_check(car.tune_hint.visible and car.tune_hint.tr(car.tune_hint.text) == "[A/D] Kadranı çevir", "ipucu görünüyor")
	_check(car.tune_hint.position.y + car.tune_hint.size.y == 352.0, "ipucu alttan 8 px yukarıda")
	await _press_key(KEY_D)
	_check(car.frequency_label.text == "98.7", "D: 98.7")
	await _press_key(KEY_RIGHT)
	_check(car.frequency_label.text == "98.8", "→: 98.8")
	await _press_key(KEY_A)
	await _press_key(KEY_LEFT)
	_check(car.frequency_label.text == "98.6", "A ve ←: 98.6")
	var center := car.radio_screen.label_base + car.frequency_label.size * 0.5
	_check(absf(center.x - 296.0) <= 0.5 and absf(center.y - 231.0) <= 0.5, "frekans yazısı radyonun camında (%s)" % center)

	# Bandın kenarına gel, D ile içeri gir
	car.dial.set_frequency(103.1)
	await _press_key(KEY_D)
	_check(car.frequency_label.text == "103.2", "103.2")
	await _check_hum(car)
	var ok := await _wait_until(func() -> bool: return box.is_open(), 4.0)
	_check(ok and box.current_node_id() == "bos_frekans_1", "2 sn sonra bos_frekans_bulundu -> bos_frekans_1")
	_check(absf(float(_memory.get_flag("radyo_frekans", 0.0)) - 103.2) < 0.01, "radyo_frekans hafızada (%s)" % _memory.get_flag("radyo_frekans"))
	_check(not car.can_tune() and not car.tune_hint.visible, "kadran kilitlendi, ipucu gizli")
	await _press_key(KEY_D)
	_check(car.frequency_label.text == "103.2", "kilitliyken D bir şey yapmıyor")
	for id in ["bos_frekans_1", "bos_frekans_2", "oksuruk_1"]:
		_check(box.current_node_id() == id, "düğüm %s (%s)" % [id, box.current_node_id()])
		await _press_key(KEY_ENTER)
	_check(_flow.is_busy(), "oksuruk_1 sonrası kararma")
	await _press_key(KEY_A)
	ok = await _wait_until(func() -> bool: return _scene_path() == VARIS and not _flow.is_busy(), 3.0)
	_check(ok, "cadde_varis'a geçildi (%s)" % _scene_path())
	_check(not _box().is_open(), "cadde_varis'ta diyalog kapalı (start null)")


func _test_closing() -> void:
	_memory.clear()
	_memory.set_flag("radyo_frekans", 103.5)
	_flow.reset()
	change_scene_to_file(CAR)
	await scene_changed
	await _frames(3)
	var car := current_scene as GFCarInterior
	_check(not car.dial_enabled and not car.can_tune(), "kapanışta kadran pasif")
	_check(car.frequency_label.text == "103.5", "camda hafızadaki frekans (%s)" % car.frequency_label.text)
	_check(not car.tune_hint.visible, "ipucu gizli")
	await _check_hum(car)
	await _press_key(KEY_D)
	_check(car.frequency_label.text == "103.5", "D bir şey yapmıyor")


## Cızırtı: yazı en çok 1 px titriyor, parazit pikselleri camda yanıp sönüyor, ışık dalgalanıyor.
func _check_static(car: GFCarInterior) -> void:
	var screen := car.radio_screen
	var st := screen.settings
	_check(screen.state == GFRadioScreen.STATE_STATIC, "ekran: cızırtı")
	var offsets := {}
	var noise_sets := {}
	var glows := {}
	var inside := true
	var max_jitter := 0
	var end := Time.get_ticks_msec() + 1000
	while Time.get_ticks_msec() < end:
		offsets[screen.label_offset] = true
		max_jitter = maxi(max_jitter, maxi(absi(screen.label_offset.x), absi(screen.label_offset.y)))
		_check_label_follows(car)
		noise_sets[str(screen.noise_points)] = true
		for p in screen.noise_points:
			inside = inside and Rect2i(st.screen_rect).has_point(p)
		glows[snappedf(screen.glow_alpha(), 0.005)] = true
		await process_frame
	_check(offsets.size() > 1 and max_jitter <= st.jitter_pixels, "yazı titriyor (en çok %d px)" % max_jitter)
	_check(noise_sets.size() > 1 and screen.noise_points.size() == st.noise_count and inside,
		"%d parazit pikseli camın içinde yanıp sönüyor" % screen.noise_points.size())
	_check(glows.size() > 2, "ekran ışığı dalgalanıyor")


## Boş frekans: titreme ve parazit yok, ışık sabit ve cızırtıdakinden parlak.
func _check_hum(car: GFCarInterior) -> void:
	var screen := car.radio_screen
	var st := screen.settings
	_check(screen.state == GFRadioScreen.STATE_HUM, "ekran: boş frekans")
	var still := true
	for i in 20:
		still = still and screen.label_offset == Vector2i.ZERO and screen.noise_points.is_empty() 			and screen.glow_alpha() == st.glow_hum_alpha
		await process_frame
	_check(still and car.frequency_label.position == screen.label_base, "titreme ve parazit durdu, ışık sabit")
	_check(st.glow_hum_alpha > st.glow_static_alpha + st.glow_wave_amplitude, "boş frekansta ışık daha parlak")


var _follow_ok := true


func _check_label_follows(car: GFCarInterior) -> void:
	var screen := car.radio_screen
	if car.frequency_label.position != screen.label_base + Vector2(screen.label_offset) and _follow_ok:
		_follow_ok = false
		_check(false, "yazı konumu = taban + titreme")
