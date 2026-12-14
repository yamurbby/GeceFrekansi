class_name GFNotes
extends RefCounted
## Not defterinin verisi ve kuralları (arayüzsüz). Tanımlar data/notes/*.json'dan okunur; hangi notların eklendiği
## GFMemory'de durur (gece değişince kaybolmaz; kayıt sistemi gelince GFMemory ile birlikte kaydedilir).
##
## Dosya biçimi:
##   { "main": [ { "id", "night": <gece>, "text": "<çeviri anahtarı>", "open": "<açık hâlin anahtarı>" (isteğe bağlı),
##                 "when": [ <koşul>, ... ] }, ... ],
##     "side": [ { "id", "night", "text", "when": [ ... ] }, ... ] }
## "night": notun defterde hangi gecenin sayfasında durduğu (yoksa FIRST_NIGHT).
## Koşullar (hepsi doğru olmalı; liste boşsa hemen doğru):
##   { "flag": "<bayrak>" }                      — bayrak doğru (true, boş olmayan metin, sıfır olmayan sayı)
##   { "flag": "<bayrak>", "equals": <değer> }   — bayrak bu değere eşit
##   { "not_flag": "<bayrak>" }                  — bayrak yanlış ya da yazılmamış
##   { "node": "<diyalog düğümü>" }              — bu düğüm bir kez gösterildi
##   { "node": ["<düğüm>", "<düğüm>", ...] }     — bu düğümlerden en az biri bir kez gösterildi
## Ana notlar sıralıdır: bir ana not ancak en son eklenenden sonra tanımlıysa eklenir; aynı anda birden çok ana notun
## koşulu doğruysa tanım sırasıyla hepsi eklenir (en sonuncusu güncel olur). Kenar notları sırasız, koşulu doğru
## olunca eklenir.
## Açık hâl: güncel ana notta open_seconds kadar kalınırsa (ve notun "open"ı varsa) açık hâli açılır.
## Okunmamış sayısı: eklenen her ana not, kenar notu ve açık hâl sayıyı bir artırır; mark_read sıfırlar.

## GFMemory'deki durum anahtarları.
const KEY_MAIN := "defter_ana"
const KEY_SIDE := "defter_kenar"
const KEY_NODES := "defter_dugumler"
const KEY_OPEN := "defter_acik"
const KEY_TIME := "defter_sure"
const KEY_UNREAD := "defter_okunmamis"

const KEY_NIGHT := "night"
const FIRST_NIGHT := 1

const COND_FLAG := "flag"
const COND_EQUALS := "equals"
const COND_NOT_FLAG := "not_flag"
const COND_NODE := "node"

## Not defterinin açılabildiği ve ikonların göründüğü sahnelerin kök düğümleri bu grupta.
const SCENE_GROUP := &"defter_sahnesi"
## Sahnelerin kendi ipucu etiketleri bu grupta; defter açıkken gizlenir, kapanınca eski hâllerine döner.
const HINT_GROUP := &"sahne_ipucu"

var main_defs: Array[Dictionary] = []
var side_defs: Array[Dictionary] = []
## Koşullarda geçen diyalog düğümleri (sadece bunlar hafızaya yazılır).
var _trigger_nodes: Dictionary = {}


## Tanım dosyasını okur. Başarısızsa false döner ve hata yazar.
func load_file(path: String) -> bool:
	main_defs.clear()
	side_defs.clear()
	_trigger_nodes.clear()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("GFNotes: %s okunamadı." % path)
		return false
	for d: Dictionary in parsed.get("main", []):
		main_defs.append(d)
	for d: Dictionary in parsed.get("side", []):
		side_defs.append(d)
	for d: Dictionary in main_defs + side_defs:
		for c: Dictionary in d.get("when", []):
			if c.has(COND_NODE):
				for id in _node_ids(c):
					_trigger_nodes[id] = true
	return true


## Gösterilen bir diyalog düğümünü, bir koşulda geçiyorsa hafızaya yazar.
func record_node(memory: Node, node_id: String) -> void:
	if not _trigger_nodes.has(node_id):
		return
	var seen := _list(memory, KEY_NODES)
	if not seen.has(node_id):
		seen.append(node_id)
		memory.set_flag(KEY_NODES, seen)


## Koşulu doğru olan notları ekler. Yeni bir ana not eklendiyse true döner.
func update(memory: Node) -> bool:
	var side := _list(memory, KEY_SIDE)
	var side_changed := false
	for d in side_defs:
		var id := String(d["id"])
		if not side.has(id) and _conditions_met(memory, d):
			side.append(id)
			side_changed = true
	var added := 0
	if side_changed:
		added += side.size() - _list(memory, KEY_SIDE).size()
		memory.set_flag(KEY_SIDE, side)

	var main := _list(memory, KEY_MAIN)
	var start := 0
	if not main.is_empty():
		start = _main_index(String(main[main.size() - 1])) + 1
	var main_changed := false
	for i in range(start, main_defs.size()):
		if _conditions_met(memory, main_defs[i]):
			main.append(String(main_defs[i]["id"]))
			main_changed = true
	if main_changed:
		added += main.size() - _list(memory, KEY_MAIN).size()
		memory.set_flag(KEY_MAIN, main)
		memory.set_flag(KEY_TIME, 0.0)
	if added > 0:
		_add_unread(memory, added)
	return main_changed


## Güncel ana notta geçen süreyi artırır; open_seconds'a ulaşınca notun açık hâli açılır.
## Açık hâli yeni açıldıysa true döner.
func add_time(memory: Node, delta: float, open_seconds: float) -> bool:
	var latest := latest_main(memory)
	if latest.is_empty() or not latest.has("open") or is_open_unlocked(memory, String(latest["id"])):
		return false
	var t := float(memory.get_flag(KEY_TIME, 0.0)) + delta
	memory.set_flag(KEY_TIME, t)
	if t < open_seconds:
		return false
	var opened := _list(memory, KEY_OPEN)
	opened.append(String(latest["id"]))
	memory.set_flag(KEY_OPEN, opened)
	_add_unread(memory, 1)
	return true


## Okunmamış not sayısı (ana, kenar ve açık hâller).
func unread(memory: Node) -> int:
	return int(memory.get_flag(KEY_UNREAD, 0))


## Defter açılınca: okunmamış sayısı sıfırlanır.
func mark_read(memory: Node) -> void:
	memory.set_flag(KEY_UNREAD, 0)


func _add_unread(memory: Node, n: int) -> void:
	memory.set_flag(KEY_UNREAD, unread(memory) + n)


## Eklenmiş ana notların tanımları, eklenme sırasıyla (en yenisi sonda).
func main_notes(memory: Node) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in _list(memory, KEY_MAIN):
		var i := _main_index(String(id))
		if i >= 0:
			out.append(main_defs[i])
	return out


## Eklenmiş kenar notlarının tanımları, eklenme sırasıyla.
func side_notes(memory: Node) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in _list(memory, KEY_SIDE):
		for d in side_defs:
			if String(d["id"]) == String(id):
				out.append(d)
	return out


## En son eklenen ana notun tanımı; yoksa boş sözlük.
func latest_main(memory: Node) -> Dictionary:
	var main := _list(memory, KEY_MAIN)
	if main.is_empty():
		return {}
	var i := _main_index(String(main[main.size() - 1]))
	return main_defs[i] if i >= 0 else {}


## Notun defterde durduğu gece.
static func night_of(d: Dictionary) -> int:
	return int(d.get(KEY_NIGHT, FIRST_NIGHT))


func is_open_unlocked(memory: Node, id: String) -> bool:
	return _list(memory, KEY_OPEN).has(id)


func _conditions_met(memory: Node, d: Dictionary) -> bool:
	for c: Dictionary in d.get("when", []):
		if c.has(COND_FLAG):
			var value: Variant = memory.get_flag(String(c[COND_FLAG]))
			if c.has(COND_EQUALS):
				if value != c[COND_EQUALS]:
					return false
			elif not GFDialogue.is_flag_true(value):
				return false
		elif c.has(COND_NOT_FLAG):
			if GFDialogue.is_flag_true(memory.get_flag(String(c[COND_NOT_FLAG]))):
				return false
		elif c.has(COND_NODE):
			var seen := _list(memory, KEY_NODES)
			var any := false
			for id in _node_ids(c):
				any = any or seen.has(id)
			if not any:
				return false
		else:
			push_error("GFNotes: '%s' notunda bilinmeyen koşul %s." % [d.get("id", ""), c])
			return false
	return true


## Koşuldaki düğüm(ler): tek düğüm ya da liste.
func _node_ids(c: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var v: Variant = c[COND_NODE]
	if v is Array:
		for id in v:
			out.append(String(id))
	else:
		out.append(String(v))
	return out


func _main_index(id: String) -> int:
	for i in main_defs.size():
		if String(main_defs[i]["id"]) == id:
			return i
	return -1


## Hafızadaki listenin kopyası (yoksa boş).
func _list(memory: Node, key: String) -> Array:
	var v: Variant = memory.get_flag(key)
	return (v as Array).duplicate() if v is Array else []
