class_name GFOutsideScene
extends Node2D
## Tamirhanenin önü (dis_tamirhane): caddenin görüntüsü, kamera pembe arabayı ortalayarak sabit.
## Arabanın sağında cadde boyutunda oyuncu (bekleme) ve Usta (duruş) birbirlerine bakarak durur.
## Plakçı, caddedeki gibi records_open_from_night'tan itibaren açık.
## Yürüme yok; diyalog GFFlow ile gelir. Caddenin geçici test kamerası (A/D kaydırma, L dil) kapatılır.

const PLAYER_ID := "oyuncu"
const USTA_ID := "usta"
const SHEET_PLAYER := "cadde_bekleme"
const SHEET_USTA := "cadde_durus"
const ANIM_PLAYER := &"bekleme"
const ANIM_USTA := &"durus"

@export var settings: GFStreetSceneSettings
@export var street: GFStreet
@export var street_debug_camera: Camera2D
@export var camera: Camera2D
@export var player: AnimatedSprite2D
@export var usta: AnimatedSprite2D


func _ready() -> void:
	add_to_group(GFNotes.SCENE_GROUP)
	street_debug_camera.enabled = false
	street_debug_camera.set_process(false)
	street_debug_camera.set_process_unhandled_input(false)
	var layout := GFParkedView.load_layout(settings.layout_path)
	if layout.is_empty():
		return
	var night: int = get_node(GFDialogBox.FLOW_PATH).current_night()
	street.set_records_open(settings.records_open_from_night > 0 and night >= settings.records_open_from_night)
	var car_width := float(street.car.texture.get_width())
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	camera.position = Vector2(GFParkedView.camera_left_for(layout, get_viewport_rect().size.x, car_width), 0.0)
	camera.enabled = true
	camera.make_current()
	var player_x := GFParkedView.parked_position(layout).x + car_width + settings.outside_player_gap
	var fps := settings.player_settings
	_setup_character(player, PLAYER_ID, SHEET_PLAYER, ANIM_PLAYER, fps.idle_fps, player_x, false)
	_setup_character(usta, USTA_ID, SHEET_USTA, ANIM_USTA, fps.npc_fps, player_x + settings.outside_pair_gap, true)


## Karakteri tek animasyonla kurar; ayak noktası (x, ground_y)'ye gelir.
## Not defteri için sinematik an: tamirhanenin önü baştan sona ara sahne.
func is_cinematic() -> bool:
	return true


func _setup_character(sprite: AnimatedSprite2D, character_id: String, sheet: String, anim: StringName,
		fps: float, x: float, facing_left: bool) -> void:
	var sheets := GFCharacterSheets.new()
	if not sheets.load_file(settings.characters_path):
		return
	sheets.build(character_id, {sheet: {"anim": anim, "fps": fps}})
	sprite.position = Vector2(x, settings.ground_y)
	sprite.centered = false
	sprite.sprite_frames = sheets.frames
	sprite.flip_h = facing_left
	sprite.offset = sheets.feet_offset(anim, facing_left)
	sprite.play(anim)
