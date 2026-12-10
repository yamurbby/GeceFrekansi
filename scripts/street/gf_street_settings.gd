class_name GFStreetSettings
extends Resource
## Bir caddenin ayar sayıları. Değerler resources/street/ altındaki .tres dosyalarında durur; kod sadece okur.

@export_group("Parallax")
## Far katmanının kamera kaymasına oranı (0 = hiç kaymaz, 1 = ön planla aynı kayar).
@export var far_parallax_ratio: float = 0.0
## Back katmanının kamera kaymasına oranı.
@export var back_parallax_ratio: float = 0.0

@export_group("Sky")
## Gökyüzü gradyanının üst rengi.
@export var sky_top_color: Color = Color.BLACK
## Gökyüzü gradyanının alt rengi.
@export var sky_bottom_color: Color = Color.BLACK
## Gökyüzündeki yıldız sayısı.
@export var star_count: int = 0
## Yıldızların bulunabileceği en alt y (ekran pikseli, dahil).
@export var star_max_y: int = 0
## Yıldız yerleşiminin rastgele tohumu; aynı tohum her açılışta aynı gökyüzünü verir.
@export var star_seed: int = 0

@export_group("Car")
## Pembe arabanın caddedeki görseli (Car düğümü ve park görüşü bunu kullanır).
@export var car_texture: Texture2D

@export_group("Signs")
## Tamirhane tabelasının yazı rengi.
@export var sign_color_garage: Color = Color.WHITE
## Plakçı tabelasının yazı rengi.
@export var sign_color_records: Color = Color.WHITE

@export_group("Debug")
## Geçici test kamerasının kaydırma hızı (piksel/saniye).
@export var debug_pan_speed: float = 0.0
