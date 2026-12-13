# Harita, şehir ve ekrandaki ikonlar

Durum: Yağmur'un kararları (13 Aralık 2026). Henüz kodlanmadı. Bütün görseller (harita, caddeler, ev içi) ChatGPT ile üretilecek.

## Şehir: 4 cadde (ileride gerekirse yenisi eklenir)
Her cadde yandan görünüşlü, yürünebilen bir sokak sahnesi.
1. **Cadde 1** (`cadde_1`, hazır): tamirhane, plakçı (2. geceden itibaren `plakci_acik`), merdivenli geçit, caddenin sonunda kule (kabin penceresi 4. gece yanacak).
2. **Satıcı'nın caddesi:** Satıcı'nın dükkânı.
3. **Müzisyen'in ve oyuncunun evinin caddesi:** Müzisyen'in yeri + oyuncunun evi. **Evin içi de olacak** (Gölge'yle küçük bir iç mekân).
4. **Üst geçit caddesi:** liman manzaralı üst geçit.

**Uzak manzara:** cami, kule, tepe her caddede olmayacak. Her caddenin (özellikle üst geçidin) kendi uzak katmanı olur.

## Harita
- **Bütün yerler en baştan haritada.** O gece açık olan yerlerin ışığı yanar.
- **Kapalı yerler de gidilebilir ama boştur:** kepenk iner, kimse yoktur.
- **Üst geçit 2. gece:** ipucundan önce de gidilebilir ama boştur (sinyal yok, sahne olmaz). Sahne `ust_gecit_ipucu = true` olunca açılır.
- **Açma:** M tuşu ya da sağ üstteki harita ikonu. Araba yokken de açılır.
- **Görünüş:** şehir planı (eski/solmuş olması gerekmez).
- **Geçiş:** yer seçilince haritada oyuncunun işareti yol çizgisi boyunca kayar (yürürken yanında Gölge), sonra sahne açılır. Arabayla gidilirken işaret pembe araba olur.
- Yerler baştan göründüğü için harita ikonunda rozet yok.

## Ulaşım (2. gece)
- Araba tamirde, oyuncu yürür.
- Plakçı tamirhaneyle aynı caddede, oraya kaldırımdan yürünür.
- Üst geçide haritadan yürüyerek gidilir. Dönüşte oyuncu Plakçı'nın vitrininin önüne varır, kapanış hemen başlar; sonra tamirhaneye yürür.
- 3. geceden itibaren araba geri gelir; haritada pembe araba simgesi.

## Ekrandaki ikonlar (harita + not defteri)
- **Sağ üstte yan yana** iki ikon: harita ve not defteri. Fareyle tıklanabilir.
- Sadece sahne boştayken görünür. Konuşmalarda, sinematik anlarda ve defter/harita açıkken gizli.
- **Tuşlar:** M = harita, N = not defteri. (Daha önce defter J idi, N oldu.)
- **Yeni not:** ekranda yazı çıkmaz. Defter ikonu hafifçe parlar ve üstünde okunmamış not sayısı (bildirim rozeti) görünür. Defter açılınca rozet sıfırlanır.
- Bu, not defterindeki eski "köşe notu" davranışının yerine geçer.

## Açık konular
- Şehir planı görseli; caddelerin haritadaki yerleri.
- Yeni caddelerin ve ev içinin görselleri.
