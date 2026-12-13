class_name GFCharacterSheets
extends RefCounted
## karakterler.json'u okur ve bir karakterin sprite sayfalarından SpriteFrames kurar.
## Sayfalar yatay şeritlerdir: i. kare, x = i * frame_size.x konumundadır.
## Karakter görselleri assets/characters/<karakter>/<file> altında durur.

const CHARACTERS_DIR := "res://assets/characters/"

## Animasyon adı -> ayak noktası (Vector2, kare içinde piksel). build() doldurur.
var feet: Dictionary = {}
## Animasyon adı -> kare boyutu (Vector2, piksel). build() doldurur.
var frame_sizes: Dictionary = {}
## build() sonucunda kurulan kareler.
var frames: SpriteFrames = null

var _data: Dictionary = {}


## JSON dosyasını okur. Başarısızsa false döner ve hata yazar.
func load_file(path: String) -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("GFCharacterSheets: %s okunamadı." % path)
		return false
	_data = parsed
	return true


## Tek bir karakterin kendi sprite dosyasını (assets/characters/<karakter>/<karakter>_sprite.json gibi) okur:
## dosyanın kökü o karakterin girdisidir ({ "sheets": { ... } }). Sayfada "file" yoksa sayfa adı + ".png".
func load_character_file(character_id: String, path: String) -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("GFCharacterSheets: %s okunamadı." % path)
		return false
	_data = {character_id: parsed}
	return true


## character_id'nin sheets listesindeki sayfalarından SpriteFrames kurar.
## sheets: sayfa adı -> { "anim": animasyon adı, "fps": float }.
## Her animasyon döngüdedir.
func build(character_id: String, sheets: Dictionary) -> SpriteFrames:
	frames = SpriteFrames.new()
	feet.clear()
	frame_sizes.clear()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	var character: Dictionary = _data.get(character_id, {})
	var all_sheets: Dictionary = character.get("sheets", {})
	for sheet_name: String in sheets:
		if not all_sheets.has(sheet_name):
			push_error("GFCharacterSheets: %s/%s bulunamadı." % [character_id, sheet_name])
			continue
		var sheet: Dictionary = all_sheets[sheet_name]
		var anim: StringName = StringName(sheets[sheet_name]["anim"])
		var texture: Texture2D = load(CHARACTERS_DIR + character_id + "/" + String(sheet.get("file", sheet_name + ".png")))
		var frame_size := Vector2(sheet["frame_size"][0], sheet["frame_size"][1])
		frames.add_animation(anim)
		frames.set_animation_speed(anim, float(sheets[sheet_name]["fps"]))
		frames.set_animation_loop(anim, true)
		for i in int(sheet["frames"]):
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(Vector2(i * frame_size.x, 0.0), frame_size)
			frames.add_frame(anim, atlas)
		feet[anim] = Vector2(sheet["feet"][0], sheet["feet"][1])
		frame_sizes[anim] = frame_size
	return frames


## centered = false olan bir sprite için, ayak noktasını düğümün orijinine getiren offset.
## Sprite yatayda çevrilmişse ayak noktası da karenin içinde aynalanır.
func feet_offset(anim: StringName, flipped: bool) -> Vector2:
	var f: Vector2 = feet.get(anim, Vector2.ZERO)
	if flipped:
		var w: float = frame_sizes.get(anim, Vector2.ZERO).x
		return Vector2(-(w - f.x), -f.y)
	return -f
