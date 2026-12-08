extends CanvasLayer
## Autoload "GFFlow" (ui/flow.tscn): sahneler arası kararmalı geçiş ve gece sonu ekranı.
## go_to(): ekran kararır, hedef sahne açılır, start doluysa diyalog o düğümden yeni sahnenin diyalog kutusunda sürer,
## sonra ekran açılır. end_night(): ekran kararır, ortada gece başlığı belirir ve kalır.
## Diyalog kutusu "dialog_box" grubundan bulunur. class_name yok (autoload adıyla çakışmasın diye).

signal transition_finished(target: String)
signal night_ended(title_key: String)

const DIALOG_BOX_GROUP := &"dialog_box"

@export var settings: GFFlowSettings
@export var fade: ColorRect
@export var title: Label

var _busy: bool = false


func _ready() -> void:
	fade.color = settings.fade_color
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.modulate.a = 0.0
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", settings.title_font_size)
	title.add_theme_color_override(&"font_color", settings.title_color)
	title.visible = false
	_fit_to_screen()


## Geçiş ya da gece sonu sürüyorsa true; o sırada oyuncu girdisi yok sayılmalı.
func is_busy() -> bool:
	return _busy


func has_target(target: String) -> bool:
	return settings.targets.has(target)


## Ekranı karartıp target sahnesine geçer; start_node doluysa diyaloğu orada sürdürür.
func go_to(target: String, dialogue: GFDialogue, start_node: String) -> void:
	if not has_target(target):
		push_error("GFFlow: bilinmeyen hedef '%s'." % target)
		return
	_busy = true
	await _fade_to(1.0, settings.fade_out_time)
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


## Ekranı karartır ve ortada title_key çevirisini gösterir; ekran öyle kalır.
func end_night(title_key: String) -> void:
	_busy = true
	await _fade_to(1.0, settings.fade_out_time)
	_fit_to_screen()
	title.text = title_key
	title.modulate.a = 0.0
	title.visible = true
	var tween := create_tween()
	tween.tween_property(title, ^"modulate:a", 1.0, settings.fade_in_time)
	await tween.finished
	night_ended.emit(title_key)


## Testler için: ekranı açık ve boş hâline döndürür.
func reset() -> void:
	_busy = false
	fade.modulate.a = 0.0
	title.visible = false


func _fade_to(alpha: float, duration: float) -> void:
	var tween := create_tween()
	tween.tween_property(fade, ^"modulate:a", alpha, duration)
	await tween.finished


func _fit_to_screen() -> void:
	var screen := get_viewport().get_visible_rect().size
	fade.position = Vector2.ZERO
	fade.size = screen
	title.position = Vector2.ZERO
	title.size = screen
