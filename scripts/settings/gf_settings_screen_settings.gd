class_name GFSettingsScreenSettings
extends Resource
## Ayarlar ekranının görünüş ayarları. Değerler resources/settings/settings_screen.tres'te durur; kod sadece okur.
## Varsayılan değerler, sınırlar ve seçenek listeleri GFSettingsDefaults'tadır.

@export var defaults: GFSettingsDefaults

@export_group("Screen")
## Arka plan görselinin üstündeki koyu perde.
@export var curtain_color: Color = Color.BLACK
## "AYARLAR" yazısının sol üst köşesi, boyu ve rengi.
@export var heading_position: Vector2i = Vector2i.ZERO
@export var heading_font_size: int = 0
@export var heading_color: Color = Color.WHITE

@export_group("Tabs")
## İlk sekmenin sol üst köşesi (ekran pikseli).
@export var tabs_position: Vector2i = Vector2i.ZERO
@export var tab_font_size: int = 0
## Sekme yazısı ile zemini arasındaki boşluk (x = sol/sağ, y = üst/alt).
@export var tab_padding: Vector2i = Vector2i.ZERO
## Sekmeler arası boşluk (piksel).
@export var tab_gap: int = 0
@export var tab_selected_bg: Color = Color.WHITE
@export var tab_selected_text: Color = Color.BLACK
@export var tab_text: Color = Color.WHITE
## Sekme çubuğunun iki yanındaki tuş simgeleri: biçim (%s = tuş adı), boyut, renk, sekmelerle arasındaki boşluk.
@export var key_icon_format: String = ""
@export var key_icon_font_size: int = 0
@export var key_icon_color: Color = Color.WHITE
@export var key_icon_gap: int = 0

@export_group("Rows")
## Satırların kutusu (ekran pikseli) ve rengi, iç boşluğu.
@export var box_rect: Rect2i = Rect2i()
@export var box_color: Color = Color.BLACK
@export var box_padding: int = 0
## Bir satırın yüksekliği (piksel).
@export var row_height: int = 0
@export var row_font_size: int = 0
## Değer sütununun kutunun iç sol kenarından uzaklığı (piksel).
@export var value_column_x: int = 0
## Seçili satırın başındaki işaret.
@export var marker: String = ""
@export var row_color: Color = Color.WHITE
@export var row_selected_color: Color = Color.WHITE
## Seçili satırın arkasındaki vurgu şeridi.
@export var highlight_color: Color = Color.WHITE
## Seçenek değerinin solundaki ve sağındaki oklar (tıklanabilir).
@export var option_left: String = ""
@export var option_right: String = ""
## Yüzde biçimi (%d = değer).
@export var percent_format: String = ""

@export_group("Slider")
## Çubuğun parça sayısı, bir parçanın boyutu, parçalar arası boşluk (piksel).
@export var bar_segments: int = 0
@export var bar_segment_size: Vector2i = Vector2i.ZERO
@export var bar_segment_gap: int = 0
@export var bar_filled_color: Color = Color.WHITE
@export var bar_empty_color: Color = Color.WHITE
## Çubuk ile yüzde yazısı arasındaki boşluk (piksel).
@export var bar_text_gap: int = 0

@export_group("Footer")
## Alttaki tuş ipucunun sol kenarı ve ekranın altından uzaklığı (piksel).
@export var footer_x: int = 0
@export var footer_bottom: int = 0
@export var footer_color: Color = Color.WHITE
