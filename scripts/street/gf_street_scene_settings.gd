class_name GFStreetSceneSettings
extends Resource
## Caddede oynanan sahnelerin (cadde_varis, dis_tamirhane) ayar sayıları.
## Değerler resources/street/ altındaki .tres dosyalarında durur; kod sadece okur.

const TARGET_CAR := "car"

@export_group("Data")
## Caddenin yerleşim dosyası (binalar, arabanın park yeri, yolun üstü, kapı yüksekliği).
@export_file("*.json") var layout_path: String = ""
## Karakter sprite sayfalarının bilgisi.
@export_file("*.json") var characters_path: String = ""
## Sahnenin diyalog verisi (olaylar ve hotspot başlangıçları).
@export_file("*.json") var dialogue_path: String = ""
## Araba durup oyuncu inince başlayan diyalog olayı.
@export var start_event: String = ""
## Oyuncu ve karakter ayarları (yürüme hızı, animasyon hızları, hotspot etiketi görünüşü).
@export var player_settings: GFRoomSettings

@export_group("Walk")
## Karakterlerin ayak çizgisi (kaldırım, cadde y'si).
@export var ground_y: float = 0.0
## Oyuncunun caddenin iki ucuna en çok ne kadar yaklaşabileceği (piksel).
@export var walk_margin: float = 0.0
## Kameranın ölü bölgesi: oyuncu ekran ortasından bu oranda uzaklaşmadan kamera kıpırdamaz (Camera2D drag margin).
@export var camera_drag_margin: float = 0.0

@export_group("Arrival")
## Pembe arabanın geliş hızı (piksel/saniye).
@export var car_speed: float = 0.0
## Arabanın durmadan önce sabit yavaşlamayla aldığı yol (piksel).
@export var car_brake_distance: float = 0.0
## Oyuncunun arabanın sağ ucundan ne kadar sağda belirdiği (piksel).
@export var player_spawn_gap: float = 0.0

@export_group("Hotspots")
## { "id": hotspot adı (diyalog verisindeki), "target": layout'taki bina adı ya da "car", "kind": tür }.
@export var hotspots: Array[Dictionary] = []
## Hotspot türü -> ipucu çeviri anahtarı.
@export var hotspot_kinds: Dictionary = {}

## Hotspot'larda isteğe bağlı alanlar: "nights" (hangi gecelerde var; yoksa her gece), "enter" (E'de diyalog
## yerine o GFFlow hedefine girilir).

@export_group("Nights")
## Gece numarası -> o gecenin caddedeki diyalog verisi (yoksa dialogue_path).
@export var night_dialogues: Dictionary = {}
## Bu geceden itibaren Plakçı açık (açık görsel).
@export var records_open_from_night: int = 0
## GFFlow girişi -> oyuncunun önünde belirdiği bina (layout'taki ad). Bu girişlerde araba gelişi olmaz ve pembe
## araba caddede yoktur (tamirhanenin içinde); oyuncu binanın ortasında, sağa bakarak belirir.
@export var entry_spawns: Dictionary = {}

@export_group("Walk hint")
## Yürüme ipucunun yazı boyutu, ekranın altından uzaklığı, kutu rengi ve iç boşluğu.
@export var walk_hint_key: String = ""
@export var walk_hint_font_size: int = 0
@export var walk_hint_bottom_margin: int = 0
@export var walk_hint_bg_color: Color = Color.BLACK
@export var walk_hint_padding: Vector2i = Vector2i.ZERO

@export_group("Outside")
## dis_tamirhane: oyuncunun arabanın sağ ucundan uzaklığı ve Usta ile oyuncu arasındaki uzaklık (piksel).
@export var outside_player_gap: float = 0.0
@export var outside_pair_gap: float = 0.0
