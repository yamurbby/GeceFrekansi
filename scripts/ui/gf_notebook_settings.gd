class_name GFNotebookSettings
extends Resource
## Not defterinin, sağ üstteki harita/defter ikonlarının ve rozetin ayarları. Değerler resources/ui/notebook_settings.tres'te durur; kod sadece okur.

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

@export_group("Pages")
## Madde noktasının sütunu (piksel): not metni ve açık hâli bu kadar içeriden başlar; satır kayınca da bu hizada kalır.
@export var bullet_width: int = 0
## Madde noktasının boyutu (piksel). Yazı tipinde "•" olmadığı için mürekkep renginde küçük bir kare çizilir.
@export var bullet_size: Vector2i = Vector2i.ZERO
## Madde noktasının, notun ilk satırının sol üstüne göre yeri (piksel).
@export var bullet_offset: Vector2i = Vector2i.ZERO
## Açık hâli (asıl notun altındaki ek satır) ile asıl not arasındaki boşluk (piksel).
@export var open_gap: int = 0
## Açık hâlinin yazı boyutu (piksel). Gece Piksel için 8'in katı.
@export var open_font_size: int = 0
## Açık hâlinin rengi.
@export var open_color: Color = Color.BLACK
## Sol sayfada polaroidin yanındaki gece başlığının yazı boyutu (piksel, 8'in katı) ve rengi.
@export var title_font_size: int = 0
@export var title_color: Color = Color.BLACK
## Gece başlığının çeviri anahtarı; %d gece numarası (gece başlığı ekranındakiyle aynı anahtar).
@export var night_title_key_format: String = ""
## Gece -> o gecenin sayfasındaki polaroid. Bir gece için yoksa defter görselindeki polaroid görünür.
@export var night_polaroids: Dictionary[int, Texture2D] = {}
## Sayfa çevirme okları: yazı (çevrilmez), boyutu (8'in katı) ve rengi. Yerleri layout_path'te.
@export var arrow_prev_text: String = ""
@export var arrow_next_text: String = ""
@export var arrow_font_size: int = 0
@export var arrow_color: Color = Color.BLACK

@export_group("Icons")
## Sağ üstteki defter ikonu; 1:1 çizilir (boyutu görselden gelir).
@export var icon_texture: Texture2D
## Defter ikonunun (en sağdaki ikon) ekranın sağ üst köşesinden uzaklığı (x = sağdan, y = üstten, piksel).
@export var icon_margin: Vector2i = Vector2i.ZERO
## Harita ikonu ile defter ikonu arasındaki boşluk (piksel). Harita ikonu defterin solunda.
@export var icon_gap: int = 0
## Harita ikonu için yer tutucu (görsel gelene kadar): kutunun boyutu (piksel). Defter ikonuyla dikeyde ortalı.
@export var map_placeholder_size: Vector2i = Vector2i.ZERO
## Yer tutucunun kutu rengi.
@export var map_placeholder_color: Color = Color.BLACK
## Yer tutucunun içindeki harita tuşu yazısının rengi.
@export var map_placeholder_text_color: Color = Color.WHITE
## Yer tutucunun yazı boyutu (piksel). Gece Piksel için 8'in katı.
@export var map_placeholder_font_size: int = 0

@export_group("Glow")
## Okunmamış not varken defter ikonunun bir parlama nabzının süresi (saniye; parlama + sönme).
@export var glow_seconds: float = 0.0
## Parlamanın en parlak anındaki modulate (1 = normal; büyüdükçe daha parlak).
@export var glow_brightness: float = 1.0

@export_group("Badge")
## Okunmamış not sayısını gösteren rozetin rengi.
@export var badge_color: Color = Color.RED
## Rozetteki sayının rengi.
@export var badge_text_color: Color = Color.WHITE
## Rozetteki sayının boyutu (piksel). Gece Piksel için 8'in katı.
@export var badge_font_size: int = 0
## Rozetin en küçük boyutu (piksel; tek haneli sayıda daire).
@export var badge_size: int = 0
## Rozetin merkezinin defter ikonunun sağ üst köşesine göre kayması (x sağa, y aşağı, piksel).
@export var badge_offset: Vector2i = Vector2i.ZERO
## Sayı en fazla bu kadar gösterilir; fazlası "<badge_max>+" olur.
@export var badge_max: int = 0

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
