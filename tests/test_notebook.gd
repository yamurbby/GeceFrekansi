extends SceneTree
## Headless test: not defteri (GFNotes kuralları, GFNotebook autoload'u, torpido).
## Ana notların sırası ve üstü çizili eskiler, kenar notlarının koşulları (bayrak, equals, not_flag, düğüm),
## açık hâl süresi, hafızada kalıcılık, okunmamış sayısı (rozet: artma, sıfırlanma, üst sınır, parlama), sağ üstteki
## harita ve defter ikonları (konum, 1:1, tıklama; diyalogda/defterde/sinematik anlarda gizli), N ile açma/kapama ve Esc,
## M ve harita ikonu (şimdilik bir şey açmıyor), "[N] Kapat" ipucu ve sahne ipuçlarının gizlenmesi, açıkken oyunun
## durması, defter sahnesi dışında açılmaması, araba içinde torpido (E ve tıklama), Kontroller'deki eylemler.
## Sayfalar: her gecenin kendi sayfası, sığmayan notlar için aynı gecenin yeni sayfası, hiçbir yazının taşmaması,
## defterin o gecenin son sayfasıyla açılması, A/D ve oklarla çevirme, gece başlığı, polaroid, maddeler ve açık hâlin
## asıl notun altında ek satır olması; oyunun gerçek notlarıyla (1. ve 2. gece, TR ve EN) taşma olmaması.
## Test notları tests/data/notes_test.json ve notes_pages_test.json'da (oyunun notlarına dokunmaz).
## Çalıştırma: --headless --path . --script res://tests/test_notebook.gd

const TEST_NOTES := "res://tests/data/notes_test.json"
const PAGES_NOTES := "res://tests/data/notes_pages_test.json"
## Sayfa testindeki uzun not (bir sayfaya ancak birkaç tanesi sığar).
const LONG_TEXT := "Bu uzun bir test notu: sayfanın dışına taşmaması, satır kayınca maddenin noktasının hizasında kalması ve sığmayınca aynı gecenin yeni sayfasına geçmesi gerekiyor. Bir cümle daha ekleyelim ki birkaç satır sürsün."
const ROOM := "res://scenes/interiors/tamirhane.tscn"
const CAR := "res://scenes/car/araba_ici.tscn"
const TITLE := "res://scenes/title/baslik.tscn"
## Testin kayıt dosyası (oyuncunun gerçek kaydına dokunulmaz).
const TEST_SAVE := "user://test_kayit_defter.cfg"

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
	root.get_node("GFSave").settings.path = TEST_SAVE
	root.get_node("GFSave").delete_save()
	_memory.clear()
	_check(_nb.load_notes(TEST_NOTES), "test notları yüklendi")
	_test_rules()
	_test_unread()
	await _test_room()
	await _test_car()
	await _test_outside_scene()
	await _test_pages()
	await _test_real_pages()
	_test_controls()
	_nb.load_notes(_nb.settings.data_path)
	_memory.clear()
	root.get_node("GFSave").delete_save()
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


func _test_unread() -> void:
	var n := GFNotes.new()
	n.load_file(TEST_NOTES)
	_memory.clear()
	n.update(_memory)
	_check(n.unread(_memory) == 1, "yeni ana not (m1): okunmamış 1")
	_memory.set_flag("test_a", true)
	n.update(_memory)
	_check(n.unread(_memory) == 3, "ana not m2 + kenar notu s2: okunmamış 3")
	n.update(_memory)
	_check(n.unread(_memory) == 3, "yeni not yoksa sayı değişmiyor")
	_memory.set_flag("test_b", "x")
	n.update(_memory)
	n.add_time(_memory, 10.0, 10.0)
	_check(n.unread(_memory) == 5 and n.is_open_unlocked(_memory, "m3"), "m3 ve açık hâli: okunmamış 5")
	n.mark_read(_memory)
	_check(n.unread(_memory) == 0 and _memory.get_flag(GFNotes.KEY_UNREAD) == 0, "okundu: 0 (GFMemory'de)")
	_memory.clear()


func _test_room() -> void:
	_memory.clear()
	var s: GFNotebookSettings = _nb.settings
	var saved := s.duplicate()
	change_scene_to_file(ROOM)
	await scene_changed
	await _frames(3)
	var room := current_scene as GFRoom
	var icon: TextureRect = _nb.icon
	var map: Label = _nb.map_icon
	var badge: Label = _nb.badge
	_check(_nb.in_notebook_scene(), "tamirhane defter sahnesi")
	_check(_nb.icons_visible(), "sahne boşken ikonlar görünüyor")
	_check(not _nb.has_node("Corner"), "eski köşe notu yok")
	_check(icon.size == s.icon_texture.get_size() and icon.size == Vector2(22, 28), "defter ikonu 1:1 (%s)" % icon.size)
	_check(icon.position == Vector2(640 - s.icon_margin.x - 22, s.icon_margin.y), "defter ikonu sağ üstte (%s)" % icon.position)
	_check(map.size == Vector2(s.map_placeholder_size) and map.position.x + map.size.x == icon.position.x - s.icon_gap,
		"harita ikonu defterin solunda, %d px boşluk (%s)" % [s.icon_gap, map.position])
	_check(map.text == "M", "harita yer tutucusunda 'M'")
	_check(badge.visible and badge.text == "1" and _nb.unread() == 1, "yeni not: rozette 1")
	var center := badge.position + badge.size * 0.5
	var expected := icon.position + Vector2(icon.size.x, 0) + Vector2(s.badge_offset)
	_check(center.distance_to(expected) <= 1.0, "rozet defter ikonunun sağ üst köşesinde (%s)" % center)
	_check(badge.get_theme_font_size(&"font_size") == s.badge_font_size, "rozet yazı boyutu %d" % s.badge_font_size)
	_check((badge.get_theme_stylebox(&"normal") as StyleBoxFlat).bg_color == s.badge_color, "rozet rengi .tres'ten")
	_check(_nb.is_glowing(), "okunmamış varken defter ikonu parlıyor")
	await create_timer(s.glow_seconds * 0.25).timeout
	_check(icon.modulate.r > 1.0, "parlama: ikon parlaklaştı (%.2f)" % icon.modulate.r)

	# Diyalog açıkken ikonlar gizli; o sırada gelen notlar sayıya eklenir.
	room.dialog_box.start(room._dialogue, "giris_1")
	await _frames(2)
	_check(not _nb.icons_visible() and not _nb.is_glowing(), "diyalog açıkken ikonlar gizli, parlama durdu")
	_check(_memory.get_flag(GFNotes.KEY_NODES) == ["giris_1"], "diyalog düğümü giris_1 kaydedildi")
	_check(_nb.unread() == 2, "diyalogda kenar notu s1 (giris_1): okunmamış 2")
	_memory.set_flag("test_a", true)
	await _frames(2)
	room.dialog_box.close()
	await _frames(2)
	_check(_nb.icons_visible() and badge.text == "4" and _nb.is_glowing(), "diyalog kapanınca ikonlar; m2 + s2: rozette 4")

	# Sinematik an: battaniye alma
	room._taking = true
	await _frames(2)
	_check(not _nb.icons_visible(), "battaniye alırken ikonlar gizli")
	room._taking = false
	await _frames(2)
	_check(_nb.icons_visible(), "sonra ikonlar geri geldi")

	# Harita ikonu: şimdilik bir şey açmıyor, sadece sinyal.
	var asked := [0]
	var on_map := func() -> void: asked[0] += 1
	_nb.map_requested.connect(on_map)
	await _click(map.position + map.size * 0.5)
	_check(asked[0] == 1 and not _nb.is_open() and not paused, "harita ikonuna tıklama: bir şey açmıyor")
	await _press(&"map")
	_check(asked[0] == 2 and not _nb.is_open(), "M (map): bir şey açmıyor")
	_nb.map_requested.disconnect(on_map)

	# Defter ikonuna tıklama: açar, rozet sıfırlanır.
	room.player.position.x = 1619
	await _frames(3)
	_check(room.hint.visible, "dolap ipucu görünüyor")
	await _click(icon.position + icon.size * 0.5)
	_check(_nb.is_open() and paused and _nb.book.visible and not _nb.icons_visible(), "defter ikonuna tıklama: defter açık, oyun durdu, ikonlar gizli")
	_check(_nb.unread() == 0 and _memory.get_flag(GFNotes.KEY_UNREAD) == 0, "defter açılınca okunmamış 0")
	var close: Label = _nb.close_hint
	_check(close.is_visible_in_tree() and close.tr(close.text) == "[N] Kapat", "altta [N] Kapat")
	_check(absf(close.position.x + close.size.x * 0.5 - 320.0) <= 0.5, "kapatma ipucu ortada")
	_check(close.position.y + close.size.y == 360 - s.close_hint_bottom_margin, "kapatma ipucu altta")
	var cstyle := close.get_theme_stylebox(&"normal") as StyleBoxFlat
	_check(cstyle.bg_color == room.settings.hint_bg_color, "kapatma ipucu odadaki ipuçlarıyla aynı zeminde")
	_check(not room.hint.visible, "defter açıkken sahnenin ipucu gizli")
	_check(_nb.book_bg.position == Vector2(64, 16) and _nb.book_bg.size == Vector2(512, 328), "defter görseli ortada (64,16)")
	_check(_nb.left_page.position == Vector2(90, 98) and _nb.left_page.size == Vector2(200, 206), "sol sayfa yazı alanı")
	_check(_nb.right_page.position == Vector2(354, 42) and _nb.right_page.size == Vector2(200, 250), "sağ sayfa yazı alanı")
	_check(_nb.page_texts(true) == ["[s]TEST_ANA_1[/s]", "TEST_ANA_2"], "sol: eklenme sırasıyla, eskinin üstü çizili (%s)" % [_nb.page_texts(true)])
	_check(_nb.page_texts(false) == ["TEST_KENAR_1", "TEST_KENAR_2"], "sağ: kenar notları eklenme sırasıyla (%s)" % [_nb.page_texts(false)])
	var lbl: RichTextLabel = _nb._block_label(_nb.left_page.get_child(0), 0)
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
	_check(room.hint.visible and _nb.icons_visible(), "kapanınca sahne ipucu ve ikonlar geri geldi")
	_check(not badge.visible and not _nb.is_glowing() and icon.modulate == Color.WHITE, "rozet gizli, parlama yok")
	await _press_key(KEY_J)
	_check(not _nb.is_open(), "J artık açmıyor")
	await _press_key(KEY_N)
	_check(_nb.is_open(), "N tuşu açtı")
	await _press_key(KEY_N)
	_check(not _nb.is_open(), "N tuşu kapattı")

	# Rozet üst sınırı
	_memory.set_flag(GFNotes.KEY_UNREAD, s.badge_max + 3)
	await _frames(2)
	_check(badge.text == "%d+" % s.badge_max, "çok not: rozette %s" % badge.text)
	_memory.set_flag(GFNotes.KEY_UNREAD, 0)

	# Açık hâl: sayı artar, ekranda yazı çıkmaz.
	s.open_hint_seconds = 0.3
	_memory.set_flag("test_b", "x")
	await _frames(2)
	_check(_nb.unread() == 1 and badge.text == "1", "m3 eklendi: rozette 1")
	var end := Time.get_ticks_msec() + 2000
	while _nb.unread() < 2 and Time.get_ticks_msec() < end:
		await process_frame
	await _frames(1)
	_check(_nb.unread() == 2 and badge.text == "2" and _nb.is_glowing(), "açık hâl gelince rozette 2, ikon parlıyor")
	await _press(&"notebook")
	_check(_nb.page_texts(true).back() == "TEST_ANA_3" and _nb.page_open_texts(true).back() == "TEST_ANA_3_ACIK"
		and _nb.page_texts(true).size() == 3, "defterde açık hâl ayrı not değil, m3'ün altında (%s)" % [_nb.page_open_texts(true)])
	await _press(&"notebook")

	# Geçiş sürerken açılmaz, ikonlar gizli
	root.get_node("GFFlow")._busy = true
	await _press(&"notebook")
	_check(not _nb.is_open() and not _nb.icons_visible(), "geçiş sürerken açılmıyor, ikonlar gizli")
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
	_check(_nb.icons_visible(), "araba içinde ikonlar görünüyor")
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
	_check(street.arriving and street.is_cinematic() and not _nb.icons_visible(), "araba gelirken ikonlar gizli")
	street.arriving = false
	await _frames(2)
	_check(_nb.icons_visible() or street.dialog_box.is_open(), "geliş bitince ikonlar (ya da diyalog)")
	change_scene_to_file("res://scenes/street/dis_tamirhane.tscn")
	await scene_changed
	await _frames(3)
	_check(_nb.in_notebook_scene() and _nb.is_cinematic() and not _nb.icons_visible(), "tamirhane önünde ikonlar gizli")
	change_scene_to_file(TITLE)
	await scene_changed
	await _frames(3)
	_check(not _nb.in_notebook_scene() and not _nb.icons_visible(), "başlık ekranında ikonlar yok")
	await _press(&"notebook")
	_check(not _nb.is_open() and not paused, "başlık ekranında N açmıyor")


func _test_controls() -> void:
	var gf := root.get_node("GFSettings")
	var i: int = gf.defaults.rebindable_actions.find("notebook")
	_check(i >= 0 and gf.defaults.action_name_keys[i] == "ACT_NOTEBOOK", "Kontroller'de notebook eylemi (ACT_NOTEBOOK)")
	_check(gf.primary_key("notebook") == KEY_N, "notebook: N")
	var m: int = gf.defaults.rebindable_actions.find("map")
	_check(m >= 0 and gf.defaults.action_name_keys[m] == "ACT_MAP", "Kontroller'de map eylemi (ACT_MAP)")
	_check(gf.primary_key("map") == KEY_M, "map: M")
	_check(TranslationServer.translate("ACT_MAP") == "Harita", "ACT_MAP: Harita")
	_check(TranslationServer.translate("ACT_NOTEBOOK") == "Not defteri", "ACT_NOTEBOOK: Not defteri")


## Görünen sayfadaki yazılar sayfa alanının içinde mi; ölçülen yükseklik çizilenle aynı mı.
func _page_fits(left: bool, what: String) -> void:
	var page: VBoxContainer = _nb.left_page if left else _nb.right_page
	var bottom := 0.0
	for c: Control in page.get_children():
		bottom = maxf(bottom, c.position.y + c.size.y)
	_check(bottom <= page.size.y and page.get_combined_minimum_size().y <= page.size.y,
		"%s %s sayfa: taşma yok (%.0f / %.0f)" % [what, "sol" if left else "sağ", bottom, page.size.y])


## Defterdeki bütün sayfaları baştan sona çevirir; her sayfada taşma kontrolü. Sayfaların notlarını döner.
func _walk_pages(what: String) -> Array:
	var seen: Array = []
	_nb.turn_page(-_nb.page_count())
	for i in _nb.page_count():
		await _frames(3)
		_page_fits(true, "%s %d. sayfa" % [what, i + 1])
		_page_fits(false, "%s %d. sayfa" % [what, i + 1])
		seen.append([_nb.page_night(), _nb.page_texts(true), _nb.page_texts(false)])
		_nb.turn_page(1)
	return seen


func _add_test_translations() -> void:
	for locale in ["tr", "en"]:
		var t := Translation.new()
		t.locale = locale
		for i in range(1, 7):
			t.add_message("TEST_UZUN_%d" % i, "%d. %s" % [i, LONG_TEXT])
		t.add_message("TEST_P2_1", "İkinci gecenin notu.")
		t.add_message("TEST_P2_1_ACIK", "Açık hâli: kutular kapının yanında.")
		TranslationServer.add_translation(t)


func _test_pages() -> void:
	var s: GFNotebookSettings = _nb.settings
	_check(_nb.load_notes(PAGES_NOTES), "sayfa testi notları yüklendi")
	_add_test_translations()
	_memory.clear()
	_memory.set_flag("gece", 1)
	_memory.set_flag(GFNotes.KEY_MAIN, ["p1_1", "p1_2", "p1_3", "p1_4", "p1_5", "p1_6"])
	_memory.set_flag(GFNotes.KEY_SIDE, ["k1_1"])
	change_scene_to_file(ROOM)
	await scene_changed
	await _frames(3)
	var room := current_scene as GFRoom
	room.dialog_box.close()
	await _frames(2)
	_nb.open()
	await _frames(3)
	_check(_nb.is_open() and _nb.page_count() >= 2, "uzun notlar: 1. gece birden çok sayfa (%d)" % _nb.page_count())
	_check(_nb.page_index() == _nb.page_count() - 1 and _nb.page_night() == 1, "defter 1. gecenin son sayfasıyla açıldı")
	_check(_nb.night_title.text == "1. GECE", "başlık: %s" % _nb.night_title.text)
	_check(_nb.prev_arrow.visible and not _nb.next_arrow.visible, "son sayfada geri oku var, ileri oku yok")
	var pages := await _walk_pages("uzun notlar")
	var all: Array = []
	for p: Array in pages:
		_check(p[0] == 1, "bütün sayfalar 1. gecenin")
		all.append_array(p[1])
	var expected: Array = []
	for i in range(1, 7):
		expected.append("%s%d. %s%s" % ["[s]" if i < 6 else "", i, LONG_TEXT, "[/s]" if i < 6 else ""])
	_check(all == expected, "6 uzun not sırayla, her biri bir kez; sonuncusu dışındakilerin üstü çizili")
	_check(pages[0][2] == ["TEST_KENAR_P1"] and pages[1][2].is_empty(), "kenar notu ilk sayfanın sağında")

	# Maddeler: nokta ve hiza.
	_nb.turn_page(-_nb.page_count())
	await _frames(3)
	var block: Control = _nb.left_page.get_child(0)
	var row: HBoxContainer = block.get_child(0)
	var dot := row.get_child(0).get_child(0) as ColorRect
	_check(dot != null and dot.color == s.ink_color and dot.size == Vector2(s.bullet_size), "maddenin başında nokta")
	var label: RichTextLabel = row.get_child(1)
	_check(label.position.x == s.bullet_width and label.get_line_count() > 1, "satır kayınca yazı noktanın yanındaki hizada")
	_check(_nb.left_page.get_child_count() == 1, "tek uzun not sayfayı dolduruyor: ikincisi yeni sayfada")
	_check(not _nb.prev_arrow.visible and _nb.next_arrow.visible, "ilk sayfada geri oku yok, ileri oku var")
	_check(_nb.close_hint.is_visible_in_tree(), "kapatma ipucu duruyor")
	await _press(&"move_right")
	_check(_nb.page_index() == 1, "D (move_right) ileri çevirdi")
	await _press(&"move_left")
	_check(_nb.page_index() == 0, "A (move_left) geri çevirdi")
	await _press(&"move_left")
	_check(_nb.page_index() == 0, "ilk sayfada geri gidilmiyor")
	await _click(_nb.next_arrow.position + _nb.next_arrow.size * 0.5)
	_check(_nb.page_index() == 1, "ileri okuna tıklama çevirdi")
	await _click(_nb.prev_arrow.position + _nb.prev_arrow.size * 0.5)
	_check(_nb.page_index() == 0, "geri okuna tıklama çevirdi")
	_nb.close()

	# Gece geçişi: 2. gecenin notları yeni sayfada; açık hâli asıl notun altında.
	_memory.set_flag("gece", 2)
	var main: Array = _memory.get_flag(GFNotes.KEY_MAIN)
	main.append("p2_1")
	_memory.set_flag(GFNotes.KEY_MAIN, main)
	_memory.set_flag(GFNotes.KEY_SIDE, ["k1_1", "k2_1"])
	_memory.set_flag(GFNotes.KEY_OPEN, ["p2_1"])
	var old_polaroids := s.night_polaroids
	s.night_polaroids = {2: s.icon_texture}
	var night1_pages := pages.size()
	_nb.open()
	await _frames(3)
	_check(_nb.page_count() == night1_pages + 1 and _nb.page_index() == night1_pages and _nb.page_night() == 2,
		"2. gece: yeni sayfa, defter onunla açıldı")
	_check(_nb.night_title.text == "2. GECE", "başlık: %s" % _nb.night_title.text)
	_check(_nb.page_texts(true) == ["İkinci gecenin notu."] and _nb.page_texts(false) == ["TEST_KENAR_P2"],
		"2. gecenin sayfasında sadece 2. gecenin notları (%s / %s)" % [_nb.page_texts(true), _nb.page_texts(false)])
	_check(_nb.page_open_texts(true) == ["Açık hâli: kutular kapının yanında."], "açık hâli asıl notun altında, ayrı not değil")
	var b2: VBoxContainer = _nb.left_page.get_child(0)
	var main_lbl: RichTextLabel = _nb._block_label(b2, 0)
	var open_lbl: RichTextLabel = _nb._block_label(b2, 1)
	_check(open_lbl.get_theme_color(&"default_color") == s.open_color
		and open_lbl.get_theme_font_size(&"normal_font_size") == s.open_font_size, "açık hâli .tres'teki renk ve boyutta")
	_check(b2.get_child(1).get_child(0).get_child_count() == 0, "açık hâlinin başında nokta yok")
	_check(open_lbl.global_position.x == main_lbl.global_position.x
		and open_lbl.global_position.y == main_lbl.global_position.y + main_lbl.size.y + s.open_gap,
		"açık hâli notla aynı hizada, hemen altında")
	_check(_nb.polaroid.visible and _nb.polaroid.texture == s.icon_texture, "2. gecenin polaroidi görünüyor")
	_check(_nb.night_title.position.x >= _nb.polaroid.position.x + _nb.polaroid.size.x, "başlık polaroidin yanında")
	await _press(&"move_left")
	_check(_nb.page_night() == 1 and _nb.night_title.text == "1. GECE" and not _nb.polaroid.visible,
		"geri: 1. gecenin son sayfası, polaroidi ayarlarda yok (görseldeki kalır)")
	await _press(&"move_right")
	_check(_nb.page_night() == 2, "ileri: yine 2. gece")
	_nb.close()
	s.night_polaroids = old_polaroids

	# 3. gece başı: notu olmayan gecenin de boş bir sayfası var, defter onunla açılır.
	_memory.set_flag("gece", 3)
	_nb.open()
	await _frames(2)
	_check(_nb.page_night() == 3 and _nb.page_texts(true).is_empty() and _nb.night_title.text == "3. GECE",
		"3. gece başı: boş sayfa, başlık 3. GECE")
	_nb.close()
	_nb.load_notes(TEST_NOTES)
	_memory.clear()


## Oyunun gerçek notları: 1. ve 2. gecenin bütün notları ve açık hâlleri açıkken TR ve EN'de hiçbir sayfa taşmıyor.
func _test_real_pages() -> void:
	_check(_nb.load_notes(_nb.settings.data_path), "oyunun notları yüklendi")
	var n: GFNotes = _nb.notes
	var main: Array = []
	var opens: Array = []
	for d in n.main_defs:
		main.append(d["id"])
		if d.has("open"):
			opens.append(d["id"])
	var side: Array = []
	for d in n.side_defs:
		side.append(d["id"])
	change_scene_to_file(ROOM)
	await scene_changed
	await _frames(3)
	(current_scene as GFRoom).dialog_box.close()
	for locale in ["tr", "en"]:
		TranslationServer.set_locale(locale)
		_memory.clear()
		_memory.set_flag("gece", 2)
		_memory.set_flag(GFNotes.KEY_MAIN, main)
		_memory.set_flag(GFNotes.KEY_SIDE, side)
		_memory.set_flag(GFNotes.KEY_OPEN, opens)
		_nb.open()
		await _frames(3)
		var pages := await _walk_pages("gerçek notlar %s" % locale)
		var count := 0
		var nights: Array = []
		for p: Array in pages:
			count += p[1].size() + p[2].size()
			if not nights.has(p[0]):
				nights.append(p[0])
		_check(_nb.page_index() == _nb.page_count() - 1, "%s: son sayfa 2. gecenin" % locale)
		_nb.turn_page(-_nb.page_count())
		await _frames(3)
		var gaps_ok: bool = _nb.left_page.get_child_count() > 1
		for page: VBoxContainer in [_nb.left_page, _nb.right_page]:
			for k in page.get_child_count() - 1:
				var a: Control = page.get_child(k)
				var b: Control = page.get_child(k + 1)
				gaps_ok = gaps_ok and b.position.y == a.position.y + a.size.y + _nb.settings.note_gap
		_check(gaps_ok, "%s: maddeler arasında %d px boşluk" % [locale, _nb.settings.note_gap])
		_check(count == main.size() + side.size() and nights == [1, 2],
			"%s: %d not, %d sayfa, geceler %s" % [locale, count, pages.size(), nights])
		_nb.close()
	TranslationServer.set_locale("tr")
	_memory.clear()
