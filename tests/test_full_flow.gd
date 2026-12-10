extends SceneTree
## Headless test: oyunun baştan sona akışı, gerçek tuş olaylarıyla.
## Başlık -> Yeni Oyun -> "1. GECE" -> araba içi (kadran 103.4, boş frekans) -> cadde_varis (araba gelir, varış,
## tamirhaneye yürüyüp girme) -> tamirhane içi -> dis_tamirhane -> ic_tamirhane -> araba içi -> "2. GECE" -> başlık.
## Tamirhane ve sonrası test_night1'deki adımlarla.
## Çalıştırma: --headless --path . --script res://tests/test_full_flow.gd

const TITLE := "res://scenes/title/baslik.tscn"
const NIGHT := "res://scenes/title/gece_baslik.tscn"
const CAR_SCENE := "res://scenes/car/araba_ici.tscn"
const VARIS := "res://scenes/street/cadde_varis.tscn"
const TAMIRHANE := "res://scenes/interiors/tamirhane.tscn"
const TEST_CFG := "user://test_ayarlar_akis.cfg"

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


func _press(action: StringName) -> void:
	var down := InputEventAction.new()
	down.action = action
	down.pressed = true
	Input.parse_input_event(down)
	await _frames(2)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(2)


## cond doğru olana kadar bekler (en çok timeout saniye). Doğru olduysa true.
func _wait_until(cond: Callable, timeout: float) -> bool:
	var end := Time.get_ticks_msec() + int(timeout * 1000.0)
	while not cond.call():
		if Time.get_ticks_msec() > end:
			return false
		await process_frame
	return true


func _box() -> GFDialogBox:
	return get_first_node_in_group(GFDialogBox.GROUP) as GFDialogBox


func _node() -> String:
	var b := _box()
	return b.current_node_id() if b != null else ""


## Metin düğümlerinde dialog_next ile ilerler; expected sırasıyla gelmesi gereken düğümler (ilki şu anki).
func _read_through(expected: Array[String]) -> void:
	for i in expected.size():
		_check(_node() == expected[i], "düğüm %s (%s)" % [expected[i], _node()])
		if i < expected.size() - 1:
			await _press(&"dialog_next")


## Seçim düğümünde index'e inip dialog_next ile seçer.
func _choose(index: int) -> void:
	for i in index:
		await _press(&"dialog_down")
	await _press(&"dialog_next")


func _scene_path() -> String:
	return current_scene.scene_file_path if current_scene != null else ""


func _far_screen_x() -> float:
	var far: Sprite2D = current_scene.get_node("Street/Far/FarCity") if current_scene.has_node("Street") \
		else current_scene.get_node("FarCity")
	# Pixel snap açık: ekranda tam piksele yuvarlanmış konum görünür.
	return roundf(far.get_global_transform_with_canvas().origin.x)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		print("FAIL zaman aşımı")
		quit(1))
	_flow = root.get_node("GFFlow")
	_memory = root.get_node("GFMemory")
	_gf = root.get_node("GFSettings")
	_gf.file_path = TEST_CFG
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_CFG))
	_gf.load_settings()
	TranslationServer.set_locale("tr")
	_memory.clear()
	_flow.reset()
	change_scene_to_file(TITLE)
	await scene_changed
	await _frames(3)

	# --- Başlık -> 1. GECE -> araba içi
	var title := current_scene as GFTitleScreen
	_check(title.items[title.menu.selected()] == "MENU_NEW_GAME", "Yeni Oyun seçili")
	await _press(&"dialog_next")
	var ok := await _wait_until(func() -> bool: return _scene_path() == NIGHT and not _flow.is_busy(), 3.0)
	_check(ok, "gece başlığı ekranı")
	var night := current_scene as GFNightTitle
	_check(night.title_label.tr(night.title_label.text) == "1. GECE", "1. GECE")
	await _press(&"dialog_next")
	await _press(&"dialog_next")
	ok = await _wait_until(func() -> bool: return _scene_path() == CAR_SCENE and not _flow.is_busy(), 3.0)
	_check(ok, "araba_ici açıldı")

	# --- Araba içi: radyo, boş frekans
	var car := current_scene as GFCarInterior
	await _read_through(["radyo_bas"])
	await _press(&"dialog_next")
	_check(not _box().is_open() and car.can_tune(), "kadran çevrilebilir")
	car.dial.set_frequency(103.3)
	await _press(&"move_right")
	_check(car.frequency_label.text == "103.4", "kadran 103.4")
	ok = await _wait_until(func() -> bool: return _box().is_open(), 4.0)
	_check(ok, "boş frekans bulundu")
	await _read_through(["bos_frekans_1", "bos_frekans_2", "oksuruk_1"])
	await _press(&"dialog_next")
	ok = await _wait_until(func() -> bool: return _scene_path() == VARIS and not _flow.is_busy(), 3.0)
	_check(ok, "cadde_varis açıldı")

	# --- Cadde: araba gelir, varış, tamirhaneye yürü ve gir
	var street := current_scene as GFStreetScene
	ok = await _wait_until(func() -> bool: return not street.arriving, 6.0)
	_check(ok and street.street.car.position == Vector2(322, 314), "araba tamirhanenin önünde durdu")
	await _frames(2)
	await _read_through(["varis_1", "varis_2"])
	await _press(&"dialog_next")
	_check(not _box().is_open() and street.walk_hint.visible, "varış bitti, yürüme ipucu görünüyor")
	Input.action_press(&"move_right")
	ok = await _wait_until(func() -> bool: return street.player.position.x >= 440.0, 3.0)
	Input.action_release(&"move_right")
	await _frames(2)
	_check(ok and street._current.get("id", "") == "tamirhane", "yürüyerek tamirhanenin önüne gelindi")
	_check(street.hint.visible and street.hint.tr(street.hint.text) == "[E] Gir", "[E] Gir")
	await _press(&"interact")
	await _read_through(["tabela_tamirhane"])
	await _press(&"dialog_next")
	ok = await _wait_until(func() -> bool: return _scene_path() == TAMIRHANE and not _flow.is_busy(), 3.0)
	_check(ok, "tamirhaneye girildi")
	var room := current_scene as GFRoom
	_check(room.player.position == Vector2(1640, 352), "oyuncu giriş kapısının yanında")

	# --- Bölüm 1: tamirhane içi, Usta ile giriş
	room = current_scene as GFRoom
	room.player.position.x = 670
	await _frames(2)
	await _press(&"interact")
	await _read_through(["giris_1", "giris_2", "giris_secim"])
	await _choose(0)
	await _read_through(["giris_a", "giris_3", "giris_4", "giris_5"])
	await _press(&"dialog_next")
	_check(_flow.is_busy(), "giris_5 geçilince kararma başladı")
	_check(_memory.get_flag("usta_giris_bitti") == true, "usta_giris_bitti yazıldı")
	ok = await _wait_until(func() -> bool: return not _flow.is_busy(), 3.0)
	_check(ok and _scene_path() == "res://scenes/street/dis_tamirhane.tscn", "dis_tamirhane'ye geçildi (%s)" % _scene_path())

	# --- Bölüm 2-5: dış sahne
	var outside := current_scene as GFOutsideScene
	_check(outside.camera.is_current() and outside.camera.position == Vector2(42, 0), "kamera araba ortada sabit (%s)" % outside.camera.position)
	_check(not outside.street_debug_camera.enabled, "caddenin test kamerası kapalı")
	var far_outside := _far_screen_x()
	_check(_flow.fade.modulate.a == 0.0, "ekran açıldı")
	_check(_box().is_open(), "diyalog dış sahnede sürüyor")
	await _read_through(["araba_1", "araba_secim"])
	await _choose(0)
	await _read_through(["araba_a", "araba_2", "araba_3", "araba_secim2"])
	await _choose(0)
	_check(_memory.get_flag("usta_araba_soruldu") == true, "usta_araba_soruldu = true")
	await _read_through(["araba_d", "sinyal_1", "sinyal_2", "sinyal_3", "sinyal_secim"])
	await _choose(1)
	_check(_memory.get_flag("usta_radyo") == "soru", "usta_radyo = soru")
	await _read_through(["sinyal_b", "karar_1", "karar_2", "karar_secim"])
	await _choose(2)
	_check(_memory.get_flag("ilk_gece_cevap") == "kisa", "ilk_gece_cevap = kisa")
	await _read_through(["karar_c", "karar_3", "karar_4", "karar_5"])
	_check(_memory.get_flag("usta_karar_bitti") == true, "usta_karar_bitti yazıldı")
	await _press(&"dialog_next")
	ok = await _wait_until(func() -> bool: return not _flow.is_busy(), 3.0)
	_check(ok and _scene_path() == TAMIRHANE, "ic_tamirhane'ye geçildi")

	# --- İç: bayraklar korunur, oyuncu giriş kapısının yanında, diyalog yok
	room = current_scene as GFRoom
	_check(not _box().is_open(), "içeride diyalog kapalı (start null)")
	_check(room.player.position == Vector2(1640, 352), "oyuncu giriş kapısının yanında (%s)" % room.player.position)
	_check(_memory.get_flag("usta_giris_bitti") == true and _memory.get_flag("ilk_gece_cevap") == "kisa", "bayraklar korundu")
	room.player.position.x = 670
	await _frames(2)
	await _press(&"interact")
	_check(_node() == "usta_sonra", "Usta artık usta_sonra")
	await _press(&"dialog_next")
	_check(not _box().is_open(), "usta_sonra kapandı")
	# Giriş kapısına yürü
	room.player.position.x = 1650
	Input.action_press(&"move_right")
	ok = await _wait_until(func() -> bool: return room._current.get("id") == "giris_kapisi", 2.0)
	Input.action_release(&"move_right")
	_check(ok, "yürüyerek giriş kapısına gelindi (x=%.0f)" % room.player.position.x)
	await _press(&"interact")
	_check(_node() == "kapanis_1", "giriş kapısı -> kapanis_1")
	await _press(&"dialog_next")
	ok = await _wait_until(func() -> bool: return not _flow.is_busy(), 3.0)
	_check(ok and _scene_path() == "res://scenes/car/araba_ici.tscn", "araba_ici'ne geçildi (%s)" % _scene_path())

	# --- Araba içi: radyo
	_check(_node() == "kapanis_2", "diyalog next'ten sürüyor: kapanis_2")
	var box := _box()
	_check(not box.portrait_left.visible and not box.portrait_right.visible, "radyo portresiz")
	_check(box.text_label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER, "radyo metni ortalı")
	car = current_scene as GFCarInterior
	_check(not car.dial_enabled and not car.can_tune(), "kapanışta kadran pasif")
	_check(not car.tune_hint.visible and car.radio_screen.state == GFRadioScreen.STATE_HUM, "kapanışta ipucu gizli, ekran sabit (boş frekans)")
	_check(car.frequency_label.visible and car.frequency_label.text == "103.4", "camda son frekans (%s)" % car.frequency_label.text)
	var freq_before := car.frequency_label.text
	Input.action_press(&"move_right")
	await _frames(30)
	Input.action_release(&"move_right")
	_check(car.frequency_label.text == freq_before, "kapanışta D basılı tutulunca frekans değişmiyor")
	_check(_far_screen_x() == far_outside, "camdan görünen uzak katman dış sahneyle aynı dilim (x=%.0f / %.0f)" % [_far_screen_x(), far_outside])

	# --- end_night: gece başlığı ekranı (2. GECE), Enter ile ana menü
	var ended := [false]
	_flow.night_ended.connect(func(_k: String) -> void: ended[0] = true)
	await _press(&"dialog_next")
	_check(not box.is_open(), "son satırdan sonra diyalog kapandı")
	ok = await _wait_until(func() -> bool: return ended[0], 3.0)
	_check(ok, "gece bitti")
	_check(_scene_path() == "res://scenes/title/gece_baslik.tscn", "gece başlığı ekranı açıldı (%s)" % _scene_path())
	night = current_scene as GFNightTitle
	_check(night != null and night.title_label.tr(night.title_label.text) == "2. GECE", "başlık 2. GECE")
	_check(night != null and night.target == "baslik", "sonra ana menüye dönülecek")
	_check(_flow.fade.modulate.a == 0.0, "ekran açık")
	await _press(&"interact")
	_check(not night.finished and _scene_path() == "res://scenes/title/gece_baslik.tscn", "E bir şey yapmıyor")
	await _press(&"dialog_next")
	_check(night.finished, "Enter yazıyı tamamladı")
	await _press(&"dialog_next")
	ok = await _wait_until(func() -> bool: return _scene_path() == "res://scenes/title/baslik.tscn" and not _flow.is_busy(), 3.0)
	_check(ok, "Enter ile ana menüye dönüldü (%s)" % _scene_path())

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_CFG))
	print("SONUC: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)
