class_name GFRoom
extends Node2D
## Bir iç mekânın kök düğümü. layout.json'dan zemini, oyuncu başlangıcını, Usta'nın yerini ve hotspot'ları okur.
## Oyuncunun x'i bir hotspot'un yatay aralığındaysa o hotspot'un üstünde, türüne göre çevrilmiş ipucu etiketini
## gösterir; interact basılınca o hotspot'un diyaloğunu başlatır. Aralıklar çakışırsa en dar aralık kazanır.
## Hotspot'ta "hint_if" bayrağı varsa etiket sadece o bayrak doğruyken görünür (E yine çalışır).
## Usta'nın pozu layout'taki usta_start.sheet sayfasıdır (karakterler.json).
## NPC hotspot'larının "konusma_noktasi" vardır: konuşma başlayınca (E ya da tıklama) oyuncu o noktaya yürür, durunca
## NPC'ye döner, sonra diyalog açılır. Eşya hotspot'unda E diyaloğu hemen açar; tıklanınca oyuncu ortasına yürür.
## İpucu etiketi arayüz katmanındadır (kamera yakınlaşmasından etkilenmez); her kare hotspot'un ekrandaki yerine konur.
## Diyalog açıkken ya da sahne geçişi sürerken (GFFlow) oyuncu yürümez, ipucu gizlenir ve E yok sayılır.

const PLAYER_ID := "oyuncu"
const USTA_ID := "usta"
## Sayfa adından animasyon adı: "anim_parca_silme" -> "parca_silme".
const SHEET_PREFIX := "anim_"
## layout.json'da NPC hotspot'unun durma noktası: { "x": float }.
const TALK_POINT_KEY := "konusma_noktasi"

@export var settings: GFRoomSettings
@export var player: GFRoomPlayer
@export var camera: GFRoomCamera
@export var usta: AnimatedSprite2D
## Aktif hotspot'un üstünde çıkan ipucu etiketi (bir CanvasLayer içinde, ekran koordinatlarında).
@export var hint: Label
@export var dialog_box: GFDialogBox

## { "id", "kind", "x_min", "x_max", "y_top", "hint_if": String, "rect": Rect2 (tıklama alanı),
##   "talk_x": float (konuşma noktası; NPC değilse NAN), "npc_x": float (NPC'nin x'i, dönüş için) }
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


func _ready() -> void:
	_gf = get_node(^"/root/GFSettings")
	_memory = get_node(GFDialogBox.MEMORY_PATH)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(settings.layout_path))
	if not parsed is Dictionary:
		push_error("GFRoom: %s okunamadı." % settings.layout_path)
		return
	var layout: Dictionary = parsed
	_setup_player(layout)
	_setup_camera(layout)
	_setup_usta(layout)
	_setup_hotspots(layout)
	_setup_hint()
	_setup_dialogue()
	# Ayarlar'da ipuçları açılıp kapanınca etiket hemen güncellenir.
	_gf.changed.connect(func(_section: String, _key: String) -> void: _update_hint())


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
	})
	var floor_data: Dictionary = layout["floor"]
	var spawn: Dictionary = layout["player_spawn"]
	player.setup(
		sheets,
		Vector2(spawn["x"], spawn["y_feet"]),
		float(floor_data["x_min"]),
		float(floor_data["x_max"]),
		spawn.get("facing", "right") == "left"
	)


func _setup_usta(layout: Dictionary) -> void:
	var sheets := GFCharacterSheets.new()
	if not sheets.load_file(settings.characters_path):
		return
	var start: Dictionary = layout["usta_start"]
	var sheet := String(start["sheet"])
	var anim := StringName(sheet.trim_prefix(SHEET_PREFIX))
	sheets.build(USTA_ID, {sheet: {"anim": anim, "fps": settings.npc_fps}})
	var facing_left: bool = start.get("facing", "right") == "left"
	usta.position = Vector2(start["x"], start["y_feet"])
	usta.centered = false
	usta.sprite_frames = sheets.frames
	usta.flip_h = facing_left
	usta.offset = sheets.feet_offset(anim, facing_left)
	usta.play(anim)


func _setup_hotspots(layout: Dictionary) -> void:
	_hotspots.clear()
	_kind_keys = layout.get("hotspot_kinds", {})
	for h: Dictionary in layout.get("hotspots", []):
		var rect: Array = h["rect"]
		var kind := String(h.get("kind", ""))
		if not _kind_keys.has(kind):
			push_error("GFRoom: hotspot '%s' için bilinmeyen tür '%s'." % [h["id"], kind])
		var talk: Dictionary = h.get(TALK_POINT_KEY, {})
		_hotspots.append({
			"id": String(h["id"]),
			"kind": kind,
			"x_min": float(rect[0]),
			"x_max": float(rect[2]),
			"y_top": float(rect[1]),
			"hint_if": String(h.get("hint_if", "")),
			"rect": Rect2(Vector2(rect[0], rect[1]), Vector2(float(rect[2]) - float(rect[0]), float(rect[3]) - float(rect[1]))),
			"talk_x": float(talk["x"]) if talk.has("x") else NAN,
			"npc_x": (float(rect[0]) + float(rect[2])) * 0.5,
		})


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
	player.arrived.connect(_on_player_arrived)


func _process(_delta: float) -> void:
	var blocked: bool = dialog_box.is_open() or _flow.is_busy()
	player.movement_enabled = not blocked
	if blocked:
		hint.visible = false
		_current = {}
		return
	if not _pending.is_empty() and not player.is_walking_to_target():
		_pending = {}
	var found := _find_hotspot(player.position.x)
	if found != _current:
		_current = found
		_update_hint()
	elif hint.visible:
		_place_hint()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and not _current.is_empty() and not dialog_box.is_open() 			and not _flow.is_busy():
		get_viewport().set_input_as_handled()
		interact_with(_current)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT 			and not dialog_box.is_open() and not _flow.is_busy():
		var local := make_input_local(event) as InputEventMouseButton
		var target := hotspot_at(local.position)
		if target.is_empty():
			return
		get_viewport().set_input_as_handled()
		if is_nan(float(target["talk_x"])):
			_walk_then_open(target, (float(target["x_min"]) + float(target["x_max"])) * 0.5)
		else:
			interact_with(target)


## E ile etkileşim: NPC'de konuşma noktasına yürüyüp ona döner, sonra açar; eşyada hemen açar.
func interact_with(h: Dictionary) -> void:
	var talk_x := float(h["talk_x"])
	if is_nan(talk_x):
		start_dialogue(String(h["id"]))
	else:
		_walk_then_open(h, talk_x)


func _walk_then_open(h: Dictionary, x: float) -> void:
	_pending = h
	player.walk_to(x)


func _on_player_arrived() -> void:
	if _pending.is_empty() or dialog_box.is_open() or _flow.is_busy():
		return
	var h := _pending
	_pending = {}
	if not is_nan(float(h["talk_x"])):
		player.face_towards(float(h["npc_x"]))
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
func start_dialogue(hotspot_id: String) -> void:
	if _dialogue == null:
		return
	var node_id := _dialogue.start_node_for(hotspot_id, get_node(GFDialogBox.MEMORY_PATH))
	if node_id.is_empty():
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
	return find_hotspot(_hotspots, x)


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
