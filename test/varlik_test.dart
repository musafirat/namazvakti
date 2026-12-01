import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/icerik.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ayet/hadis dosyası uygulama paketinde var', () async {
    final raw = await rootBundle.loadString('assets/icerik.json');
    expect(Icerik.fromJson(raw).metinler, isNotEmpty);
  });
}
