class_name GFNightTitleSettings
extends Resource
## Gece başlığı ekranının ayarları. Değerler resources/title/night_title_settings.tres'te durur; kod sadece okur.
## Yazı makinesi hızı burada değil, GFSettings'teki "Metin hızı" ayarından gelir.

@export_group("Background")
@export var bg_color: Color = Color.BLACK
## Yıldız sayısı; yıldızlar ekranın üstünden star_max_y'ye kadar rastgele dağılır.
@export var star_count: int = 0
@export var star_max_y: int = 0
@export var star_color: Color = Color.WHITE
## Bir yıldızın göz kırpma süresi bu aralıktan seçilir (saniye).
@export var star_period_min: float = 0.0
@export var star_period_max: float = 0.0
## Göz kırparken en sönük hâlinin alfası.
@export var star_min_alpha: float = 0.0

@export_group("Title")
## Başlığın dikey ortası (ekran pikseli); yatayda ortalı.
@export var title_center_y: int = 0
@export var title_font_size: int = 0
@export var title_color: Color = Color.WHITE
## Arkadaki parıltı: kenar kalınlığı (piksel) ve rengi (alfa = şiddet).
@export var glow_size: int = 0
@export var glow_color: Color = Color.WHITE
## Başlığın belirme süresi (saniye).
@export var title_fade_time: float = 0.0

@export_group("Lines")
## İki anlatım satırının üst kenarları (ekran pikseli); yatayda ortalı.
@export var line_tops: Array[int] = []
@export var line_font_size: int = 0
@export var line_color: Color = Color.WHITE
## Bir satır bitince sonrakine geçmeden önceki bekleme (saniye).
@export var line_pause: float = 0.0

@export_group("Continue hint")
## İpucunun alt kenarının ekranın altından uzaklığı (piksel); yatayda ortalı.
@export var hint_bottom: int = 0
@export var hint_font_size: int = 0
@export var hint_color: Color = Color.WHITE
## Yanıp sönme süresi (saniye) ve en sönük alfa.
@export var hint_period: float = 0.0
@export var hint_min_alpha: float = 0.0

@export_group("Standalone")
## Sahne tek başına açılınca (GFFlow'da bekleyen gece yoksa) kullanılacak başlık, hedef ve giriş.
@export var fallback_title_key: String = ""
@export var fallback_target: String = ""
@export var fallback_entry: String = ""
