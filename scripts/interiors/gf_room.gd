class_name GFRoom
extends Node2D
## Bir iç mekânın kök düğümü. layout.json'dan zemini, oyuncu başlangıcını, Usta'nın yerini ve hotspot'ları okur.
## Oyuncunun x'i bir hotspot'un yatay aralığındaysa o hotspot'un üstünde, türüne göre çevrilmiş ipucu etiketini
## gösterir; interact basılınca o hotspot'un diyaloğunu başlatır. Aralıklar çakışırsa en dar aralık kazanır.
## Diyalog açıkken ya da sahne geçişi sürerken (GFFlow) oyuncu yürümez, ipucu gizlenir ve E yok sayılır.

const PLAYER_ID := "oyuncu"
const USTA_ID := "usta"

@export var settings: GFRoomSettings
@export var player: GFRoomPlayer
@export var camera: Camera2D
@export var usta: AnimatedSprite2D
## Aktif hotspot'un üstünde çıkan ipucu etiketi (oda koordinatlarında).
@export var hint: Label
@export var dialog_box: GFDialogBox

## { "id": String, "kind": String, "x_min": float, "x_max": float, "y_top": float }
var _hotspots: Array[Dictionary] = []
## Hotspot türü -> ipucu çeviri anahtarı (layout.json "hotspot_kinds").
var _kind_keys: Dictionary = {}
var _current: Dictionary = {}
var _dialogue: GFDialogue = null
var _flow: Node = null
var _gf: Node = null


func _ready() -> void:
	_gf = get_node(^"/root/GFSettings")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(settings.layout_path))
	if not parsed is Dictionary:
		push_error("GFRoom: %s okunamadı." % settings.layout_path)
		return
	var layout: Dictionary = parsed
	_setup_camera(layout)
	_setup_player(layout)
	_setup_usta(layout)
	_setup_hotspots(layout)
	_setup_hint()
	_setup_dialogue()
	# Ayarlar'da ipuçları açılıp kapanınca etiket hemen güncellenir.
	_gf.changed.connect(func(_section: String, _key: String) -> void: _update_hint())


func _setup_camera(layout: Dictionary) -> void:
	var canvas: Array = layout["canvas"]
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(canvas[0])
	camera.limit_bottom = int(canvas[1])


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
	const ANIM := &"anahtar"
	sheets.build(USTA_ID, {"anim_anahtar": {"anim": ANIM, "fps": settings.npc_fps}})
	var start: Dictionary = layout["usta_start"]
	var facing_left: bool = start.get("facing", "right") == "left"
	usta.position = Vector2(start["x"], start["y_feet"])
	usta.centered = false
	usta.sprite_frames = sheets.frames
	usta.flip_h = facing_left
	usta.offset = sheets.feet_offset(ANIM, facing_left)
	usta.play(ANIM)


func _setup_hotspots(layout: Dictionary) -> void:
	_hotspots.clear()
	_kind_keys = layout.get("hotspot_kinds", {})
	for h: Dictionary in layout.get("hotspots", []):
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


func _process(_delta: float) -> void:
	var blocked: bool = dialog_box.is_open() or _flow.is_busy()
	player.movement_enabled = not blocked
	if blocked:
		hint.visible = false
		_current = {}
		return
	var found := _find_hotspot(player.position.x)
	if found != _current:
		_current = found
		_update_hint()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and not _current.is_empty() and not dialog_box.is_open() 			and not _flow.is_busy():
		get_viewport().set_input_as_handled()
		start_dialogue(String(_current["id"]))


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
	player.movement_enabled = false
	hint.visible = false
	_current = {}


func _on_dialog_finished() -> void:
	_current = {}


## Etiketi aktif hotspot'un türüne göre doldurur ve dikdörtgeninin üst kenarının ortasına, hint_gap kadar yukarı koyar.
## Ayarlar'da etkileşim ipuçları gizliyse göstermez.
func _update_hint() -> void:
	if _current.is_empty() or not _gf.hints_visible():
		hint.visible = false
		return
	hint.text = String(_kind_keys.get(_current["kind"], ""))
	hint.reset_size()
	var center_x: float = (_current["x_min"] + _current["x_max"]) * 0.5
	hint.position = Vector2(
		roundf(center_x - hint.size.x * 0.5),
		roundf(_current["y_top"] - settings.hint_gap - hint.size.y)
	)
	hint.visible = true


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
