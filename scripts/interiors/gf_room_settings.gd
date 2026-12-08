class_name GFRoomSettings
extends Resource
## Bir iç mekânın ayar sayıları. Değerler resources/interiors/ altındaki .tres dosyalarında durur; kod sadece okur.

@export_group("Data")
## Odanın yerleşim dosyası (zemin, başlangıç noktaları, hotspot'lar).
@export_file("*.json") var layout_path: String = ""
## Karakter sprite sayfalarının bilgisi (kare sayısı, kare boyutu, ayak noktası).
@export_file("*.json") var characters_path: String = ""
## Odanın diyalog verisi (düğümler ve hotspot başlangıçları).
@export_file("*.json") var dialogue_path: String = ""

@export_group("Player")
## Oyuncunun yürüme hızı (piksel/saniye).
@export var walk_speed: float = 0.0
## Yürüme animasyonunun hızı (kare/saniye).
@export var walk_fps: float = 0.0
## Bekleme animasyonunun hızı (kare/saniye).
@export var idle_fps: float = 0.0

@export_group("NPC")
## Odadaki karakterin (Usta) animasyon hızı (kare/saniye).
@export var npc_fps: float = 0.0

@export_group("Hint")
## Etiket kutusunun alt kenarı ile aktif hotspot dikdörtgeninin üst kenarı arasındaki boşluk (piksel).
@export var hint_gap: float = 0.0
## Etiketin arkasındaki kutunun rengi (alfa = saydamlık).
@export var hint_bg_color: Color = Color.BLACK
## Yazı ile kutu kenarı arasındaki boşluk (x = sol/sağ, y = üst/alt, piksel).
@export var hint_padding: Vector2i = Vector2i.ZERO
