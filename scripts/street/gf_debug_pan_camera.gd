# GEÇİCİ: oyuncu eklenince kaldırılacak
class_name GFDebugPanCamera
extends Camera2D
## Caddeyi test etmek için yatay kaydırılan kamera (A/D ya da sol/sağ ok).
## Sol üst köşeye sabitli (anchor_mode = Fixed Top Left): position.x, ekranın sol kenarının cadde x'idir.

@export var settings: GFStreetSettings


# GEÇİCİ: L tuşuyla Türkçe <-> İngilizce geçişi (sadece test için).
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_toggle_lang"):
		var next_locale := "en" if TranslationServer.get_locale().begins_with("tr") else "tr"
		TranslationServer.set_locale(next_locale)


func _process(delta: float) -> void:
	var direction := Input.get_axis(&"debug_pan_left", &"debug_pan_right")
	if is_zero_approx(direction):
		return
	var max_x := float(limit_right) - get_viewport_rect().size.x
	position.x = clampf(position.x + direction * settings.debug_pan_speed * delta, float(limit_left), max_x)
