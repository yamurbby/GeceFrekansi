extends Node
## Autoload "GFMemory": oyunun hafıza bayrakları. Kaydı GFSave yapar (snapshot / restore).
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


## Bütün bayrakların kopyası (kayıt için).
func snapshot() -> Dictionary:
	return _flags.duplicate(true)


## Bayrakları kayıttakilerle değiştirir.
func restore(flags: Dictionary) -> void:
	_flags = flags.duplicate(true)


## Bütün bayrakları siler (yeni oyun ve testler için).
func clear() -> void:
	_flags.clear()
