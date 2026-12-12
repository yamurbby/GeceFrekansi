class_name GFNotebookSettings
extends Resource
## Not defterinin ve köşe notunun ayarları. Değerler resources/ui/notebook_settings.tres'te durur; kod sadece okur.

@export_group("Data")
## Notların tanımları (GFNotes biçimi).
@export_file("*.json") var data_path: String = ""

@export_group("Book")
## Defterin görseli; ekranda ortalanır. Bloknot görseli değişirse burası ve layout_path değişir.
@export var book_texture: Texture2D
## Defter görselinin yazı alanları (left_page_text, right_page_text: görselin kendi koordinatlarında
## sol, üst, sağ, alt).
@export_file("*.json") var layout_path: String = ""
## Defterdeki yazının boyutu (piksel). Gece Piksel için 8'in katı.
@export var font_size: int = 0
## Mürekkep rengi (notların yazısı).
@export var ink_color: Color = Color.BLACK
## Defterde notlar arasındaki boşluk (piksel).
@export var note_gap: int = 0
## Defter açıkken arkasındaki oyun ekranını karartan perdenin rengi (alfa = koyuluk).
@export var dim_color: Color = Color.TRANSPARENT

@export_group("Corner note")
## Yeni ana not (ya da açık hâli) gelince sağ üstte kısa süre görünen küçük notun ayarları.
## Zemini diyalog kutusunun rengi (dialog_settings.box_color).
@export var dialog_settings: GFDialogSettings
## Küçük notun ekranın sağ üst köşesinden uzaklığı (x = sağdan, y = üstten, piksel).
@export var corner_margin: Vector2i = Vector2i.ZERO
## Küçük notun en fazla genişliği (piksel, kutu dahil); uzun metin alt satıra kayar.
@export var corner_max_width: int = 0
## Küçük notun iç boşluğu (x = sol/sağ, y = üst/alt, piksel).
@export var corner_padding: Vector2i = Vector2i.ZERO
## Küçük notun yazı rengi.
@export var corner_text_color: Color = Color.WHITE
## Küçük notun yazı boyutu (piksel). Gece Piksel için 8'in katı.
@export var corner_font_size: int = 0
## Küçük notun belirme süresi (saniye).
@export var corner_fade_in_seconds: float = 0.0
## Küçük notun tam göründüğü süre (saniye; belirme ve solma hariç).
@export var corner_show_seconds: float = 0.0
## Küçük notun solma süresi (saniye).
@export var corner_fade_out_seconds: float = 0.0

@export_group("Notebook icon")
## Köşedeki defter simgesi; 1:1 çizilir (boyutu görselden gelir).
@export var icon_texture: Texture2D
## Simgenin ekranın sağ üst köşesinden uzaklığı (x = sağdan, y = üstten, piksel).
@export var icon_margin: Vector2i = Vector2i.ZERO
## Simgenin solundaki tuş yazısı ("J") ile simge arasındaki boşluk (piksel).
@export var icon_key_gap: int = 0
## Tuş yazısının rengi.
@export var icon_key_color: Color = Color.WHITE
## Tuş yazısının boyutu (piksel). Gece Piksel için 8'in katı.
@export var icon_key_font_size: int = 0
## Yeni not gösterildikten sonra simge kaç kez yanıp söner.
@export var icon_blink_count: int = 0
## Bir yanıp sönmenin süresi (saniye; sönme + yanma).
@export var icon_blink_seconds: float = 0.0
## Yanıp sönerken simgenin en düşük opaklığı (0–1).
@export var icon_blink_min_alpha: float = 0.0

@export_group("Close hint")
## Defter açıkken altta görünen kapatma ipucunun alt kenarının ekranın altından uzaklığı (piksel). Yatayda ortalı.
@export var close_hint_bottom_margin: int = 0
## Kapatma ipucunun kutu rengi (alfa = saydamlık).
@export var close_hint_bg_color: Color = Color.BLACK
## Kapatma ipucunun iç boşluğu (x = sol/sağ, y = üst/alt, piksel).
@export var close_hint_padding: Vector2i = Vector2i.ZERO
## Kapatma ipucunun yazı boyutu (piksel). Gece Piksel için 8'in katı.
@export var close_hint_font_size: int = 0

@export_group("Open hint")
## Oyuncu bir ana notta bu kadar (saniye) kalırsa notun açık hâli gösterilir (sadece açık hâli olan notlarda).
@export var open_hint_seconds: float = 0.0
