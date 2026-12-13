extends SceneTree
## Headless test: oyun kaydı (GFSave autoload'u).
## Kayıt yokken boş; kaydedilen gece, başlık, hedef, giriş, yer ve saat geri okunuyor; hafızadaki değerlerin türleri
## (int, float, bool, metin, dizi, sözlük) korunuyor; sürümü farklı ya da eksik kayıt yok sayılıyor; continue_game
## hafızayı kayıttakiyle değiştiriyor; kayıt gerçek oyuncu kaydına değil testin dosyasına yazılıyor.
## Çalıştırma: --headless --path . --script res://tests/test_save.gd

const TEST_SAVE := "user://test_kayit_save.cfg"

var _fails := 0


func _check(ok: bool, msg: String) -> void:
	print(("OK   " if ok else "FAIL ") + msg)
	if not ok:
		_fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var save := root.get_node("GFSave")
	var memory := root.get_node("GFMemory")
	_check(save.settings.path == "user://kayit.cfg", "oyunun kayıt yolu user://kayit.cfg")
	save.settings.path = TEST_SAVE
	save.delete_save()
	memory.clear()
	_check(not save.has_save() and save.read().is_empty(), "kayıt yokken boş")

	memory.set_flag("gece", 2)
	memory.set_flag("usta_radyo", "soru")
	memory.set_flag("battaniye_alindi", true)
	memory.set_flag(GFNotes.KEY_UNREAD, 3)
	memory.set_flag(GFNotes.KEY_TIME, 12.5)
	memory.set_flag(GFNotes.KEY_MAIN, ["g1_ana_1", "g1_ana_2"])
	memory.set_flag("sozluk", {"a": 1})
	_check(save.save_game(2, "NIGHT_2_TITLE", "araba_ici", "gece2", "PLACE_TAMIRHANE"), "kaydedildi")
	_check(save.has_save() and FileAccess.file_exists(TEST_SAVE), "kayıt testin dosyasında")
	var d: Dictionary = save.read()
	_check(d["gece"] == 2 and d["baslik"] == "NIGHT_2_TITLE" and d["hedef"] == "araba_ici" and d["giris"] == "gece2"
		and d["yer"] == "PLACE_TAMIRHANE", "gece, başlık, hedef, giriş, yer")
	var m: Dictionary = d["hafiza"]
	_check(typeof(m["gece"]) == TYPE_INT and m["gece"] == 2, "int int kaldı")
	_check(typeof(m["battaniye_alindi"]) == TYPE_BOOL and m["battaniye_alindi"], "bool bool kaldı")
	_check(m["usta_radyo"] == "soru" and m[GFNotes.KEY_UNREAD] == 3 and is_equal_approx(m[GFNotes.KEY_TIME], 12.5), "metin, sayı, ondalık")
	_check(m[GFNotes.KEY_MAIN] == ["g1_ana_1", "g1_ana_2"] and m["sozluk"] == {"a": 1}, "dizi ve sözlük")

	# Kayıttan sonra hafıza değişse de kayıt değişmez.
	memory.set_flag("usta_radyo", "saka")
	_check(save.read()["hafiza"]["usta_radyo"] == "soru", "kayıt hafızanın kopyası")
	memory.restore(save.read()["hafiza"])
	_check(memory.get_flag("usta_radyo") == "soru" and memory.get_flag("gece") == 2, "restore: hafıza kayıttaki gibi")

	# Sürümü farklı kayıt yok sayılır.
	var cfg := ConfigFile.new()
	cfg.load(TEST_SAVE)
	cfg.set_value("kayit", "surum", save.settings.version + 1)
	cfg.save(TEST_SAVE)
	_check(not save.has_save(), "sürümü farklı kayıt yok sayılıyor")
	cfg.set_value("kayit", "surum", save.settings.version)
	cfg.erase_section_key("kayit", "hedef")
	cfg.save(TEST_SAVE)
	_check(not save.has_save(), "eksik kayıt yok sayılıyor")

	save.delete_save()
	_check(not FileAccess.file_exists(TEST_SAVE), "kayıt silindi")
	_check(not root.get_node("GFFlow").continue_game(), "kayıt yokken continue_game false")
	memory.clear()
	print("SONUC: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)
