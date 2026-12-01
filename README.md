# Mihrabım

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

Her push'ta GitHub Actions APK'yı derler; dosya Actions sayfasında `mihrabim-apk` olarak indirilebilir.
`main` dalına her gönderimde APK ayrıca [son sürüm](https://github.com/musafirat/namazvakti/releases/latest)
sayfasına `mihrabim.apk` olarak konur.
