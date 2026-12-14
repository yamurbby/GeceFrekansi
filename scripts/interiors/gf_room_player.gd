class_name GFRoomPlayer
extends Node2D
## İç mekânda yalnızca yatayda yürüyen oyuncu. Düğümün orijini ayak noktasıdır.
## Çizimler sağa bakar; sola giderken flip_h kullanılır.
## walk_to(x) ile bir hedefe kendiliğinden yürür (fare); A/D'ye basılınca hedef iptal olur.
## Elde taşınan şey (carry_item: CARRY_NONE / CARRY_BLANKET / CARRY_RECORD) yürüme ve bekleme animasyonunu seçer:
## battaniye -> ANIM_WALK_CARRY / ANIM_IDLE_CARRY, plak paketi -> ANIM_WALK_RECORD / ANIM_IDLE_RECORD.
## Hafızada MEMORY_CARRY anahtarında durur (hikâye bayraklarından ayrı); gece bitince CARRY_NONE'a döner (GFFlow).
## play_once(anim) bir animasyonu bir kez oynatır; bitene kadar oyuncu yürümez ve animasyonu başka bir şey değiştirmez.

const ANIM_WALK := &"yurume"
const ANIM_IDLE := &"bekleme"
const ANIM_WALK_CARRY := &"battaniye_yurume"
const ANIM_IDLE_CARRY := &"battaniye_bekleme"
## Dolaptan battaniye alma; bir kez oynar.
const ANIM_TAKE := &"battaniye_alma"
const ANIM_WALK_RECORD := &"plak_yurume"
const ANIM_IDLE_RECORD := &"plak_bekleme"
## Plakçı'dan paketi alma; bir kez oynar.
const ANIM_TAKE_RECORD := &"plak_alma"
## GFMemory'de elde taşınan şeyin anahtarı ve değerleri.
const MEMORY_CARRY := "elde_tasinan"
const CARRY_NONE := "yok"
const CARRY_BLANKET := "battaniye"
const CARRY_RECORD := "plak"

## walk_to hedefine varınca.
signal arrived
## Oyuncu yerinden her kıpırdadığında (A/D ya da walk_to).
signal moved
## play_once ile oynayan animasyon bitince.
signal one_shot_finished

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
## Elde taşınan şey (yürüme/bekleme animasyonlarını seçer).
var carry_item: String = CARRY_NONE
## play_once animasyonu sürüyor mu.
var _one_shot: bool = false


## Oyuncuyu kurar. sheets: oyuncunun SpriteFrames'i kurulmuş GFCharacterSheets.
func setup(sheets: GFCharacterSheets, spawn: Vector2, x_min: float, x_max: float, facing_left: bool) -> void:
	_sheets = sheets
	_x_min = x_min
	_x_max = x_max
	_facing_left = facing_left
	position = spawn
	sprite.centered = false
	sprite.sprite_frames = sheets.frames
	sprite.animation_finished.connect(_on_animation_finished)
	_set_animation(_idle_anim())


func _process(delta: float) -> void:
	if _sheets == null or _one_shot:
		return
	var direction := Input.get_axis(&"move_left", &"move_right") if movement_enabled else 0.0
	if not is_zero_approx(direction):
		_has_target = false
	elif _has_target and movement_enabled:
		_step_to_target(delta)
		return
	if is_zero_approx(direction):
		_set_animation(_idle_anim())
		return
	_facing_left = direction < 0.0
	_move_to(clampf(position.x + direction * settings.walk_speed * delta, _x_min, _x_max))
	_set_animation(_walk_anim())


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
	_set_animation(_idle_anim())


## anim'i bir kez oynatır (sayfa döngüsüz kurulmuş olmalı); bitince one_shot_finished yayılır.
func play_once(anim: StringName) -> void:
	_has_target = false
	_one_shot = true
	sprite.flip_h = _facing_left
	sprite.offset = _sheets.feet_offset(anim, _facing_left)
	sprite.play(anim)


func is_playing_once() -> bool:
	return _one_shot


## Elde taşınan şeyi değiştirir; play_once sürmüyorsa animasyon hemen değişir.
func set_carry(item: String) -> void:
	carry_item = item
	if not _one_shot and _sheets != null:
		_set_animation(_idle_anim())


func is_facing_left() -> bool:
	return _facing_left


func _step_to_target(delta: float) -> void:
	var step := settings.walk_speed * delta
	var diff := _target_x - position.x
	_facing_left = diff < 0.0
	if absf(diff) <= step:
		_move_to(_target_x)
		_has_target = false
		_set_animation(_idle_anim())
		arrived.emit()
		return
	_move_to(position.x + signf(diff) * step)
	_set_animation(_walk_anim())


func _move_to(x: float) -> void:
	if x != position.x:
		position.x = x
		moved.emit()


func _idle_anim() -> StringName:
	match carry_item:
		CARRY_BLANKET:
			return ANIM_IDLE_CARRY
		CARRY_RECORD:
			return ANIM_IDLE_RECORD
	return ANIM_IDLE


func _walk_anim() -> StringName:
	match carry_item:
		CARRY_BLANKET:
			return ANIM_WALK_CARRY
		CARRY_RECORD:
			return ANIM_WALK_RECORD
	return ANIM_WALK


func _on_animation_finished() -> void:
	if not _one_shot:
		return
	_one_shot = false
	_set_animation(_idle_anim())
	one_shot_finished.emit()


func _set_animation(anim: StringName) -> void:
	sprite.flip_h = _facing_left
	sprite.offset = _sheets.feet_offset(anim, _facing_left)
	if sprite.animation != anim or not sprite.is_playing():
		sprite.play(anim)
