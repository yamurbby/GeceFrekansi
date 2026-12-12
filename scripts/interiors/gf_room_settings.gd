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

@export_group("Blanket")
## Battaniye alınırken oyuncunun yürüyüp durduğu x (dolabın önü, dünya pikseli). Oyuncu sonra dolaba döner.
@export var cabinet_stand_x: float = 0.0
## anim_battaniye_alma'nın hızı (kare/saniye); bir kez oynar.
@export var take_fps: float = 0.0
## anim_battaniye_alma'da battaniyenin ele geçtiği kare (0'dan sayılır); bu karede dolap boş görsele geçer.
@export var take_grab_frame: int = 0
## Battaniyeyle yürüme animasyonunun hızı (kare/saniye).
@export var carry_walk_fps: float = 0.0
## Battaniyeyle bekleme animasyonunun hızı (kare/saniye).
@export var carry_idle_fps: float = 0.0

@export_group("Camera")
## İç mekân kamerasının yakınlaşması (1 = yok).
@export var camera_zoom: float = 1.0
## Kameranın sol üst köşesi bu kadar dünya pikselinin katına yuvarlanır. zoom × adım tam sayı olmalı (1.25 × 4 = 5):
## böylece kamera kaydıkça piksel deseni oynamaz, titreme olmaz.
@export var camera_step: int = 1
## Ölü bölge: oyuncu ekran ortasından bu kadar (dünya pikseli) uzaklaşmadan kamera kıpırdamaz.
@export var camera_dead_zone: float = 0.0
## Kameranın hedefine yaklaşma hızı (1/saniye; büyük = daha çabuk).
@export var camera_follow_speed: float = 0.0

@export_group("NPC")
## Konuşma noktası: NPC ile oyuncunun görünen (şeffaf olmayan) sprite'ları arasında bırakılan boşluk (piksel).
## Her taraf için ayrı hesaplanır: birbirine bakan iki karakterin görünen kenarları (flip dahil) arası = talk_gap.
@export var talk_gap: float = 0.0
## NPC'nin [E] Konuş ipucu, oyuncu NPC'ye konuşma mesafesi + bu kadar yakınken çıkar (piksel).
@export var talk_hint_margin: float = 0.0
## Odadaki karakterin (Usta) animasyon hızı (kare/saniye).
@export var npc_fps: float = 0.0

@export_group("Hint")
## Etiket kutusunun alt kenarı ile aktif hotspot dikdörtgeninin üst kenarı arasındaki boşluk (piksel).
@export var hint_gap: float = 0.0
## Etiketin arkasındaki kutunun rengi (alfa = saydamlık).
@export var hint_bg_color: Color = Color.BLACK
## Yazı ile kutu kenarı arasındaki boşluk (x = sol/sağ, y = üst/alt, piksel).
@export var hint_padding: Vector2i = Vector2i.ZERO
