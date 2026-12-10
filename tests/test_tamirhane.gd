extends SceneTree
## Headless test: tamirhane sahnesini yükler; yürüme, sınır, flip, animasyon, hotspot seçimi ve ipucu etiketini
## (konum, tür metni, kutu) kontrol eder. Usta girişin yakınında (anim_parca_silme); giriş kapısının etiketi sadece
## battaniye_alindi doğruyken görünür ("[E] Arabaya dön").
## Çalıştırma: --headless --path . --script res://tests/test_tamirhane.gd

var _fails := 0


func _check(ok: bool, msg: String) -> void:
	print(("OK   " if ok else "FAIL ") + msg)
	if not ok:
		_fails += 1


## Etiket metni (anahtar ve çevirisi), yatayda hotspot ortasına ortalanmış, alt kenarı üst kenarın hint_gap üstünde,
## tam piksel konumda mı.
func _check_hint(room: GFRoom, key: String, text_tr: String, center_x: float, top: float) -> void:
	var h: Label = room.hint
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
	_check(room.usta.position == Vector2(1530, 352) and room.usta.is_playing() and not room.usta.flip_h, "usta girişin yakınında, oynuyor, sağa bakıyor")
	_check(room.usta.animation == &"parca_silme" and room.usta.sprite_frames.get_frame_count(&"parca_silme") == 4, "usta tezgah pozunda (parca_silme)")
	_check(room.usta.offset == Vector2(-45, -161), "usta feet offset %s" % room.usta.offset)
	var view_left := 1640.0 - 320.0
	_check(room.usta.position.x - 45.0 >= view_left, "usta ilk ekranda (sol kenar %.0f)" % view_left)
	_check(room.camera.limit_right == 1811 and room.camera.limit_bottom == 360, "kamera sınırları")
	# 1640 dolap aralığında (1590-1648, üst kenar 138), tür incele
	_check(room._current.get("id") == "dolap" and room.hint.visible, "dolap ipucu görünüyor")
	_check_hint(room, "HINT_INSPECT", "[E] İncele", 1619.0, 138.0)
	_check(room._find_hotspot(1260).get("id") == "radyo", "çakışmada radyo")
	_check(room._find_hotspot(1450).get("id") == "cay", "çakışmada cay")
	_check(room._find_hotspot(670).get("id") == "mavi_araba", "670 artık mavi araba")
	_check(room._find_hotspot(1530).get("id") == "usta", "çakışmada usta (alet_panosu içinde)")
	_check(room._find_hotspot(1565).get("id") == "alet_panosu", "1565 alet panosu")
	_check(room._find_hotspot(1100).is_empty(), "1100'de hotspot yok")
	var box := room.hint.get_theme_stylebox(&"normal") as StyleBoxFlat
	_check(box != null and box.bg_color == room.settings.hint_bg_color, "kutu rengi ayardan")
	_check(box != null and box.content_margin_left == 2 and box.content_margin_top == 1, "kutu kenar boşluğu ayardan")
	# Usta: 1500-1560, üst kenar 190, tür konus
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

	print("SONUC: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)
