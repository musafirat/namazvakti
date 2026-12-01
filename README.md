# Namaz Vakti

Diyanet İşleri Başkanlığı vakitleriyle çalışan Android namaz vakti uygulaması (Flutter).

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

## Bilinen eksikler

- **Vakit kaynağı:** Diyanet verisini aynen veren `ezanvakti.emushaf.net` servisi kullanılıyor (gayriresmi).
  Servis kapanırsa Diyanet'in resmi Awqat Salah API'sine geçilmesi gerekir.
- **İnternetsiz yedek hesaplama yok:** Telefonda veri bitmişse ve internet yoksa vakit gösterilemez.
- **Ezan sesi:** "Ezan sesi" modu şimdilik telefonun alarm sesini çalar. Kullanım hakkı olan bir ezan kaydı
  `android/app/src/main/res/raw/ezan.mp3` olarak eklenince bağlanacak.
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

Her push'ta GitHub Actions APK'yı derler; dosya Actions sayfasında `namaz-vakti-apk` olarak indirilebilir.
