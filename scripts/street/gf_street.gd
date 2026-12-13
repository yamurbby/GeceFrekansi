class_name GFStreet
extends Node2D
## Bir caddenin kök düğümü. Ayar dosyasındaki parallax oranlarını far ve back katmanlarına,
## tabela renklerini tabela yazılarına, arabanın görselini Car düğümüne uygular.

@export var settings: GFStreetSettings
@export var far_layer: Parallax2D
@export var back_layer: Parallax2D
@export var garage_sign: Label
@export var records_sign: Label
## Pembe araba (sol üst köşesi park yeri; görseli ayardan).
@export var car: Sprite2D
## Plakçının kapalı ve açık (layout'taki night_variant) görselleri.
@export var records_closed: Sprite2D
@export var records_open: Sprite2D


func _ready() -> void:
	far_layer.scroll_scale = Vector2.ONE * settings.far_parallax_ratio
	back_layer.scroll_scale = Vector2.ONE * settings.back_parallax_ratio
	garage_sign.add_theme_color_override(&"font_color", settings.sign_color_garage)
	records_sign.add_theme_color_override(&"font_color", settings.sign_color_records)
	car.texture = settings.car_texture


## Plakçı açık mı (açık görsel kapalının yerine geçer).
func set_records_open(open: bool) -> void:
	records_open.visible = open
	records_closed.visible = not open
