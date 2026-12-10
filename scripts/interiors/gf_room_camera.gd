class_name GFRoomCamera
extends Camera2D
## İç mekân kamerası: settings.camera_zoom kadar yakınlaşır ve oyuncuyu yumuşak bir ölü bölgeyle izler.
## Oyuncu ekran ortasından camera_dead_zone kadar uzaklaşınca hedef kayar; kamera hedefe camera_follow_speed ile
## yaklaşır. Odanın kenarlarında durur. Piksel sanatı bozulmasın diye görünen alanın sol üst köşesi camera_step
## dünya pikselinin katına yuvarlanır (1.25 × 4 = 5 ekran pikseli): böylece her kaydırmada piksel deseni aynı kalır.
## Dikeyde oda görünenden uzunsa oyuncunun ayağına göre (odanın altına yaslanarak) yerleşir.

@export var settings: GFRoomSettings

var _target: Node2D = null
var _room_size: Vector2 = Vector2.ZERO
## Kameranın yuvarlanmamış (yumuşak) merkezi.
var _smooth_center: Vector2 = Vector2.ZERO


## Kamerayı kurar ve hemen hedefe oturtur. room_size: odanın piksel boyutu.
func setup(target: Node2D, room_size: Vector2) -> void:
	_target = target
	_room_size = room_size
	anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	drag_horizontal_enabled = false
	drag_vertical_enabled = false
	position_smoothing_enabled = false
	zoom = Vector2.ONE * settings.camera_zoom
	limit_left = 0
	limit_top = 0
	limit_right = int(room_size.x)
	limit_bottom = int(room_size.y)
	_smooth_center = _clamp_center(target.position)
	position = _snapped(_smooth_center)
	enabled = true
	make_current()
	reset_smoothing()
	force_update_scroll()


## Görünen alanın dünya pikseli boyutu.
func view_size() -> Vector2:
	return get_viewport_rect().size / settings.camera_zoom


## Görünen alanın sol üst köşesi (dünya koordinatı).
func view_left_top() -> Vector2:
	return position - view_size() * 0.5


func _process(delta: float) -> void:
	if _target == null:
		return
	var goal := _smooth_center
	var dx := _target.position.x - _smooth_center.x
	if absf(dx) > settings.camera_dead_zone:
		goal.x = _target.position.x - signf(dx) * settings.camera_dead_zone
	goal = _clamp_center(Vector2(goal.x, _target.position.y))
	var t := 1.0 - exp(-settings.camera_follow_speed * delta)
	_smooth_center = _smooth_center.lerp(goal, t)
	position = _snapped(_smooth_center)


## Merkez: oda kenarlarının içinde; dikeyde ayak noktasını gösterecek biçimde.
func _clamp_center(center: Vector2) -> Vector2:
	var half := view_size() * 0.5
	return Vector2(
		clampf(center.x, half.x, maxf(half.x, _room_size.x - half.x)),
		clampf(center.y, half.y, maxf(half.y, _room_size.y - half.y))
	)


## Sol üst köşeyi camera_step'in katına yuvarlar (oda içinde kalarak).
func _snapped(center: Vector2) -> Vector2:
	var half := view_size() * 0.5
	var step := float(settings.camera_step)
	var max_left := floorf((_room_size.x - half.x * 2.0) / step) * step
	var max_top := floorf((_room_size.y - half.y * 2.0) / step) * step
	var left := clampf(roundf((center.x - half.x) / step) * step, 0.0, maxf(max_left, 0.0))
	var top := clampf(roundf((center.y - half.y) / step) * step, 0.0, maxf(max_top, 0.0))
	return Vector2(left, top) + half
