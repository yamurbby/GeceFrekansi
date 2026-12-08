extends CanvasLayer
## Autoload "GFFlow" (ui/flow.tscn): sahneler arası kararmalı geçiş ve gece başlığı ekranına geçiş.
## go_to(): ekran kararır, hedef sahne açılır, start doluysa diyalog o düğümden yeni sahnenin diyalog kutusunda sürer,
## sonra ekran açılır.
## start_night(): ekran kararır, gece başlığı ekranı (settings.night_screen_target) açılır; o ekran Enter'da
## go_to ile asıl hedefe geçer. end_night(): aynı ekran, hedefi settings.end_night_target (şimdilik ana menü).
## Bekleyen gece bilgisi pending_night'ta durur; gece başlığı ekranı _ready'de okur.
## entry: sahneye nasıl gelindiği (örn. "acilis"); yeni sahne _ready'de okur. Hedef sahneye her geçişte yenilenir.
## Diyalog kutusu "dialog_box" grubundan bulunur. class_name yok (autoload adıyla çakışmasın diye).

signal transition_finished(target: String)
signal night_ended(title_key: String)

const DIALOG_BOX_GROUP := &"dialog_box"

@export var settings: GFFlowSettings
@export var fade: ColorRect

var _busy: bool = false
## Son geçişin giriş bilgisi (örn. "acilis"); boşsa özel bir giriş yok.
var entry: String = ""
## Gece başlığı ekranının göstereceği gece ve sonra gidilecek yer: { title_key, target, entry }.
var pending_night: Dictionary = {}


func _ready() -> void:
	fade.color = settings.fade_color
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.modulate.a = 0.0
	_fit_to_screen()


## Geçiş ya da gece sonu sürüyorsa true; o sırada oyuncu girdisi yok sayılmalı.
func is_busy() -> bool:
	return _busy


func has_target(target: String) -> bool:
	return settings.targets.has(target)


## Ekranı karartıp target sahnesine geçer; start_node doluysa diyaloğu orada sürdürür.
## new_entry yeni sahneye nasıl gelindiğini söyler (entry).
func go_to(target: String, dialogue: GFDialogue, start_node: String, new_entry: String = "") -> void:
	if not has_target(target):
		push_error("GFFlow: bilinmeyen hedef '%s'." % target)
		return
	_busy = true
	await _fade_to(1.0, settings.fade_out_time)
	await _open_target(target, dialogue, start_node, new_entry)


## Ekranı karartır ve gece başlığı ekranını açar (title_key); o ekrandan sonra target'a new_entry ile geçilir.
func start_night(title_key: String, target: String, new_entry: String = "") -> void:
	if not has_target(target):
		push_error("GFFlow: bilinmeyen hedef '%s'." % target)
		return
	pending_night = {"title_key": title_key, "target": target, "entry": new_entry}
	await go_to(settings.night_screen_target, null, "")


func _open_target(target: String, dialogue: GFDialogue, start_node: String, new_entry: String) -> void:
	entry = new_entry
	get_tree().change_scene_to_file(String(settings.targets[target]))
	await get_tree().scene_changed
	if not start_node.is_empty() and dialogue != null:
		var box := get_tree().get_first_node_in_group(DIALOG_BOX_GROUP) as GFDialogBox
		if box == null:
			push_error("GFFlow: '%s' sahnesinde diyalog kutusu yok." % target)
		else:
			box.start(dialogue, start_node)
	await _fade_to(0.0, settings.fade_in_time)
	_busy = false
	transition_finished.emit(target)


## Gece biter: ekran kararır, gece başlığı ekranı title_key ile açılır; ondan sonra end_night_target'a dönülür.
func end_night(title_key: String) -> void:
	pending_night = {"title_key": title_key, "target": settings.end_night_target, "entry": ""}
	await go_to(settings.night_screen_target, null, "")
	night_ended.emit(title_key)


## Testler için: ekranı açık ve boş hâline döndürür.
func reset() -> void:
	_busy = false
	entry = ""
	pending_night = {}
	fade.modulate.a = 0.0


func _fade_to(alpha: float, duration: float) -> void:
	await _tween_alpha(fade, alpha, duration)


func _tween_alpha(item: CanvasItem, alpha: float, duration: float) -> void:
	var tween := create_tween()
	tween.tween_property(item, ^"modulate:a", alpha, duration)
	await tween.finished


func _fit_to_screen() -> void:
	fade.position = Vector2.ZERO
	fade.size = get_viewport().get_visible_rect().size
