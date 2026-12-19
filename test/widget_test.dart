import 'dart:convert'; import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
void main() {
  test('azkar data counts and counts valid', () {
    final j = jsonDecode(File('assets/azkar.json').readAsStringSync()) as Map<String, dynamic>;
    expect((j['morning'] as List).length, 31);
    expect((j['evening'] as List).length, 30);
    for (final sec in ['morning','evening']) {
      final ids = <String>{};
      for (final e in j[sec] as List) { expect(e['text'].toString().trim(), isNotEmpty); expect(e['count'], greaterThan(0)); expect(ids.add(e['id']), isTrue); }
    }
  });
}
