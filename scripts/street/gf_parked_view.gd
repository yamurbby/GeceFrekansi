class_name GFParkedView
extends RefCounted
## Pembe arabanın caddede park ettiği yere göre görüş hesabı. Değerler caddenin layout.json'undan gelir:
## car.parked_x ve car.y (park yeri), street_end_x (caddenin sağ sonu). Arabanın genişliği çağırandan gelir
## (GFStreetSettings.car_texture).
## Dış sahnede kamera arabayı ortalar; araba içinde ön camdan uzak katmanın aynı dilimi görünür.

const CAR_KEY := "car"


## Ekranın sol kenarının cadde x'i: araba ekranın ortasında, cadde sınırları içinde, tam piksel.
static func camera_left(layout_path: String, view_width: float, car_width: float) -> float:
	var layout := load_layout(layout_path)
	if layout.is_empty():
		return 0.0
	return camera_left_for(layout, view_width, car_width)


## camera_left'in okunmuş layout'la hâli.
static func camera_left_for(layout: Dictionary, view_width: float, car_width: float) -> float:
	var car: Dictionary = layout[CAR_KEY]
	var center := float(car["parked_x"]) + car_width * 0.5
	var max_left := float(layout["street_end_x"]) - view_width
	return clampf(roundf(center - view_width * 0.5), 0.0, max_left)


## Arabanın park hâlindeki sol üst köşesi.
static func parked_position(layout: Dictionary) -> Vector2:
	var car: Dictionary = layout[CAR_KEY]
	return Vector2(float(car["parked_x"]), float(car["y"]))


## Caddenin layout.json'u; okunamazsa boş sözlük (ve hata).
static func load_layout(layout_path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(layout_path))
	if not parsed is Dictionary:
		push_error("GFParkedView: %s okunamadı." % layout_path)
		return {}
	return parsed


## Kamera camera_left'teyken parallax oranı ratio olan bir katmanın ekrandaki x'i (katman 0'dan başlıyorsa).
static func layer_screen_x(camera_left_x: float, ratio: float) -> float:
	return roundf(-camera_left_x * ratio)
