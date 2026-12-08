class_name GFRadioDial
extends RefCounted
## Radyo kadranının mantığı (sahneden bağımsız). Frekans tam sayı adımlarla tutulur ki kayan nokta hatası olmasın:
## frekans = min_mhz + adım * step_mhz. Aralık, adım, boş frekans, tolerans ve dinleme süresi diyalog verisinin
## "radio" bölümünden gelir.
## tap(): bir adım. update(): basılı tutulan yönde, repeat_delay saniye sonra saniyede repeat_rate adım döndürür;
## boş frekansın toleransı içinde listen_seconds kalınca bir kez true döner (bulundu). Banttan çıkınca sayaç sıfırlanır.

var repeat_delay: float = 0.0
var repeat_rate: float = 0.0

var _min_mhz: float = 0.0
var _step_mhz: float = 0.0
var _max_index: int = 0
var _index: int = 0
var _empty_index: int = 0
var _tolerance_steps: int = 0
var _listen_seconds: float = 0.0
var _listen_time: float = 0.0
var _hold_time: float = 0.0
var _repeat_acc: float = 0.0
var _found: bool = false


## radio: verideki "radio" bölümü. start_mhz: başlangıç frekansı.
func setup(radio: Dictionary, start_mhz: float, hold_delay: float, hold_rate: float) -> void:
	_min_mhz = float(radio["min_mhz"])
	_step_mhz = float(radio["step_mhz"])
	_max_index = _to_index(float(radio["max_mhz"]))
	_empty_index = _to_index(float(radio["empty_frequency_mhz"]))
	_tolerance_steps = roundi(float(radio["empty_tolerance_mhz"]) / _step_mhz)
	_listen_seconds = float(radio["listen_seconds"])
	repeat_delay = hold_delay
	repeat_rate = hold_rate
	set_frequency(start_mhz)


func frequency() -> float:
	return _min_mhz + _index * _step_mhz


## Ekranda gösterilecek biçim: bir ondalık ("98.6").
func frequency_text() -> String:
	return "%.1f" % frequency()


func empty_frequency() -> float:
	return _min_mhz + _empty_index * _step_mhz


func set_frequency(mhz: float) -> void:
	_index = clampi(_to_index(mhz), 0, _max_index)
	_listen_time = 0.0


## Boş frekansın toleransı içinde mi.
func is_on_empty() -> bool:
	return absi(_index - _empty_index) <= _tolerance_steps


func is_found() -> bool:
	return _found


## Bir adım döndürür (dir: -1 ya da 1). Sınırda durur. Değiştiyse true. Basılı tutma süresi sıfırlanır.
func tap(dir: int) -> bool:
	_hold_time = 0.0
	_repeat_acc = 0.0
	return _step(dir)


## held_dir: o an basılı tutulan yön (-1, 0, 1). Boş frekans bu çağrıda bulunduysa true (bir kez).
func update(delta: float, held_dir: int) -> bool:
	if held_dir == 0:
		_hold_time = 0.0
		_repeat_acc = 0.0
	else:
		_hold_time += delta
		if _hold_time >= repeat_delay:
			_repeat_acc += delta * repeat_rate
			while _repeat_acc >= 1.0:
				_repeat_acc -= 1.0
				_step(held_dir)
	if _found:
		return false
	if is_on_empty():
		_listen_time += delta
		if _listen_time >= _listen_seconds:
			_found = true
			return true
	else:
		_listen_time = 0.0
	return false


func _step(dir: int) -> bool:
	var before := _index
	_index = clampi(_index + signi(dir), 0, _max_index)
	if _index != before and not is_on_empty():
		_listen_time = 0.0
	return _index != before


func _to_index(mhz: float) -> int:
	return roundi((mhz - _min_mhz) / _step_mhz)
