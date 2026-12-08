extends Node
## Autoload "GFMemory": oyunun hafıza bayrakları. Sadece bellekte durur; kaydetme/yükleme yok.
## class_name yok, çünkü autoload adıyla aynı olursa Godot ikisini çakıştırır.
## Not: Object'te zaten get()/set() olduğu için metotlar get_flag()/set_flag() adını taşır.

var _flags: Dictionary = {}


## Bayrağın değeri; hiç yazılmamışsa default.
func get_flag(flag: String, default: Variant = null) -> Variant:
	return _flags.get(flag, default)


func set_flag(flag: String, value: Variant) -> void:
	_flags[flag] = value


func has_flag(flag: String) -> bool:
	return _flags.has(flag)


## Bütün bayrakları siler (testler için).
func clear() -> void:
	_flags.clear()
