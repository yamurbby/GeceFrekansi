# Not Defteri

Durum: Yağmur onayladı (12 Aralık 2026). 13 Aralık: köşe notu kaldırıldı, yerine sağ üstte harita + defter ikonları ve bildirim rozeti geldi; tuş J → N (bkz. HARITA.md). 2. gece notları taslak, onay bekliyor.

## Kararlar
- Düz bir görev listesi değil, oyuncunun kendi tuttuğu notlar. Konuşma ve olaylardan sonra kendiliğinden güncellenir.
- **Ana notlar** ne yapılacağını söyler. Yeni ana not gelince önceki defterde üstü çizili görünür.
- **Kenar notları** gözlemlerdir; sadece defterde durur.
- **Ekrandaki ikon (13 Aralık, eski "köşe notu"nun yerine):** sağ üstte harita ikonunun yanında defter ikonu. Sahne boştayken hep görünür, tıklanabilir; konuşmalarda, sinematik anlarda ve defter/harita açıkken gizli.
- **Yeni not gelince:** ekranda yazı çıkmaz. Defter ikonu hafifçe parlar ve üstünde okunmamış not sayısı (rozet) görünür. Defter açılınca rozet sıfırlanır.
- **Defter açıkken:** altta "[N] Kapat" ipucu görünür; sahnenin kendi ipuçları gizlenir.
- **Defteri açma:** N tuşu (her yerde), sağ üstteki defter ikonu ve araba içinde torpido.
- **Görünüş:** torpidodan çıkan küçük bir bloknot: `assets/ui/not_defteri.png`, yazı alanları `assets/ui/not_defteri.json`.
- **Açık ipucu:** oyuncu bir ana notta uzun süre ilerlemezse notun daha açık hâli deftere eklenir (rozet artar). Başlangıç süresi 3 dakika, ayarlanabilir. Ayarlarda isteğe bağlı "rehberli mod" sonra eklenecek.
- Notlar oyuncunun sesiyle yazılır: meraklı, biraz esprili.

## 1. Gece

### Ana notlar (sırayla)
| # | Ne zaman | TR | EN |
|---|---|---|---|
| 1 | Caddeye varınca (`varis_bitti`, "Şurada bir ışık yanıyor…" satırından sonra) | Araba öksürdü ve sustu. Işığı yanan tek yer bir tamirhane. Şansımı deneyeyim. | The car coughed and went quiet. The only place with its lights on is a garage. Worth a try. |
| 2 | Usta "Getir bakalım" deyince | Tamirci arabaya bakacak. Adı Usta'ymış galiba. Herkes öyle diyor olmalı. | The mechanic's going to look at the car. His name's Usta, apparently. Everyone must call him that. |
| 3 | Usta "Yakıt pompası…" deyince (karar konuşmasının ilk satırı) | Yakıt pompası. Parça yarın gece geliyor. Bu gece Gölge'yle arabada uyuyoruz. | Fuel pump. The part comes tomorrow night. Tonight Gölge and I sleep in the car. |
| 4 | Usta battaniyeden bahsedince (`usta_ilk_konusma_bitti`) | Usta'nın dolabında battaniye var. Gölge üşümesin. | Usta has a blanket in his locker. Can't let Gölge get cold. |
| 4 açık hâli | 4. notta uzun süre kalınırsa | Dolap, tamirhanenin giriş kapısının hemen yanında. | The locker is right next to the garage's front door. |
| 5 | Battaniye alınınca (`battaniye_alindi`) | Battaniye tamam. Usta'ya teşekkür edip arabaya dönebilirim. | Got the blanket. I can thank Usta and head back to the car. |

### Kenar notları (koşula bağlı)
| Ne zaman | TR | EN |
|---|---|---|
| İlk sinyalden sonra | Radyo kendiliğinden açıldı. "Burası Gece Frekansı. Ben Gece Bekçisi… ve yanımda…" Sonra kesildi. Usta'nın elinden anahtar düştü. | The radio switched on by itself. (radyo satırının mevcut İngilizcesi) Then it cut out. Usta dropped his keys. |
| Afişe bakınca, ilk sinyal duyulduysa | Tamirhanede solmuş bir afiş var: "Gece Frekansı — Sabaha kadar buradayız." Radyodaki ses de aynı adı söyledi. | There's a faded poster in the garage: "NIGHT FREQUENCY — Here till morning." The voice on the radio said the same name. |
| `usta_araba_soruldu = true` | Usta sağ arka kapının zor kapandığını bakmadan bildi. "Bu şehirde her arabayı bir kere tanırım" dedi. Hm. | Usta knew the back right door sticks without even looking. (Usta'nın repliğinin mevcut İngilizcesi) Hm. |
| Yağlı radyoya bakınca | Usta'nın radyosu "bozuk". Fişi takılı ama. | Usta's radio is "broken". It's plugged in, though. |
| Gecenin sonunda ("…Günaydın."dan sonra) | Uyurken radyodan bir kadın sesi "Günaydın" dedi. Rüya mıydı? | As I fell asleep, a woman's voice on the radio said "Good morning." Was I dreaming? |

Not: İngilizcede alıntılanan radyo ve Usta replikleri i18n'deki mevcut çevirileriyle aynı olmalı.

## 2. Gece (taslak, 13 Aralık)

### Ana notlar (sırayla)
| # | Ne zaman | TR | EN |
|---|---|---|---|
| 1 | Usta'nın açılışı bitince ("…Plakçı açık.") | Parça gelmiş, araba gece yarısı hazır. Usta "git biraz dolaş" dedi. Plakçı açıkmış. | The part's here; the car will be ready by midnight. Usta told me to go wander. The record shop's open. |
| 2 | Plakçı'nın girişi bitince | Plakçı beni bekliyor gibiydi. Bir plak seçeyim, bakalım bana ne diyecek. | The record seller looked like he'd been expecting me. Let me pick a record and see what he makes of me. |
| 2 açık hâli | 2. notta uzun süre kalınırsa | Plak kutuları kapının yanında, vitrinin altında. | The record crates are by the door, under the shop window. |
| 3 | İpucundan sonra (`ust_gecit_ipucu`) | Plakçı ağzından kaçırdı: bu şehirde radyo bir tek üst geçidin orada çekiyormuş. Gidip bakmalıyım. | The record seller let it slip: the only place the radio comes in is by the overpass. I should go and see. |
| 3 açık hâli | 3. notta uzun süre kalınırsa | Üst geçit artık haritada işaretli. | The overpass is marked on the map now. |
| 4 | Üst geçitteki şarkı bitince | Gece Bekçisi bir şarkı çaldı. Dönüşte Plakçı'nın önünden geçeyim. | The Night Watchman played a song. I'll pass by the record shop on the way back. |
| 5 | Plakçı kapanışından sonra (`plakci_kapanis`) | Gece yarısı oldu. Araba hazır olmalı. Usta'ya dönme vakti. | It's midnight. The car should be ready. Time to go back to Usta. |

### Kenar notları (koşula bağlı)
| Ne zaman | TR | EN |
|---|---|---|
| `plakci_usta_soruldu = true` | Usta'nın neden yıllardır uğramadığını sordum. Plakçı "Plak zevkimizi beğenmiyor" dedi, gülerek. Ama önce durdu. | I asked why Usta hadn't been by in years. "He doesn't approve of our taste in music," he said, laughing. But he paused first. |
| `secilen_plak = synthwave` | Synthwave aldım. Plakçı'ya göre hiç yaşamadığım seksenleri özlüyormuşum. | Got a synthwave record. According to him, I miss an eighties I never lived. |
| `secilen_plak = caz` | Caz aldım. Plakçı beklemeyi bildiğimi söyledi. Bilir miyim? | Got a jazz record. He said I know how to wait. Do I? |
| `secilen_plak = ambient` | Ambiyans aldım. Plakçı'ya göre yalnız kalmak istemiyormuşum. Hm. | Got an ambient record. He thinks I don't want to be alone. Hm. |
| `secilen_plak = anadolu_rock` | Anadolu rock aldım. Plakçı buralı olduğumu söyledi. Daha iki gecedir buradayım. | Got an Anatolian rock record. He says I'm from around here. I've been here two nights. |
| `s_bolmesi_soruldu = true` | "S." yazan bir bölme. Her perşembe gelen bir müşterinin plakları. Plakçı cümlesini bitirmedi. | A section marked "S." Records for a customer who came every Thursday. He didn't finish the sentence. |
| `pano_bakildi` ve `s_bolmesi_soruldu` | Panoda "Perşembe, 23.00" yazan bir not var, üstü çizilmemiş. S. de perşembeleri gelirmiş. | A note on the board says "Thursday, 23:00", never crossed out. S. used to come on Thursdays too. |
| `plakci_radyo_soruldu = true` | Plakçı'ya radyosunu sordum, bana zeytinyağı hikâyesi anlattı. Bu şehirde kimse radyosundan bahsetmek istemiyor. | I asked about his radio and got a story about olive oil. Nobody in this city wants to talk about their radio. |
| Üst geçit sinyalinden sonra | Gece Bekçisi: "Bu şarkıyı her gece çalardık." Çalardık. Kimle? | The Night Watchman: "We used to play this song every night." We. Who's we? |
| `plakci_kapanis = "girdi"` | Plakçı da aynı şarkıyı dinliyormuş. Ben girince radyoyu kapattı. | He was listening to the same song. He switched it off when I walked in. |
| `plakci_kapanis = "izledi"` | Plakçı da aynı şarkıyı dinliyordu. Şarkı bitince elini radyonun üstünde tuttu. | He was listening to the same song. When it ended, he kept his hand on the radio. |
| `usta_plakci_soruldu = true` | Usta'ya Plakçı'yı söyledim. "Çok konuşur o" dedi. Başka bir şey diyecekti, demedi. | I mentioned the record shop to Usta. "He talks too much," he said. He was going to say something else. He didn't. |

Not: Üst geçit ve Usta alıntılarının İngilizcesi diyalog dosyasındaki çevirilerle aynı olmalı.
