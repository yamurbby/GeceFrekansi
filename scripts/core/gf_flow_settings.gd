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
## Gece sonunda, gece başlığı ekranından sonra gidilecek hedef (şimdilik ana menü).
@export var end_night_target: String = ""

@export_group("Targets")
## Diyalogdaki fade_to hedefi -> sahne yolu.
@export var targets: Dictionary = {}
