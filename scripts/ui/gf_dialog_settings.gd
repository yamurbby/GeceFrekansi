class_name GFDialogSettings
extends Resource
## Diyalog kutusunun ayar sayıları ve renkleri. Değerler resources/ui/dialog_settings.tres'te durur; kod sadece okur.

@export_group("Box")
## Metin kutusunun boyutu (piksel). Kutu ekranın altına, yatayda ortalı oturur.
@export var box_size: Vector2i = Vector2i.ZERO
## Kutu kenarı ile içerik arasındaki boşluk (piksel, her yanda).
@export var padding: int = 0
## Kutudaki satırlar (metin, seçenekler) arasındaki boşluk (piksel).
@export var line_gap: int = 0
## Kutunun rengi (alfa = saydamlık).
@export var box_color: Color = Color.BLACK

@export_group("Dim")
## Diyalog açıkken sahnenin üstüne gelen perdenin rengi (alfa = koyuluk).
@export var dim_color: Color = Color.TRANSPARENT

@export_group("Text")
## Yazı boyutu (piksel). Gece Piksel için 8'in katı.
@export var font_size: int = 0
## Konuşma metninin rengi.
@export var text_color: Color = Color.WHITE

@export_group("Name tag")
## Ad etiketinin zemin rengi.
@export var name_tag_color: Color = Color.WHITE
## Ad etiketindeki yazının rengi.
@export var name_color: Color = Color.BLACK
## Ad etiketinin iç boşluğu (x = sol/sağ, y = üst/alt, piksel).
@export var name_tag_padding: Vector2i = Vector2i.ZERO
## Ad etiketinin kutunun sol kenarından uzaklığı (piksel). Etiketin alt kenarı kutunun üst kenarına değer.
@export var name_tag_offset_x: int = 0

@export_group("Choices")
## Seçili seçeneğin rengi.
@export var choice_selected_color: Color = Color.WHITE
## Seçili olmayan seçeneklerin rengi.
@export var choice_color: Color = Color.WHITE
## Seçili seçeneğin önündeki işaret. Seçili olmayanlarda aynı genişlikte görünmez durur (hizalama bozulmasın diye).
@export var choice_marker: String = ""
