import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class EsmaEkrani extends StatelessWidget {
  const EsmaEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text("Esmaü'l-Hüsna")),
      body: FutureBuilder<String>(
        future: rootBundle.loadString('assets/esma.json'),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final list = jsonDecode(snap.data!) as List;
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) => ListTile(
              leading: CircleAvatar(child: Text('${list[i]['no']}')),
              title: Text(list[i]['ad'], style: t.titleMedium),
              subtitle: Text(list[i]['anlam']),
            ),
          );
        },
      ),
    );
  }
}
