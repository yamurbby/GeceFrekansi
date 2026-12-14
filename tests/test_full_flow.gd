extends SceneTree
## Headless test: oyunun baştan sona akışı, gerçek tuş olaylarıyla.
## Başlık -> Yeni Oyun -> "1. GECE" -> araba içi (kadran 103.4, boş frekans) -> cadde_varis (araba gelir, varış,
## tamirhaneye yürüyüp girme) -> tamirhane içi -> dis_tamirhane -> ic_tamirhane -> araba içi -> "2. GECE" -> başlık.
## Tamirhane ve sonrası test_night1'deki adımlarla: önce Usta (incelemelerin iki sürümü), sonra battaniye, sonra kapı.
## Çalıştırma: --headless --path . --script res://tests/test_full_flow.gd

const TITLE := "res://scenes/title/baslik.tscn"
const NIGHT := "res://scenes/title/gece_baslik.tscn"
const CAR_SCENE := "res://scenes/car/araba_ici.tscn"
const VARIS := "res://scenes/street/cadde_varis.tscn"
const TAMIRHANE := "res://scenes/interiors/tamirhane.tscn"
const TEST_CFG := "user://test_ayarlar_akis.cfg"
## Testin kayıt dosyası (oyuncunun gerçek kaydına dokunulmaz).
const TEST_SAVE := "user://test_kayit_akis.cfg"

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


## Hotspot'a gider, E ile açar, düğümleri sırayla okur ve kapatır.
func _inspect(room: GFRoom, x: float, expected: Array[String]) -> void:
	room.player.position.x = x
	await _frames(2)
	await _press(&"interact")
	# NPC'de oyuncu önce konuşma noktasına yürür.
	await _wait_until(func() -> bool: return _box().is_open(), 3.0)
	await _read_through(expected)
	await _press(&"dialog_next")
	_check(not _box().is_open(), "%s kapandı" % expected[expected.size() - 1])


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
	create_timer(150.0).timeout.connect(func() -> void:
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

	# --- Bölüm 1: tamirhane içi. Usta girişin yakınında, ilk ekranda; önce incelemeler (sadece iç ses)
	room = current_scene as GFRoom
	_check(room.npc.position == Vector2(1530, 352) and room.npc.animation == &"parca_silme", "Usta girişin yakınında, tezgah pozunda")
	_check(absf(room.npc.position.x - room.camera.get_screen_center_position().x) < 320.0, "Usta ilk ekranda")
	await _inspect(room, 1210, ["afis_once"])
	await _inspect(room, 1265, ["radyo_once"])
	await _inspect(room, 1370, ["takvim_once"])
	await _inspect(room, 800, ["mavi_once"])
	await _inspect(room, 1619, ["dolap_once"])
	_check(_memory.get_flag("battaniye_alindi") == null, "konuşmadan önce dolap battaniye vermiyor")
	room.player.position.x = 1730
	await _frames(2)
	_check(room._current.get("id") == "giris_kapisi" and not room.hint.visible, "kapıda etiket yok")
	room.player.position.x = 1730
	await _frames(2)
	await _press(&"interact")
	_check(_node() == "kapi_1" and _box().text_label.tr(_box().text_label.text) == "Arabamı burada bırakıp gidemem. Önce tamirciyle konuşayım.", "kapı (konuşmadan önce): yeni cümle")
	await _press(&"dialog_next")
	_check(_scene_path() == TAMIRHANE and not _flow.is_busy(), "konuşmadan önce kapı geceyi bitirmiyor")
	# Usta ile giriş
	room.player.position.x = 1530
	await _frames(2)
	await _press(&"interact")
	var talk_ok := await _wait_until(func() -> bool: return _box().is_open(), 3.0)
	_check(talk_ok and room.player.position.x == 1530.0,
		"E (ipucu aralığında): yürümeden yerinde konuştu (x=%.1f)" % room.player.position.x)
	await _read_through(["giris_1", "giris_2", "giris_secim"])
	await _choose(1)
	_check(_memory.get_flag("usta_giris") == "uyumuyor", "usta_giris = uyumuyor")
	await _read_through(["giris_b", "giris_3", "giris_4", "giris_5"])
	await _press(&"dialog_next")
	_check(_flow.is_busy(), "giris_5 geçilince kararma başladı")
	_check(_memory.get_flag("usta_giris_bitti") == true, "usta_giris_bitti yazıldı")
	ok = await _wait_until(func() -> bool: return not _flow.is_busy(), 3.0)
	_check(ok and _scene_path() == "res://scenes/street/dis_tamirhane.tscn", "dis_tamirhane'ye geçildi (%s)" % _scene_path())

	# --- Bölüm 2-4: dış sahne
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
	_check(_box().choices_box.count() == 3, "radyo seçimi açık")
	await _choose(2)
	_check(_memory.get_flag("usta_radyo") == "hal_sordu", "usta_radyo = hal_sordu")
	await _read_through(["sinyal_c", "karar_1", "karar_2", "karar_secim"])
	await _choose(2)
	_check(_memory.get_flag("ilk_gece_cevap") == "kisa", "ilk_gece_cevap = kisa")
	await _read_through(["karar_c", "karar_3", "karar_4", "karar_5"])
	_check(_memory.get_flag("usta_karar_bitti") == true, "usta_karar_bitti yazıldı")
	_check(_memory.get_flag("usta_ilk_konusma_bitti") == true, "battaniye satırından sonra usta_ilk_konusma_bitti")
	await _press(&"dialog_next")
	ok = await _wait_until(func() -> bool: return not _flow.is_busy(), 3.0)
	_check(ok and _scene_path() == TAMIRHANE, "ic_tamirhane'ye geçildi")

	# --- Bölüm 5: içeride incelemelerin "sonra" sürümleri, battaniye, sonra kapı
	room = current_scene as GFRoom
	_check(not _box().is_open(), "içeride diyalog kapalı (start null)")
	_check(room.player.position == Vector2(1640, 352), "oyuncu giriş kapısının yanında (%s)" % room.player.position)
	_check(_memory.get_flag("usta_giris_bitti") == true and _memory.get_flag("ilk_gece_cevap") == "kisa", "bayraklar korundu")
	await _inspect(room, 1530, ["usta_sonra"])
	await _inspect(room, 1210, ["afis_araba_1", "afis_araba_2", "afis_araba_3"])
	await _inspect(room, 1265, ["radyo_1", "radyo_2", "radyo_3", "radyo_4"])
	await _inspect(room, 1370, ["takvim_1", "takvim_2"])
	await _inspect(room, 800, ["mavi_1", "mavi_2", "mavi_3"])
	# Battaniye alınmadan kapı: iç ses, gece bitmez, etiket yok
	room.player.position.x = 1730
	await _frames(2)
	_check(not room.hint.visible, "battaniye yokken kapıda etiket yok")
	await _inspect(room, 1730, ["kapi_battaniye"])
	_check(_scene_path() == TAMIRHANE and not _flow.is_busy(), "battaniyesiz gece bitmedi")
	# Dolap: battaniyeyi al
	await _inspect(room, 1619, ["dolap_1"])
	_check(_memory.get_flag("battaniye_alindi") == true, "battaniye_alindi = true")
	await _inspect(room, 1619, ["dolap_alindi"])
	# Kapıya yürü: "[E] Arabaya dön"
	room.player.position.x = 1650
	Input.action_press(&"move_right")
	ok = await _wait_until(func() -> bool: return room._current.get("id") == "giris_kapisi", 2.0)
	Input.action_release(&"move_right")
	await _frames(2)
	_check(ok, "yürüyerek giriş kapısına gelindi (x=%.0f)" % room.player.position.x)
	_check(room.hint.visible and room.hint.tr(room.hint.text) == "[E] Arabaya dön", "kapıda [E] Arabaya dön")
	await _press(&"interact")
	# Veda (usta_giris = uyumuyor): dört satır içeride, sonra araba_ici
	var veda := [
		["veda_uyumuyor_1", "Battaniye için sağ ol, Usta."],
		["veda_uyumuyor_2", "Parça yarın gece gelir. Erken gelme, uyuyor olurum."],
		["veda_uyumuyor_3", "Sen uyuyor musun? Hani hiç uyumuyordun?"],
		["veda_uyumuyor_4", "Sen uyu. Ben buradayım."],
	]
	for i in veda.size():
		var closing := _box().text_label
		_check(_node() == veda[i][0] and closing.tr(closing.text) == veda[i][1],
			"veda %d: %s (%s)" % [i + 1, veda[i][1], _node()])
		_check(_scene_path() == TAMIRHANE, "veda %d tamirhanede" % (i + 1))
		await _press(&"dialog_next")
	ok = await _wait_until(func() -> bool: return not _flow.is_busy(), 3.0)
	_check(ok and _scene_path() == "res://scenes/car/araba_ici.tscn", "araba_ici'ne geçildi (%s)" % _scene_path())

	# --- Araba içi: radyo
	_check(_node() == "kapanis_2", "diyalog next'ten sürüyor: kapanis_2")
	# Not defteri: bütün gece oynanınca 1. gecenin beş ana notu sırayla, kenar notları da eklendi.
	_check(_memory.get_flag(GFNotes.KEY_MAIN) == ["g1_ana_1", "g1_ana_2", "g1_ana_3", "g1_ana_4", "g1_ana_5"],
		"defter: ana notlar sırayla (%s)" % [_memory.get_flag(GFNotes.KEY_MAIN)])
	var side: Array = _memory.get_flag(GFNotes.KEY_SIDE, [])
	for id in ["g1_kenar_sinyal", "g1_kenar_afis", "g1_kenar_araba", "g1_kenar_radyo", "g1_kenar_gunaydin"]:
		_check(side.has(id), "defter: kenar notu %s" % id)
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

	# --- end_night: gece başlığı ekranı (2. GECE), 2. gecenin başı kaydedildi, Enter ile 2. gece (araba içi)
	var ended := [false]
	_flow.night_ended.connect(func(_k: String) -> void: ended[0] = true)
	await _press(&"dialog_next")
	_check(not box.is_open(), "son satırdan sonra diyalog kapandı")
	ok = await _wait_until(func() -> bool: return ended[0], 3.0)
	_check(ok, "gece bitti")
	_check(_scene_path() == "res://scenes/title/gece_baslik.tscn", "gece başlığı ekranı açıldı (%s)" % _scene_path())
	night = current_scene as GFNightTitle
	_check(night != null and night.title_label.tr(night.title_label.text) == "2. GECE", "başlık 2. GECE")
	_check(night != null and night.target == "araba_ici", "sonra 2. gece araba içinde başlayacak")
	_check(_flow.pending_night.get("entry") == "gece2" and _memory.get_flag("gece") == 2, "giriş gece2, hafızada gece 2")
	_check(_memory.get_flag("battaniye_alindi") == true and _memory.get_flag("elde_tasinan") == "yok",
		"battaniye arabada kaldı: hikâye bayrağı duruyor, elde bir şey yok")
	_check(root.get_node("GFSave").read()["hafiza"].get("elde_tasinan") == "yok", "kayıtta elde taşınan şey: yok")
	var saved: Dictionary = root.get_node("GFSave").read()
	_check(not saved.is_empty() and saved["gece"] == 2 and saved["hedef"] == "araba_ici" and saved["giris"] == "gece2"
		and saved["baslik"] == "NIGHT_2_TITLE" and saved["yer"] == "PLACE_TAMIRHANE", "2. gecenin başı kaydedildi (%s)" % [saved.keys()])
	_check(saved["hafiza"].get("usta_radyo") == _memory.get_flag("usta_radyo") and saved["hafiza"].get("gece") == 2,
		"kayıtta 1. gecenin hafızası (usta_radyo = %s)" % [saved["hafiza"].get("usta_radyo")])
	_check(_flow.fade.modulate.a == 0.0, "ekran açık")
	await _press(&"interact")
	_check(not night.finished and _scene_path() == "res://scenes/title/gece_baslik.tscn", "E bir şey yapmıyor")
	await _press(&"dialog_next")
	_check(night.finished, "Enter yazıyı tamamladı")
	await _press(&"dialog_next")
	ok = await _wait_until(func() -> bool: return _scene_path() == "res://scenes/car/araba_ici.tscn" and not _flow.is_busy(), 3.0)
	_check(ok and _flow.entry == "gece2", "Enter ile 2. gece araba içinde başladı (%s)" % _scene_path())
	await _night2()

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_CFG))
	root.get_node("GFSave").delete_save()
	print("SONUC: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


## 2. gecenin ilk iki bölümü: Usta'nın açılışı (1. gecedeki hal_sordu dalı) ve Plakçı'nın içi; çıkışta caddeye.
func _night2() -> void:
	print("--- 2. gece")
	_check(_node() == "g2_seslenme", "araba içi: Usta dışarıdan sesleniyor (%s)" % _node())
	await _press(&"dialog_next")
	var ok := await _wait_until(func() -> bool: return _scene_path() == "res://scenes/street/dis_tamirhane.tscn" and not _flow.is_busy(), 3.0)
	_check(ok, "tamirhanenin önü")
	await _read_through(["g2_acilis_hal", "g2_acilis_2"])
	await _press(&"dialog_next")
	ok = await _wait_until(func() -> bool: return _scene_path() == VARIS and not _flow.is_busy(), 3.0)
	var s := current_scene as GFStreetScene
	_check(ok and not s.street.car.visible and s.street.records_open.visible, "cadde: araba yok, Plakçı açık")
	await _frames(3)
	_check((_memory.get_flag(GFNotes.KEY_MAIN, []) as Array).has("g2_ana_1"), "2. gecenin 1. ana notu")
	# Plakçı'ya yürü ve gir.
	s.player.position.x = 703 + 121 * 0.5
	await _frames(3)
	_check(s._current.get("id") == "plakci" and s.hint.text == "HINT_ENTER", "Plakçı'nın kapısında [E] Gir")
	await _press(&"interact")
	ok = await _wait_until(func() -> bool: return _scene_path() == "res://scenes/interiors/plakci.tscn" and not _flow.is_busy(), 3.0)
	_check(ok, "Plakçı'nın içi")
	var room := current_scene as GFRoom
	_check(room.player.carry_item == GFRoomPlayer.CARRY_NONE and room.player.sprite.animation == GFRoomPlayer.ANIM_IDLE,
		"2. gece Plakçı'da oyuncu battaniyesiz başlıyor")
	await _read_through(["g2_giris_1", "g2_giris_2", "g2_giris_3", "g2_giris_secim"])
	await _choose(0)
	await _press(&"dialog_next")
	room.player.position.x = 250
	await _frames(3)
	await _press(&"interact")
	_check(_node() == "g2_plak_secim", "kutular: plak seçimi")
	await _choose(1)
	_check(_memory.get_flag("secilen_plak") == "caz", "secilen_plak = caz")
	await _press(&"dialog_next")
	await _choose(0)
	await _read_through(["g2_plak_a", "g2_paket_1", "g2_paket_2", "g2_paket_3", "g2_paket_4", "g2_paket_5",
		"g2_sohbet_caz_1", "g2_sohbet_caz_2", "g2_sohbet_caz_3", "g2_paket_secim"])
	await _choose(1)
	_check(_memory.get_flag("plakci_ilk_plak_soruldu") == true, "plakci_ilk_plak_soruldu")
	await _read_through(["g2_paket_b", "g2_ipucu_1", "g2_ipucu_2", "g2_ipucu_3"])
	await _press(&"dialog_next")
	await _frames(3)
	_check(_memory.get_flag("plak_alindi") == true and _memory.get_flag("ust_gecit_ipucu") == true, "plak alındı, ipucu alındı")
	var main_notes: Array = _memory.get_flag(GFNotes.KEY_MAIN, [])
	_check(main_notes.has("g2_ana_2") and main_notes.has("g2_ana_3"), "2. ve 3. ana notlar")
	_check((_memory.get_flag(GFNotes.KEY_SIDE, []) as Array).has("g2_kenar_plak_caz"), "kenar notu: caz")
	room.player.position.x = 60
	await _frames(3)
	_check(room.hint.visible and room.hint.text == "HINT_EXIT", "kapıda [E] Çık")
	await _press(&"interact")
	ok = await _wait_until(func() -> bool: return _scene_path() == VARIS and not _flow.is_busy(), 3.0)
	_check(ok and _flow.entry == "plakci_onu", "caddeye, Plakçı'nın önüne çıkıldı")
	var saved: Dictionary = root.get_node("GFSave").read()
	_check(saved.get("yer") == "PLACE_PLAKCI_ONU" and saved.get("giris") == "plakci_onu"
		and saved["hafiza"].get("secilen_plak") == "caz", "Plakçı'dan çıkınca ara kayıt")
