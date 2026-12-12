extends SceneTree
## Headless test: 1. gecenin not defteri notları (data/notes/defter.json).
## Her ana ve kenar notunun tetikleyicisi (mevcut bayraklar ve gösterilen diyalog düğümleri), ana notların sırası,
## 4. notun açık hâli, çeviriler (TR/EN, NOT_DEFTERI.md'deki metinler) ve kenar notlarında alıntılanan radyo ve Usta
## repliklerinin İngilizcesinin i18n'deki mevcut çevirilerle aynı olması.
## Çalıştırma: --headless --path . --script res://tests/test_notes_gece1.gd

const DATA := "res://data/notes/defter.json"

var _fails := 0
var _memory: Node
var _n := GFNotes.new()


func _check(ok: bool, msg: String) -> void:
	print(("OK   " if ok else "FAIL ") + msg)
	if not ok:
		_fails += 1


func _initialize() -> void:
	_memory = root.get_node("GFMemory")
	_memory.clear()
	_check(_n.load_file(DATA), "defter.json okundu")
	_test_flow()
	_test_texts()
	_memory.clear()
	print("SONUC: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


func _main() -> Array:
	var out: Array = []
	for d in _n.main_notes(_memory):
		out.append(d["id"])
	return out


func _side() -> Array:
	var out: Array = []
	for d in _n.side_notes(_memory):
		out.append(d["id"])
	return out


func _node(id: String) -> void:
	_n.record_node(_memory, id)
	_n.update(_memory)


func _flag(flag: String, value: Variant) -> void:
	_memory.set_flag(flag, value)
	_n.update(_memory)


## Gecenin akışı: düğümler ve bayraklar diyalog verisindeki sırayla.
func _test_flow() -> void:
	_n.update(_memory)
	_check(_main().is_empty() and _side().is_empty(), "başta not yok")
	_node("radyo_bas")
	_node("oksuruk_1")
	_check(_main().is_empty(), "araba öksürünce henüz not yok")
	_node("varis_1")
	_node("varis_2")
	_flag("varis_bitti", true)
	_check(_main() == ["g1_ana_1"], "caddeye varınca (varis_bitti): 1. not")
	_node("afis_once")
	_node("radyo_once")
	_check(_side().is_empty(), "konuşmadan önce afiş/radyo bakışı kenar notu eklemiyor")
	_node("giris_5")
	_flag("usta_giris_bitti", true)
	_check(_main() == ["g1_ana_1", "g1_ana_2"], "Getir bakalım (usta_giris_bitti): 2. not")
	_node("araba_2")
	_flag("usta_araba_soruldu", false)
	_check(_side().is_empty(), "usta_araba_soruldu = false: kenar notu yok")
	_flag("usta_araba_soruldu", true)
	_check(_side() == ["g1_kenar_araba"], "usta_araba_soruldu = true: araba kenar notu")
	_node("sinyal_1")
	_node("sinyal_2")
	_check(not _side().has("g1_kenar_sinyal"), "radyo konuşurken sinyal notu henüz yok")
	_node("sinyal_3")
	_check(_side().has("g1_kenar_sinyal"), "Kapat şunu (sinyal_3): sinyal kenar notu")
	_node("karar_1")
	_check(_main().back() == "g1_ana_3", "Yakıt pompası (karar_1): 3. not")
	_node("karar_5")
	_memory.set_flag("usta_karar_bitti", true)
	_flag("usta_ilk_konusma_bitti", true)
	_check(_main() == ["g1_ana_1", "g1_ana_2", "g1_ana_3", "g1_ana_4"], "battaniye satırı (usta_ilk_konusma_bitti): 4. not")
	_check(not _n.add_time(_memory, 179.0, 180.0), "4. notta 179 sn: açık hâl yok")
	_check(_n.add_time(_memory, 1.0, 180.0) and _n.is_open_unlocked(_memory, "g1_ana_4"), "180 sn: 4. notun açık hâli")
	_node("afis_araba_1")
	_check(_side().has("g1_kenar_afis"), "afişe bakınca (afis_araba_1), sinyal duyulmuş: afiş kenar notu")
	_node("radyo_1")
	_check(_side().has("g1_kenar_radyo"), "radyoya bakınca (radyo_1): radyo kenar notu")
	_node("dolap_1")
	_flag("battaniye_alindi", true)
	_check(_main().back() == "g1_ana_5" and _main().size() == 5, "battaniye alınınca: 5. not")
	_node("veda_uyumuyor_4")
	_check(not _side().has("g1_kenar_gunaydin"), "vedada günaydın notu yok")
	_node("kapanis_2")
	_check(_side() == ["g1_kenar_araba", "g1_kenar_sinyal", "g1_kenar_afis", "g1_kenar_radyo", "g1_kenar_gunaydin"],
		"Günaydın (kapanis_2): bütün kenar notları eklenme sırasıyla (%s)" % [_side()])

	# Afişin diğer sürümü ve sinyal duyulmadan bakış
	_memory.clear()
	_node("afis_1")
	_check(not _side().has("g1_kenar_afis"), "sinyal duyulmadıysa afiş kenar notu yok")
	_node("sinyal_2")
	_check(_side().has("g1_kenar_afis"), "afis_1 + sinyal_2: afiş kenar notu")
	_memory.clear()


func _tr(locale: String, key: String) -> String:
	TranslationServer.set_locale(locale)
	return TranslationServer.translate(key)


## Bir metindeki ilk "…" alıntısı.
func _quote(text: String) -> String:
	var parts := text.split("\"")
	return parts[1] if parts.size() >= 3 else ""


func _test_texts() -> void:
	var tr_texts := {
		"NOT_G1_ANA_1": "Araba öksürdü ve sustu. Işığı yanan tek yer bir tamirhane. Şansımı deneyeyim.",
		"NOT_G1_ANA_4_ACIK": "Dolap, tamirhanenin giriş kapısının hemen yanında.",
		"NOT_G1_KENAR_SINYAL": "Radyo kendiliğinden açıldı. \"Burası Gece Frekansı. Ben Gece Bekçisi… ve yanımda…\" Sonra kesildi. Usta'nın elinden anahtar düştü.",
	}
	for key: String in tr_texts:
		_check(_tr("tr", key) == tr_texts[key], "TR %s" % key)
	for d: Dictionary in _n.main_defs + _n.side_defs:
		for k in ["text", "open"]:
			if d.has(k):
				var key := String(d[k])
				_check(_tr("tr", key) != key and _tr("en", key) != key and _tr("tr", key) != _tr("en", key),
					"%s TR ve EN çevirisi var" % key)
	# Alıntılar: TR alıntı mevcut TR repliğin parçası, EN alıntı mevcut EN repliğin aynı parçası.
	var quotes := {"NOT_G1_KENAR_SINYAL": "G1_RADYO_BEKCI", "NOT_G1_KENAR_ARABA": "G1_USTA_HERARABA"}
	for key: String in quotes:
		var src := String(quotes[key])
		var q_tr := _quote(_tr("tr", key))
		var q_en := _quote(_tr("en", key))
		_check(not q_tr.is_empty() and _tr("tr", src).contains(q_tr), "%s TR alıntı %s'nin parçası" % [key, src])
		_check(not q_en.is_empty() and _tr("en", src).contains(q_en), "%s EN alıntı mevcut çeviriyle aynı: '%s'" % [key, q_en])
	_check(_quote(_tr("en", "NOT_G1_KENAR_ARABA")) == _tr("en", "G1_USTA_HERARABA"), "Usta repliği EN birebir")
	_check(_tr("en", "G1_RADYO_BEKCI").ends_with(_quote(_tr("en", "NOT_G1_KENAR_SINYAL"))), "radyo repliği EN, TR'deki kısmın birebir karşılığı")
	TranslationServer.set_locale("tr")
