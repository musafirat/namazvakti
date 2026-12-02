import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/models.dart';
import '../core/schedule.dart';
import 'cihaz.dart';

/// Vakit bildirimlerini ve ekran kapalıyken görünen geri sayımı planlar.
class Bildirimler {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _hazir = false;

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
  static IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();

  /// iOS bir uygulamaya en fazla 64 planlı bildirim izni verir.
  static const iosSiniri = 64;

  static const _geriSayimId = 900000;

  static Future<void> init() async {
    if (_hazir) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // İzin, kurulumdaki izin adımında istenir.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _hazir = true;
  }

  /// Bildirim ve tam zamanlı alarm izinlerini ister.
  static Future<void> izinIste() async {
    await bildirimIzniIste();
    if (await _android?.canScheduleExactNotifications() != true) {
      await _android?.requestExactAlarmsPermission();
    }
  }

  static Future<void> bildirimIzniIste() async {
    await _android?.requestNotificationsPermission();
    await _ios?.requestPermissions(alert: true, sound: true);
  }

  static Future<void> tamZamanliIzniIste() async => _android?.requestExactAlarmsPermission();
  static Future<bool> rahatsizEtmeyinVar() async =>
      await _android?.hasNotificationPolicyAccess() ?? false;
  static Future<void> rahatsizEtmeyinIste() async => _android?.requestNotificationPolicyAccess();

  static Future<bool> bildirimIzniVar() async => ios
      ? (await _ios?.checkPermissions())?.isEnabled ?? false
      : await _android?.areNotificationsEnabled() ?? false;

  /// iOS'ta ayrı bir tam zamanlı alarm izni yok.
  static Future<bool> tamZamanliIzinVar() async =>
      ios || (await _android?.canScheduleExactNotifications() ?? false);

  /// iOS bildirimi. Ezan sesi Library/Sounds'taki .caf dosyasının adıdır;
  /// yoksa iOS'un varsayılan sesi çalar.
  static DarwinNotificationDetails _iosDetay(UyariModu mod, String? ezanSesi) =>
      switch (mod) {
        UyariModu.ezan => DarwinNotificationDetails(sound: ezanSesi),
        UyariModu.uyari => const DarwinNotificationDetails(),
        _ => const DarwinNotificationDetails(presentSound: false),
      };

  static AndroidNotificationDetails _detay(UyariModu mod, String body, String? ezanSesi) {
    final stil = BigTextStyleInformation(body);
    return switch (mod) {
        // Kanal sesi sonradan değişmediği için her ses kendi kanalını kullanır.
        UyariModu.ezan => AndroidNotificationDetails(
            ezanSesi == null ? 'ezan' : 'ezan_${ezanSesi.hashCode.toUnsigned(32)}', 'Ezan',
            sound: ezanSesi == null ? null : UriAndroidNotificationSound(ezanSesi),
            channelDescription: 'Vakit girince ezan sesiyle uyarır',
            importance: Importance.max,
            priority: Priority.high,
            category: AndroidNotificationCategory.alarm,
            audioAttributesUsage: AudioAttributesUsage.alarm,
            visibility: NotificationVisibility.public,
            styleInformation: stil,
          ),
        UyariModu.uyari => AndroidNotificationDetails(
            'uyari', 'Kısa uyarı',
            channelDescription: 'Vakit ve önceden uyarılar için kısa ses',
            importance: Importance.high,
            priority: Priority.high,
            visibility: NotificationVisibility.public,
            styleInformation: stil,
          ),
        _ => AndroidNotificationDetails(
            'sessiz', 'Sessiz bildirim',
            channelDescription: 'Sessiz vakit bildirimleri',
            importance: Importance.low,
            priority: Priority.low,
            playSound: false,
            enableVibration: false,
            styleInformation: stil,
          ),
      };
  }

  static AndroidNotificationDetails _geriSayimDetay(VakitAni hedef, Duration omur, String? konum) =>
      AndroidNotificationDetails(
        'geri_sayim', 'Geri sayım',
        channelDescription: 'Kilit ekranında ve üst çubukta sıradaki vakte kalan süre',
        importance: Importance.low,
        priority: Priority.low,
        playSound: false,
        enableVibration: false,
        ongoing: true,
        autoCancel: false,
        onlyAlertOnce: true,
        showWhen: true,
        when: hedef.time.millisecondsSinceEpoch,
        usesChronometer: true,
        chronometerCountDown: true,
        requestPromotedOngoing: true,
        // Android 16 üst çubuk rozetinde sayacın yanında görünen kısa ad.
        shortCriticalText: hedef.vakit.ad,
        subText: konum,
        styleInformation: BigTextStyleInformation(_gunVakitleri(hedef)),
        timeoutAfter: omur.inMilliseconds,
        visibility: NotificationVisibility.public,
        category: AndroidNotificationCategory.status,
      );

  static String _geriSayimBaslik(VakitAni a) => hedefYazi(a.vakit);
  static String _geriSayimMetin(VakitAni a) => _gunVakitleri(a);

  /// Kilit ekranında altı vaktin listesi: "İmsak 06:35 · Güneş 08:06 · ...".
  static String _gunVakitleri(VakitAni a) =>
      [for (final v in Vakit.values) '${v.ad} ${saat(a.day.times[v]!)}'].join(' · ');

  /// Tüm bildirimleri baştan planlar.
  static Future<void> planla({
    required List<PrayerDay> days,
    required Map<Vakit, VakitAyari> ayarlar,
    required bool ozelGun,
    required bool geriSayim,
    String? konum,
    String? ezanSesi,
    required String Function(VakitAni) metin,
    List<PlanliBildirim> ekler = const [],
  }) async {
    await init();
    await _plugin.cancelAll();
    final now = DateTime.now();
    final mode = await tamZamanliIzinVar()
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    var plan = bildirimPlani(
        days: days, ayarlar: ayarlar, now: now, ozelGun: ozelGun, metin: metin)
      ..addAll(ekler);
    if (ios) {
      // En yakın 64 bildirim planlanır; kalanı uygulama açılınca ya da
      // arka plan yenilemesinde sıraya girer.
      plan.sort((a, b) => a.time.compareTo(b.time));
      plan = plan.take(iosSiniri).toList();
    }
    for (final b in plan) {
      await _plugin.zonedSchedule(
        id: b.id,
        title: b.title,
        body: b.body,
        scheduledDate: tz.TZDateTime.from(b.time, tz.local),
        notificationDetails: NotificationDetails(
          android: _detay(b.mod, b.body, b.ses ?? (b.onceden ? null : ezanSesi)),
          // iOS yalnızca uygulamadaki ses dosyasının adını tanır; Android adresleri geçilmez.
          iOS: _iosDetay(b.mod, switch (b.ses ?? (b.onceden ? null : ezanSesi)) {
            final x? when !x.contains('://') => x,
            _ => null,
          }),
        ),
        androidScheduleMode: mode,
      );
    }

    // iOS'ta kilit ekranında sayan sabit bildirim yok.
    if (!geriSayim || ios) return;
    // Her vakit girdiğinde bir sonraki vakte geri sayan bildirim kendiliğinden
    // görünür ve süresi dolunca kaybolur; böylece uygulama çalışmasa da sayaç güncel kalır.
    final all = tumVakitler(days)
        .where((a) => a.time.isBefore(now.add(const Duration(days: 7))))
        .toList();
    for (var i = 0; i < all.length - 1; i++) {
      final basla = all[i].time, hedef = all[i + 1];
      if (!hedef.time.isAfter(now)) continue;
      final details = NotificationDetails(
        android: _geriSayimDetay(
            hedef, hedef.time.difference(basla.isAfter(now) ? basla : now), konum),
      );
      if (basla.isAfter(now)) {
        await _plugin.zonedSchedule(
          id: _geriSayimId + i,
          title: _geriSayimBaslik(hedef),
          body: _geriSayimMetin(hedef),
          scheduledDate: tz.TZDateTime.from(basla, tz.local),
          notificationDetails: details,
          androidScheduleMode: mode,
        );
      } else {
        await _plugin.show(
          id: _geriSayimId + i,
          title: _geriSayimBaslik(hedef),
          body: _geriSayimMetin(hedef),
          notificationDetails: details,
        );
      }
    }
  }
}
