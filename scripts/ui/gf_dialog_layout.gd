class_name GFDialogLayout
extends Resource
## Diyalog kutusunun sahneye göre düzeni: kutu ekranın altında mı üstünde mi, küçük portre mi kullanılır,
## portre kutunun içinde mi dışında mı. Her sahnedeki DialogBox örneği kendi düzenini seçer.
## Değerler resources/ui/ altındaki .tres dosyalarında durur (iç mekân: dialog_layout_interior.tres,
## cadde: dialog_layout_street.tres); kod sadece okur.

enum Edge { BOTTOM, TOP }

## Kutunun oturduğu ekran kenarı.
@export var edge: Edge = Edge.BOTTOM
## Açıksa portrenin hazır küçük sürümü (assets/characters/<karakter>/<portre>_kucuk.png) gösterilir.
## Portreler hiçbir düzende oyun içinde ölçeklenmez; dosya neyse 1:1 çizilir.
@export var use_small_portrait: bool = false
## Açıksa portre kutunun içinde, sol tarafta durur (alt kenarı kutunun alt kenarına oturur); ad etiketi ve
## metin portrenin sağında başlar. Kapalıysa portre kutunun üst kenarına oturur, ad etiketi kutunun üstündedir.
@export var portrait_inside_box: bool = false
