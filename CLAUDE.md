# CLAUDE.md — Gece Frekansı (Night Frequency)

Bu repoda çalışan yapay zekâ kodlama asistanları için talimatlar. Her oturumda önce bu dosyayı oku.

## Proje ne
**Gece Frekansı**, yandan görünüşlü, hikâye odaklı küçük bir 2D keşif oyunu. Her şeyi geride bırakıp gece bir liman
şehrine gelen oyuncu, eski pembe arabasının radyosunda bir yıldır susan bir gece programının (Gece Frekansı) sesini
yakalar. Beş gece boyunca şehrin insanlarıyla (Usta, Plakçı, Satıcı, Müzisyen) tanışır, onların radyolarıyla sinyalleri
bulur ve sonunda kuledeki yayıncıya, Gece Bekçisi'ne ulaşır.

- Hikâyenin ve tasarımın tamamı: `Documentation/Gece_Frekansi_Hikaye.pdf`. Hikâye metinlerini ve tasarım kararlarını
  bu dokümandan al; kendin uydurma.
- Sürüş yok. Araba haritadan seçilen yere kısa, atlanabilir bir yolculuk sahnesiyle gider.
- Puan, can, kaybetme yok. Sinyaller dükkânlardaki radyolarla (ve dükkân olmayan yerlerde arabanın radyosuyla)
  bir kadran mini oyunuyla bulunur.
- Hedef: tarayıcıda (itch.io, Web export) ve Windows'ta oynanan, bitmiş, portfolyoya konacak bir oyun.

## Teknik
- Motor: **Godot 4.7.2 stable** (`C:\Users\oztur\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`;
  komut satırı için yanındaki `_console.exe`).
- Dil: **sadece GDScript** (C# ve GDExtension yok; C# Web'e export edilemez).
- Renderer: **Compatibility** (`gl_compatibility`). FPS sınırı 60, VSync açık.
- Çözünürlük: **640×360** iç çözünürlük, tam sayı ölçekleme (integer scaling), nearest filtre, 2D pixel snap.
  Bütün görseller bu ölçüye göre hazırlanır.
- Giriş: önce klavye (gamepad sonra).
- Dil desteği: **Türkçe ve İngilizce, ilk günden.** Oyuncunun gördüğü her metin çeviri anahtarıyla gelir
  (`i18n/` altındaki çeviri tablosu); kodun ya da sahnenin içine düz metin yazılmaz.

## Kurallar (sahibinin kuralları — her oturumda uy)
1. **Küçük adımlar.** Bir küçük adımı yap, sonra dur: sahibine nasıl test edeceğini tam olarak anlat ve bir sonraki
   adım için onayını bekle. Bir sonraki adıma kendi başına geçme.
2. **Tasarım kararlarını sahibi verir.** Sahne yerleşimi, görseller, renkler, mekanikler, metinler, karakterler ve
   hikâye ile ilgili hiçbir kararı kendin verme. İstenen adımın dışına çıkma. Bir şey belirsizse ya da bir karar
   gerekiyorsa yapmadan önce sor ve seçenekleri kısaca anlat.
3. **Godot API'si uydurma.** Bir sınıfın, metodun, özelliğin ya da proje ayarının Godot 4.7'de olup olmadığından emin
   değilsen kurulu sürümle kontrol et (örneğin küçük bir headless script ya da `--doctool` çıktısı) ya da emin
   olmadığını açıkça söyle.
4. **Çalıştırılmadan ya da test edilmeden "çalışıyor" deme.** Neyin kontrol edildiğini (örn. "headless hatasız
   açılıyor") ve neyin edilmediğini (örn. "görünüş test edilmedi") söyle.
5. **Kodda sihirli sayı yok.** Ayar sayıları `resources/` altındaki `.tres` dosyalarında, `@export` alanlı bir
   `class_name` Resource script'iyle durur. Kod onları okur.
6. **Commit mesajlarında Claude imzası yok.** `Co-Authored-By`, "Generated with Claude" ya da Claude'u yazar veya
   ortak yazar gösteren hiçbir satır olmaz.
7. **Her script değişikliğinden sonra Godot'yu headless çalıştır** ve sahibine rapor vermeden önce parse ve script
   hatalarını kontrol et (komutlar aşağıda).
8. **Görsellere dokunma.** `assets/` altındaki görselleri sahibi sormadan düzenleme, yeniden boyutlandırma ya da
   değiştirme.

## Headless kontroller
```
$G = "C:\Users\oztur\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
& $G --headless --path D:\DriftSignalGodot --import                                  # kaynakları içe aktarır, script hatalarını raporlar
& $G --headless --path D:\DriftSignalGodot --check-only --script res://scripts/x.gd   # tek bir script'i parse eder
& $G --headless --path D:\DriftSignalGodot --quit-after 120                          # ana sahneyi ~120 kare çalıştırır (ana sahne varsa)
```
- Çıktıda `SCRIPT ERROR`, `Parse Error`, `ERROR:` satırlarına bak ve dürüstçe raporla.
- Temiz bir headless çalışma "açılıyor ve yükleniyor" demektir, "doğru oynanıyor" değil. Görünüş ve his her zaman
  sahibinin editördeki testine kalır.

## Klasör yapısı
- `scenes/` — `.tscn` sahneleri (sokaklar, iç mekânlar, araba içi, menüler).
- `scripts/` — GDScript (`snake_case.gd`; `class_name` PascalCase ve `GF` önekiyle, örn. `GFNightManager`).
- `resources/` — `.tres` ayar ve veri dosyaları.
- `assets/street/` — cadde görselleri (arka planı silinmiş ve ölçeklenmiş) ve yerleşim dosyaları.
- `assets/characters/` — oyuncu ve karakter sprite'ları.
- `audio/` — müzik katmanları, ses kayıtları (Web boyutu için `.ogg` tercih edilir).
- `ui/` — arayüz sahneleri ve temalar.
- `fonts/` — lisansı temiz yazı tipleri (jenerikte listelenir). Not: `fonts/silkscreen` Türkçe İ, ı, Ş, ş, Ğ, ğ
  harflerini içermiyor; Türkçe metin için kullanılmaz.
- `i18n/` — Türkçe/İngilizce çeviri tablosu.
- `tests/` — headless test script'leri. Oyunun parçası değil, export'tan hariç tutulur.
- `Documentation/` — hikâye dokümanı ve diğer notlar.

## Görseller ve lisans
- Görseller ChatGPT / Gemini ile parça parça üretilip birleştiriliyor. Bu yüzden itch.io sayfasında grafik ve ses
  için yapay zekâ bildirimi işaretlenecek.
- Her dış kaynak (ses, yazı tipi, görsel) `ASSET_REGISTRY.md`'de kaynağı ve lisansıyla listelenir.

## Web sınırları
- Draw call, ışık ve gölge sayısını düşük tut; ağır post-processing yok; sadece Compatibility renderer özellikleri.
- Web'de ses ancak oyuncunun bir girdisinden sonra başlar.

## Kaynak kontrolü
- Git, `main` dalı, remote `https://github.com/yamurbby/DriftSignal.git`. Şimdilik LFS yok.
- `.godot/` ve export build'leri asla commit edilmez.
