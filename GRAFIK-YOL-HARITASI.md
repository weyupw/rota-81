# Rota 81: daha gerçekçi grafik için yol haritası

Tarih: 2026-12-16

## Neden şu an "Roblox gibi" duruyor

Bunun motorla değil, oyundaki içerikle ilgisi var. Oyunda gördüğün çoğu şey kodla üretilmiş düz kutular, silindirler ve tek renkli yüzeyler:

- Duvarların çoğunda gerçek doku (taş, sıva, tuğla fotoğrafı) yok, tek renk boya var.
- Binaların köşeleri keskin kutu. Pervaz, saçak, kirlenme ve yıpranma yok.
- Işık düz. Dolaylı ışık (duvardan seken ışık), sis ve hava derinliği zayıf.
- Ayrıntı az. Gerçek bir sokakta kablo, tabela, çöp kutusu, saksı, park etmiş araba ve insan olur.

GTA 5/6 gibi oyunlarda yüzlerce sanatçı yıllarca her binayı elle modelliyor. Bizim önümüzdeki soru, tek kişilik bir projede bu farkı en çok hangi adımların kapatacağı.

## Kazanç / emek sırasına göre adımlar

### 1. Gerçek dokular (en büyük fark, en az emek)
- [Poly Haven](https://polyhaven.com) üzerindeki doku, model ve HDRI'ların hepsi CC0 lisanslı. Ticari projede de serbestçe kullanılabiliyor ([lisans](https://polyhaven.com/license)).
- Taş duvar, sıva, kiremit, kaldırım taşı, mermer ve ahşap için fotoğraftan taranmış PBR dokuları (renk, normal ve pürüzlülük haritası) kullanılır.
- Bütün evler, camiler ve sokaklar tek renk yerine bu dokularla kaplanır. Bu tek adım görüntüyü oyuncaktan gerçeğe en çok yaklaştıran adım.

### 2. Işık ve hava
- Godot'nun SDFGI özelliği, kodla üretilmiş büyük dünyalarda bile ışığın duvarlardan sekmesini hesaplıyor ([belge](https://docs.godotengine.org/en/stable/tutorials/3d/global_illumination/using_sdfgi.html)). Ama Godot'daki en ağır ışık yöntemlerinden biri, bu yüzden sadece "Yüksek" grafik modunda açılmalı.
- Volumetrik sis, güneş ışınlarını ve uzaktaki tepelerin pusunu verir ([belge](https://godotengine.org/article/fog-volumes-arrive-in-godot-4)).
- Renk ayarı, ekran-alanı yansımalar ve hafif parlama eklenir.

### 3. Binalar: kutudan gerçek mimariye
- Edirne evleri (cumbalı, ahşap saçaklı, kiremit çatılı) Blender'da 4–6 farklı parça olarak elle modellenir. Oyun sokakları bu parçaları karıştırarak dizer.
- Camilerde, başta Selimiye olmak üzere, kubbe, kurşun kaplama, revak ve minare şerefeleri gerçek oranlarıyla yeniden modellenir.

### 4. Bitki örtüsü ve sokak ayrıntısı
- Yaprak dokulu, rüzgârda sallanan ağaçlar eklenir. Çim, ot ve çiçek kümeleri de toplu çizimle eklenir.
- Sokaklara kablolar, tabelalar, saksılar, park etmiş arabalar, yayalar ve kuşlar eklenir.

### 5. Motor kararı
- Unreal Engine 5'in Nanite ve Lumen sistemleri, fotogerçekçi açık dünya için bugün en güçlü araç. Godot'da bunların karşılığı yok ve yakında gelmesi de planlanmıyor ([haber](https://wccftech.com/godot-engine-creator-will-go-with-full-path-tracing-instead-of-a-lumen-like-hybrid-nanite-like-system-not-planned/)).
- Ancak Unreal'a geçmek oyunun baştan yazılması demek. Kurulumu onlarca GB tutuyor, ve oyun 1 milyon doları aşınca Epic %5 pay alıyor.
- **Öneri:** Önce 1–4. adımları Godot'da yapalım. Dokular ve Blender modelleri Unreal'a da taşınabildiği için bu emek boşa gitmez. Sonrasında hâlâ yetersiz gelirse Unreal'a geçişi ayrı bir proje olarak konuşuruz.

## Örnek: Instagram'daki ıslak sokak videosu
Bu video aynı sokağın "oyuncak kutular" halinden gerçekçi haline adım adım geçişini gösteriyor. Adımlar: biçim, doku, yüzey (ıslak/parlak/mat), ışık (lamba yanınca), sis ve yağmur damlaları. Bizim 1–4. adımlarımız da aynı sırayı izliyor.

Bir fark var: o görüntü Blender'da tek kare olarak saatlerce işlenen bir çizim. Bir oyunun aynı sahneyi saniyede 60 kez çizmesi gerekiyor. Bu yüzden oyunda aynı gerçekçiliğe tam ulaşılamaz, ama aynı adımlarla büyük ölçüde yaklaşılır.

## Dürüst beklenti
Tek kişiyle GTA 6 seviyesine ulaşmak gerçekçi değil. Ama 1–3. adımlar bittiğinde, oyunun "Roblox" yerine "küçük, bağımsız, gerçekçi bir oyun" gibi görünmesi gerçekçi bir hedef.
