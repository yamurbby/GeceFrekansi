extends SceneTree
## Headless test: cadde_varis ve dis_tamirhane.
## Pembe arabanın gelip park yerinde yavaşlayarak durması, oyuncunun belirip varış diyaloğunun açılması,
## HINT_WALK'un ilk adımda kaybolması, yürüme sınırları ve kamera, hotspot seçimi ve etiketler, fareyle
## hotspot'a yürüyüp diyalog açma (A/D ile iptal), tamirhaneye geçiş, dis_tamirhane'de Usta ve oyuncu.
## Çalıştırma: --headless --path . --script res://tests/test_cadde.gd

const VARIS := "res://scenes/street/cadde_varis.tscn"
const DIS := "res://scenes/street/dis_tamirhane.tscn"
const TAMIRHANE := "res://scenes/interiors/tamirhane.tscn"
const TEST_CFG := "user://test_ayarlar_cadde.cfg"
## Testin kayıt dosyası (oyuncunun gerçek kaydına dokunulmaz).
const TEST_SAVE := "user://test_kayit_cadde.cfg"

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


## Cadde noktasının ekrandaki yeri.
func _to_screen(world: Vector2) -> Vector2:
	return root.get_canvas_transform() * world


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


func _node() -> String:
	var b := _box()
	return b.current_node_id() if b != null and b.is_open() else ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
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
	change_scene_to_file(VARIS)
	await scene_changed
	await _frames(1)
	var s := current_scene as GFStreetScene
	await _test_arrival(s)
	await _test_walk_hint(s)
	await _test_hotspots(s)
	await _test_bounds(s)
	await _test_mouse(s)
	await _test_enter_garage(s)
	await _test_outside()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_CFG))
	root.get_node("GFSave").delete_save()
	print("SONUC: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


func _test_arrival(s: GFStreetScene) -> void:
	var car := s.street.car
	var st := s.settings
	_check(car.texture.resource_path == "res://assets/car/pembe_araba_cadde.png", "arabanın görseli yeni (79 px)")
	_check(s.arriving and not s.player.visible and not _box().is_open(), "araba geliyor: oyuncu gizli, diyalog kapalı")
	_check(car.position.y == 314.0 and car.position.x <= 42.0 - 79.0 + 3.0, "araba ekranın solundan başlıyor (%s)" % car.position)
	var center := s.camera.get_screen_center_position()
	_check(center.x == 362.0, "kamera park yerini ortalıyor (%s)" % center)
	# Lambda yerel değişkenleri kopyalar: gözlemler bir sözlükte toplanır.
	var seen := {"last_x": car.position.x, "forward": true, "cruise": true, "slowed": false, "quiet": true,
		"still_cam": true}
	var ok := await _wait_until(func() -> bool:
		var remaining := 322.0 - car.position.x
		seen["forward"] = seen["forward"] and car.position.x >= seen["last_x"]
		seen["last_x"] = car.position.x
		if s.arriving:
			if remaining > st.car_brake_distance + 2.0:
				seen["cruise"] = seen["cruise"] and s.car_velocity == st.car_speed
			elif remaining < st.car_brake_distance * 0.5:
				seen["slowed"] = seen["slowed"] or (s.car_velocity < st.car_speed * 0.75 and s.car_velocity > 0.0)
			seen["quiet"] = seen["quiet"] and not s.player.visible and not _box().is_open() and not s.walk_hint.visible
			seen["still_cam"] = seen["still_cam"] and s.camera.get_screen_center_position().x == 362.0
		return not s.arriving, 6.0)
	_check(ok, "araba durdu")
	_check(seen["forward"], "araba hep sağa ilerledi")
	_check(seen["cruise"], "fren yolundan önce %.0f px/sn" % st.car_speed)
	_check(seen["slowed"], "son %.0f px'te yavaşladı" % st.car_brake_distance)
	_check(seen["quiet"], "gelirken oyuncu, diyalog ve ipucu yok")
	_check(seen["still_cam"], "gelirken kamera sabit")
	_check(car.position == Vector2(322, 314) and s.car_velocity == 0.0, "tam park yerinde (%s)" % car.position)
	await _frames(2)
	_check(s.player.visible and s.player.position == Vector2(405, 326), "oyuncu arabanın sağında (%s)" % s.player.position)
	_check(not s.player.sprite.flip_h, "oyuncu sağa bakıyor")
	_check(s.player.sprite.sprite_frames.get_frame_texture(&"bekleme", 0).get_size() == Vector2(22, 45), "cadde boyutu oyuncu")
	_check(s.camera.get_screen_center_position().x == 362.0, "araba durunca kamera zıplamıyor")
	_check(_node() == "varis_1", "cadde_varis_basla -> varis_1 (%s)" % _node())
	await _press(&"dialog_next")
	_check(_node() == "varis_2", "varis_2")
	await _press(&"dialog_next")
	_check(not _box().is_open() and _memory.get_flag("varis_bitti") == true, "varış bitti, varis_bitti yazıldı")


func _test_walk_hint(s: GFStreetScene) -> void:
	await _frames(2)
	var h := s.walk_hint
	_check(h.visible and h.tr(h.text) == "[A/D] Yürü", "HINT_WALK görünüyor")
	_check(h.position.y + h.size.y == 352.0, "HINT_WALK alttan 8 px yukarıda (%s)" % (h.position.y + h.size.y))
	_check(absf(h.position.x + h.size.x * 0.5 - 320.0) <= 0.5, "HINT_WALK ortada")
	await _press_key(KEY_D)
	_check(s.player.position.x > 405.0 and s.has_walked, "D ile yürüdü (x=%.1f)" % s.player.position.x)
	_check(not h.visible, "ilk adımda HINT_WALK kayboldu")
	await _frames(10)
	_check(not h.visible, "HINT_WALK geri gelmiyor")


func _test_hotspots(s: GFStreetScene) -> void:
	var cases := [
		[360.0, "pembe_araba", "[E] İncele", 310.0],
		[405.0, "tamirhane", "[E] Gir", 264.0],
		[760.0, "plakci", "[E] İncele", 264.0],
	]
	for c in cases:
		s.player.position.x = c[0]
		await _frames(2)
		var cur: String = s._current.get("id", "")
		_check(cur == c[1], "x=%.0f -> %s (%s)" % [c[0], c[1], cur])
		_check(s.hint.visible and s.hint.tr(s.hint.text) == c[2], "etiket %s" % c[2])
		_check(s.hint.position.y + s.hint.size.y == c[3], "etiketin alt kenarı %.0f (%s)" % [c[3], s.hint.position.y + s.hint.size.y])
	s.player.position.x = 600.0
	await _frames(2)
	_check(s._current.is_empty() and not s.hint.visible, "x=600: hotspot yok")
	s.player.position.x = 360.0
	await _frames(2)
	await _press(&"interact")
	_check(_node() == "golge_arabada", "arabada E -> golge_arabada (%s)" % _node())
	_check(not s.hint.visible, "diyalog açıkken etiket gizli")
	var x_before := s.player.position.x
	Input.action_press(&"move_right")
	await _frames(10)
	Input.action_release(&"move_right")
	_check(s.player.position.x == x_before, "diyalog açıkken yürümüyor")
	await _press(&"dialog_next")
	_check(not _box().is_open(), "golge_arabada kapandı")


func _test_bounds(s: GFStreetScene) -> void:
	s.player.position.x = 30.0
	Input.action_press(&"move_left")
	var ok := await _wait_until(func() -> bool: return s.player.position.x == 12.0, 3.0)
	await _frames(10)
	Input.action_release(&"move_left")
	var left := s.camera.get_screen_center_position().x - 320.0
	_check(ok and s.player.position.x == 12.0, "solda 12'de duruyor (%.1f)" % s.player.position.x)
	_check(left == 0.0, "kamera caddenin sol ucunda (%.1f)" % left)
	s.player.position.x = 1320.0
	Input.action_press(&"move_right")
	ok = await _wait_until(func() -> bool: return s.player.position.x == 1334.0, 3.0)
	await _frames(10)
	Input.action_release(&"move_right")
	var right := s.camera.get_screen_center_position().x + 320.0
	_check(ok and s.player.position.x == 1334.0, "sağda 1334'te duruyor (%.1f)" % s.player.position.x)
	_check(right == 1346.0, "kamera caddenin sağ ucunda (%.1f)" % right)
	# Ölü bölge: kamera oyuncuya yetişir, sonra bölge içindeki küçük adımlarda kıpırdamaz.
	s.player.position.x = 700.0
	await _frames(3)
	var c1 := s.camera.get_screen_center_position().x
	_check(absf(c1 - 700.0) <= 64.0 + 0.5, "kamera oyuncuyu izliyor (merkez %.1f)" % c1)
	s.player.position.x = 720.0
	await _frames(3)
	_check(s.camera.get_screen_center_position().x == c1, "ölü bölgede kamera kıpırdamıyor")


func _test_mouse(s: GFStreetScene) -> void:
	s.player.position.x = 650.0
	await _frames(3)
	await _click(_to_screen(Vector2(763, 250)))
	_check(s.player.is_walking_to_target(), "plakçıya tıklandı: oyuncu yürüyor")
	var ok := await _wait_until(func() -> bool: return _box().is_open(), 6.0)
	_check(ok and _node() == "plakci_kapali", "varınca plakci_kapali açıldı (%s)" % _node())
	_check(absf(s.player.position.x - 763.5) < 0.01, "plakçının ortasına yürüdü (%.1f)" % s.player.position.x)
	await _press(&"dialog_next")
	_check(not _box().is_open(), "plakci_kapali kapandı")
	# A ile iptal
	s.player.position.x = 560.0
	await _frames(3)
	await _click(_to_screen(Vector2(763, 250)))
	_check(s.player.is_walking_to_target(), "yine tıklandı")
	await _press_key(KEY_A)
	_check(not s.player.is_walking_to_target(), "A yürümeyi iptal etti")
	await _frames(30)
	_check(not _box().is_open() and s.player.position.x < 600.0, "iptalden sonra diyalog açılmadı")
	# Boş yere tıklama
	await _click(_to_screen(Vector2(600, 345)))
	_check(not s.player.is_walking_to_target(), "boş yola tıklama bir şey yapmıyor")


func _test_enter_garage(s: GFStreetScene) -> void:
	s.player.position.x = 440.0
	await _frames(2)
	_check(s._current.get("id", "") == "tamirhane", "tamirhanenin önünde")
	await _press(&"interact")
	_check(_node() == "tabela_tamirhane", "E -> tabela_tamirhane (%s)" % _node())
	await _press(&"dialog_next")
	_check(_flow.is_busy(), "kararma başladı")
	var ok := await _wait_until(func() -> bool: return _scene_path() == TAMIRHANE and not _flow.is_busy(), 3.0)
	_check(ok, "ic_tamirhane'ye geçildi (%s)" % _scene_path())
	var room := current_scene as GFRoom
	_check(room != null and room.player.position == Vector2(1640, 352), "oyuncu giriş kapısının yanında")
	_check(not _box().is_open(), "içeride diyalog kapalı")


func _test_outside() -> void:
	_flow.reset()
	change_scene_to_file(DIS)
	await scene_changed
	await _frames(2)
	var o := current_scene as GFOutsideScene
	_check(o.camera.position == Vector2(42, 0), "kamera araba ortada (%s)" % o.camera.position)
	_check(o.player.position == Vector2(409, 326) and not o.player.flip_h, "oyuncu 409'da sağa bakıyor (%s)" % o.player.position)
	_check(o.player.animation == &"bekleme" and o.player.is_playing(), "oyuncu cadde_bekleme oynuyor")
	_check(o.player.offset == Vector2(-11, -44), "oyuncunun ayağı 326'da (offset %s)" % o.player.offset)
	_check(o.usta.position == Vector2(433, 326) and o.usta.flip_h, "Usta 433'te sola bakıyor (%s)" % o.usta.position)
	_check(o.usta.animation == &"durus" and o.usta.is_playing(), "Usta cadde_durus oynuyor")
	_check(o.usta.offset == Vector2(-13, -45), "Usta'nın ayağı 326'da (offset %s)" % o.usta.offset)
	_check(o.usta.sprite_frames.get_frame_count(&"durus") == 4, "Usta 4 kare")
