import 'package:adhan_dart/adhan_dart.dart';

import 'hicri.dart';
import 'models.dart';

/// İnternet yokken ve Diyanet verisi bittiğinde kullanılan yaklaşık hesap.
/// Diyanet yöntemi (imsak 18°, yatsı 17°, temkinler) ile hesaplanır; birkaç dakika fark olabilir.
List<PrayerDay> yedekVakitler({
  required double enlem,
  required double boylam,
  required DateTime bas,
  required int gunSayisi,
  required HicriHesap hicri,
}) {
  final params = CalculationMethodParameters.turkiye();
  final koord = Coordinates(enlem, boylam);
  return [
    for (var i = 0; i < gunSayisi; i++)
      () {
        final g = DateTime(bas.year, bas.month, bas.day + i);
        final pt = PrayerTimes(date: g, coordinates: koord, calculationParameters: params);
        DateTime yerel(DateTime t) {
          final l = t.toLocal();
          return DateTime(l.year, l.month, l.day, l.hour, l.minute);
        }

        return PrayerDay(
          date: g,
          times: {
            Vakit.imsak: yerel(pt.fajr),
            Vakit.gunes: yerel(pt.sunrise),
            Vakit.ogle: yerel(pt.dhuhr),
            Vakit.ikindi: yerel(pt.asr),
            Vakit.aksam: yerel(pt.maghrib),
            Vakit.yatsi: yerel(pt.isha),
          },
          hijri: hicri.hicri(g).toString(),
          yaklasik: true,
        );
      }(),
  ];
}
