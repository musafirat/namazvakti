import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/models.dart';

/// Diyanet vakitlerini aynen veren ezanvakti.emushaf.net servisi.
/// İlçe koduna göre bugünden itibaren yaklaşık 30 günlük vakit döndürür.
class DiyanetApi {
  DiyanetApi([http.Client? client]) : _client = client ?? http.Client();

  static const _base = 'https://ezanvakti.emushaf.net';
  static const turkiyeId = 2;
  final http.Client _client;

  Future<List<dynamic>> _get(String path) async {
    final res = await _client
        .get(Uri.parse('$_base$path'))
        .timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) {
      throw Exception('Diyanet servisi yanıt vermedi (${res.statusCode})');
    }
    return jsonDecode(utf8.decode(res.bodyBytes)) as List<dynamic>;
  }

  Future<List<Place>> _places(String path, String nameKey, String idKey) async {
    final list = await _get(path);
    return [
      for (final e in list) Place(int.parse('${e[idKey]}'), '${e[nameKey]}'),
    ];
  }

  Future<List<Place>> ulkeler() => _places('/ulkeler', 'UlkeAdi', 'UlkeID');
  Future<List<Place>> sehirler(int ulkeId) =>
      _places('/sehirler/$ulkeId', 'SehirAdi', 'SehirID');
  Future<List<Place>> ilceler(int sehirId) =>
      _places('/ilceler/$sehirId', 'IlceAdi', 'IlceID');

  /// Ham API satırlarını döndürür (telefonda bu haliyle saklanır).
  Future<List<Map<String, dynamic>>> vakitlerHam(int ilceId) async {
    final list = await _get('/vakitler/$ilceId');
    return list.cast<Map<String, dynamic>>();
  }
}
