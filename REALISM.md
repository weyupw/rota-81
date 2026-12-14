# Rota 81 — doğruluk ve durum kaydı

14 Aralık güncellemesi: iç mekân yüzeyleri `heritage_wall.gdshader`, `heritage_dome.gdshader` ve `heritage_carpet.gdshader` ile üretilir. Renkler ve genel düzen fotoğraflara bakılarak seçildi; çini, halı, kalem işi ve kubbe desenleri özgün ve temsilîdir. Selimiye ile II. Bayezid kubbeleri gerçek fotoğraf kesiti, Eski Cami ve Üç Şerefeli kubbeleri çizilmiş desen kullanır. Aşağısı 17 Eylül kaydıdır.

## Çalışan özellikler

`heritage_interiors.gd` önceki ortak iç mekân katmanının yerini aldı. Selimiye, Eski Cami, Üç Şerefeli, II. Bayezid, Bedesten ve Büyük Sinagog yürünerek gezilebilir. Dış cephedeki tam yüzey silmeleri duvar çevresine taşındı; iç kubbe ve tonozları örten plakalar kaldırıldı.

`heritage_guide.gd` ve `narration.json` on iki tarihî durakta çevrimdışı Türkçe ses ve cümle zamanlı altyazı sağlar. Yaya yakınlık tetiklemesi, N ile duraklatma/tekrar, genel ses kapatma ve menü duraklatması vardır. Otomatik anlatım aynı oturumda tekrarlanmaz; başka bir yakın durak devam eden anlatımı kesmez. Fotoğraf galerisinde hareket durur, anlatım devam edebilir.

36 fotoğrafın kaynak, yazar ve lisansları `game/assets/heritage/manifest.json` ve [CREDITS.md](game/assets/heritage/CREDITS.md) içindedir. Bir kısmı Wikimedia'nın küçültülmüş görüntüleridir. Fotoğraflar çekim tarihini yansıtır. Tarih metinlerinin kaynak adresleri `game/narration.json` içinde bulunur; bu devam oturumunda bütün tarih bilgileri yeniden bağımsız denetlenmedi.

## Doğruluk sınırları

Şehir planı temsili, yapı ölçekleri oyun için uyarlanmıştır. Rölöve veya fotogrametri kullanılmadı. Taşıyıcılar, geçiş yüzeyleri, mihrap, minber, hat yazıları, mobilya ve malzemeler sadeleştirilmiştir. Gerçek fotoğraftan alınan kubbe dokusunun eğri yüzeye izdüşümü özgün süslemeyi birebir yeniden kurmaz. Selimiye pencere görseli de mimari bir vitray modeli değildir. Aydınlatma ve doku yoğunluğu hâlâ stilize görünür.

Darüşşifa, yan kanatlar, gar ve Adalet Kasrı içleri açık değildir. Trafik ve yaya kalabalığı yoktur. Diğer 80 ile geçiş uygulanmadı. Fotoğraf galerisi, oyun içi modelin aynı doğrulukta olduğu anlamına gelmez.

## Kontrol

`--self-test` altı iç mekânda iki yönlü gerçek kapı geçişini, zemin/duvarları, araç ve görev akışlarını; ayrıca on iki ses kaydını, altyazı sırasını/süresini, tekrar engelini, duraklatma/ses kapatmayı ve galeri aç/kapat akışını sınar. `--capture --capture-interiors` sokak ve altı salonu görüntüler. Görüntü alma sırasında yazılan FPS sayıları uzun süreli performans ölçümü değildir.
