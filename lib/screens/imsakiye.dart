import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../core/hicri.dart';
import '../core/models.dart';
import '../core/schedule.dart';
import '../core/tarih.dart';
import '../core/yedek.dart';
import '../services/store.dart';
import '../ui/parcalar.dart';
import '../ui/tema.dart';

/// Ayın günleri: Diyanet verisi olan günler aynen, olmayanlar (koordinat varsa) yaklaşık.
List<PrayerDay?> aySatirlari(List<PrayerDay> veri, Konum? k, DateTime ay) {
  final gunSayisi = DateUtils.getDaysInMonth(ay.year, ay.month);
  final varOlan = {for (final d in veri) d.date: d};
  final hicri = HicriHesap.diyanetle(veri);
  return [
    for (var g = 1; g <= gunSayisi; g++)
      () {
        final t = DateTime(ay.year, ay.month, g);
        if (varOlan[t] != null) return varOlan[t];
        if (k?.enlem == null) return null;
        return yedekVakitler(enlem: k!.enlem!, boylam: k.boylam!, bas: t, gunSayisi: 1, hicri: hicri).first;
      }(),
  ];
}

class Imsakiye extends StatefulWidget {
  const Imsakiye({super.key, required this.store});
  final Store store;

  @override
  State<Imsakiye> createState() => _ImsakiyeState();
}

class _ImsakiyeState extends State<Imsakiye> {
  late DateTime _ay = DateTime(DateTime.now().year, DateTime.now().month);
  bool _paylasiliyor = false;

  Store get s => widget.store;
  DateTime get _buAy => DateTime(DateTime.now().year, DateTime.now().month);

  Future<void> _pdf(List<PrayerDay?> satirlar, String baslik) async {
    setState(() => _paylasiliyor = true);
    try {
      final normal = pw.Font.ttf(await rootBundle.load('assets/fonts/Manrope-400.ttf'));
      final kalin = pw.Font.ttf(await rootBundle.load('assets/fonts/Manrope-800.ttf'));
      const yesil = PdfColor.fromInt(0xFF12544F);
      final doc = pw.Document(theme: pw.ThemeData.withFont(base: normal, bold: kalin));
      final yaklasikVar = satirlar.any((d) => d?.yaklasik == true);
      doc.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (_) => pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text('Mihrabım · $baslik', style: pw.TextStyle(font: kalin, fontSize: 18, color: yesil)),
          pw.SizedBox(height: 2),
          pw.Text('${s.konum?.label ?? ''} · Kaynak: Diyanet İşleri Başkanlığı',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            headers: ['Gün', 'Hicri', for (final v in Vakit.values) v.ad],
            data: [
              for (var i = 0; i < satirlar.length; i++)
                [
                  '${i + 1} ${kisaGunAdlari[DateTime(_ay.year, _ay.month, i + 1).weekday - 1]}',
                  satirlar[i]?.hijri ?? '',
                  for (final v in Vakit.values)
                    satirlar[i] == null ? '-' : '${saat(satirlar[i]!.times[v]!)}${satirlar[i]!.yaklasik ? '*' : ''}',
                ],
            ],
            headerStyle: pw.TextStyle(font: kalin, fontSize: 9, color: PdfColors.white),
            headerDecoration: const pw.BoxDecoration(color: yesil),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellAlignment: pw.Alignment.center,
            oddRowDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFFAF8F4)),
            cellPadding: const pw.EdgeInsets.symmetric(vertical: 3, horizontal: 2),
          ),
          if (yaklasikVar) ...[
            pw.SizedBox(height: 6),
            pw.Text('* Diyanet verisi henüz yok; telefonda yaklaşık hesaplandı.',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
          ],
        ]),
      ));
      final bytes = await doc.save();
      final ad = 'imsakiye-${_ay.year}-${iki(_ay.month)}.pdf';
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'application/pdf', name: ad)],
        fileNameOverrides: [ad],
        subject: baslik,
      ));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF hazırlanamadı: $e')));
      }
    }
    if (mounted) setState(() => _paylasiliyor = false);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final ana = r.ana;
    final now = DateTime.now();
    final bugun = DateTime(now.year, now.month, now.day);
    final satirlar = aySatirlari(s.gunler, s.konum, _ay);
    final ramazan = satirlar.any((d) => d?.isRamazan == true);
    final baslik = '${ramazan ? 'Ramazan İmsakiyesi' : 'İmsakiye'} · ${miladiAylar[_ay.month - 1]} ${_ay.year}';
    final yaklasikVar = satirlar.any((d) => d?.yaklasik == true);

    Widget ayDugmesi(IconData ikon, String etiket, VoidCallback? f) => IconButton.filled(
          tooltip: etiket,
          style: IconButton.styleFrom(
            backgroundColor: r.kart,
            foregroundColor: r.yazi,
            disabledBackgroundColor: r.kart.withValues(alpha: .5),
            fixedSize: const Size(44, 44),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: f,
          icon: Icon(ikon),
        );

    const sutun = {0: FixedColumnWidth(34)};
    final baslikStil = TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: r.anaUstu);
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(8, 0, 8, 24), children: [
          SayfaBasligi(
            ramazan ? 'Ramazan İmsakiyesi' : 'İmsakiye',
            sag: IconButton.filled(
              tooltip: 'PDF olarak paylaş',
              style: IconButton.styleFrom(backgroundColor: r.kart, foregroundColor: Theme.of(context).colorScheme.primary),
              onPressed: _paylasiliyor ? null : () => _pdf(satirlar, baslik),
              icon: _paylasiliyor
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.ios_share, size: 20),
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(children: [
              ayDugmesi(Icons.chevron_left, 'Önceki ay',
                  _ay.isAfter(_buAy) ? () => setState(() => _ay = DateTime(_ay.year, _ay.month - 1)) : null),
              Expanded(
                child: Column(children: [
                  Text('${miladiAylar[_ay.month - 1]} ${_ay.year}',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: r.yazi)),
                  Text(s.konum?.label ?? '', style: TextStyle(fontSize: 13, color: r.soluk)),
                ]),
              ),
              ayDugmesi(Icons.chevron_right, 'Sonraki ay',
                  _ay.isBefore(DateTime(_buAy.year, _buAy.month + 11))
                      ? () => setState(() => _ay = DateTime(_ay.year, _ay.month + 1))
                      : null),
            ]),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: ColoredBox(
              color: r.kart,
              child: Table(
                columnWidths: sutun,
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                children: [
                  TableRow(
                    decoration: BoxDecoration(color: ana),
                    children: [
                      for (final b in ['Gün', for (final v in Vakit.values) v.ad])
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(b, textAlign: TextAlign.center, style: baslikStil),
                        ),
                    ],
                  ),
                  for (var i = 0; i < satirlar.length; i++)
                    () {
                      final t = DateTime(_ay.year, _ay.month, i + 1);
                      final d = satirlar[i];
                      final buGun = t == bugun;
                      final renk = buGun
                          ? (Theme.of(context).brightness == Brightness.dark ? r.amber : r.ana)
                          : (t.isBefore(bugun) ? r.gecmis : r.yazi);
                      final stil = TextStyle(
                        fontSize: 13,
                        fontWeight: buGun ? FontWeight.w800 : FontWeight.w500,
                        fontStyle: d?.yaklasik == true ? FontStyle.italic : FontStyle.normal,
                        color: renk,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      );
                      return TableRow(
                        decoration: BoxDecoration(
                            color: buGun ? r.acikYesil : (i.isOdd ? r.zemin.withValues(alpha: .5) : null)),
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            child: Text('${i + 1}',
                                textAlign: TextAlign.center, style: stil.copyWith(fontWeight: FontWeight.w800)),
                          ),
                          for (final v in Vakit.values)
                            Text(d == null ? '–' : saat(d.times[v]!), textAlign: TextAlign.center, style: stil),
                        ],
                      );
                    }(),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            yaklasikVar
                ? 'Kaynak: Diyanet İşleri Başkanlığı. Eğik yazılan günlerin verisi henüz yok; '
                    'yaklaşık hesaplandı, Diyanet verisi gelince güncellenir.'
                : 'Kaynak: Diyanet İşleri Başkanlığı',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: r.soluk),
          ),
        ]),
      ),
    );
  }
}
