class_name GFRoom
extends Node2D
## Bir iç mekânın kök düğümü. layout.json'dan zemini, oyuncu başlangıcını, NPC'nin yerini ve hotspot'ları okur.
## Odadaki NPC (Usta, Plakçı) ayardan gelir: settings.npc_id, layout'taki settings.npc_start_key yeri, bekleme sayfası.
## Layout'ta olmayan hotspot türleri ve bayrakları settings.hotspot_extras'tan; çıkışlar settings.exits'ten (hotspot'un
## o an diyaloğu yoksa E/tıklama GFFlow ile o hedefe çıkarır). settings.start_event sahne açılınca başlar.
## Diyalog düğümündeki "anim": NPC o sayfayı bir kez oynatır, son karesinde durur; sonraki düğümde ya da diyalog
## bitince bekleme animasyonuna döner. talk_left_only: NPC'yle sadece solundan konuşulur.
## Düğümdeki "player_anim": oyuncu o animasyonu bir kez oynatır (örn. plak_alma). Oyuncunun elinde ne olduğu
## hafızadaki GFRoomPlayer.MEMORY_CARRY'den okunur (sahne açılırken, düğüm gösterilince ve bir kez oynayan animasyon
## bitince); diyalog onu "set" ile yazar, dolaptan battaniye alınınca oda yazar.
## NPC bir örtücünün (tezgâh) arkasındaysa (npc_occluder): NPC'nin animasyonlarının kapladığı genişlikte örtücü
## görselinin en alt opak satırı bulunur; NPC'nin bunun altına taşan kısmı npc_clip kutusuyla kırpılır.
## Oyuncunun x'i bir hotspot'un yatay aralığındaysa o hotspot'un üstünde, türüne göre çevrilmiş ipucu etiketini
## gösterir; interact basılınca o hotspot'un diyaloğunu başlatır. Aralıklar çakışırsa en dar aralık kazanır.
## Hotspot'ta "hint_if" bayrağı varsa etiket sadece o bayrak doğruyken görünür (E yine çalışır).
## NPC'nin pozu layout'taki yerin "sheet" sayfasıdır (yoksa settings.npc_idle_sheet).
## NPC hotspot'larının "konusma_noktasi" vardır. Her taraf için bir konuşma noktası vardır: orada birbirine bakan NPC
## ile oyuncunun görünen (şeffaf olmayan, flip dahil) sprite'ları arasında tam talk_gap kalır. Konuşma başlayınca
## (E ya da tıklama) oyuncu NPC'nin hangi tarafındaysa o tarafta kalır, asla NPC'nin etrafından dolaşmaz ve asla
## NPC'den uzaklaşan yönde yürümez: NPC'nin ipucu aralığındaysa hiç yürümez, yerinde NPC'ye döner ve diyalog hemen
## açılır; aralığın dışındaysa (tıklama) NPC'ye doğru kendi tarafındaki konuşma noktasına yürür, sonra açılır.
## NPC için yürüme engeli yoktur (A/D ile NPC'nin önünden geçilebilir). Oyuncu tam NPC'nin x'indeyse "taraf" yönü kullanılır.
## Diyalog açılınca NPC oyuncuya döner; kapanınca başlangıç yönüne ve animasyonuna döner.
## NPC'nin ipucu aralığı iki konuşma noktasının talk_hint_margin kadar dışına uzanır; bir eşyayla çakışırsa merkezi oyuncuya en yakın olan kazanır
## (talk_left_only'de NPC'nin merkezi yerine konuşma noktası). Eşya hotspot'unda E diyaloğu hemen açar; tıklanınca oyuncu ortasına yürür.
## İpucu etiketi arayüz katmanındadır (kamera yakınlaşmasından etkilenmez); her kare hotspot'un ekrandaki yerine konur.
## Diyalog açıkken ya da sahne geçişi sürerken (GFFlow) oyuncu yürümez, ipucu gizlenir ve E yok sayılır.
## Açık dolap (layout.json "dolap_acik"): dolabın hotspot'unda "acilir_if" bayrağı doğru ve "alindi_bayragi" yanlışken
## E ya da tıklama battaniye almayı başlatır: oyuncu cabinet_stand_x'e yürür, dolaba döner, dolu dolap görünür,
## anim_battaniye_alma bir kez oynar, take_grab_frame karesinde dolap boşalır; bitince oyuncu battaniyeyi taşır ve
## hotspot'un diyaloğu açılır (bayrağı diyalog yazar). Alma sürerken oyuncu yürümez, ipucu gizlenir, E yok sayılır.
## Dolap sadece battaniye hâlâ eldeyken (alındığı gece) açık ve boş görünür; sonraki gecelerde kapalı başlar.

const PLAYER_ID := "oyuncu"
## Sayfa adından animasyon adı: "anim_parca_silme" -> "parca_silme".
const SHEET_PREFIX := "anim_"
## layout.json'da NPC hotspot'unun durma noktası: { "x": float }.
const TALK_POINT_KEY := "konusma_noktasi"
const TALK_SIDE_RIGHT := "sag"
## layout.json'da açık dolabın bilgisi.
const CABINET_KEY := "dolap_acik"

@export var settings: GFRoomSettings
@export var player: GFRoomPlayer
@export var camera: GFRoomCamera
## Odadaki NPC (Usta, Plakçı).
@export var npc: AnimatedSprite2D
## NPC'yi kırpan kutu (clip_contents açık Control; NPC onun çocuğu). Boşsa kırpma yok.
@export var npc_clip: Control
## NPC'nin önündeki örtücü (tezgâh görseli); npc_clip'in alt kenarı bundan hesaplanır.
@export var npc_occluder: Sprite2D
## Açık dolabın görseli (dolu/boş); arka planın üstünde, karakterlerin arkasında. Dolapsız odada boş kalır.
@export var cabinet: Sprite2D
## Aktif hotspot'un üstünde çıkan ipucu etiketi (bir CanvasLayer içinde, ekran koordinatlarında).
@export var hint: Label
@export var dialog_box: GFDialogBox

## { "id", "kind", "x_min", "x_max", "y_top", "hint_if": String, "rect": Rect2 (tıklama alanı),
##   "talk_left" / "talk_right": float (NPC'nin solundaki / sağındaki konuşma noktası; NPC değilse NAN), "talk_side": float (oyuncu tam NPC'nin
##   x'indeyse kullanılan taraf: 1 sağ, -1 sol), "npc_x": float (NPC'nin x'i, dönüş için), "npc": bool }
var _hotspots: Array[Dictionary] = []
## Hotspot türü -> ipucu çeviri anahtarı (layout.json "hotspot_kinds").
var _kind_keys: Dictionary = {}
var _current: Dictionary = {}
var _dialogue: GFDialogue = null
var _flow: Node = null
var _gf: Node = null
var _memory: Node = null
## Yürünmekte olan hotspot (konuşma noktasına ya da fareyle seçilene); varınca diyalog açılır.
var _pending: Dictionary = {}
## NPC'nin sayfaları ve başlangıç yönü/animasyonu (konuşma bitince geri dönmek için).
var _npc_sheets: GFCharacterSheets = null
## Oyuncunun sayfaları (konuşma noktasında görünen kenarlarını hesaplamak için).
var _player_sheets: GFCharacterSheets = null
var _npc_start_left: bool = false
## NPC'nin baktığı yön (sola mı); ters çizilmiş sayfalarda flip_h bundan farklıdır.
var _npc_facing_left: bool = false
var _npc_start_anim: StringName = &""
## Diyalog sırasında oyuncuya dönmüş NPC (yoksa null).
var _talking_npc: AnimatedSprite2D = null
## layout.json "dolap_acik" (yoksa boş) ve açık dolabın dolu/boş görselleri.
var _cabinet: Dictionary = {}
var _cabinet_full: Texture2D = null
var _cabinet_empty: Texture2D = null
## Oyuncu battaniye almak için dolabın önüne yürüyor.
var _take_walking: bool = false
## Battaniye alma animasyonu sürüyor.
var _taking: bool = false


func _ready() -> void:
	add_to_group(GFNotes.SCENE_GROUP)
	hint.add_to_group(GFNotes.HINT_GROUP)
	_gf = get_node(^"/root/GFSettings")
	_memory = get_node(GFDialogBox.MEMORY_PATH)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(settings.layout_path))
	if not parsed is Dictionary:
		push_error("GFRoom: %s okunamadı." % settings.layout_path)
		return
	var layout: Dictionary = parsed
	_setup_player(layout)
	_setup_camera(layout)
	_setup_npc(layout)
	_setup_hotspots(layout)
	_setup_cabinet(layout)
	_update_carry()
	_setup_hint()
	_setup_dialogue()
	# Ayarlar'da ipuçları açılıp kapanınca etiket hemen güncellenir.
	_gf.changed.connect(func(_section: String, _key: String) -> void: _update_hint())
	_start_event()


## settings.start_event'in düğümünü açar (start_event_skip_if bayrağı doğruysa açmaz).
func _start_event() -> void:
	if settings.start_event.is_empty() or _dialogue == null:
		return
	if not settings.start_event_skip_if.is_empty() and _flag(settings.start_event_skip_if):
		return
	var node_id := _dialogue.event_node(settings.start_event)
	if not node_id.is_empty():
		dialog_box.start(_dialogue, node_id)


func _setup_camera(layout: Dictionary) -> void:
	var canvas: Array = layout["canvas"]
	camera.setup(player, Vector2(float(canvas[0]), float(canvas[1])))


func _setup_player(layout: Dictionary) -> void:
	var sheets := GFCharacterSheets.new()
	if not sheets.load_file(settings.characters_path):
		return
	sheets.build(PLAYER_ID, {
		"anim_yurume": {"anim": GFRoomPlayer.ANIM_WALK, "fps": settings.walk_fps},
		"anim_bekleme": {"anim": GFRoomPlayer.ANIM_IDLE, "fps": settings.idle_fps},
		"anim_battaniye_yurume": {"anim": GFRoomPlayer.ANIM_WALK_CARRY, "fps": settings.carry_walk_fps},
		"anim_battaniye_bekleme": {"anim": GFRoomPlayer.ANIM_IDLE_CARRY, "fps": settings.carry_idle_fps},
		"anim_battaniye_alma": {"anim": GFRoomPlayer.ANIM_TAKE, "fps": settings.take_fps},
		"anim_plak_yurume": {"anim": GFRoomPlayer.ANIM_WALK_RECORD, "fps": settings.record_walk_fps},
		"anim_plak_bekleme": {"anim": GFRoomPlayer.ANIM_IDLE_RECORD, "fps": settings.record_idle_fps},
		"anim_plak_alma": {"anim": GFRoomPlayer.ANIM_TAKE_RECORD, "fps": settings.record_take_fps},
	})
	sheets.frames.set_animation_loop(GFRoomPlayer.ANIM_TAKE, false)
	sheets.frames.set_animation_loop(GFRoomPlayer.ANIM_TAKE_RECORD, false)
	_player_sheets = sheets
	var floor_data: Dictionary = layout["floor"]
	var spawn: Dictionary = layout["player_spawn"]
	player.setup(
		sheets,
		Vector2(spawn["x"], spawn["y_feet"]),
		float(floor_data["x_min"]),
		float(floor_data["x_max"]),
		spawn.get("facing", "right") == "left"
	)


func _setup_npc(layout: Dictionary) -> void:
	var sheets := GFCharacterSheets.new()
	if settings.npc_sheets_path.is_empty():
		if not sheets.load_file(settings.characters_path):
			return
	elif not sheets.load_character_file(settings.npc_id, settings.npc_sheets_path):
		return
	var start: Dictionary = layout[settings.npc_start_key]
	var sheet := String(start.get("sheet", settings.npc_idle_sheet))
	var anim := StringName(sheet.trim_prefix(SHEET_PREFIX))
	var wanted := {sheet: {"anim": anim, "fps": settings.npc_fps}}
	for extra in settings.npc_action_sheets:
		wanted[extra] = {"anim": StringName(extra.trim_prefix(SHEET_PREFIX)), "fps": settings.npc_fps}
	sheets.build(settings.npc_id, wanted)
	for extra in settings.npc_action_sheets:
		sheets.frames.set_animation_loop(StringName(extra.trim_prefix(SHEET_PREFIX)), false)
	_npc_sheets = sheets
	_npc_start_left = start.get("facing", "right") == "left"
	_npc_start_anim = anim
	npc.position = Vector2(start["x"], start["y_feet"])
	npc.centered = false
	npc.sprite_frames = sheets.frames
	_face_npc(npc, _npc_start_left)
	npc.play(anim)
	_setup_npc_clip(layout)


## NPC'nin bütün animasyonlarının ekranda kapladığı yatay aralıkta (iki yöne bakış dahil) örtücünün en alt opak
## satırını bulur; npc_clip kutusu odanın üstünden o satırın altına kadar uzanır.
func _setup_npc_clip(layout: Dictionary) -> void:
	if npc_clip == null or npc_occluder == null or npc_occluder.texture == null:
		return
	var lo := INF
	var hi := -INF
	for anim in npc.sprite_frames.get_animation_names():
		for left in [false, true]:
			var edges := visible_edges(npc.sprite_frames, anim, _npc_sheets.feet_offset(anim, left), left)
			lo = minf(lo, npc.position.x + edges.x)
			hi = maxf(hi, npc.position.x + edges.y)
	var img := npc_occluder.texture.get_image()
	var origin := npc_occluder.position
	var bottom := -1
	for x in range(maxi(int(floorf(lo - origin.x)), 0), mini(int(ceilf(hi - origin.x)), img.get_width())):
		for y in range(img.get_height() - 1, -1, -1):
			if img.get_pixel(x, y).a > 0.0:
				bottom = maxi(bottom, y)
				break
	if bottom < 0:
		return
	var canvas: Array = layout["canvas"]
	npc_clip.position = Vector2.ZERO
	npc_clip.size = Vector2(float(canvas[0]), origin.y + bottom + 1)
	npc_clip.clip_contents = true
	npc_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE


## NPC'nin kırpma çizgisi (oda koordinatında y; altı görünmez). Kırpma yoksa INF.
func npc_clip_bottom() -> float:
	return npc_clip.size.y if npc_clip != null and npc_clip.clip_contents else INF


## Hafızadaki elde taşınan şey (yazılmamışsa yok).
func carried_item() -> String:
	return String(_memory.get_flag(GFRoomPlayer.MEMORY_CARRY, GFRoomPlayer.CARRY_NONE))


func _update_carry() -> void:
	player.set_carry(carried_item())


## Oyuncunun bir kez oynayan animasyonu bitti (battaniye almadan başka): elde taşınan şey güncellenir.
func _on_player_one_shot_finished() -> void:
	if not _taking:
		_update_carry()


## Düğüm gösterilince: düğümde "anim" varsa NPC onu bir kez oynatır (son karede durur); yoksa beklemeye döner.
## "player_anim" varsa oyuncu onu bir kez oynatır.
func _on_node_shown(node_id: String) -> void:
	if _dialogue == null:
		return
	var player_anim := StringName(String(_dialogue.get_node_data(node_id).get("player_anim", "")))
	if player_anim != &"" and player.sprite.sprite_frames.has_animation(player_anim):
		player.play_once(player_anim)
	_update_carry()
	if npc.sprite_frames == null:
		return
	var anim := StringName(String(_dialogue.get_node_data(node_id).get("anim", "")))
	if anim != &"" and npc.sprite_frames.has_animation(anim):
		npc.play(anim)
	elif npc.animation != _npc_start_anim:
		npc.play(_npc_start_anim)
	_face_npc(npc, _npc_facing_left)


## Açık dolabı kurar: görseller layout.json'un klasöründen okunur. Battaniye zaten alınmışsa dolap açık ve boş
## görünür, oyuncu battaniyeyi taşır; değilse dolap arka plandaki gibi kapalıdır (açık görsel gizli).
func _setup_cabinet(layout: Dictionary) -> void:
	if cabinet == null:
		return
	cabinet.visible = false
	cabinet.centered = false
	_cabinet = layout.get(CABINET_KEY, {})
	if _cabinet.is_empty():
		return
	var dir := settings.layout_path.get_base_dir() + "/"
	_cabinet_full = load(dir + String(_cabinet["dolu"]))
	_cabinet_empty = load(dir + String(_cabinet["bos"]))
	cabinet.position = Vector2(float(_cabinet["x"]), float(_cabinet["y"]))
	if _flag(String(_cabinet["alindi_bayragi"])) and carried_item() == GFRoomPlayer.CARRY_BLANKET:
		cabinet.texture = _cabinet_empty
		cabinet.visible = true


func _flag(name: String) -> bool:
	return GFDialogue.is_flag_true(_memory.get_flag(name))


## Bu hotspot'ta E/tıklama battaniye almayı başlatır mı.
func is_take_ready(h: Dictionary) -> bool:
	return not _cabinet.is_empty() and String(h["id"]) == String(_cabinet["hotspot"]) \
		and _flag(String(_cabinet["acilir_if"])) and not _flag(String(_cabinet["alindi_bayragi"]))


## Battaniye alma: önce dolabın önüne yürür (A/D iptal eder), varınca _play_take.
func _begin_take() -> void:
	_pending = {}
	_take_walking = true
	player.walk_to(settings.cabinet_stand_x)


func _play_take() -> void:
	_taking = true
	hint.visible = false
	_current = {}
	var h := _hotspot_by_id(String(_cabinet["hotspot"]))
	player.face_towards(_center_x(h))
	cabinet.texture = _cabinet_full
	cabinet.visible = true
	player.play_once(GFRoomPlayer.ANIM_TAKE)
	_check_grab()


## Battaniyenin ele geçtiği kareye gelindiyse dolap boşalır.
func _check_grab() -> void:
	if _taking and player.sprite.animation == GFRoomPlayer.ANIM_TAKE and player.sprite.frame >= settings.take_grab_frame:
		cabinet.texture = _cabinet_empty


func _on_take_finished() -> void:
	if not _taking:
		return
	_taking = false
	cabinet.texture = _cabinet_empty
	_memory.set_flag(GFRoomPlayer.MEMORY_CARRY, GFRoomPlayer.CARRY_BLANKET)
	_update_carry()
	start_dialogue(String(_cabinet["hotspot"]))


## Not defteri için sinematik an: battaniye alma animasyonu.
func is_cinematic() -> bool:
	return _taking


## Battaniye alma sürüyor mu (yürüyüş dahil).
func is_taking() -> bool:
	return _taking or _take_walking


## NPC sprite'ını yatayda çevirir; ayak noktası yerinde kalsın diye offset'i yeniden hesaplar.
## settings.npc_mirrored_sheets'teki sayfalar ters yöne çizilmiştir: onlarda çevirme tersine döner.
func _face_npc(sprite: AnimatedSprite2D, facing_left: bool) -> void:
	_npc_facing_left = facing_left
	var mirrored := settings.npc_mirrored_sheets.has(SHEET_PREFIX + String(sprite.animation))
	facing_left = facing_left != mirrored
	sprite.flip_h = facing_left
	sprite.offset = _npc_sheets.feet_offset(sprite.animation, facing_left)


func _setup_hotspots(layout: Dictionary) -> void:
	_hotspots.clear()
	_kind_keys = settings.hotspot_kinds.duplicate()
	_kind_keys.merge(layout.get("hotspot_kinds", {}), true)
	var sources: Array[Dictionary] = []
	for source: Dictionary in layout.get("hotspots", []):
		var h: Dictionary = settings.hotspot_extras.get(String(source["id"]), {}).duplicate(true)
		h.merge(source, true)
		sources.append(h)
	for h: Dictionary in sources:
		var rect: Array = h["rect"]
		var kind := String(h.get("kind", ""))
		if not _kind_keys.has(kind):
			push_error("GFRoom: hotspot '%s' için bilinmeyen tür '%s'." % [h["id"], kind])
		_hotspots.append({
			"id": String(h["id"]),
			"kind": kind,
			"x_min": float(rect[0]),
			"x_max": float(rect[2]),
			"y_top": float(rect[1]),
			"hint_if": String(h.get("hint_if", "")),
			"rect": Rect2(Vector2(rect[0], rect[1]), Vector2(float(rect[2]) - float(rect[0]), float(rect[3]) - float(rect[1]))),
			"talk_left": NAN,
			"talk_right": NAN,
			"talk_side": 1.0,
			"npc_x": (float(rect[0]) + float(rect[2])) * 0.5,
			"npc": false,
		})
	for i in _hotspots.size():
		var source: Dictionary = sources[i]
		if source.has(TALK_POINT_KEY):
			_setup_talk_point(_hotspots[i], source[TALK_POINT_KEY])


## NPC hotspot'unun iki konuşma noktasını ve ipucu aralığını, birbirine bakan iki karakterin görünen kenarlarından
## hesaplar: noktada aralarında tam talk_gap kalır.
func _setup_talk_point(h: Dictionary, talk: Dictionary) -> void:
	var sprite := _npc_sprite(String(h["id"]))
	if sprite == null or _player_sheets == null:
		push_error("GFRoom: '%s' için NPC ya da oyuncu sprite'ı yok." % h["id"])
		return
	var npc_x := sprite.position.x
	var npc_anim := _npc_start_anim
	var idle := GFRoomPlayer.ANIM_IDLE
	var p_frames := player.sprite.sprite_frames
	# Oyuncu sağda: NPC sağa, oyuncu sola bakar.
	var npc_right := visible_edges(sprite.sprite_frames, npc_anim, _npc_sheets.feet_offset(npc_anim, false), false).y
	var player_left := visible_edges(p_frames, idle, _player_sheets.feet_offset(idle, true), true).x
	# Oyuncu solda: NPC sola, oyuncu sağa bakar.
	var npc_left := visible_edges(sprite.sprite_frames, npc_anim, _npc_sheets.feet_offset(npc_anim, true), true).x
	var player_right := visible_edges(p_frames, idle, _player_sheets.feet_offset(idle, false), false).y
	h["talk_left"] = npc_x + npc_left - settings.talk_gap - player_right
	if settings.talk_left_only:
		h["talk_right"] = h["talk_left"]
		h["talk_side"] = -1.0
	else:
		h["talk_right"] = npc_x + npc_right + settings.talk_gap - player_left
		h["talk_side"] = 1.0 if String(talk.get("taraf", TALK_SIDE_RIGHT)) == TALK_SIDE_RIGHT else -1.0
	h["npc_x"] = npc_x
	h["npc"] = true
	h["x_min"] = float(h["talk_left"]) - settings.talk_hint_margin
	h["x_max"] = float(h["talk_right"]) + settings.talk_hint_margin


func _npc_sprite(hotspot_id: String) -> AnimatedSprite2D:
	return npc if hotspot_id == settings.npc_id else null


func _hotspot_by_id(id: String) -> Dictionary:
	for h in _hotspots:
		if h["id"] == id:
			return h
	return {}


## Sprite'ın orijinine (ayak noktasına) göre görünen piksellerin sol ve sağ kenarı (x = sol, y = sağ); offset ve flip dahil.
static func visible_edges(frames: SpriteFrames, anim: StringName, offset: Vector2, flipped: bool) -> Vector2:
	var span := visible_span(frames, anim)
	if flipped:
		var w := float(frames.get_frame_texture(anim, 0).get_width())
		span = Vector2(w - span.y, w - span.x)
	return Vector2(offset.x + span.x, offset.x + span.y)


## Bir animasyonun bütün karelerindeki şeffaf olmayan piksellerin birleşik genişliği.
static func visible_width(frames: SpriteFrames, anim: StringName) -> float:
	var used := visible_span(frames, anim)
	return used.y - used.x


## Bir animasyonun karelerindeki şeffaf olmayan piksellerin birleşik yatay aralığı (kare içinde, x = sol, y = sağ).
static func visible_span(frames: SpriteFrames, anim: StringName) -> Vector2:
	var lo := INF
	var hi := -INF
	for i in frames.get_frame_count(anim):
		var tex := frames.get_frame_texture(anim, i)
		var img: Image
		if tex is AtlasTexture:
			img = tex.atlas.get_image().get_region(Rect2i(tex.region))
		else:
			img = tex.get_image()
		var r := img.get_used_rect()
		lo = minf(lo, r.position.x)
		hi = maxf(hi, r.end.x)
	return Vector2(lo, hi)


func _setup_hint() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = settings.hint_bg_color
	box.content_margin_left = settings.hint_padding.x
	box.content_margin_right = settings.hint_padding.x
	box.content_margin_top = settings.hint_padding.y
	box.content_margin_bottom = settings.hint_padding.y
	hint.add_theme_stylebox_override(&"normal", box)
	hint.visible = false


func _setup_dialogue() -> void:
	_dialogue = GFDialogue.new()
	if not _dialogue.load_file(settings.dialogue_path):
		_dialogue = null
	_flow = get_node(GFDialogBox.FLOW_PATH)
	dialog_box.started.connect(_on_dialog_started)
	dialog_box.finished.connect(_on_dialog_finished)
	dialog_box.node_shown.connect(_on_node_shown)
	player.arrived.connect(_on_player_arrived)
	player.one_shot_finished.connect(_on_take_finished)
	player.one_shot_finished.connect(_on_player_one_shot_finished)
	player.sprite.frame_changed.connect(_check_grab)


func _process(_delta: float) -> void:
	var blocked: bool = dialog_box.is_open() or _flow.is_busy() or _taking
	player.movement_enabled = not blocked
	if blocked:
		hint.visible = false
		_current = {}
		return
	if not _pending.is_empty() and not player.is_walking_to_target():
		_pending = {}
	if _take_walking and not player.is_walking_to_target():
		_take_walking = false
	var found := _find_hotspot(player.position.x)
	if found != _current:
		_current = found
		_update_hint()
	elif hint.visible:
		_place_hint()


func _unhandled_input(event: InputEvent) -> void:
	if _taking:
		return
	if event.is_action_pressed(&"interact") and not _current.is_empty() and not dialog_box.is_open() 			and not _flow.is_busy():
		get_viewport().set_input_as_handled()
		interact_with(_current)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT 			and not dialog_box.is_open() and not _flow.is_busy():
		var local := make_input_local(event) as InputEventMouseButton
		var target := hotspot_at(local.position)
		if target.is_empty():
			return
		get_viewport().set_input_as_handled()
		if is_take_ready(target):
			_begin_take()
		elif not target["npc"]:
			_take_walking = false
			_walk_then_open(target, (float(target["x_min"]) + float(target["x_max"])) * 0.5)
		else:
			interact_with(target)


## E ile etkileşim: NPC'nin ipucu aralığındaysa yerinde ona döner ve hemen açar; aralığın dışındaysa NPC'ye doğru
## kendi tarafındaki konuşma noktasına yürür, sonra açar. Eşyada hemen açar.
func interact_with(h: Dictionary) -> void:
	if is_take_ready(h):
		_begin_take()
		return
	_take_walking = false
	if not h["npc"]:
		start_dialogue(String(h["id"]))
		return
	var x := player.position.x
	if x >= float(h["x_min"]) and x <= float(h["x_max"]):
		_pending = h
		_on_player_arrived()
	else:
		_walk_then_open(h, talk_point_for(h, x))


## NPC hotspot'unda, x'teki oyuncunun kendi tarafında kalan konuşma noktası (oyuncu tam NPC'nin x'indeyse "taraf").
## talk_left_only ise hep sol nokta.
func talk_point_for(h: Dictionary, x: float) -> float:
	if settings.talk_left_only:
		return float(h["talk_left"])
	var npc_x := float(h["npc_x"])
	var side := signf(x - npc_x)
	if side == 0.0:
		side = float(h["talk_side"])
	return float(h["talk_right"]) if side > 0.0 else float(h["talk_left"])


func _walk_then_open(h: Dictionary, x: float) -> void:
	_pending = h
	player.walk_to(x)


func _on_player_arrived() -> void:
	if _take_walking:
		_take_walking = false
		if not dialog_box.is_open() and not _flow.is_busy():
			_play_take()
		return
	if _pending.is_empty() or dialog_box.is_open() or _flow.is_busy():
		return
	var h := _pending
	_pending = {}
	if h["npc"]:
		player.face_towards(float(h["npc_x"]))
		var sprite := _npc_sprite(String(h["id"]))
		start_dialogue(String(h["id"]))
		if sprite != null and dialog_box.is_open():
			_talking_npc = sprite
			_face_npc(sprite, player.position.x < sprite.position.x)
		return
	start_dialogue(String(h["id"]))


## Oda noktasını içeren en dar hotspot (tıklama alanı: hotspot dikdörtgeni).
func hotspot_at(point: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_width := INF
	for h in _hotspots:
		var rect: Rect2 = h["rect"]
		if rect.has_point(point) and rect.size.x < best_width:
			best_width = rect.size.x
			best = h
	return best


## Hotspot'un diyaloğunu başlangıç düğümünden açar; oyuncuyu durdurur, ipucunu gizler.
## Diyaloğu yoksa ve settings.exits'te ise o hedefe çıkılır.
func start_dialogue(hotspot_id: String) -> void:
	if _dialogue == null:
		return
	var node_id := _dialogue.start_node_for(hotspot_id, get_node(GFDialogBox.MEMORY_PATH))
	if node_id.is_empty():
		if settings.exits.has(hotspot_id):
			var exit: Dictionary = settings.exits[hotspot_id]
			if exit.has("save_place"):
				_flow.save_checkpoint(String(exit["target"]), String(exit.get("entry", "")), String(exit["save_place"]))
			_flow.go_to(String(exit["target"]), null, "", String(exit.get("entry", "")))
			return
		push_warning("GFRoom: '%s' için diyalog yok." % hotspot_id)
		return
	dialog_box.start(_dialogue, node_id)


func _on_dialog_started() -> void:
	player.cancel_walk()
	_pending = {}
	player.movement_enabled = false
	hint.visible = false
	_current = {}


func _on_dialog_finished() -> void:
	_current = {}
	if npc != null and npc.sprite_frames != null and npc.animation != _npc_start_anim:
		npc.play(_npc_start_anim)
		_face_npc(npc, _npc_facing_left)
	if _talking_npc != null:
		var sprite := _talking_npc
		_talking_npc = null
		sprite.play(_npc_start_anim)
		_face_npc(sprite, _npc_start_left)


## Etiketi aktif hotspot'un türüne göre doldurur ve dikdörtgeninin üst kenarının ortasına, hint_gap kadar yukarı koyar.
## Ayarlar'da etkileşim ipuçları gizliyse göstermez.
func _update_hint() -> void:
	if _current.is_empty() or not _gf.hints_visible() or not _hint_allowed(_current):
		hint.visible = false
		return
	hint.text = String(_kind_keys.get(_current["kind"], ""))
	hint.reset_size()
	hint.visible = true
	_place_hint()


## Etiketi aktif hotspot dikdörtgeninin üst kenarının ortasına, ekranda hint_gap piksel yukarı koyar.
func _place_hint() -> void:
	if _current.is_empty():
		return
	var anchor := hint_anchor_screen(_current)
	hint.position = Vector2(roundf(anchor.x - hint.size.x * 0.5), roundf(anchor.y - settings.hint_gap - hint.size.y))


## Hotspot'un üst kenarının ortasının ekrandaki yeri (kamera yakınlaşması dahil).
func hint_anchor_screen(h: Dictionary) -> Vector2:
	var world := Vector2((float(h["x_min"]) + float(h["x_max"])) * 0.5, float(h["y_top"]))
	return get_viewport().get_canvas_transform() * world


## Hotspot'un hint_if bayrağı yoksa ya da doğruysa true.
func _hint_allowed(h: Dictionary) -> bool:
	var flag := String(h.get("hint_if", ""))
	return flag.is_empty() or GFDialogue.is_flag_true(_memory.get_flag(flag))


## x'i yatay aralığında içeren en dar hotspot; yoksa boş sözlük.
func _find_hotspot(x: float) -> Dictionary:
	var items: Array[Dictionary] = []
	var best: Dictionary = {}
	for h in _hotspots:
		if not h["npc"]:
			items.append(h)
	best = find_hotspot(items, x)
	# NPC ile eşya çakışırsa merkezi oyuncuya en yakın olan kazanır. talk_left_only'de NPC'nin merkezi yerine
	# konuşma noktası sayılır (tezgâh arkasındaki NPC'yle hep oradan konuşulur).
	for h in _hotspots:
		if h["npc"] and x >= h["x_min"] and x <= h["x_max"]:
			var anchor := float(h["talk_left"]) if settings.talk_left_only else float(h["npc_x"])
			if best.is_empty() or absf(x - anchor) < absf(x - _center_x(best)):
				best = h
	return best


func _center_x(h: Dictionary) -> float:
	return (float(h["x_min"]) + float(h["x_max"])) * 0.5


## hotspots listesinde ("x_min", "x_max" anahtarlı) x'i içeren en dar hotspot; yoksa boş sözlük.
static func find_hotspot(hotspots: Array[Dictionary], x: float) -> Dictionary:
	var best: Dictionary = {}
	var best_width := INF
	for h in hotspots:
		if x >= h["x_min"] and x <= h["x_max"]:
			var width: float = h["x_max"] - h["x_min"]
			if width < best_width:
				best_width = width
				best = h
	return best
