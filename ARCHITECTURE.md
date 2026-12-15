# Rota 81 — modeller, kaynaklar ve doğruluk

## Kapsam

17 Eylül güncellemesi: etkin iç mekân kaynağı artık `game/heritage_interiors.gd`; Büyük Sinagog ile altı salon var. `heritage_guide.gd` on iki sesli durak ve 36 fotoğraflık galeri sağlar. Güncel doğruluk sınırları [REALISM.md](REALISM.md), fotoğraf kaynakları [CREDITS.md](game/assets/heritage/CREDITS.md) içindedir. Aşağıdaki 16 Eylül açıklamaları önceki sürümün kaydıdır.

16 Eylül eki: `game/interiors.gd`, dört caminin ana salonu ve Bedesten için kesintisiz yürünebilir iç mekân üretir. Dolu bina çarpışmaları ayrı duvarlara dönüştürüldü; kapı açıklığı, zemin, kubbeli iç tavan, temsili donatılar ve ışık eklendi. Eski Cami'nin dört kare paye/dokuz kubbe düzeni [Kültür Portalı envanteri](https://www.kulturportali.gov.tr/turkiye/edirne/kulturenvanteri/eski-cami-1) ve [Edirne İl Kültür ve Turizm Müdürlüğü](https://edirne.ktb.gov.tr/TR-110703/eski-cami.html) ile; Selimiye'nin iç mekân öğeleri [Kültür Portalı](https://kulturportali.gov.tr/turkiye/edirne/gezilecekyer/selimiye-camii) ile karşılaştırıldı. Renk, halı, avize, kalem işi ve diğer donatıların yerleri tasarım yorumudur. İç kubbeler dış örtünün altında sadeleştirilmiş yüksekliktedir; Üç Şerefeli ve Bayezid iç örtüleri tam mimari rekonstrüksiyon değildir. Sahte hat/kitabe üretilmedi. Yan kanatlar, darüşşifa, sinagog, gar ve Adalet Kasrı iç mekânları bu ekin dışında.

`--self-test` beş yapının gerçek giriş açıklığından karakterle iki yönlü geçişi, zemini ve yan duvar çarpışmasını da kontrol eder. `--capture --capture-interiors` sokak ile beş iç mekânın görüntülerini üretir.

Modeller fotoğraflar ve mimari açıklamalardan üretilmiş özgün **dış cephe çalışmalarıdır**. Rölöve, üretici CAD verisi veya fotogrametri kullanılmadı. Ayırt edici öğeler ayrı modellendi; bütün ölçüler, süslemeler ve iç mekânlar birebir yeniden üretilmiş değildir. 15 Aralık'tan beri şehir planı gerçek Edirne'ye dayanır: sokaklar, Tunca ve Meriç OpenStreetMap verisinden `tools/make_edirne_layout.py` ile üretilir (`game/edirne_layout.json`, `game/edirne_height.bin`). Eski şehir gerçek oranının 0,45'iyle, dış mahalleler daha sıkıştırılarak yerleştirilir; alan yaklaşık 1,7 × 1,5 km'dir. Yapılar gerçek konumlarından çıkar ve birbirine girmesin diye bir miktar aralanır; bu yüzden sıralamaları doğru, aralarındaki uzaklıklar yaklaşıktır. Selimiye'nin bulunduğu tepe ve nehir ovaları temsilî bir yükseklik modelidir, ölçülmüş kot değildir. Eski şehirde konut sokakları, dışarıda yalnızca ana yollar tutulur; evler ve ağaçlar sokak boylarına otomatik dizilir.

Fotoğraflar `work/references/` altında çalışma referansı olarak tutulur; oyuna kaplama olarak kopyalanmadı. Geometriler `game/togg.gd` ve `game/landmarks.gd` içinde üretildi.

## Togg T10X

[Resmî ürün sayfası](https://www.togg.com.tr/t10x) ve [resmî katalog](https://trumore-cdn.togg.cloud/EU/TOGG_T10X_0825_CTG_TR.pdf) referans alındı. Gövde uzunluğu 4,599 m, genişliği 1,886 m, yüksekliği yaklaşık 1,676 m; dingil aralığı 2,890 m olarak modellendi. SUV gövdesi, camlar, çatı rayları, ızgara, gündüz farları, arka ışık şeridi, jantlar, aynalar ve kapı çizgileri var. Üretim otomobilinin tam kopyası değildir; ayrıntılı kabin, gerçek süspansiyon ve hasar yoktur.

Burnu −Z yönündedir. Fiziksel W/S tuş olaylarıyla, görünür gövdeye bağlı `Front` ve `Rear` işaretçilerine göre ileri/geri hareket sınanır. Eski CarConcept modeli yeni oyunda kullanılmaz; dosyası ve lisansı korunmuştur.

## Yapılar

| Yapı | Modelde izlenen öğeler | Referans |
| --- | --- | --- |
| Selimiye | Merkezî kubbe, sekiz destek vurgusu, dört üç şerefeli minare, revaklı avlu, şadırvan | [Kültür Portalı](https://www.kulturportali.gov.tr/turkiye/edirne/gezilecekyer/selimiye-camii) |
| Eski Cami | Kare gövde, 3×3 ana kubbe, iki minare, ön revak, aydınlık feneri | [Kültür Portalı](https://www.kulturportali.gov.tr/turkiye/edirne/gezilecekyer/eski-ulu-cami) |
| Üç Şerefeli | Enine gövde, merkezî ve yan kubbeler, farklı minareler ve desenler, avlu | [Edirne Valiliği](https://www.edirne.gov.tr/uc-serefeli-camii) |
| II. Bayezid | Cami, iki minare, avlu, kubbeli kanatlar ve ayrı darüşşifa | [Kültür Portalı](https://www.kulturportali.gov.tr/turkiye/edirne/gezilecekyer/iibeyazid-kulliyesi-saglik-muzesi) |
| Adalet Kasrı | Kare kule, üç kat, taşan üst kat, düşey pencereler, piramidal külah | [Kültür Portalı](https://www.kulturportali.gov.tr/turkiye/edirne/kulturenvanteri/adalet-kasri) |
| Bedesten | İki sıra toplam 14 kubbe, taş-tuğla bantlar, giriş, dükkân saçakları | [Kültür Portalı](https://www.kulturportali.gov.tr/turkiye/edirne/kulturenvanteri/bedesten-carsisi) |
| Ali Paşa | Uzun kapalı geçit, sıralı dükkân ve kemerler; uzunluk sıkıştırıldı | [TRT](https://www.trthaber.com/haber/kultur-sanat/mimar-sinan-mirasi-edirne-alipasa-carsisi-bugun-de-alisverisin-merkezi-384382.html) |
| Rüstem Paşa | Taş-tuğla, açık avlu, iki katlı galeriler | [TDV](https://islamansiklopedisi.org.tr/rustem-pasa-kervansarayi) |
| Büyük Sinagog | Renkli cephe, kemerli açıklıklar, merkezî giriş; ayrıntılar yaklaşık | [Kültür Portalı](https://www.kulturportali.gov.tr/turkiye/edirne/gezilecekyer/sinagog) |
| Tunca | On kemer, taş ayak ve korkuluk; boy ve kot oyun için uyarlandı | [Kültür Portalı](https://kulturportali.gov.tr/turkiye/edirne/gezilecekyer/ekmekcizade-ahmet-pasa-tunca-koprusu) |
| Meriç | On iki kemer, taş korkuluk, orta seyir köşkü; boyu kısaltıldı | [Edirne Valiliği](https://www.edirne.gov.tr/meric-koprusu) |
| Karaağaç | Uzun simetrik cephe, iki küçük kule, büyük giriş, kemerli pencereler, raylar | [Kültür Portalı](https://www.kulturportali.gov.tr/turkiye/edirne/gezilecekyer/karaagac-tren-gari) |

Kırkpınar er meydanı, tava ciğeri, badem ezmesi ve mis meyve sabunu durakları da var. Bu dört oyun mekânı birebir tarihî bina kopyası değildir. Her durağın bilgi ve kaynakları `game/stops.json` içinde.

## Oyun ve kayıt

16 durak + polis noktası; M ile harita, hedef seçimi ve sokak rotası. Ayrıntı seçme, sıralama, eşleştirme ve çalgı dizisi hafızası görevleri. Her durak tek sefer 60 ₺. Polis sınavı için en az 8 durak, 3 kategori ve 2 tarih durağı; sorular yalnızca tamamlanan duraklardan, geçiş eşiği %70.

Kayıt sürümü 2 sabit durak kimliklerini saklar. Sürüm 1 parası, geçiş izni, mesafeleri ve eşlenebilen keşifleri korunur. Genel coğrafya panosu eski kayıt alanında tutulur. Test ve görüntü alma modları kullanıcının ilerleme dosyasına yazmaz. Tarayıcı projesi ayrıdır.

## Kontroller

İç mekân ayrıntı katmanı `interiors.gd` ve `interior_surface.gdshader` içinde. Dünya koordinatlı prosedürel sıva/halı/çini/ahşap malzemeleri statik geometri birleştirmesinden sonra da ölçeklerini korur. Desenler özgün ve temsilidir; tarihî süsleme belgelemesi değildir. Her yapıda bir gölgeli spot ve iki düşük enerjili dolgu ışığı vardır. Yeni kaide, korkuluk, raf ve motifler mevcut giriş açıklıklarını korur. İlk açılışta malzeme derlemesi gecikme yaratabilir; görüntü alma FPS çıktıları sürekli oyun performansı ölçümü değildir.

`--self-test`: fiziksel W/S, görünür buruna göre sürüş, takip kamerası, fren, hareket halinde inme engeli, güvenli iniş, köprülerden fiziksel geçiş, durak erişimi, rotalardaki engeller, ödül tekrarı, sınav kapsamı, görev panelleri, eski kayıt aktarımı ve atomik kayıt yazma.

`--capture`: araç ön/arka, sokak, 12 tarihî yapı, er meydanı, harita ve menü PNG'lerini `work/` altına yazar. Kısa kamera FPS örnekleri sürekli performans garantisi değildir.
