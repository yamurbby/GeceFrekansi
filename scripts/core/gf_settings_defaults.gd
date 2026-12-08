class_name GFSettingsDefaults
extends Resource
## Oyuncu ayarlarının varsayılanları, sınırları ve seçenek listeleri. Değerler
## resources/settings/settings_defaults.tres'te durur; GFSettings (autoload) ve Ayarlar ekranı okur.
## Bölüm ve anahtar adları (ayar dosyasındaki adlar) aşağıdaki sabitlerdir.

const SEC_AUDIO := "audio"
const SEC_DISPLAY := "display"
const SEC_GAME := "game"
const SEC_CONTROLS := "controls"

const MASTER := "master"
const MUSIC := "music"
const SFX := "sfx"
const RADIO := "radio"
const AMBIENCE := "ambience"
const MUTE_UNFOCUSED := "mute_unfocused"

const WINDOW_MODE := "window_mode"
const WINDOW_SCALE := "window_scale"
const VSYNC := "vsync"
const BRIGHTNESS := "brightness"
const SHAKE := "shake"
const FPS := "fps"

const LANGUAGE := "language"
const TEXT_SPEED := "text_speed"
const AUTO_ADVANCE := "auto_advance"
const JOURNAL_GUIDE := "journal_guide"
const DIALOG_OPACITY := "dialog_opacity"
const HINTS := "hints"

## Ayar dosyası (ConfigFile).
@export var file_path: String = ""

@export_group("Audio")
## Ses ayarı anahtarı -> audio bus adı.
@export var buses: Dictionary = {}
## Ses kaydırıcılarının varsayılanı (yüzde), anahtara göre.
@export var volumes: Dictionary = {}
## Ses kaydırıcılarının en az, en çok değeri ve adımı (yüzde).
@export var volume_min: int = 0
@export var volume_max: int = 0
@export var volume_step: int = 0
@export var mute_unfocused: bool = true

@export_group("Display")
## 0 = pencere, 1 = tam ekran.
@export var window_mode: int = 0
## Pencere boyutu seçenekleri: iç çözünürlüğün tam katları.
@export var window_scales: Array[int] = []
## window_scales içindeki varsayılanın sırası.
@export var window_scale_index: int = 0
@export var vsync: bool = true
## Parlaklık (yüzde): varsayılan, en az, en çok, adım.
@export var brightness: int = 0
@export var brightness_min: int = 0
@export var brightness_max: int = 0
@export var brightness_step: int = 0
## Parlaklık en uçtayken (en az / en çok) karartma ya da açma katmanının alfası.
@export var brightness_overlay_alpha: float = 0.0
@export var shake: bool = true
## Kare sınırı seçenekleri; 0 = sınırsız.
@export var fps_options: Array[int] = []
## fps_options içindeki varsayılanın sırası.
@export var fps_index: int = 0

@export_group("Game")
## Dil seçenekleri (locale) ve ekranda görünen ad anahtarları, aynı sırayla.
@export var languages: Array[String] = []
@export var language_name_keys: Array[String] = []
## languages içindeki varsayılanın sırası.
@export var language_index: int = 0
## Metin hızı seçenekleri (harf/saniye); 0 = anında. Ad anahtarları aynı sırayla.
@export var text_speeds: Array[float] = []
@export var text_speed_keys: Array[String] = []
## text_speeds içindeki varsayılanın sırası.
@export var text_speed_index: int = 0
@export var auto_advance: bool = false
@export var journal_guide: bool = true
## Diyalog kutusu opaklığı (yüzde; 100 = diyalog ayarlarındaki alfa): varsayılan, en az, en çok, adım.
@export var dialog_opacity: int = 0
@export var dialog_opacity_min: int = 0
@export var dialog_opacity_max: int = 0
@export var dialog_opacity_step: int = 0
@export var hints: bool = true

@export_group("Controls")
## Tuşu Ayarlar'dan değiştirilebilen eylemler ve ekranda görünen ad anahtarları, aynı sırayla.
@export var rebindable_actions: Array[String] = []
@export var action_name_keys: Array[String] = []


## Kontroller hariç bütün varsayılanlar: { bölüm: { anahtar: değer } }.
func values() -> Dictionary:
	var audio := {MUTE_UNFOCUSED: mute_unfocused}
	for key: String in volumes:
		audio[key] = int(volumes[key])
	return {
		SEC_AUDIO: audio,
		SEC_DISPLAY: {
			WINDOW_MODE: window_mode,
			WINDOW_SCALE: window_scale_index,
			VSYNC: vsync,
			BRIGHTNESS: brightness,
			SHAKE: shake,
			FPS: fps_index,
		},
		SEC_GAME: {
			LANGUAGE: language_index,
			TEXT_SPEED: text_speed_index,
			AUTO_ADVANCE: auto_advance,
			JOURNAL_GUIDE: journal_guide,
			DIALOG_OPACITY: dialog_opacity,
			HINTS: hints,
		},
	}
