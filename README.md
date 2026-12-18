# Rota 81

**An open-source 3D game designed to cover all 81 provinces of Turkey.** Travel from province to province, explore historic places on foot or by car, learn their history and culture, and pass a quiz before you move on. The name means "Route 81", one stop for every province.

**Playable now: Edirne, the first province.** It has 16 stops, six historic buildings you can enter, subtitled tours in Turkish, 36 real photographs to compare with the halls and a quiz based on what you visited. Built with Godot 4.7 and GDScript; nearly all geometry is generated in code.

![Selimiye Mosque interior](docs/selimiye-interior.jpg)

| | |
| --- | --- |
| ![Old Mosque](docs/eskicami-interior.jpg) | ![Grand Synagogue](docs/sinagog-interior.jpg) |
| ![Selimiye Mosque](docs/selimiye-v2.jpg) | ![Map of the 81 provinces](docs/turkey-map.jpg) |
| ![Selimiye dome](docs/selimiye-interior-dome.jpg) | ![Bedesten market](docs/bedesten-interior.jpg) |

**Status:** early, playable prototype, 1 of 81 provinces. The other 80 are planned and not built yet. Buildings are stylised studies, not measured reconstructions ([REALISM.md](REALISM.md)). Plan for more realistic graphics: [GRAFIK-YOL-HARITASI.md](GRAFIK-YOL-HARITASI.md). Game text is currently Turkish only.

### Why this project

Rota 81 is meant to let anyone walk through Turkish heritage sites for free, learn their history in place and compare each hall with real, credited photographs. The whole project is open so that the building generators, shaders and guided-tour system can be reused for every province, and for cities elsewhere.

### Run it

1. Download [Godot 4.7.2](https://godotengine.org/download) (standard version).
2. Clone this repository, import `game/project.godot` in Godot and press F5. The first import takes a little while.

On Windows you can instead put `Godot_v4.7.2-stable_win64.exe` in a `runtime/` folder, import the project once, and then use `Rota81-Oyna.cmd`.

Run the tests: `godot --headless --path game -- --self-test`

### Roadmap

- Finish Edirne: hospital wing of the Bayezid II complex, railway station interior, traffic and pedestrians
- Move building and stop data out of code so that contributors can add their own province
- Add a second province, then continue until all 81 are playable
- English game text and a freely licensed voice-over

### Maintenance

Maintained by [@weyupw](https://github.com/weyupw). The project was first published in December 2026 and is at an early stage. I plan to work on it regularly and publish progress here, following the roadmap above. It is developed with the help of AI coding tools, mainly Codex, with Claude used for the December 2026 interior update.

### Contributing

- **History or architecture corrections:** open an issue with the building name, what is wrong and a source.
- **Bugs:** open an issue with your graphics card, the graphics mode and the steps to reproduce.
- **Code:** read [ARCHITECTURE.md](ARCHITECTURE.md) first, keep pull requests small and run the self-test before sending them.
- **Photos and other assets:** only files with a clear open license, credited in `CREDITS.md`.

**License:** code is [MIT](LICENSE); photographs and textures keep their own licenses ([THIRD_PARTY.md](THIRD_PARTY.md)).

---

# Türkçe

Rota 81, Türkiye'nin 81 ilinin tamamı için tasarlanan açık kaynak bir 3B oyun. İl il gez, tarihî yerleri yürüyerek ya da arabayla keşfet, tarihini ve kültürünü öğren, sınavı geçip yoluna devam et.

**Şu an oynanabilen ilk il Edirne:** 16 durak, altı gezilebilir tarihî yapı, altyazılı rehber ve polis sınavı var. Diğer 80 il planda, henüz yapılmadı.

Çalıştırmak için [Godot 4.7.2](https://godotengine.org/download) indir, `game/project.godot` dosyasını içe aktar ve F5'e bas. Windows'ta `Godot_v4.7.2-stable_win64.exe` dosyasını `runtime/` klasörüne koyup projeyi bir kez içe aktardıktan sonra `Rota81-Oyna.cmd` de kullanılabilir. Grafik sorunu yaşarsan `Rota81-Dusuk-Grafik.cmd` daha hafif modu açar.

Ses dosyaları lisans belirsizliği nedeniyle depoda yoktur; onlar olmadan rehber zamanlı altyazıyla çalışır.

## Kontroller

| Tuş | İşlev |
| --- | --- |
| W / yukarı | İleri yürü; araçta ileri git |
| S / aşağı | Geri yürü; araçta geri git |
| A / D | Yana yürü; araçta direksiyon |
| Fare | Etrafa bak |
| Shift | Koş |
| Boşluk | Yaya zıpla; araçta fren |
| E | Yakındaki araca bin; durduktan sonra in; keşif panosunu oku |
| V | Yaya göz hizası / üçüncü kişi kamera |
| L | Farları aç/kapat |
| N | Tarih anlatımını duraklat/sürdür; bitmiş anlatımı yeniden başlat |
| H | Yakındaki tarihî yapının gerçek fotoğraflarını aç |
| M | Haritayı aç/kapat; durak seçip rota çiz |
| R | Takılırsan başlangıca dön |
| Esc | Menü ve fareyi serbest bırak |

## Bu sürüm

### 18 Aralık: Rüstem Paşa Kervansarayı'nda çarşı ve üst kat

Hanın iki katında 39 gerçek dükkân odası var; her birine kemerli kapıdan girilir, içinde raflar dolusu mal, tezgâh ve sıcak ışık bulunur: bakırcı, halıcı, baharatçı, meyve sabunu, badem ezmesi, süpürgeci, aynacı, lokumcu, kahveci ve diğerleri. Kapının üstünde isim tabelası ve fener, yanında vitrin var; avluda on renkli tezgâh daha durur. Avlunun batı yanındaki taş merdivenle üst kata çıkılır; üst galeride korkuluklu bir yürüme yolu ve dükkânlar var. Yamaçtaki evler artık en yüksek zemine oturur, alçak tarafı taş temel doldurur.

## 18 Aralık: Blender'da Edirne evleri

Mahallelerdeki 1-3 katlı kutu evlerin yerini `tools/make_models.py` ile Blender'da üretilen altı geleneksel ev aldı: tek katlı ev, cumbalı ev, üst katı ahşap eli böğründelerle sokağa taşan çıkmalı ev, taş zeminli ve hımış (açık ahşap iskeletli) konak ve bunların üç katlı halleri. Hepsinde kırma kiremit çatı, geniş ahşap saçak, kepenkli ve demir parmaklıklı zemin kat pencereleri, taş basamaklı kapı ve dört cephede pencere var. Duvarlar evin kendi cephe rengini, çatı ve taş oyunun gerçek dokularını kullanır. 4 kat ve üstü apartmanlar ile dükkânlar değişmedi.

## 17 Aralık: ışık ve pus

Yüksek grafik modunda ışık duvarlardan ve sokaklardan seker (SDFGI), köşelerde temas gölgesi (SSAO) ve yakın yüzeylerden renkli yansıma (SSIL) oluşur. Hafif hacimsel pus güneş ışınlarını ve uzaklık hissini verir; AgX renk tepkisi ile güneş gölgeleri yumuşatıldı ve 240 m'ye uzatıldı. Menüdeki "Gerçekçi ışık ve pus" düğmesi ağır etkileri kapatır; seçim kayda yazılır. Görüntü alırken ölçülen kare hızı açıkken yaklaşık %15-20 daha düşüktü (ölçüm sırasında başka bir oyun kopyası açıktı).

## 17 Aralık: gerçek dokular

Poly Haven'dan (CC0) beş taranmış doku eklendi: ev sıvası, Selimiye'nin bal rengi kesme taşı, kiremit, Arnavut kaldırımı ve çim. Ev duvarları cephe boyasını korur, dokunun yalnız kabartısı ve lekeleri kullanılır. Cami taşı üç yönden dünya koordinatında yansıtılır ve uzun duvarlarda tekrar görünmesin diye bloklara göre hafifçe değişir. Kullanılmayan elle çizilmiş taş döşeme gölgelendiricisi kaldırıldı.

## 16 Aralık: garaj, tren ve düzeltmeler

- Menüde **Garaj**: Togg T10X ile oyun için tasarlanmış dört özgün araba (Rota Sedan, Hatch, Kamyonet, Klasik 72) dönen platformda gösterilir. Renk seçilir, seçilen araba sürülür ve kayda yazılır; her arabanın azami hızı ve ivmesi farklıdır.
- Başlangıç sokağında "Edirne'ye Hoş Geldiniz" tak tabelası.
- Trafik ışıkları yalnız en az üç kolun ayrıldığı gerçek kavşaklarda, birbirinden en az 110 m uzakta ve her kolun sağ kaldırımında.
- Sokakların altındaki çim yüzeyi alçaltıldı; çim artık taş ve asfaltın içinden çıkmıyor.
- Tren peronun ortasında bekler; vagonların peron tarafında E ile binilir, tren hattın sonuna gidip perona döner. Salondan perona rampa, peronda bank, lamba, isim tabelası, saat, kalkış panosu, bagaj arabası ve su vinci.
- Ağaçlar Blender'da yeniden üretildi: yapraklar dal boyunca dağılır, taç top gibi görünmez. Selvi artık kapsül değil, yaprak kümelerinden oluşan bir model.
- Daha gerçekçi grafik için yol haritası: [GRAFIK-YOL-HARITASI.md](GRAFIK-YOL-HARITASI.md).

## 15 Aralık akşam: şehir ayrıntıları

- Camiler Edirne'nin kıblesine (güneydoğu, yaklaşık 147°) döndü; seccade sıraları her camide mihraba bakıyor. Selimiye ve Üç Şerefeli'de kıble duvarı, Eski Cami ve II. Bayezid'de mihrap çevresi İznik çinisiyle kaplı (temsilî).
- Araba: kaldırıma tırmanıyor, duvara sürtünce durmak yerine kayıyor, yokuşta tekerlekleriyle yere basıyor, sıçrayınca hızla iniyor; azami hız 120 km/sa.
- Su seviyesi alçaldı, nehir yatağı derinleşti; köprü kemerleri görünüyor.
- Eski şehrin sokakları gri taş döşeme, caddeler asfalt; kavşaklardaki boşluklar kapandı. Caddelerde sokak lambaları, ana kavşaklarda çalışan trafik ışıkları var.
- Evler çeşitlendi: farklı cephe renkleri, cumbalı evler, caddelerde 4–6 katlı apartmanlar, dört cephede pencere. Sokak arkalarına ikinci sıra evler, mahallelere 14 park, servi ağaçları ve iki kat sık ağaç eklendi. Tarihî yapılar birbirinden biraz uzaklaştırıldı.
- Ali Paşa Çarşısı: taş döşeme, beşik tonoz, kırmızı-beyaz kemerler, iki yanda mallarla dolu dükkânlar, fenerler, dışta kemerli dükkân sırası. Rüstem Paşa Kervansarayı: oda kapıları, şadırvan, ağaçlar, çay masaları.
- Karaağaç Garı: bekleme salonu gezilebilir; perondaki trene binilip raylar boyunca gidilebilir.
- Tava ciğercisinin önünde masalar ve ocak var; ciğer ve badem ezmesi durağında oyun parasıyla yemek alınabiliyor.

### 15 Aralık: gerçek Edirne planı

- Izgara şeklindeki oyun şehri kaldırıldı. Sokaklar, Tunca ve Meriç artık OpenStreetMap verisinden geliyor (`python tools/make_edirne_layout.py`).
- Yapılar gerçek yerlerinde: Selimiye tepede; Eski Cami, Bedesten, Rüstem Paşa, Ali Paşa ve Üç Şerefeli eski çarşı çevresinde; II. Bayezid Külliyesi ve Darüşşifa Tunca'nın karşı yakasında; Kırkpınar ve Adalet Kasrı Sarayiçi'nde; Karaağaç Garı Tunca ve Meriç köprülerinin ötesinde.
- Selimiye'ye doğru yükselen hafif bir yamaç ve düz nehir ovaları var. Nehri geçen her gerçek yolda taş köprü bulunuyor.
- Eski şehir gerçek oranında, dış mahalleler sıkıştırılmış; yapılar çakışmasın diye biraz aralandı. Yükseklikler temsilîdir.
- Araba fiziği: araba yokuşta yola göre eğiliyor, tepeden çıkınca yerçekimiyle iniyor; köprü uçları yola bağlı, yamaçlar en fazla %18 eğimle sınırlı.

### 14 Aralık: gökyüzü, arazi, Blender modelleri ve Türkiye haritası

- Sky3D ile hareketli bulutlar ve gerçek güneş konumu geldi. Menüden sabah, öğleden sonra ve akşamüstü seçilebilir. Düşük grafik modu eski sabit gökyüzünü kullanır.
- Terrain3D ile oyun alanının dışına alçak Trakya tepeleri eklendi. Tepeler temsilîdir, ölçülmüş yükseklik verisi değildir.
- Ağaçlar, cami galerilerinin sütunları ve avlu şadırvanı Blender ile yeniden modellendi. Modeller `blender --background --factory-startup --python tools/make_models.py` komutuyla yeniden üretilir.
- Menüye 81 ilin tıklanabilir haritası eklendi. Yalnızca Edirne oynanabilir; diğer illerde bölge ve planlanan ilk tarihî durak görünür.

### 14 Aralık: iç mekânlar yenilendi

- Altı yapıdaki tek tip gri beton kaplama kaldırıldı. Kesme taş, mermer, kalem işli sıva ve çini yüzeyler her yapının fotoğraf arşivine bakılarak ayrı ayrı seçildi.
- Camilere saf düzenli halı, kırmızı-krem kemerler, derinlikli mihrap, korkuluklu minber, boyalı kubbeler ve kıble duvarı pencereleri eklendi. Selimiye'ye çini panolar kondu.
- Büyük Sinagog'a mavi-altın tonoz, gül pencere ve mermer dolap (Aron ha-Kodeş) eklendi. Bedesten'de kumaş yığınları, kaplar ve fener ışığı var.
- Düzeltilen hatalar: Selimiye'nin içine sarkan dış payandalar, kubbe altındaki gökyüzü boşluğu, yanlış noktaya bağlanan avize zincirleri, Üç Şerefeli kubbesine yansıyan yanlış fotoğraf kesiti ve dışarıdan krem görünen çatılar.
- Ses dosyaları bulunmadığında rehber artık zamanlı altyazıyla çalışıyor.

Desenler özgün ve temsilîdir; tarihî bezemelerin birebir kopyası değildir.

### 17 Eylül: sesli rehber ve altı iç mekân

Yarım kalan sesli rehber ve yeni iç mekân çalışması tamamlanıp oyuna bağlandı. On iki tarihî durağa yaya yaklaşınca Türkçe anlatım başlar; cümlelerle eşleşen altyazılar görünür. N ile duraklat/sürdür. Menüden tarih anlatımını veya bütün sesleri kapatabilirsin. Sesler yapay Türkçe anlatıcıyla hazırlanmıştır; internet gerekmez.

H ile veya menüdeki fotoğraf/rehber bölümünden 36 gerçek yapı fotoğrafını açabilirsin. Ok tuşları fotoğraf değiştirir, fare tekerleği yakınlaştırır, sürükleme büyütülmüş fotoğrafı kaydırır. Kaynak ve lisans her fotoğrafta gösterilir. Esc yürüyüşe döner.

Büyük Sinagog da gezilebilir; toplam altı iç mekân var. Yapılara özgü kubbe, kemer, mahfil, galeri ve avizeler içeren yeni geometri kullanılıyor. Kubbeleri örten yanlış tavan plakaları kaldırıldı. Bu çalışma hâlâ ölçülmüş birebir rekonstrüksiyon veya fotogerçekçi bir oyun değildir. Güncel kapsam: [REALISM.md](REALISM.md). Aşağıdaki 16 Eylül kayıtları önceki sürümleri anlatır.

### 16 Eylül: iç mekân ayrıntıları

Beş gezilebilir yapıda dokulu sıva, duvar silmeleri ve geometrik motifler; camilerde desenli halı, çini paneller, pencere kafesleri, sütun kaide/başlıkları, minber korkulukları ve ışıklı avizeler eklendi. Bedesten'de ahşap damarlı tezgâhlar, raflar, seramik kaplar ve asılı fenerler var. Geniş ve düz iç ışık azaltıldı; her yapıya gölge üreten tavan ışığı eklendi. Süslemeler oyun için üretilmiş temsili desenlerdir, tarihî yapıların birebir bezeme kopyaları değildir.

### 16 Eylül: sokak atmosferi ve gezilebilir iç mekânlar

**Selimiye, Eski Cami, Üç Şerefeli, II. Bayezid Camii ve Bedesten** kapılarından yürüyerek girilip çıkılabilir. M ile durağa rota çiz; panodan sonra yapıya ilerle ve **İÇERİYİ GEZ** yazılı açık kapıyı bul. Giriş için tuşa basmak gerekmez. Fareyle yukarı bakarak kubbeleri inceleyebilirsin; V göz hizası/üçüncü kişi kamerasını değiştirir.

Camilerde halı, mihrap/minber, kubbeli iç tavan, avize ve iç aydınlatma; Bedesten'de açık koridor ve kumaş tezgâhları var. Selimiye'nin sekiz desteği ve Eski Cami'nin dört payesi/dokuz kubbe düzeni sadeleştirildi. İç mekânlar ölçülmüş rekonstrüksiyon değildir; süslemeler temsilîdir. Bu sürümde diğer kapalı yapıların içi ve külliyenin yan kanatları açılmadı. Ali Paşa geçidi ile Rüstem Paşa'nın avlusu zaten yürünebilir.

Sokakta farklı renkli çizgili tenteler, vitrin rafları, bitki kasaları, kafe levhaları, gölgeli oturma noktaları ve yol ayrıntıları eklendi; güneş/gölge ve sis ayarları güncellendi. Trafik ve yaya kalabalığı henüz yok.

Togg T10X dış görünümünden modellenmiş araç, büyütülmüş sokak ağı, araçla geçilen Meriç ve Tunca köprüleri, Edirne'nin 16 durağı, dört tür keşif görevi, gezi defteri ve polis sınavı bulunur. Her durak bir defa 60 ₺ verir. Sınav için en az 8 durak, 3 kategori ve 2 tarih durağı gerekir; yalnızca tamamlanan duraklardan 8–10 soru sorulur. Başarı eşiği yüzde 70'tir. Diğer illere geçiş henüz yoktur.

Selimiye, Eski Cami, Üç Şerefeli, II. Bayezid Külliyesi, Adalet Kasrı, Bedesten, Ali Paşa Çarşısı, Rüstem Paşa Kervansarayı, Büyük Sinagog, iki köprü ve Karaağaç Garı ayrı dış cephe modellerine sahiptir. Fotoğraf ve mimari özelliklere dayanırlar; birebir ölçülmüş kopyalar veya GTA düzeyinde fotogerçekçi modeller değildir. Sokak yerleşimi oyun için düzenlendi. Teker ve direksiyon animasyonu, fren ışıkları var; gerçek süspansiyon ve hasar yok. Model kaynakları ve sınırlar: [ARCHITECTURE.md](ARCHITECTURE.md).

İlerleme `game/progress.json` içinde tutulur. Eski yerel kayıtların parası, geçiş izni, mesafeleri ve karşılığı bulunan keşifleri korunur. Tarayıcıdaki kayıt ayrıdır. Test ve görüntü alma modları oyuncunun kaydını değiştirmez. Motorun ayarları `runtime/editor_data`, oyun önbelleği `game/.godot` içindedir.

## Kaynaklar

- Godot 4.7.2, Windows x86_64, resmî indirme: https://godotengine.org/download/windows/ . Windows Authenticode imzası `Valid`, imzalayan Prehensile Tales B.V. Motor MIT lisanslıdır.
- Poly Haven: asfalt, tuğla, beton ve gökyüzü — CC0. Tam dosya bağlantıları `game/assets/sources.json` içinde. https://polyhaven.com/license
- Yeni araç geometrisi, Togg'un resmî T10X katalog ve görsellerine referansla bu oyun için oluşturuldu: https://www.togg.com.tr/t10x . Üretici CAD modeli değildir.
- Önceki sürümde kullanılan Car Concept modeli artık oyunda ve depoda yoktur.
- Öğrenme bilgileri önceki Rota 81 Edirne başlangıç setinden aktarılmıştır. Genel kaynak: https://www.kulturportali.gov.tr/turkiye/edirne . Ayrıntılı içerik denetimi tamamlanmış sayılmamalıdır.

## Geliştirme

Kaynak: `game/project.godot`, `game/main.gd`, `game/world.gd`, `game/togg.gd`, `game/landmarks.gd`. Durak içeriği: `game/stops.json`.
Başlatıcı taşınabilir Godot çalıştırıcısını doğrudan oyun modunda açar; ayrı Windows dışa aktarımı değildir.
Statik ilkel geometriler malzeme ve 35 metrelik hücrelere göre birleştirilir; özel kubbe ve kemer ağları ile çarpışmalar korunur.

Başsız kontroller: çalışma klasöründe `runtime/Godot_v4.7.2-stable_win64_console.exe --headless --path game -- --self-test`.
Görüntü kontrolü: `--capture` araç, sokak, tarihî yapılar, köprüler, harita ve menü görüntülerini `work/` altında kaydeder ve uygulamayı kapatır.
