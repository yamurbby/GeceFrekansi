class_name GFRoomPlayer
extends Node2D
## İç mekânda yalnızca yatayda yürüyen oyuncu. Düğümün orijini ayak noktasıdır.
## Çizimler sağa bakar; sola giderken flip_h kullanılır. Kamera bu düğümün çocuğudur.

const ANIM_WALK := &"yurume"
const ANIM_IDLE := &"bekleme"

@export var settings: GFRoomSettings
@export var sprite: AnimatedSprite2D

var _sheets: GFCharacterSheets = null
var _x_min: float = 0.0
var _x_max: float = 0.0
var _facing_left: bool = false
## false iken oyuncu yürümez (örn. diyalog açıkken) ve bekleme animasyonunda durur.
var movement_enabled: bool = true


## Oyuncuyu kurar. sheets: oyuncunun SpriteFrames'i kurulmuş GFCharacterSheets.
func setup(sheets: GFCharacterSheets, spawn: Vector2, x_min: float, x_max: float, facing_left: bool) -> void:
	_sheets = sheets
	_x_min = x_min
	_x_max = x_max
	_facing_left = facing_left
	position = spawn
	sprite.centered = false
	sprite.sprite_frames = sheets.frames
	_set_animation(ANIM_IDLE)


func _process(delta: float) -> void:
	if _sheets == null:
		return
	var direction := Input.get_axis(&"move_left", &"move_right") if movement_enabled else 0.0
	if is_zero_approx(direction):
		_set_animation(ANIM_IDLE)
		return
	_facing_left = direction < 0.0
	position.x = clampf(position.x + direction * settings.walk_speed * delta, _x_min, _x_max)
	_set_animation(ANIM_WALK)


func _set_animation(anim: StringName) -> void:
	sprite.flip_h = _facing_left
	sprite.offset = _sheets.feet_offset(anim, _facing_left)
	if sprite.animation != anim or not sprite.is_playing():
		sprite.play(anim)
