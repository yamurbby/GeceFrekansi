class_name GFStreetSky
extends Node2D
## Caddenin gökyüzü: dikey gradyan ve sabit tohumlu küçük beyaz yıldız pikselleri.
## Bir CanvasLayer içinde durur, bu yüzden kamerayla kaymaz.

@export var settings: GFStreetSettings

var _stars: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	_build_stars()
	queue_redraw()


func _build_stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = settings.star_seed
	var width := int(get_viewport_rect().size.x)
	_stars.clear()
	for i in settings.star_count:
		_stars.append(Vector2(rng.randi_range(0, width - 1), rng.randi_range(0, settings.star_max_y)))


func _draw() -> void:
	var size := get_viewport_rect().size
	var corners := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)])
	var colors := PackedColorArray([
		settings.sky_top_color, settings.sky_top_color,
		settings.sky_bottom_color, settings.sky_bottom_color,
	])
	draw_polygon(corners, colors)
	for star in _stars:
		draw_rect(Rect2(star, Vector2.ONE), Color.WHITE)
