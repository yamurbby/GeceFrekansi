class_name GFSaveSettings
extends Resource
## Oyun kaydının ayarları. Değerler resources/save/save_settings.tres'te durur; kod sadece okur.

## Kayıt dosyasının yolu (user:// altında). Testler başka bir yol verir.
@export var path: String = ""
## Kayıt biçiminin sürümü; dosyadaki farklıysa kayıt yok sayılır.
@export var version: int = 0
