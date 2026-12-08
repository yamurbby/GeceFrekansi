class_name GFCarInterior
extends Node2D
## Araba içi: arabanın iç görseli tam ekran; ön camın (görselin saydam kısmı) arkasında gece gökyüzü ve caddenin
## uzak şehir katmanı görünür. Uzak katman, dış sahnenin (araba ortada) gösterdiği dilimle aynı yerde durur.

@export var street_settings: GFStreetSettings
@export var far_layer: Sprite2D
## Caddenin yerleşim dosyası (arabanın park yeri için).
@export_file("*.json") var street_layout_path: String = ""


func _ready() -> void:
	var left := GFParkedView.camera_left(street_layout_path, get_viewport_rect().size.x)
	far_layer.position = Vector2(GFParkedView.layer_screen_x(left, street_settings.far_parallax_ratio), 0.0)
