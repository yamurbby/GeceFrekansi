extends SceneTree
## Headless test: 2. gecenin açılışı, gerçek tuş olaylarıyla.
## Araba içi (giriş gece2): kadran kapalı, cama vurma sesi, Usta dışarıdan seslenir -> dis_tamirhane: araba
## tamirhanenin önünde, Plakçı açık; usta_radyo'ya göre açılış dalı (soru / hal_sordu / saka / yok) -> "Parça geldi"
## -> cadde (giriş tamirhane_onu): araba caddede yok, Plakçı açık, oyuncu tamirhanenin önünde serbest, 2. gecenin
## 1. ana notu eklendi; tamirhanenin kapısı iç ses, sahne değişmiyor; 1. gecenin araba/Plakçı incelemeleri yok.
## Çalıştırma: --headless --path . --script res://tests/test_gece2_acilis.gd

const CAR := "res://scenes/car/araba_ici.tscn"
const OUTSIDE := "res://scenes/street/dis_tamirhane.tscn"
const VARIS := "res://scenes/street/cadde_varis.tscn"
const TEST_SAVE := "user://test_kayit_gece2_acilis.cfg"

var _fails := 0
var _flow: Node
var _memory: Node
var _sfx: Array[String] = []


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


func _text() -> String:
	var b := _box()
	return b.text_label.tr(b.text_label.text) if b != null else ""


func _scene_path() -> String:
	return current_scene.scene_file_path if current_scene != null else ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		print("FAIL zaman aşımı")
		quit(1))
	_flow = root.get_node("GFFlow")
	_memory = root.get_node("GFMemory")
	root.get_node("GFSave").settings.path = TEST_SAVE
	root.get_node("GFSave").delete_save()
	TranslationServer.set_locale("tr")
	# Üç dal ve usta_radyo'nun yazılmadığı durum.
	await _opening("soru", "g2_acilis_soru")
	await _opening("hal_sordu", "g2_acilis_hal")
	await _opening("saka", "g2_acilis_saka")
	await _opening(null, "g2_acilis_2")
	root.get_node("GFSave").delete_save()
	_memory.clear()
	print("SONUC: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


## 2. gece başı: araba içinden caddeye. usta_radyo verilen değerdeyken ilk Usta düğümü first_node olmalı.
func _opening(usta_radyo: Variant, first_node: String) -> void:
	print("--- usta_radyo = %s" % [usta_radyo])
	_memory.clear()
	_memory.set_flag("gece", 2)
	if usta_radyo != null:
		_memory.set_flag("usta_radyo", usta_radyo)
	_flow.reset()
	_flow.entry = "gece2"
	change_scene_to_file(CAR)
	await scene_changed
	await _frames(2)
	var car := current_scene as GFCarInterior
	_sfx.clear()
	_box().sfx_requested.connect(func(id: String) -> void: _sfx.append(id))
	# İlk düğüm sahne açılırken gösterildi; ses o an çaldı. Kutunun sinyaline sonradan bağlandık, düğümden bakılır.
	_check(_node() == "g2_seslenme" and _text() == "Kalk bakalım. Dışarı gel.", "araba içi: Usta dışarıdan sesleniyor")
	_check(String(_box()._node.get("sfx", "")) == "cama_vurma", "düğümde cama vurma sesi")
	_check(_box().name_tag.tr(_box().name_tag.text) == "Usta", "konuşan Usta")
	_check(not car.dial_enabled and not car.tune_hint.visible, "kadran kapalı")
	await _press(&"dialog_next")
	var ok := await _wait_until(func() -> bool: return _scene_path() == OUTSIDE and not _flow.is_busy(), 3.0)
	_check(ok, "ekran karardı, tamirhanenin önü açıldı")
	var outside := current_scene as GFOutsideScene
	_check(outside.street.car.visible, "araba tamirhanenin önünde")
	_check(outside.street.records_open.visible and not outside.street.records_closed.visible, "dışarıda Plakçı açık")
	_check(outside.usta.animation == &"durus", "Usta cadde_durus pozunda")
	_check(_node() == first_node, "ilk düğüm %s (%s)" % [first_node, _node()])
	if first_node != "g2_acilis_2":
		await _press(&"dialog_next")
		_check(_node() == "g2_acilis_2", "sonra 'Parça geldi' (%s)" % _node())
	await _press(&"dialog_next")
	ok = await _wait_until(func() -> bool: return _scene_path() == VARIS and not _flow.is_busy(), 3.0)
	_check(ok and _flow.entry == "tamirhane_onu", "ekran karardı, cadde açıldı (giriş %s)" % _flow.entry)
	var s := current_scene as GFStreetScene
	_check(not s.arriving and not s.street.car.visible, "araba gelişi yok, pembe araba caddede yok")
	_check(s.street.records_open.visible and not s.street.records_closed.visible, "Plakçı açık")
	_check(s.night == 2, "sahne 2. gecede")
	_check(not _box().is_open(), "diyalog kapalı, oyuncu serbest")
	_check(s.player.visible and absf(s.player.position.x - (312 + 167 * 0.5)) < 1.0, "oyuncu tamirhanenin önünde (%.0f)" % s.player.position.x)
	_check((_memory.get_flag(GFNotes.KEY_MAIN, []) as Array).has("g2_ana_1"), "2. gecenin 1. ana notu eklendi")
	var x := s.player.position.x
	Input.action_press(&"move_right")
	await _frames(20)
	Input.action_release(&"move_right")
	_check(s.player.position.x > x, "oyuncu yürüyebiliyor")
	var ids: Array[String] = []
	for h in s._hotspots:
		ids.append(String(h["id"]))
	_check(not ids.has("pembe_araba"), "1. gecenin araba incelemesi yok")
	# Tamirhanenin kapısı: iç ses, sahne değişmiyor.
	s.player.position.x = 312 + 167 * 0.5
	await _frames(3)
	_check(s._current.get("id") == "tamirhane" and s.hint.visible, "tamirhane etiketi")
	await _press(&"interact")
	_check(_node() == "g2_tamirhane_kapi"
		and _text() == "Usta arabayla uğraşıyor. Gece yarısına kadar rahatsız etmeyeyim.", "tamirhane kapısı: iç ses")
	await _press(&"dialog_next")
	await _frames(5)
	_check(not _box().is_open() and _scene_path() == VARIS and not _flow.is_busy(), "kapı sahneyi değiştirmiyor")
