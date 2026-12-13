extends Node
## Autoload "GFSave": oyun kaydı. Tek kayıt yeri vardır; yeni kayıt eskisinin üstüne yazılır.
## Kayıtta: hangi gece (gece numarası ve başlık anahtarı), nereden sürüleceği (GFFlow hedefi ve giriş), kayıt
## kartındaki yer adı (çeviri anahtarı), kayıt saati ve GFMemory'nin bütün bayrakları (not defteri dahil).
## Dosya ConfigFile biçiminde (değerlerin türleri korunur: int int, bool bool kalır).
## class_name yok (autoload adıyla çakışmasın diye).

const MEMORY_PATH := ^"/root/GFMemory"
const SECTION := "kayit"
const KEY_VERSION := "surum"
const KEY_NIGHT := "gece"
const KEY_TITLE := "baslik"
const KEY_TARGET := "hedef"
const KEY_ENTRY := "giris"
const KEY_PLACE := "yer"
const KEY_TIME := "zaman"
const KEY_MEMORY := "hafiza"
## Kayıt kartındaki saatin biçimi: gün.ay.yıl saat:dakika.
const TIME_FORMAT := "%02d.%02d.%04d %02d:%02d"

var settings: GFSaveSettings = preload("res://resources/save/save_settings.tres")


## Kaydeder: gece, başlık anahtarı, devam edilecek hedef ve giriş, yer adı ve şu anki hafıza.
func save_game(night: int, title_key: String, target: String, entry: String, place_key: String) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, KEY_VERSION, settings.version)
	cfg.set_value(SECTION, KEY_NIGHT, night)
	cfg.set_value(SECTION, KEY_TITLE, title_key)
	cfg.set_value(SECTION, KEY_TARGET, target)
	cfg.set_value(SECTION, KEY_ENTRY, entry)
	cfg.set_value(SECTION, KEY_PLACE, place_key)
	cfg.set_value(SECTION, KEY_TIME, _now_text())
	cfg.set_value(SECTION, KEY_MEMORY, get_node(MEMORY_PATH).snapshot())
	var err := cfg.save(settings.path)
	if err != OK:
		push_error("GFSave: %s kaydedilemedi (%d)." % [settings.path, err])
		return false
	return true


## Geçerli bir kayıt var mı.
func has_save() -> bool:
	return not read().is_empty()


## Kaydı okur: { gece, baslik, hedef, giris, yer, zaman, hafiza }. Kayıt yoksa ya da sürümü farklıysa boş.
func read() -> Dictionary:
	if not FileAccess.file_exists(settings.path):
		return {}
	var cfg := ConfigFile.new()
	if cfg.load(settings.path) != OK:
		push_error("GFSave: %s okunamadı." % settings.path)
		return {}
	if int(cfg.get_value(SECTION, KEY_VERSION, -1)) != settings.version:
		return {}
	var out := {}
	for key in [KEY_NIGHT, KEY_TITLE, KEY_TARGET, KEY_ENTRY, KEY_PLACE, KEY_TIME, KEY_MEMORY]:
		if not cfg.has_section_key(SECTION, key):
			return {}
		out[key] = cfg.get_value(SECTION, key)
	return out


## Kaydı siler (testler için).
func delete_save() -> void:
	if FileAccess.file_exists(settings.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(settings.path))


func _now_text() -> String:
	var t := Time.get_datetime_dict_from_system()
	return TIME_FORMAT % [t["day"], t["month"], t["year"], t["hour"], t["minute"]]
