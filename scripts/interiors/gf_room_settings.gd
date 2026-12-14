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
## Sahne açılınca başlayan diyalog olayı (verideki "events"); boşsa yok.
@export var start_event: String = ""
## Bu bayrak doğruysa start_event başlamaz (örn. dükkâna ikinci giriş).
@export var start_event_skip_if: String = ""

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

@export_group("Record")
## Plak paketiyle yürüme / bekleme / paketi alma animasyonlarının hızı (kare/saniye). Alma bir kez oynar.
@export var record_walk_fps: float = 0.0
@export var record_idle_fps: float = 0.0
@export var record_take_fps: float = 0.0
## Bu bayrak doğruysa ve gece record_night ise oyuncu paketi taşır (paketli yürür ve bekler). Boşsa hiç.
@export var record_flag: String = ""
## Paketin taşındığı gece (GFFlow.current_night).
@export var record_night: int = 0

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
## Odadaki karakterin kimliği: karakter sayfalarındaki adı ve layout'taki hotspot'unun id'si.
@export var npc_id: String = ""
## layout.json'da NPC'nin yerini veren anahtar ({ x, y_feet, facing, sheet? }).
@export var npc_start_key: String = ""
## Layout'taki yerde "sheet" yoksa NPC'nin bekleme sayfası.
@export var npc_idle_sheet: String = ""
## NPC'nin diyalogda bir kez oynayan sayfaları (düğümdeki "anim" = sayfa adı, "anim_" öneki olmadan).
@export var npc_action_sheets: Array[String] = []
## Karakterin geri kalanının tersine çizilmiş sayfalar: bunlar oynarken görsel ters çevrilir ki NPC yine aynı yöne
## (örn. oyuncuya) baksın.
@export var npc_mirrored_sheets: Array[String] = []
## NPC'nin sayfaları başka bir dosyadaysa (karakterin kendi sprite.json'u); boşsa characters_path.
@export_file("*.json") var npc_sheets_path: String = ""
## true ise NPC'yle sadece solundan konuşulur (sağ taraf tezgâh arkası gibi): konuşma noktası hep soldadır.
@export var talk_left_only: bool = false
## Konuşma noktası: NPC ile oyuncunun görünen (şeffaf olmayan) sprite'ları arasında bırakılan boşluk (piksel).
## Her taraf için ayrı hesaplanır: birbirine bakan iki karakterin görünen kenarları (flip dahil) arası = talk_gap.
@export var talk_gap: float = 0.0
## NPC'nin [E] Konuş ipucu, oyuncu NPC'ye konuşma mesafesi + bu kadar yakınken çıkar (piksel).
@export var talk_hint_margin: float = 0.0
## Odadaki karakterin (Usta) animasyon hızı (kare/saniye).
@export var npc_fps: float = 0.0

@export_group("Hotspots")
## Hotspot türü -> ipucu çeviri anahtarı. layout.json'da "hotspot_kinds" varsa o da eklenir (layout'unki kazanır).
@export var hotspot_kinds: Dictionary = {}
## Hotspot id -> layout'ta olmayan alanlar: "kind", "hint_if", "konusma_noktasi" (NPC). Layout'taki değer kazanır.
@export var hotspot_extras: Dictionary = {}
## Hotspot id -> { "target": GFFlow hedefi, "entry": giriş, "save_place": yer adının çeviri anahtarı (isteğe bağlı) }.
## Hotspot'un o an diyaloğu yoksa E oraya çıkarır; save_place varsa çıkmadan önce ara kayıt yapılır (GFFlow).
@export var exits: Dictionary = {}

@export_group("Hint")
## Etiket kutusunun alt kenarı ile aktif hotspot dikdörtgeninin üst kenarı arasındaki boşluk (piksel).
@export var hint_gap: float = 0.0
## Etiketin arkasındaki kutunun rengi (alfa = saydamlık).
@export var hint_bg_color: Color = Color.BLACK
## Yazı ile kutu kenarı arasındaki boşluk (x = sol/sağ, y = üst/alt, piksel).
@export var hint_padding: Vector2i = Vector2i.ZERO
