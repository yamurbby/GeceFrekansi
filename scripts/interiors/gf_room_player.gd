class_name GFRoomPlayer
extends Node2D
## İç mekânda yalnızca yatayda yürüyen oyuncu. Düğümün orijini ayak noktasıdır.
## Çizimler sağa bakar; sola giderken flip_h kullanılır.
## walk_to(x) ile bir hedefe kendiliğinden yürür (fare); A/D'ye basılınca hedef iptal olur.

const ANIM_WALK := &"yurume"
const ANIM_IDLE := &"bekleme"

## walk_to hedefine varınca.
signal arrived
## Oyuncu yerinden her kıpırdadığında (A/D ya da walk_to).
signal moved

@export var settings: GFRoomSettings
@export var sprite: AnimatedSprite2D

var _sheets: GFCharacterSheets = null
var _x_min: float = 0.0
var _x_max: float = 0.0
var _facing_left: bool = false
## false iken oyuncu yürümez (örn. diyalog açıkken) ve bekleme animasyonunda durur.
var movement_enabled: bool = true
var _has_target: bool = false
var _target_x: float = 0.0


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
	if not is_zero_approx(direction):
		_has_target = false
	elif _has_target and movement_enabled:
		_step_to_target(delta)
		return
	if is_zero_approx(direction):
		_set_animation(ANIM_IDLE)
		return
	_facing_left = direction < 0.0
	_move_to(clampf(position.x + direction * settings.walk_speed * delta, _x_min, _x_max))
	_set_animation(ANIM_WALK)


## Oyuncuyu yürüme sınırları içinde x'e yürütür; varınca arrived yayılır. Zaten oradaysa hemen yayılır.
func walk_to(x: float) -> void:
	_target_x = clampf(x, _x_min, _x_max)
	_has_target = true
	if is_equal_approx(position.x, _target_x):
		_has_target = false
		arrived.emit()


## walk_to hedefi sürüyor mu.
func is_walking_to_target() -> bool:
	return _has_target


func cancel_walk() -> void:
	_has_target = false


## Oyuncuyu verilen x'e doğru döndürür (konuşma noktasında NPC'ye bakmak için).
func face_towards(x: float) -> void:
	if not is_equal_approx(x, position.x):
		_facing_left = x < position.x
	_set_animation(ANIM_IDLE)


func is_facing_left() -> bool:
	return _facing_left


func _step_to_target(delta: float) -> void:
	var step := settings.walk_speed * delta
	var diff := _target_x - position.x
	_facing_left = diff < 0.0
	if absf(diff) <= step:
		_move_to(_target_x)
		_has_target = false
		_set_animation(ANIM_IDLE)
		arrived.emit()
		return
	_move_to(position.x + signf(diff) * step)
	_set_animation(ANIM_WALK)


func _move_to(x: float) -> void:
	if x != position.x:
		position.x = x
		moved.emit()


func _set_animation(anim: StringName) -> void:
	sprite.flip_h = _facing_left
	sprite.offset = _sheets.feet_offset(anim, _facing_left)
	if sprite.animation != anim or not sprite.is_playing():
		sprite.play(anim)
