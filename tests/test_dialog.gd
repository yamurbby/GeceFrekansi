extends SceneTree
## Headless test: tamirhane diyalog sistemi (sahne geçişleri hariç; onlar test_night1.gd'de).
## Başlangıç düğümü, satır geçişi (E ve Space), seçim gezinme ve seçme, bayrak yazma, başlangıç koşulları (cases,
## eski if_not biçimi), konuşan tarafları ve portresiz radyo, ad etiketi, perde, seçim işareti ve renkleri, sfx.
## Tuşlar: dialog_next (Enter, Keypad Enter, Space, sol tık) ilerler ve seçer; E diyalogda bir şey yapmaz.
## Fare: seçeneğin üstüne gelince seçili olur, tıklayınca seçilir.
## Girdiler gerçek input olayı olarak gönderilir (Input.parse_input_event; fare için Viewport.push_input).
## Çalıştırma: --headless --path . --script res://tests/test_dialog.gd

var _fails := 0
var _room: GFRoom
var _box: GFDialogBox
var _memory: Node


func _check(ok: bool, msg: String) -> void:
	print(("OK   " if ok else "FAIL ") + msg)
	if not ok:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## Bir action'a basıp bırakır ve olayların işlenmesi için birkaç kare bekler.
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


## Gerçek bir klavye tuşuna basıp bırakır (fiziksel tuş kodu).
func _press_key(keycode: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = keycode
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(2)


## Fareyi ekran (640x360) koordinatına götürür.
func _mouse_move(pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	root.push_input(ev, true)
	await _frames(2)


## Ekran koordinatında sol tıklar.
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


func _go_to(x: float) -> void:
	_room.player.position.x = x
	await _frames(2)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Bir hata testi takılı bırakırsa 30 sn sonra başarısız olarak kapat.
	create_timer(30.0).timeout.connect(func() -> void:
		print("FAIL zaman aşımı")
		quit(1))
	_memory = root.get_node("GFMemory")
	_memory.clear()
	root.get_node("GFFlow").reset()
	_room = load("res://scenes/interiors/tamirhane.tscn").instantiate()
	root.add_child(_room)
	await _frames(2)
	_box = _room.dialog_box
	var s: GFDialogSettings = _box.settings
	_check(not _box.is_open(), "başta diyalog kapalı")

	# --- Usta: ilk kez -> giris_1
	await _go_to(1530)
	_check(_room.hint.visible, "usta ipucu görünüyor")
	await _press(&"interact")
	var end := Time.get_ticks_msec() + 3000
	while not _box.is_open() and Time.get_ticks_msec() < end:
		await process_frame
	_check(_room.player.position.x == 1530.0, "ipucu aralığında: yürümeden yerinde konuşuyor")
	_check(_box.is_open() and _box.current_node_id() == "giris_1", "usta ilk başlangıç giris_1 (%s)" % _box.current_node_id())
	_check(not _room.hint.visible, "diyalog açıkken ipucu gizli")
	_check(_box.dim.visible and _box.dim.color == s.dim_color and _box.dim.size == Vector2(640, 360), "perde tam ekran, ayardaki renkte")
	_check(_box.name_tag.text == "NAME_USTA" and _box.name_tag.tr(_box.name_tag.text) == "Usta", "ad: Usta")
	_check(_box.name_tag.position.x == _box.box.position.x + s.name_tag_offset_x, "ad etiketi kutunun sol kenarından %d px içeride" % s.name_tag_offset_x)
	_check(_box.name_tag.position.y + _box.name_tag.size.y == _box.box.position.y, "ad etiketinin alt kenarı kutunun üst kenarında (%s)" % _box.name_tag.position)
	var tag_style := _box.name_tag.get_theme_stylebox(&"normal") as StyleBoxFlat
	_check(tag_style != null and tag_style.bg_color == s.name_tag_color, "ad etiketi pembe zeminde")
	_check(_box.text_label.tr(_box.text_label.text) == "Bir dakika.", "metin: Bir dakika.")
	_check(_box.text_label.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT, "konuşma metni sola hizalı")
	_check(_box.portrait_left.visible and not _box.portrait_right.visible, "usta portresi solda, sağ gizli")
	_check(_box.portrait_left.position == Vector2(0, _box.box.position.y - _box.portrait_left.size.y), "sol portre ekran kenarında, kutunun üstüne oturuyor")
	_check(_box.box.position == Vector2(0, 264) and _box.box.size == Vector2(640, 96), "kutu 640x96 altta")

	# Diyalog açıkken yürüyemez
	var x_before := _room.player.position.x
	Input.action_press(&"move_right")
	await _frames(10)
	Input.action_release(&"move_right")
	_check(_room.player.position.x == x_before, "diyalog açıkken yürümüyor")

	# Tuş atamaları
	var next_events := InputMap.action_get_events(&"dialog_next")
	var keys: Array[int] = []
	var has_left_click := false
	for e in next_events:
		if e is InputEventKey:
			keys.append(e.physical_keycode)
		elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			has_left_click = true
	_check(KEY_ENTER in keys and KEY_KP_ENTER in keys and KEY_SPACE in keys and has_left_click and next_events.size() == 4,
		"dialog_next: Enter, Keypad Enter, Space, sol tık")

	# E diyalogda bir şey yapmaz; Space ve Enter ile sonraki satır -> seçim
	await _press(&"interact")
	_check(_box.current_node_id() == "giris_1", "diyalogda E bir şey yapmıyor")
	await _press_key(KEY_SPACE)
	_check(_box.current_node_id() == "giris_2", "Space -> giris_2")
	await _press_key(KEY_ENTER)
	_check(_box.current_node_id() == "giris_secim", "Enter -> giris_secim")
	_check(_box.choices_box.visible and not _box.text_label.visible, "seçenekler görünüyor, metin gizli")
	_check(_box.choice_count() == 3, "3 seçenek")
	_check(_box.name_tag.tr(_box.name_tag.text) == "Sen", "ad: Sen")
	_check(_box.portrait_right.visible and not _box.portrait_left.visible, "oyuncu portresi sağda, sol gizli")
	_check(is_equal_approx(_box.portrait_right.position.x + _box.portrait_right.size.x, 640.0), "sağ portre sağ kenara yaslı")
	_check(_box.selected_choice() == 0, "ilk seçenek seçili")
	await _press(&"dialog_down")
	await _press(&"dialog_down")
	_check(_box.selected_choice() == 2, "S/↓ ile 3. seçenek")
	await _press(&"dialog_down")
	_check(_box.selected_choice() == 2, "altta durur")
	await _press(&"dialog_up")
	_check(_box.selected_choice() == 1, "W/↑ ile 2. seçenek")
	for i in _box.choice_count():
		var row := _box.choice_row(i)
		var marker: Label = row["marker"]
		var text: Label = row["text"]
		var want := s.choice_selected_color if i == 1 else s.choice_color
		var marker_alpha := 1.0 if i == 1 else 0.0
		_check(marker.text == s.choice_marker and marker.self_modulate.a == marker_alpha,
			"seçenek %d işaret '%s' görünürlük %.0f" % [i, marker.text, marker.self_modulate.a])
		_check(text.get_theme_color(&"font_color") == want and marker.get_theme_color(&"font_color") == want,
			"seçenek %d rengi %s" % [i, "pembe" if i == 1 else "gri"])
	var x0: float = _box.choice_row(0)["text"].position.x
	var x1: float = _box.choice_row(1)["text"].position.x
	_check(x0 == x1 and x0 > 0.0, "seçenek metinleri hizalı (x=%.0f)" % x0)
	await _press(&"interact")
	_check(_box.current_node_id() == "giris_secim", "seçimde E bir şey yapmıyor")
	# Fare
	var row2: Control = _box.choice_row(2)["row"]
	await _mouse_move(row2.get_global_rect().get_center())
	_check(_box.selected_choice() == 2, "fare 3. seçeneğin üstünde -> seçili")
	_check(_box.choice_row(2)["text"].get_theme_color(&"font_color") == s.choice_selected_color, "üstüne gelinen seçenek pembe")
	var below_rows := Vector2(320, _box.box.position.y + _box.box.size.y - 2)
	_check(_box.choice_row(2)["row"].get_global_rect().end.y < below_rows.y, "tıklama noktası seçeneklerin dışında")
	await _mouse_click(below_rows)
	_check(_box.current_node_id() == "giris_secim", "seçim düğümünde seçenek dışına tıklama bir şey yapmıyor")
	var row1: Control = _box.choice_row(1)["row"]
	await _mouse_click(row1.get_global_rect().get_center())
	_check(_box.current_node_id() == "giris_b", "2. seçeneğe tıklayınca -> giris_b")
	await _mouse_click(Vector2(320, _box.box.position.y + 20))
	_check(_box.current_node_id() == "giris_3", "metin düğümünde kutuya tıklayınca -> giris_3")
	_box.close()
	await _frames(2)
	_check(not _box.is_open() and not _box.visible, "kapandı, perde (kutunun katmanı) gizlendi")
	_check(_room.hint.visible and _room.player.movement_enabled, "kapanınca ipucu ve yürüme geri geldi")

	# --- Başlangıç koşulları (cases ve else)
	var d: GFDialogue = _room._dialogue
	_memory.clear()
	_check(d.start_node_for("usta", _memory) == "giris_1", "usta: bayrak yok -> giris_1")
	_memory.set_flag("usta_giris_bitti", true)
	_check(d.start_node_for("usta", _memory) == "usta_tekrar", "usta: giriş bitti, karar yok -> usta_tekrar (else)")
	_memory.set_flag("usta_karar_bitti", true)
	_check(d.start_node_for("usta", _memory) == "usta_sonra", "usta: karar bitti -> usta_sonra")
	_memory.clear()
	_check(d.start_node_for("alet_panosu", _memory) == "alet_1", "düz başlangıç alet_1")
	# İncelemeler: usta_ilk_konusma_bitti'den önce sadece iç ses, sonra Usta da konuşur
	var once := {"ilan_panosu": "afis_once", "radyo": "radyo_once", "takvim": "takvim_once",
		"mavi_araba": "mavi_once", "dolap": "dolap_once", "giris_kapisi": "kapi_1"}
	for id: String in once:
		_check(d.start_node_for(id, _memory) == once[id], "önce: %s -> %s" % [id, once[id]])
	_memory.set_flag("usta_ilk_konusma_bitti", true)
	var after := {"ilan_panosu": "afis_1", "radyo": "radyo_1", "takvim": "takvim_1",
		"mavi_araba": "mavi_1", "dolap": "dolap_1", "giris_kapisi": "kapi_battaniye"}
	for id: String in after:
		_check(d.start_node_for(id, _memory) == after[id], "sonra: %s -> %s" % [id, after[id]])
	_memory.set_flag("usta_araba_soruldu", true)
	_check(d.start_node_for("ilan_panosu", _memory) == "afis_araba_1", "araba soruldu: afişin uzun sürümü")
	_memory.set_flag("usta_araba_soruldu", false)
	_check(d.start_node_for("ilan_panosu", _memory) == "afis_1", "araba sorulmadı (false): kısa sürüm")
	_memory.set_flag("battaniye_alindi", true)
	_check(d.start_node_for("dolap", _memory) == "dolap_alindi", "battaniye alındı: dolap_alindi")
	# Veda: usta_giris'e göre üç dal; her dal 4 satır, son satır araba_ici'ne geçip radyoya (kapanis_2) sürer.
	var veda := {
		"isik": ["G1_VEDA_SAG_OL", "G1_VEDA_PARCA", "G1_VEDA_ISIK", "G1_VEDA_UNUTURUM"],
		"uyumuyor": ["G1_VEDA_SAG_OL", "G1_VEDA_PARCA_ERKEN", "G1_VEDA_SEN_UYUYOR", "G1_USTA_UYUMAM"],
		"saat": ["G1_VEDA_SAG_OL", "G1_VEDA_PARCA_ERKEN", "G1_VEDA_SORU_YOK", "G1_VEDA_YETERINCE"],
	}
	var speakers := ["oyuncu", "usta", "oyuncu", "usta"]
	for v: String in veda:
		_memory.set_flag("usta_giris", v)
		var id := "veda_%s_1" % v
		_check(d.start_node_for("giris_kapisi", _memory) == id, "usta_giris %s -> %s" % [v, id])
		var texts: Array = []
		var who: Array = []
		var last: Dictionary = {}
		while not id.is_empty():
			last = d.get_node_data(id)
			texts.append(last["text"])
			who.append(last["speaker"])
			id = String(last["next"]) if last["next"] != "kapanis_2" else ""
		_check(texts == veda[v] and who == speakers, "veda %s: satırlar ve konuşanlar (%s)" % [v, texts])
		_check(last["next"] == "kapanis_2" and last["action"] == {"type": "fade_to", "target": "araba_ici", "start": null},
			"veda %s: son satır araba_ici'ne geçip radyoya sürüyor" % v)
	_check(_box.tr("G1_USTA_YARIN_GECE") == "G1_USTA_YARIN_GECE", "G1_USTA_YARIN_GECE çeviri tablosunda yok")
	_check(d.get_node_data("dolap_1")["set"] == {"battaniye_alindi": true}, "dolap_1 battaniye_alindi yazıyor")
	_check(d.get_node_data("karar_5")["set"].get("usta_ilk_konusma_bitti") == true, "battaniye satırı usta_ilk_konusma_bitti yazıyor")
	var radio_c: Dictionary = d.get_node_data("sinyal_secim")["choices"][2]
	_check(radio_c["text"] == "G1_SEC_HAL" and radio_c["set"] == {"usta_radyo": "hal_sordu"}, "radyo C: hal_sordu")
	var giris: Array = d.get_node_data("giris_secim")["choices"]
	_check(giris[0]["set"] == {"usta_giris": "isik"} and giris[1]["set"] == {"usta_giris": "uyumuyor"}
		and giris[2]["set"] == {"usta_giris": "saat"}, "giriş seçimi usta_giris yazıyor")
	_memory.clear()
	# Eski biçim
	var old := GFDialogue.new()
	old._starts = {"x": {"if_not": "f", "start": "a", "else": "b"}}
	_check(old.start_node_for("x", _memory) == "a", "eski biçim: bayrak yok -> start")
	_memory.set_flag("f", true)
	_check(old.start_node_for("x", _memory) == "b", "eski biçim: bayrak var -> else")
	_check(GFDialogue.is_flag_true("saka") and not GFDialogue.is_flag_true(false) and not GFDialogue.is_flag_true(null),
		"bayrak doğruluğu: metin doğru, false/yok yanlış")

	# --- Açıldığı karedeki girdi yok sayılır
	_box.start(d, "afis_1")
	var same_frame := InputEventAction.new()
	same_frame.action = &"dialog_next"
	same_frame.pressed = true
	root.push_input(same_frame)
	_check(_box.current_node_id() == "afis_1", "açıldığı karedeki dialog_next ilk satırı atlatmadı")
	same_frame.pressed = false
	root.push_input(same_frame)
	await _frames(2)
	await _press(&"dialog_next")
	_check(_box.current_node_id() == "afis_2", "sonraki karede dialog_next çalışıyor")
	_box.close()

	# --- Seçenekteki set (klavyeyle seçim: Keypad Enter)
	_memory.clear()
	_box.start(d, "araba_secim2")
	await _frames(2)
	await _press(&"dialog_down")
	await _press_key(KEY_KP_ENTER)
	_check(_box.current_node_id() == "araba_e" and _memory.get_flag("usta_araba_soruldu") == false, "2. seçenek: usta_araba_soruldu = false")

	# --- sfx: araba_e -> sinyal_1 (kontak_radyo)
	var sfx_ids: Array[String] = []
	_box.sfx_requested.connect(func(id: String) -> void: sfx_ids.append(id))
	await _press(&"dialog_next")
	_check(_box.current_node_id() == "sinyal_1" and sfx_ids == ["kontak_radyo"], "sinyal_1 gösterilince sfx kontak_radyo (%s)" % [sfx_ids])

	# --- Radyo: portresiz, ortalı
	await _press(&"dialog_next")
	_check(_box.current_node_id() == "sinyal_2", "-> sinyal_2 (radyo)")
	_check(not _box.portrait_left.visible and not _box.portrait_right.visible, "radyo: portre yok")
	_check(_box.text_label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER, "radyo: metin ortalı")
	_check(_box.name_tag.tr(_box.name_tag.text) == "Radyo", "radyo: ad Radyo")
	await _press(&"dialog_next")
	_check(_box.current_node_id() == "sinyal_3" and _box.text_label.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT,
		"radyodan sonra metin yine sola hizalı")
	_box.close()

	# --- Uzun metin kayması
	_box.start(d, "giris_4")
	await _frames(2)
	var long_text := _box.text_label.tr("G1_OYUNCU_MOTOR")
	_box.text_label.text = long_text + " " + long_text
	await _frames(2)
	_check(_box.text_label.get_line_count() > 1, "uzun metin alt satıra kaydı (%d satır)" % _box.text_label.get_line_count())
	_check(_box.text_label.size.x <= 640 - 16, "metin kutu içinde (genişlik %.0f)" % _box.text_label.size.x)
	_box.close()
	TranslationServer.set_locale("en")
	_check(_box.name_tag.tr("NAME_RADYO") == "Radio" and _box.name_tag.tr("NAME_USTA") == "Mechanic", "en adlar")
	_check(_box.text_label.tr("NIGHT_2_TITLE") == "NIGHT 2", "en gece başlığı")
	TranslationServer.set_locale("tr")

	print("SONUC: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)
