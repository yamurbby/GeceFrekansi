extends SceneTree
## Headless test: not defteri (GFNotes kuralları, GFNotebook autoload'u, torpido).
## Ana notların sırası ve üstü çizili eskiler, kenar notlarının koşulları (bayrak, equals, not_flag, düğüm),
## açık hâl süresi, hafızada kalıcılık, küçük not (sağ üst, diyalog kutusu zemini, belirip kaybolma, diyalogda bekleme)
## ve defter simgesi (1:1, "J", yanıp sönme, diyalogda/defterde/sinematik anlarda gizli), J ile açma/kapama ve Esc,
## kapatma ipucu ve sahne ipuçlarının gizlenmesi, açıkken oyunun durması, defter sahnesi dışında açılmaması, araba içinde torpido (E ve tıklama), Kontroller'deki eylem.
## Test notları tests/data/notes_test.json'da (oyunun notlarına dokunmaz).
## Çalıştırma: --headless --path . --script res://tests/test_notebook.gd

const TEST_NOTES := "res://tests/data/notes_test.json"
const ROOM := "res://scenes/interiors/tamirhane.tscn"
const CAR := "res://scenes/car/araba_ici.tscn"
const TITLE := "res://scenes/title/baslik.tscn"

var _fails := 0
var _memory: Node
var _nb: Node


func _check(ok: bool, msg: String) -> void:
	print(("OK   " if ok else "FAIL ") + msg)
	if not ok:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _press(action: StringName) -> void:
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(2)


func _press_key(keycode: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = keycode
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(2)


func _click(pos: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = pos
		ev.global_position = pos
		ev.pressed = pressed
		root.push_input(ev, true)
		await _frames(2)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_memory = root.get_node("GFMemory")
	_nb = root.get_node("GFNotebook")
	_memory.clear()
	_check(_nb.load_notes(TEST_NOTES), "test notları yüklendi")
	_test_rules()
	await _test_room()
	await _test_car()
	await _test_outside_scene()
	_test_controls()
	_nb.load_notes(_nb.settings.data_path)
	_memory.clear()
	print("SONUC: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


func _ids(defs: Array[Dictionary]) -> Array:
	var out: Array = []
	for d in defs:
		out.append(d["id"])
	return out


func _test_rules() -> void:
	var n := GFNotes.new()
	n.load_file(TEST_NOTES)
	_memory.clear()
	_check(n.update(_memory) and _ids(n.main_notes(_memory)) == ["m1"], "koşulsuz m1 hemen eklendi")
	_check(n.side_notes(_memory).is_empty(), "kenar notu yok")
	_memory.set_flag("test_c", true)
	n.update(_memory)
	_check(_ids(n.main_notes(_memory)) == ["m1", "m4"], "m4 koşulu doğru: m2, m3 atlandı, m4 eklendi")
	_memory.set_flag("test_a", true)
	n.update(_memory)
	_check(_ids(n.main_notes(_memory)) == ["m1", "m4"], "m2 m4'ten önce tanımlı: sonradan eklenmiyor (sıralı)")
	_check(_ids(n.side_notes(_memory)) == ["s2"], "s2: test_a doğru, test_d yok")

	_memory.clear()
	_memory.set_flag("test_a", true)
	_memory.set_flag("test_d", true)
	_memory.set_flag("test_b", "y")
	n.update(_memory)
	_check(_ids(n.main_notes(_memory)) == ["m1", "m2"], "aynı anda m1 ve m2 sırayla eklendi; test_b 'y' m3'ü açmıyor")
	_check(n.latest_main(_memory)["id"] == "m2", "güncel ana not m2")
	_check(n.side_notes(_memory).is_empty(), "s2: not_flag test_d doğru olduğu için yok")
	_memory.set_flag("test_b", "x")
	n.update(_memory)
	_check(n.latest_main(_memory)["id"] == "m3", "equals 'x': m3 eklendi")
	_check(float(_memory.get_flag(GFNotes.KEY_TIME)) == 0.0, "yeni ana notta süre sıfırlandı")
	_check(not n.add_time(_memory, 5.0, 10.0) and not n.is_open_unlocked(_memory, "m3"), "5 sn: açık hâl yok")
	_check(n.add_time(_memory, 5.0, 10.0) and n.is_open_unlocked(_memory, "m3"), "10 sn: açık hâl açıldı")

	n.record_node(_memory, "giris_2")
	n.record_node(_memory, "karar_1")
	n.update(_memory)
	_check(_memory.get_flag(GFNotes.KEY_NODES) == ["giris_2"], "sadece koşullarda geçen düğüm yazıldı")
	_check(not _ids(n.side_notes(_memory)).has("s3"), "s3: düğüm görüldü ama test_c yok")
	_memory.set_flag("test_c", true)
	n.update(_memory)
	_check(_ids(n.side_notes(_memory)).has("s3"), "s3: düğüm + bayrak")

	var again := GFNotes.new()
	again.load_file(TEST_NOTES)
	_check(_ids(again.main_notes(_memory)) == ["m1", "m2", "m3", "m4"] and again.is_open_unlocked(_memory, "m3"),
		"yeni GFNotes örneği aynı hafızadan aynı notları görüyor (kalıcılık GFMemory'de)")
	_memory.clear()


## Küçük notun süreleri testte kısaltılır.
func _fast(s: GFNotebookSettings) -> void:
	s.corner_fade_in_seconds = 0.1
	s.corner_show_seconds = 0.2
	s.corner_fade_out_seconds = 0.1
	s.icon_blink_seconds = 0.1


## Küçük not bitip simge gelene kadar bekler.
func _wait_popup() -> void:
	var end := Time.get_ticks_msec() + 3000
	while _nb.is_popup_running() and Time.get_ticks_msec() < end:
		await process_frame
	await _frames(2)


func _test_room() -> void:
	_memory.clear()
	var s: GFNotebookSettings = _nb.settings
	var saved := s.duplicate()
	_fast(s)
	change_scene_to_file(ROOM)
	await scene_changed
	await _frames(3)
	var room := current_scene as GFRoom
	var corner: Label = _nb.corner
	var icon: TextureRect = _nb.icon
	_check(_nb.in_notebook_scene(), "tamirhane defter sahnesi")
	_check(_nb.is_popup_running() and corner.visible and corner.text == "TEST_ANA_1" and not icon.visible,
		"yeni not: köşede küçük not m1, simge gizli")
	_check(corner.position.y == s.corner_margin.y and is_equal_approx(corner.position.x + corner.size.x, 640.0 - s.corner_margin.x),
		"küçük not sağ üstte (%s, %s)" % [corner.position, corner.size])
	_check(corner.size.x <= s.corner_max_width, "küçük not en fazla %d px" % s.corner_max_width)
	_check(corner.get_theme_font_size(&"font_size") == s.corner_font_size, "küçük notun yazı boyutu %d" % s.corner_font_size)
	var style := corner.get_theme_stylebox(&"normal") as StyleBoxFlat
	_check(style.bg_color == s.dialog_settings.box_color, "zemin diyalog kutusunun rengi")
	_check(corner.modulate.a < 1.0, "küçük not beliriyor (alfa %.2f)" % corner.modulate.a)
	await _wait_popup()
	_check(not corner.visible and icon.visible and _nb.icon_key.visible, "süre dolunca not kayboldu, simge göründü")
	_check(icon.size == s.icon_texture.get_size() and icon.size == Vector2(22, 28), "simge 1:1 (%s)" % icon.size)
	_check(icon.position == Vector2(640 - s.icon_margin.x - 22, s.icon_margin.y), "simge sağ üstte (%s)" % icon.position)
	var key: Label = _nb.icon_key
	_check(key.text == "J" and is_equal_approx(key.position.x + key.size.x, icon.position.x - s.icon_key_gap),
		"simgenin solunda 'J' (%s)" % key.text)
	_check(icon.modulate.a < 1.0, "simge yanıp sönüyor (alfa %.2f)" % icon.modulate.a)
	await create_timer(s.icon_blink_seconds * s.icon_blink_count + 0.2).timeout
	_check(is_equal_approx(icon.modulate.a, 1.0) and icon.visible, "yanıp sönme bitti, simge duruyor")

	# Diyalog açıkken gelen not diyalog kapanınca gösterilir.
	room.dialog_box.start(room._dialogue, "giris_1")
	await _frames(2)
	_check(not icon.visible and not corner.visible, "diyalog açıkken simge ve not gizli")
	_check(_memory.get_flag(GFNotes.KEY_NODES) == ["giris_1"], "diyalog düğümü giris_1 kaydedildi")
	_memory.set_flag("test_a", true)
	await _frames(2)
	_check(not corner.visible, "diyalog açıkken yeni not gösterilmiyor")
	room.dialog_box.close()
	await _frames(2)
	_check(corner.visible and corner.text == "TEST_ANA_2", "diyalog kapanınca yeni not m2 gösterildi")
	# Gösterilirken diyalog açılırsa sonra baştan gösterilir.
	room.dialog_box.start(room._dialogue, "giris_1")
	await _frames(2)
	_check(not corner.visible and not _nb.is_popup_running(), "not yarıda: diyalog açılınca gizlendi")
	room.dialog_box.close()
	await _frames(2)
	_check(corner.visible and _nb.is_popup_running(), "diyalog kapanınca not baştan")
	await _wait_popup()

	# Sinematik an: battaniye alma
	room._taking = true
	await _frames(2)
	_check(not icon.visible, "battaniye alırken simge gizli")
	room._taking = false
	await _frames(2)
	_check(icon.visible, "sonra simge geri geldi")

	# Defter ve kapatma ipucu, sahne ipuçları
	room.player.position.x = 1619
	await _frames(3)
	_check(room.hint.visible, "dolap ipucu görünüyor")
	await _press(&"notebook")
	_check(_nb.is_open() and paused and _nb.book.visible and not icon.visible, "J: defter açık, oyun durdu, simge gizli")
	var close: Label = _nb.close_hint
	_check(close.is_visible_in_tree() and close.tr(close.text) == "[J/Esc] Kapat", "altta [J/Esc] Kapat")
	_check(is_equal_approx(close.position.x + close.size.x * 0.5, 320.0) or absf(close.position.x + close.size.x * 0.5 - 320.0) <= 0.5,
		"kapatma ipucu ortada")
	_check(close.position.y + close.size.y == 360 - s.close_hint_bottom_margin, "kapatma ipucu altta")
	var cstyle := close.get_theme_stylebox(&"normal") as StyleBoxFlat
	_check(cstyle.bg_color == room.settings.hint_bg_color, "kapatma ipucu odadaki ipuçlarıyla aynı zeminde")
	_check(not room.hint.visible, "defter açıkken sahnenin ipucu gizli")
	_check(_nb.book_bg.position == Vector2(64, 16) and _nb.book_bg.size == Vector2(512, 328), "defter görseli ortada (64,16)")
	_check(_nb.left_page.position == Vector2(90, 98) and _nb.left_page.size == Vector2(200, 206), "sol sayfa yazı alanı")
	_check(_nb.right_page.position == Vector2(354, 42) and _nb.right_page.size == Vector2(200, 250), "sağ sayfa yazı alanı")
	_check(_nb.page_texts(true) == ["TEST_ANA_2", "[s]TEST_ANA_1[/s]"], "sol: en yeni üstte, eskinin üstü çizili (%s)" % [_nb.page_texts(true)])
	_check(_nb.page_texts(false) == ["TEST_KENAR_1", "TEST_KENAR_2"], "sağ: kenar notları eklenme sırasıyla (%s)" % [_nb.page_texts(false)])
	var lbl := _nb.left_page.get_child(0) as RichTextLabel
	_check(lbl.get_theme_color(&"default_color") == s.ink_color, "mürekkep rengi")
	var x := room.player.position.x
	Input.action_press(&"move_left")
	await _frames(5)
	Input.action_release(&"move_left")
	_check(room.player.position.x == x, "defter açıkken oyuncu yürümüyor")
	await _press(&"interact")
	_check(not room.dialog_box.is_open(), "defter açıkken E bir şey açmıyor")
	await _press_key(KEY_ESCAPE)
	_check(not _nb.is_open() and not paused and not _nb.book.visible, "Esc kapattı, oyun sürüyor")
	_check(room.hint.visible and icon.visible, "kapanınca sahne ipucu ve simge geri geldi")
	await _press_key(KEY_J)
	_check(_nb.is_open(), "J tuşu açtı")
	await _press_key(KEY_J)
	_check(not _nb.is_open(), "J tuşu kapattı")

	# Açık hâl: küçük not yine gösterilir.
	s.open_hint_seconds = 0.3
	_memory.set_flag("test_b", "x")
	await _frames(2)
	_check(corner.text == "TEST_ANA_3", "m3 güncel, açık hâl henüz yok")
	var end := Time.get_ticks_msec() + 2000
	while not (_nb.is_popup_running() and corner.text.contains("ACIK")) and Time.get_ticks_msec() < end:
		await process_frame
	_check(_nb.is_popup_running() and corner.text == "TEST_ANA_3\nTEST_ANA_3_ACIK", "açık hâl gelince küçük not yine gösterildi (%s)" % corner.text.c_escape())
	await _wait_popup()
	await _press(&"notebook")
	_check(_nb.page_texts(true).slice(0, 2) == ["TEST_ANA_3", "TEST_ANA_3_ACIK"], "defterde açık hâl en yeninin altında")
	await _press(&"notebook")

	# Geçiş sürerken açılmaz, simge gizli
	root.get_node("GFFlow")._busy = true
	await _press(&"notebook")
	_check(not _nb.is_open() and not icon.visible, "geçiş sürerken açılmıyor, simge gizli")
	root.get_node("GFFlow")._busy = false
	for p in saved.get_property_list():
		if p["usage"] & PROPERTY_USAGE_STORAGE:
			s.set(p["name"], saved.get(p["name"]))


func _test_car() -> void:
	root.get_node("GFFlow").entry = ""
	change_scene_to_file(CAR)
	await scene_changed
	await _frames(3)
	var car := current_scene as GFCarInterior
	_check(_nb.in_notebook_scene() and not car.dialog_box.is_open(), "araba içi defter sahnesi, diyalog yok")
	await _wait_popup()
	_check(_nb.icon.visible, "araba içinde simge görünüyor")
	car.tune_hint.visible = true
	await _press(&"interact")
	_check(_nb.is_open(), "araba içinde E defteri açtı")
	_check(not car.tune_hint.visible and not car.glovebox_hint.visible, "defter açıkken araba ipuçları gizli")
	await _press(&"menu_back")
	_check(not _nb.is_open(), "Esc kapattı")
	var r := Rect2(car.radio_settings.glovebox_rect)
	await _click(Vector2(10, 10))
	_check(not _nb.is_open(), "torpido dışına tıklama açmıyor")
	await _click(r.get_center())
	_check(_nb.is_open(), "torpidoya tıklama açtı")
	await _press(&"notebook")
	_check(car.is_over_glovebox(r.get_center()) and not car.is_over_glovebox(Vector2(10, 10)), "torpido alanı")
	car.dialog_box.start(car.dialogue, car.dialogue.event_node(GFCarInterior.EVENT_START))
	await _frames(2)
	_check(not car.can_use_glovebox(), "diyalog açıkken torpido kapalı")
	await _click(r.get_center())
	_check(not _nb.is_open(), "diyalog açıkken torpidoya tıklama açmıyor")
	car.dialog_box.close()
	await _frames(2)


func _test_outside_scene() -> void:
	# Sinematik sahneler: arabanın caddeye gelişi ve tamirhanenin önü.
	root.get_node("GFFlow").entry = ""
	change_scene_to_file("res://scenes/street/cadde_varis.tscn")
	await scene_changed
	await _frames(3)
	var street := current_scene as GFStreetScene
	_check(street.arriving and street.is_cinematic() and not _nb.icon.visible, "araba gelirken simge gizli")
	street.arriving = false
	await _frames(2)
	_check(_nb.icon.visible or street.dialog_box.is_open(), "geliş bitince simge (ya da diyalog)")
	change_scene_to_file("res://scenes/street/dis_tamirhane.tscn")
	await scene_changed
	await _frames(3)
	_check(_nb.in_notebook_scene() and _nb.is_cinematic() and not _nb.icon.visible, "tamirhane önünde simge gizli")
	change_scene_to_file(TITLE)
	await scene_changed
	await _frames(3)
	_check(not _nb.in_notebook_scene() and not _nb.corner.visible and not _nb.icon.visible, "başlık ekranında not ve simge yok")
	await _press(&"notebook")
	_check(not _nb.is_open() and not paused, "başlık ekranında J açmıyor")


func _test_controls() -> void:
	var gf := root.get_node("GFSettings")
	var i: int = gf.defaults.rebindable_actions.find("notebook")
	_check(i >= 0 and gf.defaults.action_name_keys[i] == "ACT_NOTEBOOK", "Kontroller'de notebook eylemi (ACT_NOTEBOOK)")
	_check(gf.primary_key("notebook") == KEY_J, "notebook: J")
	_check(TranslationServer.translate("ACT_NOTEBOOK") == "Not defteri", "ACT_NOTEBOOK: Not defteri")
