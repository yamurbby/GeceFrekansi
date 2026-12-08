class_name GFFlowSettings
extends Resource
## Sahne geçişlerinin ayarları: kararma süreleri ve rengi, gece sonu başlığı, diyalog hedeflerinin sahneleri.
## Değerler resources/flow/flow_settings.tres'te durur; kod sadece okur.

@export_group("Fade")
## Ekranın kararma süresi (saniye).
@export var fade_out_time: float = 0.0
## Kararmadan sonra yeni sahnenin açılma süresi (saniye). Gece sonu başlığı da bu sürede belirir.
@export var fade_in_time: float = 0.0
## Kararma rengi.
@export var fade_color: Color = Color.BLACK

@export_group("Night title")
## Gece sonu başlığının yazı boyutu (piksel, 8'in katı).
@export var title_font_size: int = 0
## Gece sonu başlığının rengi.
@export var title_color: Color = Color.WHITE

@export_group("Targets")
## Diyalogdaki fade_to hedefi -> sahne yolu.
@export var targets: Dictionary = {}
