extends SceneTree
## Headless test: tamirhane sahnesini yükler; yürüme, sınır, flip, animasyon, hotspot seçimi ve ipucu etiketini
## (konum, tür metni, kutu) kontrol eder. Usta girişin yakınında (anim_parca_silme); giriş kapısının etiketi sadece
## battaniye_alindi doğruyken görünür ("[E] Arabaya dön"). Kamera yakınlaşmaz, ölü bölgeyle izler, oda kenarlarında
## durur. Usta'nın ipucu aralığında E (ya da tıklama) oyuncuyu hiç yürütmez: yerinde döner, diyalog hemen açılır.
## Aralığın dışından tıklanırsa oyuncu Usta'ya doğru kendi tarafındaki konuşma noktasına yürür (araları en az 20 px).
## Oyuncu asla Usta'dan uzaklaşan yönde yürümez ve öbür tarafına geçmez; konuşurken iki karakter birbirine bakar;
## konuşma bitince Usta başlangıç yönüne ve animasyonuna döner.
## Dolap ve battaniye: Usta'nın ilk konuşmasından önce dolap kapalı (iç ses); sonra E ile oyuncu cabinet_stand_x'e
## yürür, dolaba döner, dolu dolap görünür, battaniye_alma bir kez oynar, take_grab_frame karesinde dolap boşalır,
## sonra iç ses (dolap_1) ve battaniye_alindi; oyuncu battaniyeli yürür/bekler, dolap açık ve boş kalır.
## Çalıştırma: --headless --path . --script res://tests/test_tamirhane.gd

var _fails := 0


func _check(ok: bool, msg: String) -> void:
	print(("OK   " if ok else "FAIL ") + msg)
	if not ok:
		_fails += 1


## Etiket metni (anahtar ve çevirisi); ekranda hotspot üst kenarının ortasına ortalanmış (kamera dahil), alt kenarı
## hint_gap üstünde, tam piksel konumda mı.
func _check_hint(room: GFRoom, key: String, text_tr: String, center_x: float, top: float) -> void:
	var h: Label = room.hint
	var anchor := root.get_canvas_transform() * Vector2(center_x, top)
	center_x = anchor.x
	top = anchor.y
	_check(h.visible and h.text == key, "etiket anahtarı %s" % h.text)
	_check(h.tr(h.text) == text_tr, "etiket metni '%s'" % h.tr(h.text))
	_check(h.position == h.position.round(), "tam piksel %s" % h.position)
	_check(absf(h.position.x + h.size.x * 0.5 - center_x) <= 0.5, "yatay orta x=%.1f (beklenen %.1f)" % [h.position.x + h.size.x * 0.5, center_x])
	_check(absf(h.position.y + h.size.y - (top - room.settings.hint_gap)) <= 0.5, "alt kenar y=%.1f (beklenen %.1f)" % [h.position.y + h.size.y, top - room.settings.hint_gap])
	_check(h.size.x > 0.0 and h.size.y > 0.0, "etiket boyutu %s" % h.size)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var memory := root.get_node("GFMemory")
	memory.clear()
	var room: GFRoom = load("res://scenes/interiors/tamirhane.tscn").instantiate()
	root.add_child(room)
	await _frames(2)
	var p: GFRoomPlayer = room.player
	var spr: AnimatedSprite2D = p.sprite
	_check(p.position == Vector2(1640, 352), "spawn %s" % p.position)
	_check(spr.flip_h, "spawn sola bakıyor")
	_check(spr.animation == &"bekleme" and spr.is_playing(), "bekleme oynuyor")
	_check(spr.sprite_frames.get_frame_count(&"yurume") == 8, "yurume 8 kare")
	_check(spr.sprite_frames.get_frame_count(&"bekleme") == 4, "bekleme 4 kare")
	_check(room.npc.position == Vector2(1530, 352) and room.npc.is_playing() and not room.npc.flip_h, "usta girişin yakınında, oynuyor, sağa bakıyor")
	_check(room.npc.animation == &"parca_silme" and room.npc.sprite_frames.get_frame_count(&"parca_silme") == 4, "usta tezgah pozunda (parca_silme)")
	_check(room.npc.offset == Vector2(-45, -161), "usta feet offset %s" % room.npc.offset)
	var view_left := 1640.0 - 320.0
	_check(room.npc.position.x - 45.0 >= view_left, "usta ilk ekranda (sol kenar %.0f)" % view_left)
	_check(room.camera.limit_right == 1811 and room.camera.limit_bottom == 360, "kamera sınırları")
	# 1640 dolap aralığında (1590-1648, üst kenar 138), tür incele
	_check(room._current.get("id") == "dolap" and room.hint.visible, "dolap ipucu görünüyor")
	_check_hint(room, "HINT_INSPECT", "[E] İncele", 1619.0, 138.0)
	_check(room._find_hotspot(1260).get("id") == "radyo", "çakışmada radyo")
	_check(room._find_hotspot(1450).get("id") == "cay", "çakışmada cay")
	_check(room._find_hotspot(670).get("id") == "mavi_araba", "670 artık mavi araba")
	_check(room._find_hotspot(1530).get("id") == "usta", "çakışmada usta (alet_panosu içinde)")
	_check(room._find_hotspot(1574).get("id") == "usta", "1574 Usta (alet panosunun içinde, daha dar)")
	_check(room._find_hotspot(1580).get("id") == "usta", "1580 Usta (ipucu aralığı 1409-1651)")
	_check(room._find_hotspot(1610).get("id") == "dolap", "1610 dolap (merkezi Usta'dan yakın)")
	_check(room._find_hotspot(1405).is_empty(), "1405 boş (takvim 1402'de bitiyor, Usta 1409'da başlıyor)")
	_check(room._find_hotspot(1420).get("id") == "alet_panosu", "1420 alet panosu (merkezi Usta'dan yakın)")
	_check(room._find_hotspot(1100).is_empty(), "1100'de hotspot yok")
	var box := room.hint.get_theme_stylebox(&"normal") as StyleBoxFlat
	_check(box != null and box.bg_color == room.settings.hint_bg_color, "kutu rengi ayardan")
	_check(box != null and box.content_margin_left == 2 and box.content_margin_top == 1, "kutu kenar boşluğu ayardan")
	# Usta: 1485-1575 (±45 px), üst kenar 190, tür konus
	p.position.x = 1530
	await _frames(2)
	_check_hint(room, "HINT_TALK", "[E] Konuş", 1530.0, 190.0)
	TranslationServer.set_locale("en")
	_check(room.hint.tr(room.hint.text) == "[E] Talk", "en: [E] Talk")
	TranslationServer.set_locale("tr")
	# Giriş kapısı (1660-1800, üst kenar 82): battaniye alınmadan etiket yok, alınınca "[E] Arabaya dön"
	p.position.x = 1730
	await _frames(2)
	_check(room._current.get("id") == "giris_kapisi" and not room.hint.visible, "battaniye yokken kapıda etiket yok")
	memory.set_flag("battaniye_alindi", true)
	room._current = {}
	await _frames(2)
	_check_hint(room, "HINT_BACK_TO_CAR", "[E] Arabaya dön", 1730.0, 82.0)
	TranslationServer.set_locale("en")
	_check(room.hint.tr(room.hint.text) == "[E] Back to the car", "en: [E] Back to the car")
	TranslationServer.set_locale("tr")
	memory.clear()
	p.position.x = 1640
	await _frames(2)

	Input.action_press(&"move_right")
	await _frames(30)
	_check(p.position.x > 1640 and not spr.flip_h and spr.animation == &"yurume", "sağa yürüyor x=%.1f" % p.position.x)
	_check(spr.offset == Vector2(-38, -153), "yurume feet offset %s" % spr.offset)
	Input.action_release(&"move_right")
	p.position.x = 1805
	Input.action_press(&"move_right")
	await _frames(30)
	Input.action_release(&"move_right")
	_check(p.position.x == 1810, "sağ sınır x=%.1f" % p.position.x)
	p.position.x = 15
	Input.action_press(&"move_left")
	await _frames(30)
	_check(p.position.x == 10 and spr.flip_h, "sol sınır ve flip x=%.1f" % p.position.x)
	Input.action_release(&"move_left")
	await _frames(2)
	_check(spr.animation == &"bekleme" and spr.flip_h, "durunca bekleme, yön korunuyor")
	_check(p.position.y == 352, "y sabit")
	p.position.x = 1100
	await _frames(2)
	_check(not room.hint.visible, "1100'de ipucu gizli")

	await _test_camera(room)
	await _test_talk_point(room, memory)
	await _test_blanket(room, memory)
	room.queue_free()
	await _frames(2)
	await _test_blanket_restart(memory)

	print("SONUC: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


func _press(action: StringName) -> void:
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(2)


func _click(pos: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	root.push_input(move, true)
	await _frames(1)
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


func _view_left(room: GFRoom) -> Vector2:
	return room.camera.view_left_top()


## Kamera kendi hızıyla yerine otursun diye bekler.
func _settle(room: GFRoom) -> void:
	var last := Vector2(-1, -1)
	var still := 0
	var end := Time.get_ticks_msec() + 4000
	while still < 20 and Time.get_ticks_msec() < end:
		await process_frame
		still = still + 1 if room.camera.position == last else 0
		last = room.camera.position


func _test_camera(room: GFRoom) -> void:
	var cam := room.camera
	var p := room.player
	_check(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter") == 0, "doku filtresi nearest")
	_check(cam.is_current() and cam.zoom == Vector2.ONE, "kamera yakınlaşmıyor (1.0)")
	_check(cam.view_size() == Vector2(640, 360), "görünen alan 640x360")
	_check(room.hint.get_parent() is CanvasLayer, "ipucu etiketi arayüz katmanında (yakınlaşmadan etkilenmez)")
	_check(room.dialog_box is CanvasLayer, "diyalog kutusu arayüz katmanında")
	# Sağ kenar
	p.position.x = 1810
	await _settle(room)
	var lt := _view_left(room)
	_check(lt == Vector2(1171, 0), "sağ kenarda duruyor (%s)" % lt)
	# Sol kenar
	p.position.x = 10
	await _settle(room)
	lt = _view_left(room)
	_check(lt == Vector2(0, 0), "sol kenarda duruyor (%s)" % lt)
	# Ortada: ölü bölge ve yumuşak takip
	p.position.x = 900
	await _settle(room)
	var center := cam.position.x
	_check(absf(center - 900.0) <= room.settings.camera_dead_zone + 4.0, "oyuncuyu izliyor (merkez %.0f)" % center)
	p.position.x = center + 20.0
	await _frames(20)
	_check(cam.position.x == center, "ölü bölgede kamera kıpırdamıyor")
	var lefts := {}
	var on_grid := true
	var max_jump := 0.0
	var prev := cam.position.x
	Input.action_press(&"move_right")
	for i in 90:
		await process_frame
		var l := _view_left(room).x
		on_grid = on_grid and l == roundf(l) and _view_left(room).y == 0.0
		max_jump = maxf(max_jump, absf(cam.position.x - prev))
		prev = cam.position.x
		lefts[l] = true
	Input.action_release(&"move_right")
	_check(lefts.size() > 2, "yürürken kamera kayıyor (%d farklı konum)" % lefts.size())
	_check(on_grid, "kamera konumu hep tam piksel")
	_check(max_jump <= 4.0, "kamera yumuşak kayıyor (bir karede en çok %.0f px)" % max_jump)
	var origin := root.get_canvas_transform().origin
	_check((origin - origin.round()).length() < 0.01, "ekran kayması tam piksel (%s)" % origin)


func _test_talk_point(room: GFRoom, memory: Node) -> void:
	var p := room.player
	var box := room.dialog_box
	memory.clear()
	# E: Usta'nın solunda (1520) -> sol taraftaki konuşma noktası 1439'a yürü, Usta'ya dön, sonra diyalog
	# Noktalar birbirine bakan sprite'ların görünen kenarlarından (flip dahil) hesaplanır; ikisinde de aralarında tam
	# talk_gap (24) kalır: sol 1439, sağ 1621.
	var talk: Dictionary = room._hotspot_by_id("usta")
	var npc_w := GFRoom.visible_width(room.npc.sprite_frames, room.npc.animation)
	var player_w := GFRoom.visible_width(p.sprite.sprite_frames, GFRoomPlayer.ANIM_IDLE)
	_check(npc_w == 64.0 and player_w == 60.0, "görünen genişlikler: Usta %.0f, oyuncu %.0f" % [npc_w, player_w])
	_check(talk["talk_left"] == 1439.0 and talk["talk_right"] == 1621.0, "konuşma noktaları sol %.0f, sağ %.0f (beklenen 1439, 1621)" % [talk["talk_left"], talk["talk_right"]])
	_check(room.talk_point_for(talk, 1400) == 1439.0 and room.talk_point_for(talk, 1700) == 1621.0, "konuşma noktası oyuncunun tarafında")
	_check(room.talk_point_for(talk, 1530) == 1621.0, "tam Usta'nın x'inde 'taraf' (sağ) kullanılıyor")
	_check(talk["x_min"] == 1439.0 - 30.0 and talk["x_max"] == 1621.0 + 30.0, "ipucu aralığı noktaların 30 px dışı (%.0f-%.0f)" % [talk["x_min"], talk["x_max"]])
	p.position.x = 1520
	await _frames(3)
	_check(room._current.get("id") == "usta", "1520 Usta'nın ipucu aralığında")
	await _press(&"interact")
	_check(box.is_open() and not p.is_walking_to_target() and box.current_node_id() == "giris_1", "E (aralıkta): yürümeden giris_1 hemen açıldı")
	_check(p.position.x == 1520.0 and not p.is_facing_left() and not p.sprite.flip_h, "yerinde Usta'ya dönük (x=%.0f)" % p.position.x)
	box.close()
	await _frames(2)
	# Tıklama: uzaktan Usta'ya tıkla
	p.position.x = 1350
	await _settle(room)
	var usta_screen := root.get_canvas_transform() * Vector2(1530, 300)
	await _click(usta_screen)
	_check(p.is_walking_to_target() and not box.is_open(), "Usta'ya tıklandı: yürüyor")
	var ok := await _wait_until(func() -> bool: return box.is_open(), 6.0)
	_check(ok and p.position.x == 1439.0 and not p.is_facing_left(), "tıklama: konuşma noktasına yürüdü ve döndü")
	_check(_visible_gap(p.sprite, room.npc) >= 20.0, "tıklamayla da en az 20 px boşluk")
	box.close()
	await _frames(2)
	await _test_talk_sides(room)
	# Eşya: dolaba tıkla -> ortasına (1619) yürü, sonra aç
	p.position.x = 1450
	await _settle(room)
	await _click(root.get_canvas_transform() * Vector2(1619, 250))
	ok = await _wait_until(func() -> bool: return box.is_open(), 6.0)
	_check(ok and box.current_node_id() == "dolap_once" and absf(p.position.x - 1619.0) < 0.01, "dolaba tıklama: ortasına yürüyüp açtı")
	box.close()
	await _frames(2)
	# Eşyada E hemen açar
	p.position.x = 1619
	await _frames(3)
	await _press(&"interact")
	_check(box.is_open() and box.current_node_id() == "dolap_once", "eşyada E hemen açıyor")
	box.close()
	await _frames(2)


## Usta'nın solundan ve sağından konuşma. (a) İpucu aralığında (en yakın mesafe = konuşma noktası 1439/1621 ile
## aralığın sınırı 1409/1651 arası ve daha yakını) konuşma başlayınca x değişmez. (b) Hiçbir durumda oyuncu Usta'dan
## uzaklaşan yönde hareket etmez, öbür tarafına geçmez. (c) Uzaktan tıklayınca konuşma noktasında durur.
## Her durumda iki karakter birbirine bakar; konuşma bitince Usta başlangıç yönüne ve animasyonuna döner.
func _test_talk_sides(room: GFRoom) -> void:
	var p := room.player
	var npc_x := room.npc.position.x
	# Konuşma noktalarında E mevcut çakışma kuralıyla Usta'yı değil yanındaki eşyayı seçer (merkezi daha yakın).
	p.position.x = 1439
	await _frames(3)
	_check(room._current.get("id") == "cay", "1439'da E çayı seçiyor (çakışma kuralı); Usta tıklamayla denenir")
	p.position.x = 1621
	await _frames(3)
	_check(room._current.get("id") == "dolap", "1621'de E dolabı seçiyor (çakışma kuralı); Usta tıklamayla denenir")
	# [başlangıç x, beklenen bitiş x, "e" ya da "click", 20 px boşluk beklenir mi, açıklama]
	var cases := [
		[1409.0, 1409.0, "e", true, "solda ipucu sınırı (1409), E: yürümüyor"],
		[1439.0, 1439.0, "click", true, "solda en yakın mesafe (1439), tıklama: yürümüyor"],
		[1500.0, 1500.0, "e", false, "solda mesafeden yakın (1500), E: geri adım yok, yürümüyor"],
		[1651.0, 1651.0, "e", true, "sağda ipucu sınırı (1651), E: yürümüyor"],
		[1621.0, 1621.0, "click", true, "sağda en yakın mesafe (1621), tıklama: yürümüyor"],
		[1580.0, 1580.0, "e", false, "sağda mesafeden yakın (1580), E: geri adım yok, yürümüyor"],
		[1350.0, 1439.0, "click", true, "solda uzak (1350), tıklama: 1439'a yürüyor"],
		[1100.0, 1439.0, "click", true, "solda çok uzak (1100), tıklama: 1439'a yürüyor"],
		[1700.0, 1621.0, "click", true, "sağda uzak (1700), tıklama: 1621'e yürüyor"],
		[1800.0, 1621.0, "click", true, "sağda çok uzak (1800), tıklama: 1621'e yürüyor"],
	]
	for c in cases:
		var start: float = c[0]
		var expected: float = c[1]
		var label: String = c[4]
		var start_side := signf(start - npc_x)
		p.position.x = start
		await _settle(room)
		if c[2] == "e":
			_check(room._current.get("id") == "usta", "%s: E için Usta seçili" % label)
			await _press(&"interact")
		else:
			await _click(root.get_canvas_transform() * Vector2(npc_x, 300))
		var crossed := false
		var moved_away := false
		var walked := false
		var last := absf(start - npc_x)
		var end := Time.get_ticks_msec() + 8000
		while true:
			var d := absf(p.position.x - npc_x)
			moved_away = moved_away or d > last
			last = d
			crossed = crossed or signf(p.position.x - npc_x) != start_side
			walked = walked or p.position.x != start
			if room.dialog_box.is_open() or Time.get_ticks_msec() > end:
				break
			await process_frame
		_check(room.dialog_box.is_open() and room.dialog_box.current_node_id() == "giris_1", "%s: Usta'nın diyaloğu açıldı" % label)
		_check(not moved_away, "%s: Usta'dan uzaklaşan yönde hiç hareket etmedi" % label)
		_check(not crossed and signf(p.position.x - npc_x) == start_side, "%s: Usta'nın öbür tarafına geçmedi" % label)
		_check(p.position.x == expected, "%s: x=%.0f (beklenen %.0f)" % [label, p.position.x, expected])
		if start == expected:
			_check(not walked, "%s: x hiç değişmedi" % label)
		var player_left := p.position.x > npc_x
		_check(p.is_facing_left() == player_left and p.sprite.flip_h == player_left, "%s: oyuncu Usta'ya bakıyor" % label)
		_check(room.npc.flip_h == (not player_left), "%s: Usta oyuncuya bakıyor" % label)
		if c[3]:
			var gap := _visible_gap(p.sprite, room.npc)
			_check(gap >= 20.0, "%s: aralarında en az 20 px boşluk (%.0f)" % [label, gap])
		room.dialog_box.close()
		await _frames(2)
		_check(not room.npc.flip_h and room.npc.animation == &"parca_silme" and room.npc.is_playing() 			and room.npc.offset == Vector2(-45, -161), "%s: konuşma bitince Usta başlangıç yönünde ve pozunda" % label)


## Bir AnimatedSprite2D'nin şu anki animasyonunun bütün karelerinde şeffaf olmayan piksellerinin dünyadaki yatay
## aralığı (flip ve offset dahil).
func _visible_world_span(spr: AnimatedSprite2D) -> Vector2:
	var span := GFRoom.visible_span(spr.sprite_frames, spr.animation)
	var w := float(spr.sprite_frames.get_frame_texture(spr.animation, 0).get_width())
	if spr.flip_h:
		span = Vector2(w - span.y, w - span.x)
	var left := spr.global_position.x + spr.offset.x
	return Vector2(left + span.x, left + span.y)


## İki karakterin görünen sprite'ları arasındaki yatay boşluk (üst üste biniyorsa negatif).
func _visible_gap(a: AnimatedSprite2D, b: AnimatedSprite2D) -> float:
	var sa := _visible_world_span(a)
	var sb := _visible_world_span(b)
	return maxf(sb.x - sa.y, sa.x - sb.y)


## Battaniye alma akışı (aynı oda örneğinde).
func _test_blanket(room: GFRoom, memory: Node) -> void:
	var p := room.player
	var s := room.settings
	var box := room.dialog_box
	if box.is_open():
		box.close()
		await _frames(2)
	memory.clear()
	_check(not room.cabinet.visible, "konuşmadan önce açık dolap görünmüyor")
	_check(room.cabinet.position == Vector2(1581, 138), "açık dolabın sol üst köşesi (1581, 138) (%s)" % room.cabinet.position)
	p.position.x = 1619
	await _frames(2)
	await _press(&"interact")
	_check(box.is_open() and box.current_node_id() == "dolap_once" and not room.cabinet.visible, "önce: dolap_once, dolap kapalı")
	_check(p.position.x == 1619 and p.carry_item == GFRoomPlayer.CARRY_NONE, "önce: yürümedi, battaniye yok")
	box.close()
	await _frames(2)

	memory.set_flag("usta_ilk_konusma_bitti", true)
	p.position.x = 1640
	await _frames(2)
	await _press(&"interact")
	_check(room.is_taking() and not box.is_open(), "E: alma başladı, diyalog henüz açılmadı")
	var ok := await _wait_until(func() -> bool: return room._taking, 3.0)
	_check(ok and p.position.x == s.cabinet_stand_x, "durma noktasına yürüdü (x=%.0f)" % p.position.x)
	_check(not p.is_facing_left() and not p.sprite.flip_h, "dolaba dönük (sağa)")
	_check(room.cabinet.visible and room.cabinet.texture == room._cabinet_full, "dolu dolap görünüyor (kapı açık)")
	_check(p.sprite.animation == GFRoomPlayer.ANIM_TAKE and p.sprite.frame == 0, "battaniye_alma 0. karede başladı")
	_check(p.sprite.offset == Vector2(-62, -152), "battaniye_alma ayak offset'i %s" % p.sprite.offset)
	_check(not room.hint.visible, "alma sürerken ipucu gizli")
	Input.action_press(&"move_left")
	await _frames(3)
	Input.action_release(&"move_left")
	_check(p.position.x == s.cabinet_stand_x and p.sprite.animation == GFRoomPlayer.ANIM_TAKE, "alma sürerken A ile yürümüyor")
	var grab_frame := -1
	var early_empty := false
	var end := Time.get_ticks_msec() + 3000
	while room._taking and Time.get_ticks_msec() < end:
		var empty := room.cabinet.texture == room._cabinet_empty
		if empty and grab_frame < 0:
			grab_frame = p.sprite.frame
		if empty and p.sprite.frame < s.take_grab_frame:
			early_empty = true
		await process_frame
	_check(not room._taking, "alma bitti")
	_check(grab_frame == s.take_grab_frame and not early_empty, "dolap %d. karede boşaldı (%d)" % [s.take_grab_frame, grab_frame])
	await _frames(1)
	_check(box.is_open() and box.current_node_id() == "dolap_1", "sonra iç ses: dolap_1 (%s)" % box.current_node_id())
	_check(memory.get_flag("battaniye_alindi") == true, "battaniye_alindi = true")
	_check(p.carry_item == GFRoomPlayer.CARRY_BLANKET and memory.get_flag("elde_tasinan") == "battaniye" and p.sprite.animation == GFRoomPlayer.ANIM_IDLE_CARRY, "battaniyeli bekleme (%s)" % p.sprite.animation)
	_check(room.cabinet.visible and room.cabinet.texture == room._cabinet_empty, "dolap açık ve boş")
	box.close()
	await _frames(2)
	Input.action_press(&"move_right")
	await _frames(5)
	_check(p.sprite.animation == GFRoomPlayer.ANIM_WALK_CARRY and p.sprite.offset == Vector2(-44, -152), "battaniyeli yürüme (%s)" % p.sprite.animation)
	Input.action_release(&"move_right")
	await _frames(3)
	_check(p.sprite.animation == GFRoomPlayer.ANIM_IDLE_CARRY, "durunca battaniyeli bekleme")
	_check(p.sprite.sprite_frames.get_frame_count(GFRoomPlayer.ANIM_WALK_CARRY) == 8 		and p.sprite.sprite_frames.get_frame_count(GFRoomPlayer.ANIM_IDLE_CARRY) == 4 		and p.sprite.sprite_frames.get_frame_count(GFRoomPlayer.ANIM_TAKE) == 4 		and not p.sprite.sprite_frames.get_animation_loop(GFRoomPlayer.ANIM_TAKE), "kare sayıları 8/4/4, alma döngüsüz")
	p.position.x = 1619
	await _frames(2)
	await _press(&"interact")
	_check(box.is_open() and box.current_node_id() == "dolap_alindi" and p.position.x == 1619, "alındıktan sonra E: dolap_alindi, yürümeden")
	_check(room.cabinet.texture == room._cabinet_empty, "dolap boş kaldı")
	box.close()
	await _frames(2)


## Battaniye alınmışken oda yeniden açılırsa dolap açık ve boş, oyuncu battaniyeli.
func _test_blanket_restart(memory: Node) -> void:
	memory.clear()
	memory.set_flag("usta_ilk_konusma_bitti", true)
	memory.set_flag("battaniye_alindi", true)
	memory.set_flag("elde_tasinan", "battaniye")
	var room: GFRoom = load("res://scenes/interiors/tamirhane.tscn").instantiate()
	root.add_child(room)
	await _frames(2)
	_check(room.cabinet.visible and room.cabinet.texture == room._cabinet_empty, "yeniden açılış: dolap açık ve boş")
	_check(room.player.carry_item == GFRoomPlayer.CARRY_BLANKET and room.player.sprite.animation == GFRoomPlayer.ANIM_IDLE_CARRY, "yeniden açılış: battaniyeli")
	room.queue_free()
	await _frames(2)
	# Sonraki gece: battaniye arabada kaldı (elde yok); dolap kapalı, oyuncu battaniyesiz.
	memory.set_flag("elde_tasinan", "yok")
	memory.set_flag("gece", 2)
	room = load("res://scenes/interiors/tamirhane.tscn").instantiate()
	root.add_child(room)
	await _frames(2)
	_check(not room.cabinet.visible, "2. gece: dolap kapalı")
	_check(room.player.carry_item == GFRoomPlayer.CARRY_NONE and room.player.sprite.animation == GFRoomPlayer.ANIM_IDLE,
		"2. gece: oyuncu battaniyesiz")
	_check(not room.is_take_ready(room._hotspot_by_id("dolap")), "2. gece: dolaptan yeniden battaniye alınmıyor")
	room.queue_free()
	await _frames(2)
	memory.clear()
