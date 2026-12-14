extends SceneTree
## Headless test: 2. gecede Plakçı'nın içi, gerçek tuş olaylarıyla.
## Girişte giriş diyaloğu kendiliğinden açılır; Plakçı tezgâhın arkasında, sola bakar, yaslanma animasyonunda;
## çizim sırası arka, Plakçı, tezgâh, oyuncu. Konuşma noktası sadece Plakçı'nın solunda (talk_gap kuralı).
## Kapı ipucundan önce iç ses (etiket yok, sahne değişmez). Dolaşma (vitrin, S. bölmesi, radyo, pano, pikap, kasa)
## ve Plakçı'ya tekrar konuşma her zaman açık. Kutular: dört plak; her seçim secilen_plak'ı ve doğru kenar notunu
## yazar, Plakçı plak gösterir; sonra paket (paket uzatma, plak_alindi) ve ipucu (ust_gecit_ipucu) atlanamadan gelir.
## İpucundan sonra kapıda "[E] Çık" caddeye, Plakçı'nın önüne çıkarır; tekrar girince giriş yeniden oynamaz.
## Çalıştırma: --headless --path . --script res://tests/test_plakci.gd

const SHOP := "res://scenes/interiors/plakci.tscn"
const VARIS := "res://scenes/street/cadde_varis.tscn"
const TEST_SAVE := "user://test_kayit_plakci.cfg"
## Seçim sırası -> secilen_plak, okuma düğümü, kenar notu, paket sohbetindeki türe özel düğümlerin öneki,
## türe özel ilk satırın Türkçesi.
const PLAKS := [
	["synthwave", "g2_plak_synthwave", "g2_kenar_plak_synthwave", "g2_sohbet_synthwave_",
		"Seninkinin kapağında gün batımı var. Neon, palmiye, hiç olmamış bir sahil. Bu şehirde deniz var ama palmiye yok."],
	["caz", "g2_plak_caz", "g2_kenar_plak_caz", "g2_sohbet_caz_",
		"Seninkini bir saksafoncu tek gecede kaydetmiş. Hataları silmemişler. Bir yerde öksürüğü bile duyuluyor."],
	["ambient", "g2_plak_ambient", "g2_kenar_plak_ambient", "g2_sohbet_ambient_",
		"Seninkinin kapağı bomboş. Ortada tek bir çizgi. Herkes \"bu ne\" der, sonra eve gidip açar."],
	["anadolu_rock", "g2_plak_anadolu", "g2_kenar_plak_anadolu", "g2_sohbet_anadolu_",
		"Seninki benden yaşlı. Kapaktaki adamın bıyığı plağın yarısını kaplıyor."],
]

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
	return b.current_node_id() if b != null and b.is_open() else ""


func _text() -> String:
	return _box().text_label.tr(_box().text_label.text)


func _scene_path() -> String:
	return current_scene.scene_file_path if current_scene != null else ""


func _choose(index: int) -> void:
	for i in index:
		await _press(&"dialog_down")
	await _press(&"dialog_next")


func _read_through(expected: Array) -> void:
	for i in expected.size():
		_check(_node() == expected[i], "düğüm %s (%s)" % [expected[i], _node()])
		if i < expected.size() - 1:
			await _press(&"dialog_next")


## x'e gidip E'ye basar; açılan düğüm expected olmalı. Diyalog tek satırsa kapatır.
func _inspect(room: GFRoom, x: float, expected: String) -> void:
	room.player.position.x = x
	await _frames(3)
	await _press(&"interact")
	await _wait_until(func() -> bool: return _box().is_open(), 3.0)
	_check(_node() == expected, "x=%.0f: %s (%s)" % [x, expected, _node()])
	while _box().is_open():
		await _press(&"dialog_next")


func _notes(key: String) -> Array:
	return _memory.get_flag(key, [])


## Dükkâna girer (2. gece, temiz hafıza); giriş kendiliğinden açılır, giris_choice ile kapanır.
func _enter_shop(giris_choice: int) -> GFRoom:
	_memory.clear()
	_memory.set_flag("gece", 2)
	_flow.reset()
	change_scene_to_file(SHOP)
	await scene_changed
	await _frames(3)
	var room := current_scene as GFRoom
	await _read_through(["g2_giris_1", "g2_giris_2", "g2_giris_3", "g2_giris_secim"])
	await _choose(giris_choice)
	await _press(&"dialog_next")
	_check(not _box().is_open(), "giriş kapandı, oyuncu serbest")
	return room


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(120.0).timeout.connect(func() -> void:
		print("FAIL zaman aşımı")
		quit(1))
	_flow = root.get_node("GFFlow")
	_memory = root.get_node("GFMemory")
	root.get_node("GFSave").settings.path = TEST_SAVE
	root.get_node("GFSave").delete_save()
	TranslationServer.set_locale("tr")
	await _test_room()
	for i in PLAKS.size():
		await _test_plak(i)
	await _test_exit()
	root.get_node("GFSave").delete_save()
	_memory.clear()
	print("SONUC: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


func _test_room() -> void:
	print("--- oda, giriş, dolaşma, kapı")
	_memory.clear()
	_memory.set_flag("gece", 2)
	_flow.reset()
	change_scene_to_file(SHOP)
	await scene_changed
	await _frames(3)
	var room := current_scene as GFRoom
	var order: Array[String] = []
	for c in room.get_children():
		order.append(String(c.name))
	_check(order.find("Background") < order.find("NpcClip") and order.find("NpcClip") < order.find("Counter")
		and order.find("Counter") < order.find("Player"), "çizim sırası arka, Plakçı, tezgâh, oyuncu (%s)" % [order])
	_check(room.npc.position == Vector2(540, 337) and room.npc.flip_h, "Plakçı 540'ta, sola bakıyor")
	_test_clip(room)
	_check(room.npc.animation == &"yaslanma" and room.npc.is_playing(), "Plakçı yaslanma animasyonunda")
	_check(room.npc.sprite_frames.get_frame_count(&"yaslanma") == 4
		and room.npc.sprite_frames.has_animation(&"plak_gosterme") and room.npc.sprite_frames.has_animation(&"paket_uzatma"),
		"Plakçı'nın üç sayfası")
	_check(room.player.position == Vector2(70, 352) and not room.player.is_facing_left(), "oyuncu kapının önünde, sağa bakıyor")
	_test_record_sheets(room)
	_check(room.player.carry_item == GFRoomPlayer.CARRY_NONE and room.player.sprite.animation == GFRoomPlayer.ANIM_IDLE, "plak alınmadan oyuncu paketsiz")
	_check(_box().is_open() and _node() == "g2_giris_1" and _text() == "Usta'nın eski arabalı müşterisi sen olmalısın.",
		"giriş kendiliğinden açıldı")
	await _read_through(["g2_giris_1", "g2_giris_2", "g2_giris_3", "g2_giris_secim"])
	await _choose(1)
	_check(_node() == "g2_giris_b" and _memory.get_flag("plakci_usta_soruldu") == true, "B: plakci_usta_soruldu")
	await _press(&"dialog_next")
	await _frames(3)
	_check(not _box().is_open(), "giriş bitti")
	_check(_notes(GFNotes.KEY_MAIN).has("g2_ana_2"), "2. ana not eklendi")
	_check(_notes(GFNotes.KEY_SIDE).has("g2_kenar_usta_soruldu"), "kenar notu: Usta soruldu")

	# Konuşma noktası: sadece solda, talk_gap kuralı.
	var h := room._hotspot_by_id("plakci")
	var tl := float(h["talk_left"])
	_check(h["npc"] and tl < 540.0 and float(h["talk_right"]) == tl, "konuşma noktası sadece solda (%.1f)" % tl)
	_check(room.talk_point_for(h, 620.0) == tl, "Plakçı'nın sağındayken de sol nokta")
	var p_frames := room.player.sprite.sprite_frames
	room.player.position.x = tl
	room.player.face_towards(540.0)
	await _frames(2)
	var p_edges := GFRoom.visible_edges(p_frames, room.player.sprite.animation, room.player.sprite.offset, room.player.sprite.flip_h)
	var n_edges := GFRoom.visible_edges(room.npc.sprite_frames, room.npc.animation, room.npc.offset, room.npc.flip_h)
	var p_right := tl + p_edges.y
	var gap := (540.0 + n_edges.x) - p_right
	_check(absf(gap - room.settings.talk_gap) < 0.01, "konuşma noktasında aradaki boşluk talk_gap (%.1f)" % gap)

	# Plakçı'ya tekrar: plak seçilmeden önce. Sağdan tıklanınca sol noktaya yürür.
	room.player.position.x = 620
	await _frames(2)
	room.interact_with(h)
	var ok := await _wait_until(func() -> bool: return _box().is_open(), 8.0)
	_check(ok and absf(room.player.position.x - tl) < 1.0, "sağdan: sol konuşma noktasına yürüdü (%.1f)" % room.player.position.x)
	_check(_node() == "g2_plakci_tekrar_once" and _text() == "Kutulara bak, acele etme. Plaklar kaçmaz.", "tekrar konuşma (önce)")
	await _press(&"dialog_next")

	# Kapı: ipucundan önce etiket yok, iç ses, sahne değişmiyor.
	room.player.position.x = 60
	await _frames(3)
	_check(room._current.get("id") == "kapi" and not room.hint.visible, "kapıda etiket yok")
	await _press(&"interact")
	_check(_node() == "g2_kapi_once", "kapı: iç ses (%s)" % _node())
	await _press(&"dialog_next")
	await _frames(5)
	_check(_scene_path() == SHOP and not _flow.is_busy(), "ipucundan önce kapı dükkândan çıkarmıyor")

	# Dolaşma.
	await _inspect(room, 150, "g2_vitrin_1")
	await _inspect(room, 362, "g2_pikap_1")
	await _inspect(room, 398, "g2_radyo_1")
	await _inspect(room, 427, "g2_pano_1")
	await _inspect(room, 500, "g2_s_bolme_1")
	await _inspect(room, 620, "g2_kasa_1")
	await _frames(3)
	_check(_memory.get_flag("pano_bakildi") == true and _memory.get_flag("s_bolmesi_soruldu") == true
		and _memory.get_flag("plakci_radyo_soruldu") == true, "dolaşma bayrakları")
	var side := _notes(GFNotes.KEY_SIDE)
	_check(side.has("g2_kenar_s_bolmesi") and side.has("g2_kenar_pano") and side.has("g2_kenar_radyo"), "dolaşma kenar notları")
	room.player.position.x = 150
	await _frames(3)
	_check(room.hint.visible and room.hint.text == "HINT_INSPECT", "vitrinde [E] İncele")
	room.player.position.x = tl
	await _frames(3)
	_check(room._current.get("id") == "plakci" and room.hint.text == "HINT_TALK", "konuşma noktasında [E] Konuş (%s)" % room._current.get("id"))
	# Panonun ve radyonun E ile seçilebildiği aralıklar (layout dikdörtgenleri çakışıyor).
	var pano_xs: Array[int] = []
	var radyo_xs: Array[int] = []
	for x in range(380, 480):
		var f := room._find_hotspot(float(x))
		if f.get("id") == "pano":
			pano_xs.append(x)
		elif f.get("id") == "radyo":
			radyo_xs.append(x)
	print("     pano E aralığı %d-%d, radyo E aralığı %d-%d" % [pano_xs.min(), pano_xs.max(), radyo_xs.min(), radyo_xs.max()])
	_check(not pano_xs.is_empty() and not radyo_xs.is_empty(), "pano ve radyo E ile seçilebiliyor")


func _test_plak(i: int) -> void:
	var plak: Array = PLAKS[i]
	print("--- plak %s" % plak[0])
	var room := await _enter_shop(2)
	room.player.position.x = 250
	await _frames(3)
	_check(room._current.get("id") == "kutular", "kutuların önünde")
	await _press(&"interact")
	_check(_node() == "g2_plak_secim" and _box().choice_count() == 4, "dört plaklık liste")
	var labels: Array[String] = []
	for r in 4:
		var t: Label = _box().choices_box.row(r)["text"]
		labels.append(t.tr(t.text))
	_check(labels == ["SYNTHWAVE", "CAZ", "AMBİYANS", "ANADOLU ROCK"], "plak adları (%s)" % [labels])
	await _choose(i)
	_check(_memory.get_flag("secilen_plak") == plak[0], "secilen_plak = %s" % plak[0])
	_check(_node() == plak[1] and room.npc.animation == &"plak_gosterme", "%s: Plakçı plağı gösteriyor" % plak[1])
	_check(not room.npc.flip_h and room.npc.offset == room._npc_sheets.feet_offset(&"plak_gosterme", false),
		"ters çizilmiş sayfa çevrilmeden oynuyor: Plakçı oyuncuya (sola) bakıyor")
	await _frames(3)
	_check(_notes(GFNotes.KEY_SIDE).has(plak[2]), "kenar notu %s" % plak[2])
	var others := 0
	for other in PLAKS:
		if other[2] != plak[2] and _notes(GFNotes.KEY_SIDE).has(other[2]):
			others += 1
	_check(others == 0, "başka plak notu yok")
	# Bundan sonra paket ve ipucu araya bir şey girmeden gelir; Esc/E diyaloğu kapatmaz.
	await _press(&"dialog_next")
	_check(_node() == "g2_plak_tepki_secim" and room.npc.animation == &"yaslanma", "tepki seçimi, Plakçı yaslanmaya döndü")
	await _press(&"ui_cancel")
	await _press(&"interact")
	_check(_node() == "g2_plak_tepki_secim", "Esc/E seçimi atlatmıyor")
	await _choose(i % 3)
	await _press(&"dialog_next")
	_check(_node() == "g2_paket_1" and room.npc.animation == &"paket_uzatma" and _memory.get_flag("plak_alindi") == true,
		"paket: Plakçı paketi uzatıyor, plak_alindi")
	_check(not room.npc.flip_h, "paket uzatırken Plakçı oyuncuya bakıyor")
	var p := room.player
	_check(p.sprite.animation == GFRoomPlayer.ANIM_TAKE_RECORD and p.is_playing_once() and not p.sprite.flip_h,
		"oyuncu paketi alıyor (plak_alma, Plakçı'ya dönük)")
	var took := await _wait_until(func() -> bool: return not p.is_playing_once(), 3.0)
	_check(took and p.carry_item == GFRoomPlayer.CARRY_RECORD and _memory.get_flag("elde_tasinan") == "plak" and p.sprite.animation == GFRoomPlayer.ANIM_IDLE_RECORD,
		"alma bitti: paketli bekleme (%s)" % p.sprite.animation)
	await _press(&"dialog_next")
	await _read_through(["g2_paket_2", "g2_paket_3", "g2_paket_4", "g2_paket_5"])
	_check(room.npc.animation == &"yaslanma", "ortak satırlarda Plakçı yaslanıyor")
	await _press(&"dialog_next")
	_check(_node() == plak[3] + "1" and _text() == plak[4], "türe özel sohbet: %s1" % plak[3])
	for n in ["1", "2", "3"]:
		_check(_node() == plak[3] + n and room.npc.animation == &"plak_gosterme", "%s%s: Plakçı plağı gösteriyor" % [plak[3], n])
		await _press(&"dialog_next")
	_check(_node() == "g2_paket_secim" and _box().choice_count() == 3, "paket sohbetinden sonra üç seçenek")
	var pick := 2 - (i % 3)
	await _choose(pick)
	var replies := ["g2_paket_a", "g2_paket_b", "g2_paket_c"]
	_check(_node() == replies[pick], "cevap %s" % replies[pick])
	_check((_memory.get_flag("plakci_ilk_plak_soruldu") == true) == (pick == 1),
		"plakci_ilk_plak_soruldu sadece B'de (%s)" % [_memory.get_flag("plakci_ilk_plak_soruldu")])
	await _press(&"dialog_next")
	_check(_node() == "g2_ipucu_1" and room.npc.animation == &"yaslanma", "ipucu kendiliğinden geldi")
	_check(_memory.get_flag("ust_gecit_ipucu") == null, "ipucu bayrağı henüz yazılmadı")
	await _read_through(["g2_ipucu_1", "g2_ipucu_2", "g2_ipucu_3"])
	_check(_memory.get_flag("ust_gecit_ipucu") == true, "ust_gecit_ipucu")
	await _press(&"dialog_next")
	await _frames(3)
	_check(not _box().is_open() and room.npc.animation == &"yaslanma" and room.npc.flip_h, "diyalog bitti, Plakçı yaslanıyor (sola)")
	Input.action_press(&"move_left")
	await _frames(10)
	_check(room.player.sprite.animation == GFRoomPlayer.ANIM_WALK_RECORD and room.player.sprite.flip_h, "paketli yürüyor (sola)")
	Input.action_release(&"move_left")
	await _frames(3)
	_check(room.player.sprite.animation == GFRoomPlayer.ANIM_IDLE_RECORD, "durunca paketli bekliyor")
	_check(_notes(GFNotes.KEY_MAIN).has("g2_ana_3"), "3. ana not eklendi")
	# Kutular artık boş; Plakçı'ya tekrar: "Plağını unutma."
	room.player.position.x = 250
	await _frames(3)
	await _press(&"interact")
	await _frames(2)
	_check(not _box().is_open(), "plak alındıktan sonra kutular diyalog açmıyor")
	var h := room._hotspot_by_id("plakci")
	room.player.position.x = float(h["talk_left"])
	await _frames(3)
	await _press(&"interact")
	_check(_node() == "g2_plakci_tekrar_sonra" and _text() == "Plağını unutma.", "tekrar konuşma (ipucundan sonra)")
	await _press(&"dialog_next")


## Son plak testinden sonra (ipucu alındı): kapıda [E] Çık, caddeye Plakçı'nın önüne; tekrar girince giriş yok.
func _test_exit() -> void:
	print("--- çıkış ve tekrar giriş")
	var room := current_scene as GFRoom
	room.player.position.x = 60
	await _frames(3)
	_check(room._current.get("id") == "kapi" and room.hint.visible and room.hint.text == "HINT_EXIT"
		and room.hint.tr(room.hint.text) == "[E] Çık", "ipucundan sonra kapıda [E] Çık")
	await _press(&"interact")
	var ok := await _wait_until(func() -> bool: return _scene_path() == VARIS and not _flow.is_busy(), 3.0)
	_check(ok and _flow.entry == "plakci_onu", "caddeye çıkıldı (giriş %s)" % _flow.entry)
	var saved: Dictionary = root.get_node("GFSave").read()
	_check(not saved.is_empty() and saved["gece"] == 2 and saved["baslik"] == "NIGHT_2_TITLE" and saved["hedef"] == "cadde_varis"
		and saved["giris"] == "plakci_onu" and saved["yer"] == "PLACE_PLAKCI_ONU", "çıkışta ara kayıt (%s)" % [saved])
	_check(saved["hafiza"].get("secilen_plak") == "anadolu_rock" and saved["hafiza"].get("ust_gecit_ipucu") == true,
		"ara kayıtta plak ve ipucu")
	_check(TranslationServer.translate("PLACE_PLAKCI_ONU") == "Plakçı'nın önü", "yer adı: Plakçı'nın önü")
	var s := current_scene as GFStreetScene
	_check(absf(s.player.position.x - (703 + 121 * 0.5)) < 1.0, "oyuncu Plakçı'nın önünde (%.0f)" % s.player.position.x)
	_check(not s.street.car.visible and s.street.records_open.visible, "araba yok, Plakçı açık")
	_check(s.player.sprite.animation == GFRoomPlayer.ANIM_IDLE and _memory.get_flag("elde_tasinan") == "plak",
		"caddede paket elde (hafızada), küçük sprite normal bekleme")
	await _frames(3)
	_check(s._current.get("id") == "plakci" and s.hint.text == "HINT_ENTER", "Plakçı'nın kapısında [E] Gir")
	await _press(&"interact")
	ok = await _wait_until(func() -> bool: return _scene_path() == SHOP and not _flow.is_busy(), 3.0)
	_check(ok, "[E] Gir: dükkâna girildi")
	await _frames(3)
	_check(not _box().is_open(), "ikinci girişte giriş diyaloğu yok")
	var room2 := current_scene as GFRoom
	_check(room2.player.carry_item == GFRoomPlayer.CARRY_RECORD and room2.player.sprite.animation == GFRoomPlayer.ANIM_IDLE_RECORD,
		"tekrar girişte oyuncu paketli")
	_check(_memory.get_flag("secilen_plak") == "anadolu_rock" and _memory.get_flag("plak_alindi") == true, "bayraklar korunuyor")
	# Ara kayıttan devam: hafıza kayıttaki gibi, "2. GECE" ekranı, sonra caddede Plakçı'nın önü.
	_memory.clear()
	_flow.reset()
	_check(_flow.continue_game(), "kayıttan devam")
	ok = await _wait_until(func() -> bool: return _scene_path() == "res://scenes/title/gece_baslik.tscn" and not _flow.is_busy(), 3.0)
	_check(ok and (current_scene as GFNightTitle).target == "cadde_varis", "önce 2. GECE ekranı")
	await _press(&"dialog_next")
	await _press(&"dialog_next")
	ok = await _wait_until(func() -> bool: return _scene_path() == VARIS and not _flow.is_busy(), 3.0)
	s = current_scene as GFStreetScene
	_check(ok and _flow.entry == "plakci_onu" and absf(s.player.position.x - (703 + 121 * 0.5)) < 1.0,
		"caddede Plakçı'nın önünde devam")
	_check(not s.street.car.visible and s.street.records_open.visible and _memory.get_flag("ust_gecit_ipucu") == true,
		"araba yok, Plakçı açık, hafıza geri geldi")


## Tezgâhın altı: kırpma çizgisi tezgâhın Plakçı hizasındaki son opak satırının hemen altı (y 330). Üç animasyonun
## dört karesinde de (iki yöne bakış) kırpma çizgisinin altındaki görünür pikseller kesilir ve tezgâhın altında,
## kırpma çizgisinin üstünde görünür piksel yoktur (tezgâhın arkasında kalanı tezgâh örter).
func _test_clip(room: GFRoom) -> void:
	var clip := room.npc_clip_bottom()
	_check(clip == 330.0 and room.npc_clip.clip_contents and room.npc.get_parent() == room.npc_clip
		and room.npc_clip.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Plakçı y 330'da kırpılıyor (%.0f)" % clip)
	var counter := room.npc_occluder.texture.get_image()
	var below := 0
	var bare := 0
	for anim in [&"yaslanma", &"plak_gosterme", &"paket_uzatma"]:
		for left in [true, false]:
			for i in room.npc.sprite_frames.get_frame_count(anim):
				var tex := room.npc.sprite_frames.get_frame_texture(anim, i) as AtlasTexture
				var img := tex.atlas.get_image().get_region(Rect2i(tex.region))
				if left:
					img.flip_x()
				var off := room._npc_sheets.feet_offset(anim, left)
				for y in img.get_height():
					for x in img.get_width():
						if img.get_pixel(x, y).a <= 0.0:
							continue
						var p := room.npc.position + off + Vector2(x, y)
						if p.y >= clip:
							below += 1
						elif counter.get_pixel(int(p.x), int(p.y)).a <= 0.0 and p.y >= 240.0:
							bare += 1
	print("     kırpma çizgisinin altında kesilen piksel: %d" % below)
	_check(below > 0, "kırpma olmasaydı ayaklar görünecekti (kesilen piksel var)")
	_check(bare == 0, "tezgâh hizasında örtülmeden görünen Plakçı pikseli yok (%d)" % bare)


## Oyuncunun plak sayfaları: karakterler.json'daki kare boyu, ayak noktası ve görselin genişliği tutuyor; her karede
## karakter 152 px boyunda, ayakları karenin son satırında; yarı saydam ya da yeşil piksel yok; alma döngüsüz.
func _test_record_sheets(room: GFRoom) -> void:
	var frames := room.player.sprite.sprite_frames
	var specs := {GFRoomPlayer.ANIM_TAKE_RECORD: 4, GFRoomPlayer.ANIM_WALK_RECORD: 8, GFRoomPlayer.ANIM_IDLE_RECORD: 4}
	for anim: StringName in specs:
		_check(frames.get_frame_count(anim) == specs[anim], "%s: %d kare" % [anim, specs[anim]])
		var bad := []
		for i in frames.get_frame_count(anim):
			var tex := frames.get_frame_texture(anim, i) as AtlasTexture
			var img := tex.atlas.get_image().get_region(Rect2i(tex.region))
			var used := img.get_used_rect()
			if used.size.y != 152 or used.end.y != img.get_height():
				bad.append("%d: boy %d, alt %d" % [i, used.size.y, used.end.y])
			for y in img.get_height():
				for x in img.get_width():
					var c := img.get_pixel(x, y)
					if c.a > 0.0 and (c.a < 1.0 or c.g - maxf(c.r, c.b) > 0.3):
						bad.append("%d: piksel %d,%d" % [i, x, y])
						break
				if bad.size() > 3:
					break
		_check(bad.is_empty(), "%s: her kare 152 px, ayak alt satırda, temiz kenar %s" % [anim, bad])
		var tex0 := frames.get_frame_texture(anim, 0) as AtlasTexture
		_check(tex0.atlas.get_width() == int(tex0.region.size.x) * specs[anim], "%s: görsel genişliği kareler × kare eni" % anim)
	_check(not frames.get_animation_loop(GFRoomPlayer.ANIM_TAKE_RECORD), "plak_alma döngüsüz")
