# Diyalog — 2. Gece (Usta açılış + Plakçı + üst geçit + arabayı alma)

Durum: taslak, Yağmur onayladı ("çok okey"). 13 Aralık: Usta'nın açılışı 1. gecenin son radyo seçimine göre düzeltildi; paket (hediye), kendiliğinden ipucu, kapı kuralı, üst geçitte Gece Bekçisi satırı, arabayı alma ve gecenin sonu eklendi; ulaşım kararı (bkz. HARITA.md); açılışta Usta'nın dışarıdan seslenmesi, tamirhane kapısı, vitrin ve Plakçı'ya tekrar konuşma satırları eklendi. İngilizce taslağı en altta, onay bekliyor.

## Kararlar
- Plakçı tezgâha yaslanmış, oyuncuyu bekliyormuş gibi gülümser.
- Plakçının sesi: esprili, laf ebesi; asıl konuya gelince konuyu değiştirir.
- Plak seçilince Plakçı türe göre oyuncunun kim olduğunu "okur".
- **Plak hediye:** Plakçı plağı paketleyip tezgâhtan uzatır (`anim_paket_uzatma`), para almaz.
- **Üst geçit ipucu kendiliğinden gelir:** paket verildikten hemen sonra Plakçı yerinden kafasını vitrine çevirir, kendi kendine mırıldanırken ağzından kaçar. Kaçırılamaz.
- **Kapı:** ipucundan önce çıkılamaz (iç ses); ipucundan sonra "[E] Çık". Dükkânda dolaşma (bölüm 3) her zaman açık.
- "S." bölmesi: biraz açılır. Radyo sorulunca hemen konu değiştirir.
- Kapanışta oyuncu seçer: içeri girmek ya da uzaktan izleyip gitmek.
- **Üst geçitte** şarkıdan önce Gece Bekçisi'nin kısa bir satırı var (fal.ai ile seslendirilecek).
- **Ulaşım (araba tamirde):** Plakçı tamirhaneyle aynı caddede, kaldırımdan yürünür. Üst geçit (liman manzaralı) ayrı bir yer, haritadan yürüyerek gidilir. Dönüşte oyuncu Plakçı'nın vitrininin önüne varır, kapanış hemen başlar; sonra tamirhaneye yürür.
- **Gecenin sonu:** oyuncu tamirhaneye dönüp arabayı alır, eve gider (elektrik gelmiş). Son satır oyuncunun iç sesi, Plakçı kapanışındaki seçime göre değişir.

## Sıra
0. Açılış (Usta, arabanın camı) → caddeden yürüyerek Plakçı → 1. Giriş → 2. Kutular (plak seçimi) → 2b. Paket → 4. İpucu → (3. Dükkânda dolaşma, isteğe bağlı, her zaman) → Kapı → haritadan yürüyerek üst geçit (ikinci sinyal) → haritadan dönüş, Plakçı'nın önü → 5. Kapanış → caddeden yürüyerek tamirhane → 6. Arabayı alma → 7. Araba içi, eve giderken → "3. GECE"

## 0 — Açılış (Usta, arabanın camına vurur)
*(Araba içi, Usta görünmez. Cama vurma sesi.)*
- **Usta** (dışarıdan): Kalk bakalım. Dışarı gel.
- *(Ekran kararır. Caddede, tamirhanenin önü. Usta `cadde_durus` pozunda; konuşma caddede devam eder.)*

İlk cümle `usta_radyo`'ya göre (1. gecenin radyo seçimi):
- `soru` → **Usta:** Dün sorduğun şey… unut onu.
- `hal_sordu` → **Usta:** Dün halimi sordun. Pek soran olmaz.
- `saka` → **Usta:** Dün güldüğün şey… Bir daha gülme.

Sonra herkes için:
- **Usta:** Parça geldi. Araba gece yarısı hazır olur. Git biraz dolaş. *(caddeyi gösterir)* Plakçı açık.

## Caddede (2. gece, araba hazır olana kadar)
- **Tamirhane kapısı** (iç ses): Usta arabayla uğraşıyor. Gece yarısına kadar rahatsız etmeyeyim.

## 1 — Giriş
*(Kapı zili. Plakçı tezgâha yaslanmış, hemen gülümser.)*
- **Plakçı** (gülümseyen): Usta'nın eski arabalı müşterisi sen olmalısın.
- **Oyuncu:** Haberler hızlı yayılıyor.
- **Plakçı** (gülümseyen): Bu sabah buraya uğradı. Yıllardır uğramazdı. Adam iki kelime etti, biri "pembe" öteki "araba". Gerisini ben tamamladım. Mahallede tek dedektif benim.

Seçim:
- A, şaka) Demek pembe araba artık bir şöhret. İmza dağıtmaya başlasam mı? → **Plakçı** (kahkaha): Önce bir plak al, sonra imzalarsın. Sırayla gidelim.
- B, merak) Usta neden yıllardır uğramıyordu? → **Plakçı** (dalgın): *(durur, gülümser)* Plak zevkimizi beğenmiyor. Neyse! Sen ne dinlersin? — `plakci_usta_soruldu = true`
- C, kısa) Biraz dolaşmaya geldim. Usta öyle dedi. → **Plakçı** (gülümseyen): Usta biri sana bir yer gösterdiyse kapı aralıktır demektir. Gel, kutulara bak.

## 2 — Kutular (plak seçimi) — `secilen_plak`
- Synthwave: Neon özlemi. Hiç yaşamadığın seksenleri özleyenlerdensin. Bu şehre tam yakışırsın, o da hiç yaşamadığı bir şeyi özlüyor.
- Caz: Caz. Ya çok yaşlısın ya da beklemeyi biliyorsun. *(oyuncuya bakar)* İkincisi.
- Ambient: Sessizliği seven ama yalnız kalmak istemeyenler alır bunu. Ses olsun ama kimse konuşmasın.
- Anadolu Rock: Hah! Gürültüyle hüzün aynı plakta. Sen buralısın galiba, sadece kimse sana söylememiş.

Seçim:
- A) Beni bir plaktan çözdün, öyle mi? → **Plakçı** (kahkaha): Kırk yıldır yanılmadım. Bir kere yanıldım, o da kendi plağımdı.
- B) Peki sen ne dinlersin? → **Plakçı** (dalgın): Ben mi? Artık sadece başkalarının seçtiklerini.
- C) *(Gülümser.)* → **Plakçı** (gülümseyen): İyi seçim. Dur, sarayım.

4. gecede seçilen plak tekrar karşına çıkacak.

## 2b — Paket (seçimden hemen sonra, tezgâhta) — `plak_alindi = true`
- **Plakçı** (gülümseyen): *(paketi uzatır)* Bu gecelik benden. Usta'nın müşterisine ilk plak bedava.

Seçim:
- A, şaka) Bu şehirde bedava bir şey ilk kez görüyorum. → **Plakçı** (kahkaha): Alışma. İkincisi iki katı.
- B, merak) Usta'nın her müşterisine böyle mi yaparsın? → **Plakçı** (dalgın): Usta'nın müşterisi pek olmaz. *(gülümser)* Sen uzun zamandır ilksin.
- C, kısa) Teşekkürler. → **Plakçı** (gülümseyen): Teşekkürü plağa et. Ben sadece taşıdım.

## 3 — Dükkânda dolaşma (isteğe bağlı, her zaman açık)
- **"S." bölmesi:** Oyuncu: Bu bölmedeki plaklar satılık mı? Üstünde "S." yazıyor. / Plakçı (dalgın): Onlar satılık değil. *(bir an)* Bir müşterinin. Her perşembe gelirdi. Ayırttığı plakları almaya… *(bitirmez)* / Plakçı (gülümseyen): Neyse! Perşembeleri ben de sevmem zaten. — `s_bolmesi_soruldu = true`
- **Tezgâhtaki radyo:** Oyuncu: Güzel radyo. Çalışıyor mu? / Plakçı (gülümseyen): *(radyoya bakmadan)* Şu plağı görüyor musun? Bunu bir kadın bana bir şişe zeytinyağı karşılığında sattı. Yemin ederim. En iyi alışverişimdi, zeytinyağı da kötüydü. / Oyuncu: …Radyoyu sormuştum. / Plakçı (gülümseyen): Ben de plağı anlatıyordum. Burası plakçı. — `plakci_radyo_soruldu = true`
- **Pano** (oyuncu): Notların hepsi el yazısı. Biri "Perşembe, 23.00" diyor, üstü çizilmemiş. — `pano_bakildi = true`
- **Pikap:** İğnesi yeni. Plaklar eski ama bakımları yeni.
- **Kasa:** Çok eski. Herhalde fiyatları da eski kalmıştır.
- **Tablolar:** Hepsi gece manzarası. Bir tek gün doğumu var, o da en ortada.
- **Vitrin** (iç ses): Vitrinden cadde görünüyor. Tamirhanenin ışığı buradan da seçiliyor.
- **Plakçı'ya tekrar E** (girişten sonra):
  - Plak seçilmeden önce: **Plakçı** (gülümseyen): Kutulara bak, acele etme. Plaklar kaçmaz.
  - İpucundan sonra: **Plakçı** (gülümseyen): Plağını unutma.

## 4 — İpucu (kendiliğinden, paketten hemen sonra)
*(Plakçı yerinden kafasını vitrine çevirir, dışarıya bakar.)*
- **Plakçı** (dalgın, kendi kendine): Bu şehirde radyo bir tek üst geçidin orada çeker. Öyle derlerdi…
- **Oyuncu:** Ne dedin?
- **Plakçı** (gülümseyen): Diyorum ki gece yürüyüşe çıkarsan üst geçitten manzara güzeldir. Plağını unutma.
- `ust_gecit_ipucu = true` → haritada üst geçit açılır.

## Kapı
- `ust_gecit_ipucu = false` iken kapıda ipucu yok. E denirse iç ses: Usta beni boşuna buraya yollamadı. Önce bir plak bakayım.
- `ust_gecit_ipucu = true` olunca kapıda "[E] Çık" belirir.

## Üst geçit (ikinci sinyal)
Liman manzaralı geçit; haritadan yürüyerek gidilir. Radyo mini oyunu. Sinyal yakalanınca:
- **Radyo** (Gece Bekçisi): Bu şarkıyı her gece çalardık. Bu gece… ben çalıyorum.
- *(Sabahçı'nın en sevdiği şarkı. Bitince bir nefes, klik.)*
- Dönüş: haritadan yürüyerek, oyuncu Plakçı'nın vitrininin önüne varır → bölüm 5.

## 5 — Kapanış (vitrinden Plakçı tek başına, aynı şarkının sonu) — `plakci_kapanis`
- A) İçeri gir → *(zil; radyoyu hızla kapatır)* Plakçı: Kapattık. *(bir an)* Plağını mı unuttun? / Oyuncu: Hayır. Sadece… bu şarkıyı az önce ben de dinledim. / Plakçı (dalgın): *(uzun sessizlik)* İyi geceler, evlat. — `plakci_kapanis = "girdi"`
- B) Uzaktan izle ve git → *(şarkı biter; Plakçı elini radyoya koyar, kapatmaz)* Oyuncu (iç ses): Bu yayını dinleyen tek kişi ben değilim. Herkes dinliyor. Ama herkes tek başına. — `plakci_kapanis = "izledi"`

## 6 — Arabayı alma (tamirhane)
*(Pembe araba içeride, liftin yanında. Usta kaputu kapatır.)*
- **Usta** (ciddi): Hazır. Pompa yeni. *(anahtarı uzatır)*

Seçim:
- A, şaka) Artık öksürmeyecek mi? → **Usta:** Öksürür. Ama gider.
- B, merak) Plakçı'ya uğradım. Yıllardır gitmiyormuşsun. → **Usta** (hüzünlü): *(durur)* Çok konuşur o. — `usta_plakci_soruldu = true`
- C, kısa) Teşekkürler, Usta. Borcum ne? → **Usta:** Battaniyeyi geri getir, ödeşiriz.

## 7 — Araba içi, eve giderken
*(Gölge yan koltukta, plak paketi arkada. Radyo susar.)*
- `plakci_kapanis = "girdi"` → **Oyuncu** (iç ses): Bu şehirde herkes aynı şarkıyı tek başına dinliyor.
- `plakci_kapanis = "izledi"` → **Oyuncu** (iç ses): Eve ilk gece. Gölge, hoş geldik.
- *(Klik. Siyah ekran. "3. GECE")*

## Hafıza değişkenleri
`plakci_usta_soruldu`, `secilen_plak`, `plak_alindi`, `s_bolmesi_soruldu`, `plakci_radyo_soruldu`, `pano_bakildi`, `ust_gecit_ipucu`, `plakci_kapanis`, `usta_plakci_soruldu`

## Açık konular
- İngilizce taslağının onayı.
- Üst geçit sahnesinin görseli (HARITA.md'deki açık konular).

## İngilizce (taslak, 13 Aralık — Yağmur'un onayını bekliyor)

Kurallar: 1. gecedeki gibi İngiliz yazımı (colour, neighbourhood). Metin içinde "Usta" isim olarak kalır (konuşan etiketi `NAME_USTA` = "Mechanic"). Plakçı metin içinde "the record seller", **konuşan etiketi "Record Seller"** (Yağmur onayladı). "Gece Bekçisi" = "Night Watchman" (1. gecedeki çeviri).

### 0 — Açılış
- **Usta** (offscreen): Up you get. Come outside.
- `soru` → What you asked yesterday… forget it.
- `hal_sordu` → Yesterday you asked how I was. Not many people do.
- `saka` → What you laughed at yesterday… don't laugh at it again.
- The part's here. The car'll be ready by midnight. Go and wander a bit. *(points down the street)* The record shop's open.

### Caddede
- **Tamirhane kapısı:** Usta's working on the car. I shouldn't bother him till midnight.

### 1 — Giriş
- **Plakçı:** You must be Usta's customer with the old car.
- **Oyuncu:** News travels fast.
- **Plakçı:** He stopped by this morning. Hadn't in years. Said two words: one was "pink", the other was "car". I filled in the rest. I'm the only detective in the neighbourhood.
- A) So the pink car's famous now. Should I start signing autographs? → Buy a record first, then you can sign. One thing at a time.
- B) Why hadn't Usta been by in years? → *(pauses, smiles)* He doesn't approve of our taste in music. Anyway! What do you listen to?
- C) Just came to look around. Usta told me to. → If Usta pointed you somewhere, the door's open. Come, have a look through the crates.

### 2 — Kutular
- Etiketler: SYNTHWAVE / JAZZ / AMBIENT / ANATOLIAN ROCK
- Synthwave: Neon nostalgia. You're one of those who miss an eighties you never lived. You'll fit right in here. This city misses something it never had, too.
- Caz: Jazz. Either you're very old or you know how to wait. *(looks at you)* The second one.
- Ambient: People who love silence but don't want to be alone buy this one. Something playing, but nobody talking.
- Anadolu Rock: Ha! Noise and heartache on the same record. You're from around here, I think. Nobody's told you yet, that's all.
- A) You figured me out from one record? → Forty years and I've never been wrong. Well, once. It was my own record.
- B) What do you listen to, then? → Me? These days, only what other people pick.
- C) *(Smile.)* → Good choice. Hold on, I'll wrap it.

### 2b — Paket
- **Plakçı:** *(holds out the package)* This one's on me tonight. Usta's customers get their first record free.
- A) First time I've seen anything free in this city. → Don't get used to it. The second one's double.
- B) Do you do this for all of Usta's customers? → Usta doesn't get many customers. *(smiles)* You're the first in a long while.
- C) Thanks. → Thank the record. I just carried it.

### 3 — Dükkânda dolaşma
- **"S." bölmesi:** Are these for sale? There's an "S." on this section. / Those aren't for sale. *(a beat)* They belong to a customer. Came every Thursday. To pick up the records they'd put aside… / Anyway! I don't like Thursdays much either.
- **Radyo:** Nice radio. Does it work? / *(without looking at it)* See this record? A woman sold it to me for a bottle of olive oil. I swear. Best deal I ever made, and the oil was terrible. / …I asked about the radio. / And I was telling you about the record. This is a record shop.
- **Pano:** The notes are all handwritten. One says "Thursday, 23:00", and it's never been crossed out.
- **Pikap:** New needle. The records are old, but someone looks after them.
- **Kasa:** Ancient. The prices are probably ancient too.
- **Tablolar:** Night scenes, all of them. Except one sunrise, right in the middle.
- **Vitrin:** You can see the street from the window. Even the garage light shows from here.
- **Plakçı'ya tekrar E:** (before picking) Have a look through the crates, no rush. The records aren't going anywhere. / (after the hint) Don't forget your record.

### 4 — İpucu
- **Plakçı** *(to himself)*: The only place in this city the radio comes in is by the overpass. That's what they used to say…
- **Oyuncu:** What did you say?
- **Plakçı:** I said if you go for a walk tonight, the view from the overpass is lovely. Don't forget your record.

### Kapı
- (ipucundan önce) Usta didn't send me here for nothing. Let me look at the records first.
- [E] Leave

### Üst geçit
- **Radio** (Night Watchman): We used to play this song every night. Tonight… I'm playing it.

### 5 — Kapanış
- A) Go in → We're closed. *(a beat)* Forget your record? / No. It's just… I was listening to this song a moment ago too. / *(long silence)* Good night, kid.
- B) Watch and leave → *(inner voice)* I'm not the only one listening to this broadcast. Everyone is. But everyone's alone.

### 6 — Arabayı alma
- **Usta:** Ready. New pump. *(holds out the keys)*
- A) So it won't cough anymore? → It'll cough. But it'll go.
- B) I stopped by the record shop. Apparently you haven't been in years. → *(pauses)* He talks too much.
- C) Thanks, Usta. What do I owe you? → Bring the blanket back and we're even.

### 7 — Araba içi
- `girdi` → In this city, everyone listens to the same song alone.
- `izledi` → First night at home. Gölge, welcome home.
- NIGHT 3
