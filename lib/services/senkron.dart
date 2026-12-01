import 'package:flutter/services.dart' show rootBundle;
import 'package:workmanager/workmanager.dart';

import '../core/icerik.dart';
import '../core/models.dart';
import 'bildirimler.dart';
import 'diyanet_api.dart';
import 'konum_servisi.dart';
import 'sessiz_servisi.dart';
import 'store.dart';
import 'widget_servisi.dart';

/// Veriyi yeniler, bildirimleri ve widget'ları yeniden planlar.
/// Hem uygulama açıkken hem de günlük arka plan görevinde çalışır.
class Senkron {
  static Icerik? _icerik;

  static Future<Icerik> icerik() async =>
      _icerik ??= Icerik.fromJson(await rootBundle.loadString('assets/icerik.json'));

  /// Telefonda kalan gün sayısı bu değerin altına düşünce yeni veri indirilir.
  static const _yenilemeEsigi = 10;

  static bool veriYenilenmeli(Store s, DateTime now) {
    final gunler = s.gunler;
    if (gunler.isEmpty) return true;
    final kalan = gunler.last.date.difference(DateTime(now.year, now.month, now.day)).inDays;
    return kalan < _yenilemeEsigi;
  }

  /// Diyanet'ten bu konum için vakitleri indirir. Hata olursa eski veri korunur.
  static Future<void> vakitleriIndir(Store s, DiyanetApi api) async {
    final k = s.konum;
    if (k == null) return;
    final ham = await api.vakitlerHam(k.ilceId);
    if (ham.isEmpty) throw Exception('Bu ilçe için vakit bulunamadı');
    s.vakitlerHam = ham;
    s.sonGuncelleme = DateTime.now();
  }

  /// Seyahat modu: konum ilçe değiştirdiyse yeni ilçeye geçer. Değiştiyse true.
  static Future<bool> seyahatKontrol(Store s, DiyanetApi api, {bool arkaPlan = false}) async {
    if (!s.seyahatModu) return false;
    final servis = KonumServisi(api);
    final pos = await servis.konumAl(arkaPlan: arkaPlan);
    if (pos == null) return false;
    final yeni = await servis.enYakinIlce(pos);
    if (yeni == null || yeni.ilceId == s.konum?.ilceId) return false;
    s.konum = yeni;
    await vakitleriIndir(s, api);
    return true;
  }

  /// Ağdan bağımsız: mevcut veriyle bildirimleri ve widget'ları yeniden kurar.
  static Future<void> planla(Store s) async {
    final gunler = s.gunler;
    if (gunler.isEmpty) return;
    final ic = await icerik();
    await Bildirimler.planla(
      days: gunler,
      ayarlar: s.vakitAyarlari,
      ozelGun: s.ozelGunAktif,
      geriSayim: s.geriSayimBildirimi,
      metin: (a) {
        final m = ic.sec(a.vakit, a.time);
        return m == null ? '${a.vakit.ad} vakti' : '${m.tur}: ${m.kisa}';
      },
    );
    await WidgetServisi.guncelle(gunler, s.konum?.label);
    await SessizServisi.planla(
        days: gunler, acik: s.otomatikSessiz, ozelGun: s.ozelGunAktif);
  }

  /// Tam döngü: gerekirse seyahat kontrolü ve veri indirme, ardından planlama.
  static Future<void> calistir({bool arkaPlan = false}) async {
    final s = await Store.open();
    await s.reload();
    if (!s.onboarded || s.konum == null) return;
    final api = DiyanetApi();
    try {
      final degisti = await seyahatKontrol(s, api, arkaPlan: arkaPlan);
      if (!degisti && veriYenilenmeli(s, DateTime.now())) {
        await vakitleriIndir(s, api);
      }
    } catch (_) {
      // İnternet yoksa eldeki veriyle devam edilir.
    }
    await planla(s);
  }

  static const gorevAdi = 'gunluk-senkron';

  static Future<void> arkaPlanGoreviniKur() async {
    await Workmanager().initialize(arkaPlanGirisi);
    await Workmanager().registerPeriodicTask(
      gorevAdi,
      gorevAdi,
      frequency: const Duration(hours: 12),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
    );
  }
}

@pragma('vm:entry-point')
void arkaPlanGirisi() {
  Workmanager().executeTask((task, input) async {
    try {
      await Senkron.calistir(arkaPlan: true);
    } catch (_) {
      return false;
    }
    return true;
  });
}

