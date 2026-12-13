# Gece Frekansı

*Night Frequency*

Bir liman şehrinde, bir yıldır susan bir gece radyosunun peşine düşülen, yandan görünüşlü küçük bir 2D hikâye ve keşif oyunu. Godot 4 ile yapılıyor.

> 🚧 Oyun geliştirme aşamasında.

## Hikâye

Her şeyi geride bırakan oyuncu, eski pembe arabası ve yol arkadaşı Gölge'yle gece bir liman şehrine gelir. Arabası tam o gece bozulur; ama radyosu, bir yıldır yayında olmayan bir gece programının sesini yakalar: **Gece Frekansı**.

Beş gece boyunca oyuncu şehrin insanlarıyla tanışır: Usta, Plakçı, Satıcı ve Müzisyen. Onların radyolarıyla kayıp sinyalleri bulur ve sonunda kuledeki yayıncıya, Gece Bekçisi'ne ulaşmaya çalışır.

## Nasıl oynanıyor

- **Puan, can ya da kaybetme yok.** Oyun sakin bir keşif ve hikâye deneyimi.
- **Sinyal bulma:** Sinyaller, dükkânlardaki radyolarla ya da arabanın radyosuyla, bir kadran mini oyunu oynanarak bulunur.
- **Sürüş yok:** Araba, haritadan seçilen yere kısa ve atlanabilir bir yolculuk sahnesiyle gider.
- **Not defteri:** Oyuncunun kendi tuttuğu notlar konuşmalardan ve olaylardan sonra kendiliğinden güncellenir. Ana notlar ne yapılacağını söyler, kenar notları gözlemleri tutar. Oyunun her yerinde **J** tuşuyla ya da arabadaki torpidodan açılır.
- **Diller:** Türkçe ve İngilizce, ilk günden.

## Teknik

| | |
|---|---|
| Motor | Godot 4.7 |
| Dil | GDScript |
| Renderer | Compatibility (tarayıcıda çalışabilmesi için) |
| Çözünürlük | 640×360 iç çözünürlük, tam sayı ölçekleme, piksel netliğinde görüntü |
| Giriş | Klavye |
| Hedef platformlar | Tarayıcı (itch.io, Web export) ve Windows |

Oyuncunun gördüğü bütün metinler `i18n/` altındaki çeviri tablosundan gelir. Ayar değerleri kodun içinde değil, `resources/` altındaki `.tres` dosyalarında durur.

## Proje yapısı

```
scenes/          Sahneler: başlık ekranı, cadde, iç mekânlar, araba içi, ayarlar
scripts/         GDScript dosyaları
resources/       Ayar ve veri dosyaları (.tres)
assets/          Cadde ve karakter görselleri, arayüz görselleri
audio/           Müzik ve sesler
ui/              Arayüz sahneleri ve temalar
fonts/           Gece Piksel yazı tipi
i18n/            Türkçe / İngilizce çeviri tablosu
tests/           Headless test script'leri (export'a dahil değil)
Documentation/   Hikâye dokümanı, diyaloglar, ses planı, not defteri tasarımı
```

## Çalıştırma

1. [Godot 4.7](https://godotengine.org/download)'yi indir (standart sürüm; .NET sürümü gerekmez).
2. Repoyu klonla.
3. Godot'da **Import** ile `project.godot` dosyasını seç ve projeyi çalıştır.

## Görseller, yazı tipi ve lisanslar

- Yazı tipi **Gece Piksel**, Press Start 2P'den Türkçe harfler için türetildi ve SIL Open Font License 1.1 ile lisanslıdır.
- Cadde ve karakter görselleri yapay zekâ araçlarıyla (ChatGPT / Gemini) parça parça üretildi, sonra elle düzenlenip birleştirildi.
- Her dış kaynağın sahibi ve lisansı [`ASSET_REGISTRY.md`](ASSET_REGISTRY.md) dosyasında listeleniyor.
