# Mihrabım

Diyanet İşleri Başkanlığı vakitleriyle çalışan Android namaz vakti uygulaması (Flutter).

## Ekran görüntüleri

| Vakitler | Koyu tema | Takip | Kaza |
|---|---|---|---|
| <img src="docs/ekranlar/ana_ekran.png" width="200"> | <img src="docs/ekranlar/ana_ekran_koyu.png" width="200"> | <img src="docs/ekranlar/takip_namaz.png" width="200"> | <img src="docs/ekranlar/takip_kaza.png" width="200"> |
| **Oruç** | **Vakit bildirimleri** | **Özel gün** | **Seyahat** |
| <img src="docs/ekranlar/takip_oruc.png" width="200"> | <img src="docs/ekranlar/bildirimler.png" width="200"> | <img src="docs/ekranlar/ozel_gun.png" width="200"> | <img src="docs/ekranlar/seyahat.png" width="200"> |
| **İmsakiye** | **Zikirmatik** | **Daha fazla** | **Hakkında** |
| <img src="docs/ekranlar/imsakiye.png" width="200"> | <img src="docs/ekranlar/zikirmatik.png" width="200"> | <img src="docs/ekranlar/daha_fazla.png" width="200"> | <img src="docs/ekranlar/hakkinda.png" width="200"> |
| **Sureler** | **Yâsîn** | **İslami sözlük** | **Günün yemeği** |
| <img src="docs/ekranlar/sureler.png" width="200"> | <img src="docs/ekranlar/sure_yasin.png" width="200"> | <img src="docs/ekranlar/sozluk.png" width="200"> | <img src="docs/ekranlar/gunun_yemegi.png" width="200"> |
| **Günün kelimesi ve yemeği** | | | |
| <img src="docs/ekranlar/ana_ekran_alt.png" width="200"> | | | |

Görüntüler örnek verilerle uygulamanın kendisinden alınır:
`EKRAN=1 flutter test test/ekran_goruntusu_test.dart --update-goldens` komutu `docs/ekranlar/` klasörünü yeniler.

## Özellikler

- Diyanet vakitleri, internetsiz çalışma ve saniye saniye geri sayım
- Her vakit için iki uyarı: vaktinde ve vaktinden önce (5-45 dk); ikisinde de ses, kısa uyarı ya da sessiz seçilebilir
- Kilit ekranında canlı sayaç ve üç ana ekran widget'ı
- Namaz, kaza namazı ve oruç takibi
- Özel gün modu (ekranlarda "Mod-D"; adı Ayarlar'dan değiştirilebilir), seyahat modu ve vakitte otomatik sessiz
- Ses galerisi: Dergâh eşiği, Bip bip, Ding dong, Çan, Üç nota; ayrıca telefondan seçilen bir ses ya da telefonun alarm sesi
- Sık okunan sureler (Fâtiha, Yâsîn, Kehf, Mülk, Nebe, Rahmân, Vâkıa, namaz sureleri...) Arapça metin ve Diyanet mealiyle; perşembe akşamı ve cuma sabahı hatırlatma
- Kıble pusulası, zikirmatik, imsakiye, hicri takvim ve dini günler
- Tesbihat, namaz duaları (kunut dahil) okunuş ve anlamlarıyla, Esmaü'l-Hüsna, yakındaki camiler
- Aranabilir İslami sözlük (210 terim); ana ekranda her gün bir kelime ve anlamı
- Günün yemeği: her gün Türk mutfağından bir yemek, malzemeleri ve tarifiyle
- Açık ve koyu tema
- Reklamsızdır. Musa FIRAT tarafından Allah rızası için yapılmıştır.

## Kurulum

1. Telefondan [son sürüm](https://github.com/musafirat/namazvakti/releases/latest) sayfasını açıp `mihrabim.apk` dosyasını indirin.
2. İndirilen dosyaya dokunun. Telefon "bilinmeyen uygulamalar" uyarısı verirse, açılan ayardan tarayıcıya
   (ya da dosya yöneticisine) yükleme izni verin ve geri dönün.
3. "Yükle"ye dokunun. Daha eski bir sürüm kuruluysa aynı şekilde üzerine yüklenir, ayarlar kaybolmaz.
4. Uygulamayı açın; konumu seçin ve bildirim, tam zamanlı alarm ve pil izinlerini verin.

## 1. aşamada olanlar

- İlk kurulum: kadın/erkek seçimi, GPS ile en yakın ilçe ya da elle ülke/şehir/ilçe seçimi, izinler
- Diyanet vakitleri: seçili ilçenin ~30 günlük verisi indirilip telefonda saklanır, internetsiz çalışır.
  Kalan gün 10'un altına düşünce arka planda (12 saatte bir kontrol) yenilenir.
- Sıradaki vakte saniye saniye geri sayım
- Her vakit için ayrı ayar: ezan sesi / kısa uyarı / sessiz / kapalı ve 5-45 dk önceden uyarı
- Ekran kapalıyken geri sayım: kilit ekranında ve bildirim panelinde canlı sayaç.
  Android 16 ve üstünde üst çubukta sayaç ("Live Update") olarak da gösterilmesi istenir.
- Özel gün modu (kadın kullanıcılar): namaz bildirimleri susar, Ramazan'da imsak ve iftar çalmaya devam eder.
  Başlangıç/bitiş geçmişi ve ortalama süre tutulur. Veriler yalnızca telefonda kalır.
- Her vakitte ayet/hadis (ana ekranda ve vakit bildiriminde)
- İki ana ekran widget'ı: küçük (geri sayım) ve büyük (geri sayım + günün vakitleri)
- Seyahat modu: uygulama açıldığında ve arka planda konum başka ilçeye geçtiyse vakitler güncellenir

## 2. aşamada olanlar

- Alt menü: Vakitler ve Takip
- Günlük namaz kaydı (geçmiş günlere de dönülebilir) ve son 7 günün özeti.
  Kadın kullanıcıda özel gün günleri hesaba katılmaz.
- Geçmiş bir günün kılınmayan namazlarını tek dokunuşla kazaya ekleme
- Kaza namazı sayaçları (beş vakit ve vitir), toplu sayı girişi
- Oruç takibi: kaza orucu sayacı; Ramazan günlerinde "Tutamadım" seçilirse kaza orucuna eklenir
- Vakitte otomatik sessiz: vakit girince telefon seçilen süre (10-45 dk) titreşimde kalır,
  sonra eski haline döner. Kullanıcı bu arada sesi kendisi değiştirdiyse dokunulmaz.
  Özel gün modunda çalışmaz.

## 3. aşamada olanlar (ilk kısım)

- Alt menü: Vakitler, Takip, Kıble, Daha fazla
- Kıble pusulası: GPS konumundan kıble açısı, telefon sensörleriyle eğime göre düzeltilmiş pusula,
  kıbleye dönünce titreşim. Manyetik sapma (Türkiye'de ~5-6°) şimdilik düzeltilmiyor.
- Zikirmatik: 33/99/100/hedefsiz, tur sayacı, toplam
- İmsakiye: telefondaki ~30 günlük vakit tablosu, Ramazan'da başlık değişir
- Hicri takvim: miladi ay görünümünde hicri günler, yaklaşan dini günler ve kandiller.
  Ümmü'l-Kura takvimi temel alınır, Diyanet verisiyle gün farkı otomatik düzeltilir.
- Namaz sonrası tesbihat (adım adım, 33'lük sayaçlarla), dualar (okunuş ve anlam), Esmaü'l-Hüsna (99 isim ve anlamları).
  Metinler `assets/esma.json` ve `assets/dualar.json` içinde; kontrol edilecek.
- Yakındaki camiler: 3 km içindeki camiler OpenStreetMap haritasında ve mesafeye göre listede; dokununca
  harita uygulamasında açılır.
- Cuma hutbesi: Diyanet'in hutbe sayfasını tarayıcıda açar (sayfa yapısı değişebildiği için uygulama içine çekilmiyor).

## Tasarıma uyum (4. aşama)

- Tasarımdaki görünüm: Manrope yazı tipi, krem zemin, koyu yeşil ve amber renkler. Açık, koyu ya da telefona göre tema
  (Ayarlar > Temalar); widget'lar için ayrıca açık/koyu seçimi
- Kurulum 3 adım: il/ilçe listesi ya da GPS ile konum (bugünkü imsak onayı), profil ("Belirtmek istemiyorum" dahil),
  her izin için ayrı durum (bildirim, tam zamanlı alarm, pil kısıtlaması, konum, Rahatsız Etmeyin)
- Ana ekran: sayaç kartında ilerleme çubuğu ve hatırlatma notu, geçmiş vakitler soluk, içinde bulunulan vakit vurgulu,
  vaktin ayeti/hadisi krem kartta
- Vakit bildirimleri: her vakit için açılır kart, ezan sesi önizlemesi
- Özel gün ekranı: gün sayacı, 10 nokta, ortalama süre, geçmiş. Mod bitince Ramazan'a denk gelen günler kaza orucuna eklenir
- Seyahat: konum değişince "Yeni konum" kartı (Tamam / önceki konumda kal), evden uzaklık, 90 km'yi aşınca öğle, ikindi
  ve yatsı bildirimlerinde seferi notu, kayıtlı konumlar (ev, şu an, adlandırılmış)
- Takip: bugünün namazları (Kıldım / İşaretle), son 7 gün ızgarası (vaktinde / kaza / kılınmadı / özel gün);
  kaza kartında bu ay kılınan ve tahmini süre, kılınmayanları kendiliğinden kazaya ekleme, yıl olarak borç hesabı;
  Ramazan için 30 günlük ızgara, kaza orucu tutulan/toplam, pazartesi-perşembe ve eyyâm-ı bîz hatırlatmaları
- Kıble: derece, yön adı, Kâbe'ye uzaklık, tasarımdaki pusula
- İmsakiye: ay ay gezinme, PDF olarak paylaşma
- Zikirmatik: hazır zikirler (Sübhânallah, Elhamdülillah, Allâhu ekber, serbest), tur sayısı, ses tuşlarıyla sayma
- Daha fazla: 12 kutucuk, bugünün hicri tarihi ve yaklaşan dini gün; Dini günler ayrı ekran
- Widget'lar: küçük 2×2, büyük 4×2 (içinde bulunulan vakit vurgulu), ayetli 4×3; açık ve koyu
- Kilit ekranı: "Akşam ezanına" başlıklı canlı sayaç, ilçe adı, günün altı vakti; Android 16'da üst çubuk rozetinde vakit adı
- İnternetsiz yedek: Diyanet verisi bitip internet de yoksa vakitler Diyanet yöntemiyle telefonda yaklaşık hesaplanır
  ve ekranda "yaklaşık" diye belirtilir

## Bilinen eksikler

- **Vakit kaynağı:** Diyanet verisini aynen veren `ezanvakti.emushaf.net` servisi kullanılıyor (gayriresmi).
  Servis kapanırsa Diyanet'in resmi Awqat Salah API'sine geçilmesi gerekir.
- **Yaklaşık hesap:** İnternetsiz yedek hesap Diyanet verisinden birkaç dakika sapabilir; internet gelince Diyanet verisi kullanılır.
- **Kilit ekranı ilerleme çubuğu:** Android bildirimleri çubuğu kendiliğinden ilerletemediği için kilit ekranında çubuk yok, sayaç var.
- **Ezan sesi:** Uygulamada gömülü ezan kaydı yok. Vakit bildirimleri > Ezan sesi > Değiştir ile uygulamayla gelen
  "Dergâh eşiği" ya da telefondan bir ses dosyası seçilebilir ve dinlenebilir; seçilmezse telefonun alarm sesi çalar.
- **Ayetler:** `assets/icerik.json` içindeki ayet metinleri şimdilik anlam özetidir, Diyanet mealiyle
  değiştirilecek. Hadis kaynak numaraları kontrol edilecek.
- **Seyahat modu arka planda** son bilinen konumu kullanır; konum izni "Her zaman" verilmemişse sadece
  uygulama açıldığında çalışır.

## Derleme

```
flutter pub get
flutter test
flutter build apk --release
```

Her push'ta GitHub Actions APK'yı derler; dosya Actions sayfasında `mihrabim-apk` olarak indirilebilir.
`main` dalına her gönderimde APK ayrıca [son sürüm](https://github.com/musafirat/namazvakti/releases/latest)
sayfasına `mihrabim.apk` olarak konur.
