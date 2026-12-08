class_name GFOutsideScene
extends Node2D
## Tamirhanenin önü (dis_tamirhane): caddenin görüntüsü, kamera pembe arabayı ortalayarak sabit.
## Karakter ve yürüme yok; diyalog GFFlow ile gelir. Caddenin geçici test kamerası (A/D kaydırma, L dil) kapatılır.

@export var street: GFStreet
@export var street_debug_camera: Camera2D
@export var camera: Camera2D
## Caddenin yerleşim dosyası (arabanın park yeri için).
@export_file("*.json") var street_layout_path: String = ""


func _ready() -> void:
	street_debug_camera.enabled = false
	street_debug_camera.set_process(false)
	street_debug_camera.set_process_unhandled_input(false)
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	camera.position = Vector2(GFParkedView.camera_left(street_layout_path, get_viewport_rect().size.x), 0.0)
	camera.enabled = true
	camera.make_current()
