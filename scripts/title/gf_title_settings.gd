class_name GFTitleSettings
extends Resource
## Başlık ekranının ayarları. Değerler resources/title/title_settings.tres'te durur; kod sadece okur.

@export_group("Title")
## Oyun adının sol üst köşesi (ekran pikseli).
@export var title_position: Vector2i = Vector2i.ZERO
## Oyun adının yazı boyutu (piksel, 8'in katı).
@export var title_font_size: int = 0
@export var title_color: Color = Color.WHITE
## Gölgenin kayması (piksel; x sağa, y aşağı) ve rengi.
@export var shadow_offset: Vector2i = Vector2i.ZERO
@export var shadow_color: Color = Color.BLACK
## Arkadaki parıltı: kenar kalınlığı (piksel) ve rengi (alfa = şiddet).
@export var glow_size: int = 0
@export var glow_color: Color = Color.WHITE

@export_group("Frequency")
## Başlığın altındaki frekans yazısı (çevrilmez).
@export var frequency_text: String = ""
## Başlığın alt kenarı ile frekans yazısı arasındaki boşluk (piksel).
@export var frequency_gap: int = 0
@export var frequency_font_size: int = 0
@export var frequency_color: Color = Color.WHITE

@export_group("Menu")
## Menünün sol üst köşesi (ekran pikseli).
@export var menu_position: Vector2i = Vector2i.ZERO
@export var menu_font_size: int = 0
## Satırlar arası boşluk (piksel).
@export var row_gap: int = 0
## Seçili satırın başındaki işaret.
@export var marker: String = ""
@export var selected_color: Color = Color.WHITE
@export var color: Color = Color.WHITE

@export_group("Save card")
## Kartın üstündeki ve altındaki boşluk (piksel; ikisi eşit).
@export var card_gap: int = 0
## Kartın iç boşluğu (piksel).
@export var card_padding: int = 0
@export var card_font_size: int = 0
## Kart satırları arası boşluk (piksel).
@export var card_line_gap: int = 0
@export var card_bg_color: Color = Color.BLACK
## Soldaki çizginin kalınlığı (piksel) ve rengi.
@export var card_line_width: int = 0
@export var card_line_color: Color = Color.WHITE
@export var card_night_color: Color = Color.WHITE
@export var card_place_color: Color = Color.WHITE
@export var card_time_color: Color = Color.WHITE
## Kartın açılıp kapanma süresi (saniye).
@export var card_anim_time: float = 0.0

@export_group("Footer")
## Alt soldaki yazıların sol kenarı ve ekranın altından uzaklığı (piksel).
@export var footer_x: int = 0
@export var footer_bottom: int = 0
@export var footer_font_size: int = 0
@export var footer_line_gap: int = 0
@export var footer_color: Color = Color.WHITE

@export_group("Ambience")
## Yıldızların yerleri (ekran pikseli).
@export var stars: Array[Vector2i] = []
@export var star_color: Color = Color.WHITE
## Bir yıldızın göz kırpma süresi bu aralıktan seçilir (saniye).
@export var star_period_min: float = 0.0
@export var star_period_max: float = 0.0
## Göz kırparken en sönük hâlinin alfası.
@export var star_min_alpha: float = 0.0
## Yıldızların süre ve fazlarını seçen sabit tohum (her açılışta aynı).
@export var star_seed: int = 0
## Kulenin kırmızı ışığı: yer (ekran pikseli), boyut (piksel), renk, yanık ve sönük süre (saniye).
@export var beacon_position: Vector2i = Vector2i.ZERO
@export var beacon_size: int = 0
@export var beacon_color: Color = Color.WHITE
@export var beacon_on_time: float = 0.0
@export var beacon_off_time: float = 0.0
## Her yanışta genişleyen halka: başlangıç ve bitiş yarıçapı (piksel), süre (saniye), başlangıç alfası.
@export var ring_start_radius: float = 0.0
@export var ring_end_radius: float = 0.0
@export var ring_time: float = 0.0
@export var ring_start_alpha: float = 0.0

@export_group("Screens")
## "Ayarlar" seçilince üstte açılan sahne.
@export var settings_scene: PackedScene

@export_group("Debug")
## Kayıt sistemi yokken Devam Et'i ve kayıt kartını denemek için sahte kayıt.
@export var debug_fake_save: bool = false
@export var fake_night_key: String = ""
@export var fake_place_key: String = ""
@export var fake_time: String = ""
