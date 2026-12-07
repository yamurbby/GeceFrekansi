class_name GFStreet
extends Node2D
## Bir caddenin kök düğümü. Ayar dosyasındaki parallax oranlarını far ve back katmanlarına uygular.

@export var settings: GFStreetSettings
@export var far_layer: Parallax2D
@export var back_layer: Parallax2D


func _ready() -> void:
	far_layer.scroll_scale = Vector2.ONE * settings.far_parallax_ratio
	back_layer.scroll_scale = Vector2.ONE * settings.back_parallax_ratio
