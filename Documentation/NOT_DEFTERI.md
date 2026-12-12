# Not Defteri

Durum: Yağmur onayladı (12 Aralık 2026).

## Kararlar
- Düz bir görev listesi değil, oyuncunun kendi tuttuğu notlar. Konuşma ve olaylardan sonra kendiliğinden güncellenir.
- **Ana notlar** ne yapılacağını söyler. Yeni ana not gelince önceki defterde üstü çizili görünür.
- **Kenar notları** gözlemlerdir; köşede görünmez, sadece defterde durur.
- **Köşe notu (12 Aralık, B):** yeni ana not gelince sağ üstte birkaç saniye küçük bir not olarak görünür, sonra köşede küçük defter simgesine (`assets/ui/defter_simge.png`, yanında "J") dönüşür. Diyalog açıkken gizlenir.
- **Defter açıkken:** altta "[J] Kapat" ipucu görünür; sahnenin kendi ipuçları gizlenir.
- **Defteri açma:** J tuşu (her yerde) ve araba içinde torpido.
- **Görünüş:** torpidodan çıkan küçük bir bloknot: `assets/ui/not_defteri.png`, yazı alanları `assets/ui/not_defteri.json`.
- **Açık ipucu:** oyuncu bir ana notta uzun süre ilerlemezse notun daha açık hâli gösterilir (başlangıç süresi 3 dakika, ayarlanabilir). Ayarlarda isteğe bağlı "rehberli mod" sonra eklenecek.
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
