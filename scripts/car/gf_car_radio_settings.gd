class_name GFCarRadioSettings
extends Resource
## Araba içindeki radyo kadranının ayarları. Değerler resources/car/radio_settings.tres'te durur; kod sadece okur.
## Frekans aralığı, adım, boş frekans ve dinleme süresi diyalog verisinin "radio" bölümündedir.

@export_group("Data")
## Açılış diyaloğu ve radyo verisi.
@export_file("*.json") var dialogue_path: String = ""
## GFFlow girişi -> o girişte araba içinde açılan diyalog verisi (örn. "gece2": Usta'nın seslenmesi). Bu girişlerde
## verinin "araba_ici_basla" olayı başlar; kadran kapalıdır, camda son frekans yazar.
@export var entry_dialogues: Dictionary = {}

@export_group("Dial")
## Açılışta kadranın frekansı (MHz).
@export var start_mhz: float = 0.0
## Tuş basılı tutulunca hızlı dönmeye başlamadan önceki bekleme (saniye).
@export var repeat_delay: float = 0.0
## Basılı tutarken saniyedeki adım sayısı.
@export var repeat_rate: float = 0.0

@export_group("Frequency text")
## Frekans yazısının ortası (ekran pikseli; radyonun camı).
@export var frequency_center: Vector2i = Vector2i.ZERO
## Frekans ve ipucu yazısının boyutu (piksel, 8'in katı).
@export var font_size: int = 0
## Frekans yazısının rengi.
@export var frequency_color: Color = Color.WHITE

@export_group("Radio screen")
## Radyonun camı (ekran pikseli): parazit pikselleri ve ışık bu dikdörtgende.
@export var screen_rect: Rect2i = Rect2i()
## Cızırtıda frekans yazısının rastgele titreme miktarı (piksel) ve yeni konum seçme aralığı (saniye).
@export var jitter_pixels: int = 0
@export var jitter_interval: float = 0.0
## Cızırtıda aynı anda yanan parazit pikseli sayısı, yenilenme aralığı (saniye) ve rengi (alfa = en parlak hâli).
@export var noise_count: int = 0
@export var noise_interval: float = 0.0
@export var noise_color: Color = Color.WHITE
## Camın ışığı (eklenerek çizilir): rengi; cızırtıda ortalama alfası, dalgalanma genliği ve hızı (dalga/saniye);
## boş frekansta sabit alfası.
@export var glow_color: Color = Color.WHITE
@export var glow_static_alpha: float = 0.0
@export var glow_wave_amplitude: float = 0.0
@export var glow_wave_speed: float = 0.0
@export var glow_hum_alpha: float = 0.0

@export_group("Tune hint")
## İpucu kutusunun alt kenarının ekranın altından uzaklığı (piksel). Yatayda ortalı.
@export var hint_bottom_margin: int = 0
## İpucu kutusunun rengi (alfa = saydamlık).
@export var hint_bg_color: Color = Color.BLACK
## İpucu yazısı ile kutu kenarı arasındaki boşluk (x = sol/sağ, y = üst/alt, piksel).
@export var hint_padding: Vector2i = Vector2i.ZERO

@export_group("Glovebox")
## Torpidonun ekrandaki alanı (piksel): fareyle tıklanınca ya da E ile not defteri açılır.
@export var glovebox_rect: Rect2i = Rect2i()
## Fare torpidonun üstündeyken çıkan ipucunun alt kenarı ile torpidonun üst kenarı arasındaki boşluk (piksel).
@export var glovebox_hint_gap: int = 0
