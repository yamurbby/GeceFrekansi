extends SceneTree
## Headless test: 2. gecenin verisi (data/dialogues/gece2_*.json, i18n/dialog_gece2.csv, defter.json'daki 2. gece notları).
## - JSON'lar okunuyor; her "next", choice "next" ve başlangıç düğümü var olan bir düğüme gidiyor.
## - Bütün metin anahtarlarının (satırlar, seçimler, konuşan adları, gece başlığı, notlar) TR ve EN karşılığı var.
## - Portreler assets/characters altında var (sokak için _kucuk sürümüyle).
## - Yazılan bayraklar dokümandaki hafıza değişkenleri; düğüm adları bütün diyalog dosyalarında tekil.
## - Usta'nın açılışı usta_radyo'ya göre (soru / hal_sordu / saka) doğru satıra, sonra ortak satıra gidiyor.
## - Kapı, kutular ve eve dönüş başlangıçları; 2. gece notlarının tetikleyicileri; silinen G1 anahtarları.
## Çalıştırma: --headless --path . --script res://tests/test_gece2_data.gd

const DIR := "res://data/dialogues/"
const FILES := ["gece2_usta", "gece2_cadde", "gece2_plakci", "gece2_ust_gecit", "gece2_vitrin", "gece2_araba"]
const ALL_FILES := ["gece1_acilis", "gece1_tamirhane"] + FILES
const PORTRAIT_DIR := "res://assets/characters/"
const NOTES := "res://data/notes/defter.json"
## DIYALOG_GECE2_PLAKCI.md'deki hafıza değişkenleri.
const FLAGS := ["plakci_usta_soruldu", "secilen_plak", "plak_alindi", "s_bolmesi_soruldu", "plakci_radyo_soruldu", "plakci_ilk_plak_soruldu", "elde_tasinan",
	"pano_bakildi", "ust_gecit_ipucu", "plakci_kapanis", "usta_plakci_soruldu"]

var _fails := 0
var _memory: Node


func _check(ok: bool, msg: String) -> void:
	print(("OK   " if ok else "FAIL ") + msg)
	if not ok:
		_fails += 1


func _initialize() -> void:
	_memory = root.get_node("GFMemory")
	_memory.clear()
	_test_files()
	_test_unique_ids()
	_test_usta_opening()
	_test_starts()
	_test_notes()
	_check(_tr("tr", "G1_SEC_KAPATIR") == "G1_SEC_KAPATIR" and _tr("tr", "G1_USTA_SAGOL") == "G1_USTA_SAGOL",
		"G1_SEC_KAPATIR ve G1_USTA_SAGOL silindi")
	_memory.clear()
	TranslationServer.set_locale("tr")
	print("SONUC: %d hata" % _fails)
	quit(1 if _fails > 0 else 0)


func _tr(locale: String, key: String) -> String:
	TranslationServer.set_locale(locale)
	return TranslationServer.translate(key)


func _has_both(key: String) -> bool:
	return _tr("tr", key) != key and _tr("en", key) != key


func _raw(name: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + name + ".json"))
	return parsed if parsed is Dictionary else {}


func _dialogue(name: String) -> GFDialogue:
	var d := GFDialogue.new()
	d.load_file(DIR + name + ".json")
	return d


## Bir başlangıç girdisindeki bütün hedef düğümler (düz, cases, else).
func _start_targets(entry: Variant) -> Array:
	if entry is String:
		return [entry]
	var out: Array = []
	for c: Dictionary in entry.get("cases", []):
		out.append(c["start"])
	out.append(entry.get("else", ""))
	return out


func _test_files() -> void:
	for name: String in FILES:
		var raw := _raw(name)
		_check(not raw.is_empty() and _dialogue(name).load_file(DIR + name + ".json"), "%s okundu" % name)
		var nodes: Dictionary = raw.get("nodes", {})
		var bad: Array[String] = []
		for id: String in nodes:
			var n: Dictionary = nodes[id]
			var speaker := String(n.get("speaker", ""))
			var keys: Array[String] = []
			if n.has("text"):
				keys.append(String(n["text"]))
			var nexts: Array = [n.get("next")]
			if n.get("next") is Dictionary:
				nexts = [n["next"]["else"]]
				for c: Dictionary in n["next"]["cases"]:
					nexts.append(c["start"])
			for c: Dictionary in n.get("choices", []):
				keys.append(String(c["text"]))
				nexts.append(c["next"])
				for f: String in c.get("set", {}):
					if not f in FLAGS:
						bad.append("%s: bilinmeyen bayrak %s" % [id, f])
			for f: String in n.get("set", {}):
				if not f in FLAGS:
					bad.append("%s: bilinmeyen bayrak %s" % [id, f])
			for key in keys:
				if not _has_both(key):
					bad.append("%s: %s çevirisi eksik" % [id, key])
			for nx: Variant in nexts:
				if nx != null and not nodes.has(String(nx)):
					bad.append("%s: next %s yok" % [id, nx])
			var portrait := String(n.get("portrait", ""))
			if not portrait.is_empty():
				for suffix in ["", "_kucuk"]:
					var path: String = PORTRAIT_DIR + speaker + "/" + portrait + suffix + ".png"
					if not ResourceLoader.exists(path):
						bad.append("%s: portre yok %s" % [id, path])
			var action: Dictionary = n.get("action", {})
			if action.get("type") == "end_night" and not _has_both(String(action["next_title"])):
				bad.append("%s: gece başlığı çevirisi eksik" % id)
		var starts: Dictionary = raw.get("hotspot_start", {})
		for h: String in starts:
			for t: String in _start_targets(starts[h]):
				if not t.is_empty() and not nodes.has(t):
					bad.append("başlangıç %s: %s yok" % [h, t])
		var events: Dictionary = raw.get("events", {})
		for e: String in events:
			if not nodes.has(String(events[e])):
				bad.append("olay %s: %s yok" % [e, events[e]])
		for s: String in raw.get("speakers", {}):
			if not _has_both(String(raw["speakers"][s]["name"])):
				bad.append("konuşan adı %s çevirisi eksik" % s)
		_check(bad.is_empty(), "%s: %d düğüm; anahtarlar, bağlantılar, portreler, bayraklar tamam %s" % [name, nodes.size(), bad])
	_check(_tr("tr", "NAME_PLAKCI") == "Plakçı" and _tr("en", "NAME_PLAKCI") == "Record Seller", "NAME_PLAKCI")
	_check(_tr("tr", "NIGHT_3_TITLE") == "3. GECE" and _tr("en", "NIGHT_3_TITLE") == "NIGHT 3", "NIGHT_3_TITLE")
	_check(_tr("tr", "G2_USTA_DUN_SORU") == "Dün sorduğun şey… unut onu." and _tr("en", "G2_PLAKCI_DEDEKTIF").contains("\"pink\""),
		"örnek metinler dokümandaki gibi")


func _test_unique_ids() -> void:
	var seen := {}
	var dup: Array[String] = []
	for name: String in ALL_FILES:
		for id: String in _raw(name).get("nodes", {}):
			if seen.has(id):
				dup.append("%s (%s, %s)" % [id, seen[id], name])
			seen[id] = name
	_check(dup.is_empty(), "düğüm adları bütün diyalog dosyalarında tekil %s" % [dup])


func _test_usta_opening() -> void:
	var d := _dialogue("gece2_usta")
	var call := d.get_node_data(d.event_node("araba_ici_basla"))
	_check(call.get("text") == "G2_USTA_KALK" and call.get("speaker") == "usta" and call.get("sfx") == "cama_vurma",
		"araba içinde: cama vurma, Usta dışarıdan seslenir (%s)" % _tr("tr", call.get("text", "")))
	_check(call["action"]["type"] == "fade_to" and call["action"]["target"] == "dis_tamirhane"
		and call["action"]["start_case"] == "usta_acilis", "seslenmeden sonra tamirhanenin önü, usta_acilis dalı")
	var parca: Dictionary = d.get_node_data("g2_acilis_2")["action"]
	_check(parca["type"] == "fade_to" and parca["target"] == "cadde_varis" and parca["entry"] == "tamirhane_onu",
		"'Parça geldi'den sonra cadde, tamirhanenin önü")
	var c := _dialogue("gece2_cadde")
	_memory.clear()
	_check(c.get_node_data(c.start_node_for("tamirhane", _memory)).get("text") == "G2_OYUNCU_TAMIRHANE_KAPI",
		"2. gece caddede tamirhane kapısı: iç ses")
	_check(_tr("en", "G2_USTA_KALK") == "Up you get. Come outside."
		and _tr("en", "G2_OYUNCU_TAMIRHANE_KAPI") == "Usta's working on the car. I shouldn't bother him till midnight.",
		"yeni satırların İngilizcesi dokümandaki gibi")
	var cases := {"soru": ["g2_acilis_soru", "G2_USTA_DUN_SORU"], "hal_sordu": ["g2_acilis_hal", "G2_USTA_DUN_HAL"],
		"saka": ["g2_acilis_saka", "G2_USTA_DUN_SAKA"]}
	for value: String in cases:
		_memory.clear()
		_memory.set_flag("usta_radyo", value)
		var start := d.start_node_for("usta_acilis", _memory)
		var node := d.get_node_data(start)
		_check(start == cases[value][0] and node["text"] == cases[value][1], "usta_radyo = %s → %s (%s)" % [value, start, _tr("tr", node.get("text", ""))])
		_check(node["next"] == "g2_acilis_2" and d.get_node_data("g2_acilis_2")["text"] == "G2_USTA_PARCA", "%s sonra ortak satır (Parça geldi…)" % value)


func _test_starts() -> void:
	var p := _dialogue("gece2_plakci")
	_memory.clear()
	_check(p.event_node("plakci_ici_basla") == "g2_giris_1", "dükkâna girince giriş")
	_check(p.start_node_for("kapi", _memory) == "g2_kapi_once", "ipucundan önce kapı: iç ses")
	_check(p.start_node_for("kutular", _memory) == "g2_plak_secim", "plak alınmadan kutular: plak seçimi")
	_check(p.get_node_data(p.start_node_for("vitrin", _memory)).get("text") == "G2_OYUNCU_VITRIN", "vitrin: iç ses")
	_check(p.get_node_data(p.start_node_for("plakci", _memory)).get("text") == "G2_PLAKCI_TEKRAR_ONCE", "ipucundan önce Plakçı: Kutulara bak")
	var plak_labels := []
	for c: Dictionary in p.get_node_data("g2_plak_secim")["choices"]:
		plak_labels.append([_tr("tr", c["text"]), _tr("en", c["text"])])
	_check(plak_labels == [["SYNTHWAVE", "SYNTHWAVE"], ["CAZ", "JAZZ"], ["AMBİYANS", "AMBIENT"], ["ANADOLU ROCK", "ANATOLIAN ROCK"]],
		"plak adları layout.json'daki etiketler")
	for id in ["g2_plak_synthwave", "g2_plak_caz", "g2_plak_ambient", "g2_plak_anadolu"]:
		_check(p.get_node_data(id).get("anim") == "plak_gosterme", "%s: plak_gosterme" % id)
	_check(p.get_node_data("g2_paket_1").get("anim") == "paket_uzatma", "g2_paket_1: paket_uzatma")
	# Paket sohbeti: secilen_plak'a göre dallanma.
	var branches := {"synthwave": "g2_sohbet_synthwave_1", "caz": "g2_sohbet_caz_1", "ambient": "g2_sohbet_ambient_1",
		"anadolu_rock": "g2_sohbet_anadolu_1"}
	for value: String in branches:
		_memory.set_flag("secilen_plak", value)
		var first := p.next_node_for("g2_paket_5", _memory)
		var prefix := String(branches[value]).trim_suffix("1")
		_check(first == branches[value] and p.next_node_for(prefix + "1", _memory) == prefix + "2"
			and p.next_node_for(prefix + "2", _memory) == prefix + "3" and p.next_node_for(prefix + "3", _memory) == "g2_paket_secim",
			"secilen_plak = %s: üç satır, sonra seçim" % value)
		for n in ["1", "2", "3"]:
			_check(p.get_node_data(prefix + n).get("anim") == "plak_gosterme", "%s%s: plak_gosterme" % [prefix, n])
	_memory.set_flag("secilen_plak", 3)
	_check(p.next_node_for("g2_paket_5", _memory) == "g2_paket_secim", "tür eşleşmezse doğrudan seçim")
	var secim: Array = p.get_node_data("g2_paket_secim")["choices"]
	_check(secim.size() == 3 and secim[1].get("set") == {"plakci_ilk_plak_soruldu": true}
		and _tr("tr", secim[0]["text"]) == "Demek ben de bu gece sadece kapağa bakacağım."
		and _tr("en", secim[1]["text"]) == "Do you still have that first record?"
		and _tr("tr", secim[2]["text"]) == "Teşekkürler. Gerçekten.", "yeni üç seçenek; B plakci_ilk_plak_soruldu yazar")
	for old in ["G2_SEC_BEDAVA", "G2_SEC_HER_MUSTERI", "G2_SEC_TESEKKURLER", "G2_PLAKCI_ALISMA", "G2_PLAKCI_ILKSIN"]:
		_check(_tr("tr", old) == old, "eski çeviri silindi: %s" % old)
	_memory.clear()
	_check(_tr("en", "G2_OYUNCU_VITRIN") == "You can see the street from the window. Even the garage light shows from here."
		and _tr("en", "G2_PLAKCI_TEKRAR_ONCE") == "Have a look through the crates, no rush. The records aren't going anywhere."
		and _tr("en", "G2_PLAKCI_TEKRAR_SONRA") == "Don't forget your record." and _tr("tr", "HINT_EXIT") == "[E] Çık",
		"yeni satırlar ve [E] Çık")
	_memory.set_flag("ust_gecit_ipucu", true)
	_memory.set_flag("plak_alindi", true)
	_check(p.start_node_for("kapi", _memory) == "", "ipucundan sonra kapı: diyalog yok ([E] Çık sahnede)")
	_check(p.start_node_for("kutular", _memory) == "", "plak alındıktan sonra kutular: diyalog yok")
	_check(p.get_node_data(p.start_node_for("plakci", _memory)).get("text") == "G2_PLAKCI_TEKRAR_SONRA", "ipucundan sonra Plakçı: Plağını unutma")
	var a := _dialogue("gece2_araba")
	for value in ["girdi", "izledi"]:
		_memory.set_flag("plakci_kapanis", value)
		var start := a.start_node_for("eve_donus", _memory)
		_check(start == "g2_eve_" + value and a.get_node_data(start)["action"]["next_title"] == "NIGHT_3_TITLE",
			"plakci_kapanis = %s → %s, sonra 3. GECE" % [value, start])
	_memory.clear()


func _test_notes() -> void:
	var n := GFNotes.new()
	_check(n.load_file(NOTES), "defter.json okundu")
	var g2_main: Array[String] = []
	var g2_side: Array[String] = []
	for d: Dictionary in n.main_defs:
		if String(d["id"]).begins_with("g2_"):
			g2_main.append(d["id"])
	for d: Dictionary in n.side_defs:
		if String(d["id"]).begins_with("g2_"):
			g2_side.append(d["id"])
	_check(g2_main.size() == 5 and g2_side.size() == 12, "2. gece: 5 ana, 12 kenar not (%d, %d)" % [g2_main.size(), g2_side.size()])
	for d: Dictionary in n.main_defs + n.side_defs:
		if not String(d["id"]).begins_with("g2_"):
			continue
		for k in ["text", "open"]:
			if d.has(k):
				_check(_has_both(String(d[k])), "%s TR ve EN" % d[k])
	# 1. gecenin sonundan 2. geceye: notlar sırayla.
	_memory.clear()
	for f in ["varis_bitti", "usta_giris_bitti", "usta_ilk_konusma_bitti", "battaniye_alindi"]:
		_memory.set_flag(f, true)
	n.record_node(_memory, "karar_1")
	n.update(_memory)
	# 1. gecede aynı adlı düğümler (giris_a, radyo_1…) 2. gecenin notlarını tetiklemiyor.
	for id in ["giris_a", "radyo_1", "kapanis_2"]:
		n.record_node(_memory, id)
	n.update(_memory)
	_check(_ids(n.main_notes(_memory)).back() == "g1_ana_5", "1. gece bitince son not g1_ana_5")
	var steps := [["node", "g2_acilis_2", "g2_ana_1"], ["node", "g2_giris_b", "g2_ana_2"], ["flag", "ust_gecit_ipucu", "g2_ana_3"],
		["node", "g2_ust_gecit_1", "g2_ana_4"], ["flag", "plakci_kapanis", "g2_ana_5"]]
	for s: Array in steps:
		if s[0] == "node":
			n.record_node(_memory, s[1])
		else:
			_memory.set_flag(s[1], "girdi" if s[1] == "plakci_kapanis" else true)
		n.update(_memory)
		_check(_ids(n.main_notes(_memory)).back() == s[2], "%s → %s" % [s[1], s[2]])
	_memory.set_flag("plakci_usta_soruldu", true)
	_memory.set_flag("secilen_plak", "caz")
	_memory.set_flag("pano_bakildi", true)
	n.update(_memory)
	var side := _ids(n.side_notes(_memory))
	_check(side.has("g2_kenar_usta_soruldu") and side.has("g2_kenar_plak_caz") and not side.has("g2_kenar_plak_ambient"),
		"kenar: usta sorusu ve sadece seçilen plak (caz)")
	_check(side.has("g2_kenar_ust_gecit") and side.has("g2_kenar_girdi") and not side.has("g2_kenar_izledi"), "kenar: üst geçit, girdi")
	_check(not side.has("g2_kenar_pano"), "pano notu S. sorulmadan yok")
	_memory.set_flag("s_bolmesi_soruldu", true)
	n.update(_memory)
	side = _ids(n.side_notes(_memory))
	_check(side.has("g2_kenar_s_bolmesi") and side.has("g2_kenar_pano"), "S. sorulunca S. ve pano notları")
	# Alıntılar: notlardaki EN alıntılar diyalogdaki EN satırların parçası.
	var quotes := {"NOT_G2_KENAR_USTA_SORULDU": "G2_PLAKCI_ZEVK", "NOT_G2_KENAR_UST_GECIT": "G2_RADYO_HER_GECE",
		"NOT_G2_KENAR_USTA_PLAKCI": "G2_USTA_COK_KONUSUR"}
	for key: String in quotes:
		var q := _tr("en", key).split("\"")[1].rstrip(",.")
		_check(_tr("en", quotes[key]).contains(q), "%s EN alıntı diyalogla aynı: '%s'" % [key, q])
	_memory.clear()


func _ids(list: Array) -> Array:
	var out: Array = []
	for d in list:
		out.append(d["id"])
	return out
