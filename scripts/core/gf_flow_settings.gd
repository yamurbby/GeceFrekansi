class_name GFFlowSettings
extends Resource
## Sahne geçişlerinin ayarları: kararma süreleri ve rengi, gece başlığı ekranı, hedeflerin sahneleri.
## Değerler resources/flow/flow_settings.tres'te durur; kod sadece okur.

@export_group("Fade")
## Ekranın kararma süresi (saniye).
@export var fade_out_time: float = 0.0
## Kararmadan sonra yeni sahnenin açılma süresi (saniye).
@export var fade_in_time: float = 0.0
## Kararma rengi.
@export var fade_color: Color = Color.BLACK

@export_group("Night title")
## Gece başlığı ekranının hedef adı (targets içinde).
@export var night_screen_target: String = ""
## Gece sonunda, gece başlığı ekranından sonra gidilecek hedef; sonraki gece night_starts'ta yoksa (ana menü).
@export var end_night_target: String = ""
## Gecelerin başlangıcı: gece başlığı anahtarı -> { "night": gece numarası, "target": hedef, "entry": giriş,
## "place": kayıt kartındaki yer adının çeviri anahtarı }. Gece bitince bir sonraki gece buradaysa başlık ekranından
## sonra oraya gidilir ve gecenin başı kaydedilir.
@export var night_starts: Dictionary = {}

@export_group("Targets")
## Diyalogdaki fade_to hedefi -> sahne yolu.
@export var targets: Dictionary = {}
