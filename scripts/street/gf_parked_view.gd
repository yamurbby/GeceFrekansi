class_name GFParkedView
extends RefCounted
## Pembe arabanın caddede park ettiği yere göre görüş hesabı. Değerler caddenin layout.json'undan gelir:
## car.parked_x ve car.file (arabanın görseli, genişliği için), street_end_x (caddenin sağ sonu).
## Dış sahnede kamera arabayı ortalar; araba içinde ön camdan uzak katmanın aynı dilimi görünür.

const CAR_KEY := "car"


## Ekranın sol kenarının cadde x'i: araba ekranın ortasında, cadde sınırları içinde, tam piksel.
static func camera_left(layout_path: String, view_width: float) -> float:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(layout_path))
	if not parsed is Dictionary:
		push_error("GFParkedView: %s okunamadı." % layout_path)
		return 0.0
	var layout: Dictionary = parsed
	var car: Dictionary = layout[CAR_KEY]
	var texture: Texture2D = load(layout_path.get_base_dir().path_join(String(car["file"])))
	var center := float(car["parked_x"]) + texture.get_width() * 0.5
	var max_left := float(layout["street_end_x"]) - view_width
	return clampf(roundf(center - view_width * 0.5), 0.0, max_left)


## Kamera camera_left'teyken parallax oranı ratio olan bir katmanın ekrandaki x'i (katman 0'dan başlıyorsa).
static func layer_screen_x(camera_left_x: float, ratio: float) -> float:
	return roundf(-camera_left_x * ratio)
