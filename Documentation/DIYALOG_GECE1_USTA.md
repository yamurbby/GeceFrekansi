# Diyalog — 1. Gece (Tamirhane, Usta)

Durum: taslak, Yağmur onayladı. 10 Aralık'ta playtest yorumlarına göre güncellendi (incelemelerin sırası, Usta'nın yeri, battaniye adımı, aynı gece içindeki seçim sonuçları, radyo seçimi C).

## Kararlar
- Pembe araba ikinci el; aslında çiftin eski arabası. Oyuncu bilmiyor, Usta tanıyor.
- Usta ilk girişte kısa bir bakış atar.
- Oyuncunun sesi: meraklı ve esprili karışık.
- Her bölümde bir seçim var.
- Oyuncunun kiraladığı ev var ama elektrik yarın açılacak; Gölge ve eşyalar arabada → bu gece kendi arabasında uyur. Kanepe yok.
- Araba 1. gece tamirhanenin önünde kalır, 2. gece içeri alınır.
- İlk sinyal pembe arabanın radyosundan gelir.
- Sahnenin son kelimesi radyodan: Sabahçı'nın sesi, "…Günaydın."
- **Usta 1. gece girişin yakınında durur** (kapının yanında, elindeki parçayı bezle silerken), oyuncu içeri girer girmez onu görür. Poz: `karakterler.json`'daki Usta sayfası `anim_parca_silme`. Mavi araba liftte kalır.
- **İncelemelerin iki sürümü var:** Usta'yla ilk konuşma (bölüm 1-4) bitmeden önce sadece oyuncunun iç sesi; bittikten sonra Usta da yorum yapar.
- **Konuşma noktası:** Her NPC'nin yanında, ona bir adım uzaklıkta bir durma noktası var. Konuşma başlayınca oyuncu oraya yürür ve NPC'ye döner; NPC'nin üstüne yürümez.
- **Kamera:** İç mekânda kamera hafifçe yakınlaşır ve oyuncuyu takip eder; yürüdükçe oda kayar.
- **Battaniye zorunlu adım:** Usta söyleyene kadar dolap kapalı; battaniye alınmadan gece bitmez.
- **Seçimlerin aynı gece içinde de küçük sonuçları var** (aşağıda "Aynı gece sonuçları").

## Sıra
1. Giriş (içeride) → 2. Pembe araba (dışarıda) → 3. İlk sinyal (dışarıda) → 4. Karar (dışarıda) → 5. Etrafa bakma + battaniye (içeride) → 6. Kapanış (araba içi)

## 1 — Giriş
*(Oyuncu cam kapıdan girer. Usta girişin hemen yanında, elindeki bir parçayı bezle siliyor.)*
- **Usta** (ciddi): *(omzunun üstünden kısa bir bakış)* Bir dakika.
- *(Usta parçayı bırakır, omzundaki bezle ellerini siler.)*
- **Usta** (ciddi): Söyle.

Seçim (`usta_giris`):
- A) Arabam yolda öksürmeye başladı. Işığı yanan tek yer burasıydı. → **Usta:** Işık hep yanar. Kapatmayı unutuyorum. — `usta_giris = "isik"`
- B) Gece yarısı açık bir tamirci… Ya çok şanslıyım ya da sen hiç uyumuyorsun. → **Usta:** İkincisi. — `usta_giris = "uyumuyor"`
- C) Hep bu saatte mi çalışırsın? → **Usta:** Gece kimse soru sormaz. *(kısa duraklama)* Genelde. — `usta_giris = "saat"`

- **Usta** (ciddi): Neyi var?
- **Oyuncu:** Motor sanırım. Önce tıkırdadı, sonra öksürdü, sonra hiç sesi çıkmadı. Biraz bana benziyor.
- **Usta** (ciddi): Getir bakalım.

## 2 — Pembe araba
*(Dışarısı. Usta yaklaşır, elini kaputun üstüne koyar, bir süre öyle kalır.)*
- **Usta** (hüzünlü): Bu araba senin mi?

Seçim:
- A, şaka) Kâğıt üstünde benim. Ama kendi kafasına göre takılıyor. → **Usta:** Hep öyleydi. *(kendini toparlar)* …Bu modeller öyledir.
- B, merak) İkinci el aldım, birkaç ay önce. Neden sordun? → **Usta:** Rengi. Pek görmezsin bu rengi.
- C, kısa) Evet. Yeni sayılır, ikinci elden aldım. → **Usta:** Hm.

- **Usta** (ciddi): *(hiç bakmadan)* Sağ arka kapı zor kapanır. Biraz kaldırıp itmek lazım.
- **Oyuncu:** …Nereden bildin?

Seçim:
- A) Bu arabayı tanıyor musun? → **Usta:** *(kaputtan elini çeker)* Bu şehirde her arabayı bir kere tanırım. — `usta_araba_soruldu = true`
- B) *(Sormaz)* Usta işi işte. Gözünden bir şey kaçmıyor, değil mi? → **Usta:** Kaçar. — `usta_araba_soruldu = false`

## 3 — İlk sinyal
- **Usta** (ciddi): Çalıştırıp bir dinleyeyim.
- *(Kontak. Motor öksürür, susar. Araba radyosu kendiliğinden açılır.)*
- **Radyo:** Saat gece yarısını geçti. Burası Gece Frekansı. Ben Gece Bekçisi… ve yanımda…
- *(Cızırtı. Klik. Sessizlik. Anahtar Usta'nın elinden düşer.)*
- **Usta** (hüzünlü): Kapat şunu.

Seçim (`usta_radyo`):
- A, şaka) Arabam beni karşılamak için bir konser ayarlamış galiba. → **Usta:** Komik değil. *(anahtarı alır)* Kapat. — `usta_radyo = "saka"`
- B, sor) Bekle… Bu neydi? Bu saatte hangi kanal? → **Usta:** Hiçbir şey. Eski bir kayıt. Kapat dedim. — `usta_radyo = "soru"`
- C, Usta'yı fark et) Sen iyi misin? Yüzün bembeyaz oldu. → **Usta:** Yorgunum. Kapat şunu. — `usta_radyo = "hal_sordu"`

2. gece Usta'nın ilk cümlesi: soru → "Dün sorduğun şey… unut onu." / hal_sordu → "Dün halimi sordun. Pek soran olmaz." / şaka → "Dün güldüğün şey… Bir daha gülme."

## 4 — Karar
- **Usta** (ciddi): Yakıt pompası. Parça yarın gece gelir. Araba burada kalsın, sabah içeri alırım.
- **Usta:** Kalacak yerin var mı?

Seçim (`ilk_gece_cevap`):
- A, şaka) Var. Duvarları, kapısı, anahtarı var. Elektriği yok sadece. Yarın gelecekmiş, tıpkı senin parçan gibi. → **Usta:** Bu şehirde her şey yarın gelir.
- B, merak) Taşınıyorum aslında, evi tuttum. Bu şehirde gece yarısından sonra elektrikçi bulmak da mı imkânsız? → **Usta:** Elektrikçi de gündüz uyur.
- C, kısa) Ev var ama elektrik yarın. Bu gece arabadayım. → **Usta:** Hm.

- *(Arka camda iki göz parlar.)*
- **Usta:** Arkada biri var.
- **Oyuncu:** Gölge. Kedim. Otele gitmememin asıl sebebi o, kediyi kabul eden otel bulana kadar sabah olur.
- **Usta:** *(Gölge'ye bakar, yüzü ilk kez biraz yumuşar)* …Gece soğuk olur. İçeride dolapta battaniye var, al.
- *(Bu andan itibaren `usta_ilk_konusma_bitti = true`; dolap açılır.)*

## 5 — Etrafa bakma ve battaniye (içeride)
Her inceleme noktasının iki sürümü var. **Önce** = `usta_ilk_konusma_bitti` false iken (sadece oyuncunun iç sesi). **Sonra** = true iken.

- **Afiş**
  - Önce: Gece Frekansı… Sabaha kadar buradayız. Eski bir radyo programının afişi. Güneşten solmuş ama kimse indirmemiş.
  - Sonra: Oyuncu: Gece Frekansı… Radyo programı mı bu? / Usta: Eskiden. Kaldırmaya elim varmadı. *(duraklama)* Vaktim olmadı yani.
  - Sonra, `usta_araba_soruldu = true` ise Usta'nın cevabı: Eskiden. Kaldırmaya elim varmadı. *(duraklama)* …Bu arabanın radyosu da hep bu kanala ayarlıydı. *(Söylediğini fark eder, susar.)*
- **Yağlı radyo**
  - Önce: Fişi takılı ama kapalı. Tamircilerin radyosu hep açık olur sanırdım.
  - Sonra: Oyuncu: Bu radyo çalışıyor mu? / Usta: Bozuk. / Oyuncu: Fişi takılı ama. / Usta: Bozuk dedim.
- **Takvim** (eski bir yılın, hiç çevrilmemiş)
  - Önce: Birkaç yıl geride kalmış. Ya burada zaman durmuş ya da kimse sayfayı çevirmeye üşenmiş.
  - Sonra: Oyuncu: Takvimin biraz geride kalmış. / Usta: Günleri saymıyorum. Arabaları sayıyorum.
- **Mavi araba**
  - Önce: Lastikleri inmiş, üstü toz. Sahibi onu uzun zamandır görmeye gelmemiş.
  - Sonra: Oyuncu: Bu kimin? Biraz yorgun görünüyor. / Usta: Bir müşterinin. Gelip alacak. *(tekerleğe bakar)* Bir gün.
- **Alet panosu** (iki durumda da sadece oyuncu): Her anahtarın kendi yeri var. Biri eksik olsa hemen fark edermiş gibi.
- **Çay** (iki durumda da sadece oyuncu): Soğumuş. Bardağın yanında ikinci bir bardak yok.
- **Pencere** (iki durumda da sadece oyuncu): Dışarıda sokak lambası titriyor. Şehir uyumuyor, sadece susuyor.
- **Dolap**
  - Önce: Kapalı bir dolap. Başkasının dolabını karıştıracak kadar samimi değiliz henüz.
  - Sonra (battaniye alınmadıysa): Battaniyeler… Usta'nın el yazısıyla etiketlenmiş. Tahmin ettiğimden daha düzenli biriymiş. *(Battaniyeyi alır.)* — `battaniye_alindi = true`
  - Sonra (alındıysa): Etiketli battaniyeler. Birini aldım bile.

**Kapı / çıkış**
- `battaniye_alindi = false` iken kapıda ipucu yok. Oyuncu kapıya E derse iç ses: Battaniyeyi unutmayayım. Gölge üşür.
- `battaniye_alindi = true` olunca kapıda "[E] Arabaya dön" belirir → bölüm 6.

## 6 — Kapanış
- *(Usta kepengi indirir.)*
  - `usta_giris = "uyumuyor"` ise **Usta:** Sen uyu. Ben buradayım. *(gider)*
  - Diğer durumlarda **Usta:** Yarın gece. *(gider)*
- *(Araba içi. Oyuncu, battaniye, kucağında Gölge. Radyoda cızırtı. Koltuk geriye yatar.)*
- **Radyo** (kadın sesi): …Günaydın.
- *(Klik. Siyah ekran. "2. GECE")*

## Aynı gece sonuçları (özet)
1. `usta_giris = "uyumuyor"` → kapanışta Usta'nın cümlesi değişir.
2. `usta_araba_soruldu = true` → afiş incelemesinde Usta istemeden arabanın radyosundan bahseder.

## Hafıza değişkenleri
`usta_giris`, `usta_araba_soruldu`, `usta_radyo`, `ilk_gece_cevap`, `usta_ilk_konusma_bitti`, `battaniye_alindi`, etrafa bakılan noktalar.

## 2. gece başlangıcı
Usta arabanın camına vurur; ilk cümlesi `usta_radyo`'ya göre.
