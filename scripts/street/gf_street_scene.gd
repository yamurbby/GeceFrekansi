class_name GFStreetScene
extends Node2D
## Caddede yürünen sahne (cadde_varis). Önce pembe araba ekranın solundan gelir ve park yerinde sabit
## yavaşlamayla durur (kamera park yerini ortalayarak sabit). Sonra oyuncu arabanın sağında belirir ve
## start_event diyaloğu açılır. Ardından oyuncu kaldırımda A/D ile yürür; kamera ölü bölgeli olarak onu izler.
## Hotspot'lar: binalar layout'taki x + genişlik, araba park yeri + görsel genişliği aralığında. Oyuncunun x'i
## bir aralıktaysa etiket çıkar, E diyaloğu açar (aralıklar çakışırsa en dar kazanır, GFRoom kuralı).
## Fareyle bir hotspot'a tıklanınca oyuncu onun ortasına yürür, varınca diyalog açılır.
## Diyalog açıkken ya da sahne geçişi sürerken oyuncu yürümez, ipuçları gizlenir ve E/tıklama yok sayılır.
## Gece (GFFlow.current_night): hotspot'ların "nights" listesine göre seçilir; o gecenin verisi night_dialogues'tan;
## records_open_from_night'tan itibaren Plakçı açık. GFFlow.entry settings.entry_spawns'ta ise (2. gece) araba gelişi
## olmaz, araba caddede yoktur ve oyuncu o binanın önünde belirir. "enter"li hotspot'ta E o hedefe geçirir.

const PLAYER_ID := "oyuncu"
const SHEET_WALK := "cadde_yurume"
const SHEET_IDLE := "cadde_bekleme"
const LAYERS_KEY := "layers"
const FRONT_KEY := "front"
const SETTINGS_PATH := ^"/root/GFSettings"

@export var settings: GFStreetSceneSettings
@export var street: GFStreet
@export var street_debug_camera: Camera2D
@export var camera: Camera2D
@export var player: GFRoomPlayer
## Aktif hotspot'un üstündeki etiket (cadde koordinatlarında).
@export var hint: Label
## Ekranın altındaki yürüme ipucu (CanvasLayer içinde).
@export var walk_hint: Label
@export var dialog_box: GFDialogBox

## Araba geliyor mu (true iken oyuncu gizli, girdiler kapalı).
var arriving: bool = true
## Arabanın şu anki hızı (piksel/saniye).
var car_velocity: float = 0.0
## Oyuncu ilk adımını attı mı (yürüme ipucu bir daha çıkmaz).
var has_walked: bool = false

## { "id", "kind", "x_min", "x_max", "y_top", "rect": Rect2 }
var _hotspots: Array[Dictionary] = []
var _current: Dictionary = {}
## Fareyle seçilip yürünmekte olan hotspot'un id'si.
var _pending_id: String = ""
var _layout: Dictionary = {}
var _car_width: float = 0.0
var _parked: Vector2 = Vector2.ZERO
var _dialogue: GFDialogue = null
## Şu anki gece (GFFlow.current_night).
var night: int = 1
var _flow: Node = null
var _memory: Node = null
var _gf: Node = null


func _ready() -> void:
	add_to_group(GFNotes.SCENE_GROUP)
	hint.add_to_group(GFNotes.HINT_GROUP)
	walk_hint.add_to_group(GFNotes.HINT_GROUP)
	_flow = get_node(GFDialogBox.FLOW_PATH)
	_memory = get_node(GFDialogBox.MEMORY_PATH)
	_gf = get_node(SETTINGS_PATH)
	_layout = GFParkedView.load_layout(settings.layout_path)
	if _layout.is_empty():
		return
	night = _flow.current_night()
	street.set_records_open(settings.records_open_from_night > 0 and night >= settings.records_open_from_night)
	_car_width = street.car.texture.get_width()
	_parked = GFParkedView.parked_position(_layout)
	_setup_camera()
	_setup_car()
	_setup_hotspots()
	_setup_hints()
	_dialogue = GFDialogue.new()
	if not _dialogue.load_file(String(settings.night_dialogues.get(night, settings.dialogue_path))):
		_dialogue = null
	player.visible = false
	player.arrived.connect(_on_player_arrived)
	player.moved.connect(_on_player_moved)
	dialog_box.started.connect(_on_dialog_started)
	_gf.changed.connect(func(_section: String, _key: String) -> void:
		_update_hint()
		_update_walk_hint())
	var spawn := String(settings.entry_spawns.get(String(_flow.entry), ""))
	if not spawn.is_empty():
		_spawn_at(spawn)


## Caddenin test kamerası kapanır; kamera park yerini ortalar, sınırlar caddenin kendisi.
func _setup_camera() -> void:
	street_debug_camera.enabled = false
	street_debug_camera.set_process(false)
	street_debug_camera.set_process_unhandled_input(false)
	var view := get_viewport_rect().size
	var canvas: Array = _layout["canvas"]
	camera.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(_layout["street_end_x"])
	camera.limit_bottom = int(canvas[1])
	camera.drag_horizontal_enabled = true
	camera.drag_vertical_enabled = false
	camera.drag_left_margin = settings.camera_drag_margin
	camera.drag_right_margin = settings.camera_drag_margin
	var left := GFParkedView.camera_left_for(_layout, view.x, _car_width)
	camera.position = Vector2(left + view.x * 0.5, view.y * 0.5)
	camera.enabled = true
	camera.make_current()
	# Sürükleme açıkken ekran ortası kendiliğinden konuma gelmez: ilk görüşü konuma hizala.
	camera.align()
	camera.force_update_scroll()


## Araba ekranın sol kenarının hemen dışından başlar.
func _setup_car() -> void:
	var left := GFParkedView.camera_left_for(_layout, get_viewport_rect().size.x, _car_width)
	street.car.position = Vector2(left - _car_width, _parked.y)
	car_velocity = settings.car_speed


func _setup_hotspots() -> void:
	_hotspots.clear()
	var buildings: Dictionary = {}
	for b: Dictionary in _layout[LAYERS_KEY][FRONT_KEY]:
		buildings[String(b["name"])] = b
	var door_top := float(_layout["road_top"]) - float(_layout["door_height_px"])
	for h: Dictionary in settings.hotspots:
		if h.has("nights") and not (h["nights"] as Array).has(night):
			continue
		var target := String(h["target"])
		var kind := String(h["kind"])
		if not settings.hotspot_kinds.has(kind):
			push_error("GFStreetScene: hotspot '%s' için bilinmeyen tür '%s'." % [h["id"], kind])
		var rect: Rect2
		var y_top: float
		if target == GFStreetSceneSettings.TARGET_CAR:
			rect = Rect2(_parked, street.car.texture.get_size())
			y_top = _parked.y
		elif buildings.has(target):
			var b: Dictionary = buildings[target]
			rect = Rect2(float(b["x"]), float(b["y"]), float(b["w"]), float(b["h"]))
			y_top = door_top
		else:
			push_error("GFStreetScene: '%s' layout'ta yok." % target)
			continue
		_hotspots.append({
			"id": String(h["id"]),
			"kind": kind,
			"x_min": rect.position.x,
			"x_max": rect.end.x,
			"y_top": y_top,
			"rect": rect,
			"enter": String(h.get("enter", "")),
		})


func _setup_hints() -> void:
	var ps := settings.player_settings
	var box := StyleBoxFlat.new()
	box.bg_color = ps.hint_bg_color
	box.content_margin_left = ps.hint_padding.x
	box.content_margin_right = ps.hint_padding.x
	box.content_margin_top = ps.hint_padding.y
	box.content_margin_bottom = ps.hint_padding.y
	hint.add_theme_stylebox_override(&"normal", box)
	hint.visible = false
	walk_hint.text = settings.walk_hint_key
	walk_hint.add_theme_font_size_override(&"font_size", settings.walk_hint_font_size)
	var walk_box := StyleBoxFlat.new()
	walk_box.bg_color = settings.walk_hint_bg_color
	walk_box.content_margin_left = settings.walk_hint_padding.x
	walk_box.content_margin_right = settings.walk_hint_padding.x
	walk_box.content_margin_top = settings.walk_hint_padding.y
	walk_box.content_margin_bottom = settings.walk_hint_padding.y
	walk_hint.add_theme_stylebox_override(&"normal", walk_box)
	walk_hint.visible = false


func _process(delta: float) -> void:
	if _layout.is_empty():
		return
	if arriving:
		_drive(delta)
		return
	camera.position.x = player.position.x
	var blocked := _is_blocked()
	player.movement_enabled = not blocked
	if not _pending_id.is_empty() and not player.is_walking_to_target():
		_pending_id = ""
	if blocked:
		hint.visible = false
		_current = {}
	else:
		var found := GFRoom.find_hotspot(_hotspots, player.position.x)
		if found != _current:
			_current = found
			_update_hint()
	_update_walk_hint()


## Araba park yerine kadar car_speed ile, son car_brake_distance pikselde sabit yavaşlamayla gider
## (v² = 2·a·kalan, a = hız² / (2·fren yolu)). Park yerine varınca tam oraya oturur.
func _drive(delta: float) -> void:
	var car := street.car
	var remaining := _parked.x - car.position.x
	if remaining > settings.car_brake_distance:
		car_velocity = settings.car_speed
	else:
		car_velocity = settings.car_speed * sqrt(maxf(remaining, 0.0) / settings.car_brake_distance)
	var step := car_velocity * delta
	if remaining <= 0.0 or step >= remaining:
		car.position.x = _parked.x
		car_velocity = 0.0
		_land()
		return
	car.position.x += step


## Araba durdu: oyuncu arabanın sağında belirir, başlangıç diyaloğu açılır.
func _land() -> void:
	arriving = false
	_show_player(_parked.x + _car_width + settings.player_spawn_gap)
	if _dialogue != null:
		var node_id := _dialogue.event_node(settings.start_event)
		if not node_id.is_empty():
			dialog_box.start(_dialogue, node_id)


## Araba gelişi olmadan: araba caddede yok, oyuncu binanın (layout'taki ad) ortasında belirir; kamera onu ortalar.
func _spawn_at(building: String) -> void:
	arriving = false
	street.car.visible = false
	for b: Dictionary in _layout[LAYERS_KEY][FRONT_KEY]:
		if String(b["name"]) == building:
			_show_player(float(b["x"]) + float(b["w"]) * 0.5)
			camera.align()
			camera.force_update_scroll()
			return
	push_error("GFStreetScene: '%s' layout'ta yok." % building)


## Oyuncuyu x'te, kaldırımda, sağa bakarak gösterir.
func _show_player(x: float) -> void:
	var sheets := GFCharacterSheets.new()
	if sheets.load_file(settings.characters_path):
		var ps := settings.player_settings
		sheets.build(PLAYER_ID, {
			SHEET_WALK: {"anim": GFRoomPlayer.ANIM_WALK, "fps": ps.walk_fps},
			SHEET_IDLE: {"anim": GFRoomPlayer.ANIM_IDLE, "fps": ps.idle_fps},
		})
		player.setup(
			sheets,
			Vector2(x, settings.ground_y),
			settings.walk_margin,
			float(_layout["street_end_x"]) - settings.walk_margin,
			false
		)
	player.visible = true
	camera.position.x = player.position.x


## Not defteri için sinematik an: pembe arabanın caddeye gelişi.
func is_cinematic() -> bool:
	return arriving


func _is_blocked() -> bool:
	return arriving or dialog_box.is_open() or _flow.is_busy()


func _unhandled_input(event: InputEvent) -> void:
	if _layout.is_empty() or _is_blocked():
		return
	if event.is_action_pressed(&"interact") and not _current.is_empty():
		get_viewport().set_input_as_handled()
		_activate(_current)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var local := make_input_local(event) as InputEventMouseButton
		var target := hotspot_at(local.position)
		if target.is_empty():
			return
		get_viewport().set_input_as_handled()
		_pending_id = String(target["id"])
		player.walk_to((target["x_min"] + target["x_max"]) * 0.5)


## Cadde noktasını içeren en dar hotspot (tıklama alanı: binanın ya da arabanın dikdörtgeni).
func hotspot_at(point: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_width := INF
	for h in _hotspots:
		var rect: Rect2 = h["rect"]
		if rect.has_point(point) and rect.size.x < best_width:
			best_width = rect.size.x
			best = h
	return best


## Hotspot'u kullanır: "enter"liyse o hedefe girilir, değilse diyaloğu açılır.
func _activate(h: Dictionary) -> void:
	var enter := String(h.get("enter", ""))
	if enter.is_empty():
		start_dialogue(String(h["id"]))
	else:
		_flow.go_to(enter, null, "")


## Hotspot'un diyaloğunu başlangıç düğümünden açar.
func start_dialogue(hotspot_id: String) -> void:
	if _dialogue == null:
		return
	var node_id := _dialogue.start_node_for(hotspot_id, _memory)
	if node_id.is_empty():
		push_warning("GFStreetScene: '%s' için diyalog yok." % hotspot_id)
		return
	dialog_box.start(_dialogue, node_id)


func _on_player_arrived() -> void:
	if _pending_id.is_empty() or _is_blocked():
		return
	var id := _pending_id
	_pending_id = ""
	for h in _hotspots:
		if String(h["id"]) == id:
			_activate(h)
			return


func _on_player_moved() -> void:
	has_walked = true


func _on_dialog_started() -> void:
	player.cancel_walk()
	_pending_id = ""
	player.movement_enabled = false
	hint.visible = false
	_current = {}


## Etiketi aktif hotspot'un türüne göre doldurur; y_top'un hint_gap kadar üstüne, aralığın ortasına koyar.
func _update_hint() -> void:
	if _current.is_empty() or not _gf.hints_visible():
		hint.visible = false
		return
	hint.text = String(settings.hotspot_kinds.get(_current["kind"], ""))
	hint.reset_size()
	var center_x: float = (_current["x_min"] + _current["x_max"]) * 0.5
	hint.position = Vector2(
		roundf(center_x - hint.size.x * 0.5),
		roundf(_current["y_top"] - settings.player_settings.hint_gap - hint.size.y)
	)
	hint.visible = true


## Yürüme ipucu: oyuncu ilk adımını atana kadar, engel yokken, altta ortada.
func _update_walk_hint() -> void:
	var show: bool = not arriving and not has_walked and not _is_blocked() and _gf.hints_visible()
	if walk_hint.visible == show:
		return
	walk_hint.visible = show
	if show:
		var screen := get_viewport_rect().size
		walk_hint.reset_size()
		walk_hint.position = Vector2(roundf((screen.x - walk_hint.size.x) * 0.5),
			screen.y - settings.walk_hint_bottom_margin - walk_hint.size.y)
