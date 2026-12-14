class_name GFDialogue
extends RefCounted
## Bir sahnenin diyalog verisi (data/dialogues/*.json): düğümler, konuşanlar ve her hotspot'un başlangıç düğümü.
## Başlangıç biçimleri:
##   "<id>"                                                     — düz başlangıç
##   { "if_not": "<bayrak>", "start": "<id>", "else": "<id>" }  — eski biçim
##   { "cases": [ { "if" | "if_not": "<bayrak>", "start": "<id>" }, ... ], "else": "<id>" }
##     — sırayla ilk uyan case çalışır; hiçbiri uymazsa else.
##     Case'te "equals" da varsa ("if" ile): bayrak o değere eşit olmalı (örn. { "if": "usta_giris",
##     "equals": "uyumuyor", "start": ... }).
## Bir bayrak "doğru" sayılır: true, boş olmayan metin, sıfır olmayan sayı. Yazılmamış ya da false ise yanlış.
## Hafıza (GFMemory autoload'u) parametre olarak gelir; autoload adı --script/--check-only modlarında derlenmediği için
## sınıf içinde global adla kullanılmaz.

const SIDE_LEFT := "left"
const SIDE_RIGHT := "right"
const SIDE_NONE := "none"
## "speakers" listesinde olmayan bir konuşan için yedek: ad anahtarı NAME_<KONUŞAN>, taraf sol (oyuncu sağ).
const FALLBACK_NAME_PREFIX := "NAME_"
const FALLBACK_RIGHT_SPEAKER := "oyuncu"

var _nodes: Dictionary = {}
var _starts: Dictionary = {}
var _speakers: Dictionary = {}
var _events: Dictionary = {}
var _radio: Dictionary = {}


## JSON dosyasını okur. Başarısızsa false döner ve hata yazar.
func load_file(path: String) -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("GFDialogue: %s okunamadı." % path)
		return false
	_nodes = parsed.get("nodes", {})
	_starts = parsed.get("hotspot_start", {})
	_speakers = parsed.get("speakers", {})
	_events = parsed.get("events", {})
	_radio = parsed.get("radio", {})
	return true


## Bir olayın ("events") başlangıç düğümü; tanımlı değilse boş.
func event_node(event_name: String) -> String:
	return String(_events.get(event_name, ""))


## Verideki "radio" bölümü (frekans ayarları); yoksa boş.
func radio_data() -> Dictionary:
	return _radio


## Hotspot'un o anki başlangıç düğümü; tanımlı değilse boş. memory: GFMemory autoload düğümü.
func start_node_for(hotspot_id: String, memory: Node) -> String:
	return resolve(_starts.get(hotspot_id), memory, hotspot_id)


## Bir düğümün sonraki düğümü: "next" metinse o, null ise boş (diyalog biter); { "cases": [...], "else": ... } ise
## hotspot başlangıçlarındaki gibi bayraklara göre seçilir (örn. secilen_plak'a göre dallanma).
func next_node_for(node_id: String, memory: Node) -> String:
	var next: Variant = get_node_data(node_id).get("next")
	return "" if next == null else resolve(next, memory, node_id)


## Metin ya da bayrak koşullu girdi ("cases"/"else" ya da "if_not") -> düğüm adı. name sadece hata mesajı için.
func resolve(entry: Variant, memory: Node, name: String) -> String:
	if entry is String:
		return entry
	if not entry is Dictionary:
		return ""
	if entry.has("cases"):
		for c: Dictionary in entry["cases"]:
			if _case_matches(c, memory):
				return String(c["start"])
		return String(entry.get("else", ""))
	if entry.has("if_not"):
		var flag_on := is_flag_true(memory.get_flag(String(entry["if_not"])))
		return String(entry["else"] if flag_on else entry["start"])
	push_error("GFDialogue: '%s' için bilinmeyen başlangıç biçimi." % name)
	return ""


func has_node_id(node_id: String) -> bool:
	return _nodes.has(node_id)


func get_node_data(node_id: String) -> Dictionary:
	return _nodes.get(node_id, {})


## Konuşanın ad çeviri anahtarı.
func speaker_name_key(speaker: String) -> String:
	var info: Dictionary = _speakers.get(speaker, {})
	return String(info.get("name", FALLBACK_NAME_PREFIX + speaker.to_upper()))


## Konuşanın portre tarafı: SIDE_LEFT, SIDE_RIGHT ya da SIDE_NONE (portresiz).
func speaker_side(speaker: String) -> String:
	var info: Dictionary = _speakers.get(speaker, {})
	var fallback := SIDE_RIGHT if speaker == FALLBACK_RIGHT_SPEAKER else SIDE_LEFT
	return String(info.get("side", fallback))


static func is_flag_true(value: Variant) -> bool:
	if value == null:
		return false
	if value is bool:
		return value
	if value is String or value is StringName:
		return not String(value).is_empty()
	if value is int or value is float:
		return value != 0
	return true


func _case_matches(c: Dictionary, memory: Node) -> bool:
	if c.has("if"):
		var value: Variant = memory.get_flag(String(c["if"]))
		if c.has("equals"):
			return value != null and typeof(value) == typeof(c["equals"]) and value == c["equals"]
		return is_flag_true(value)
	if c.has("if_not"):
		return not is_flag_true(memory.get_flag(String(c["if_not"])))
	push_error("GFDialogue: case'te if ya da if_not yok.")
	return false
