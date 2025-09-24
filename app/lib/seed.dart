// lib/seed.dart
import 'dart:math';
import 'package:pocketbase/pocketbase.dart';
import 'pb_client.dart';

final List<String> _names = [
  'Somchai', 'Wichai', 'Somsri', 'Suda', 'Arthit',
  'Nok', 'Pim', 'Anan', 'Dao', 'Krit',
  'Siri', 'Mali', 'Chan', 'Gwen', 'Beam',
];

/// เรียกทุกครั้งที่เปิดโปรเจกต์ เพื่อเพิ่มรายชื่อแบบอัตโนมัติ
Future<void> autoSeedOnLaunch({int count = 5}) async {
  final rng = Random();
  final now = DateTime.now().toIso8601String();

  for (var i = 0; i < count; i++) {
    final name = _names[rng.nextInt(_names.length)];
    try {
      await pb.collection('notes').create(body: {
        'title': name,                       // ใช้ช่อง title เก็บชื่อ
        'content': 'auto-seeded at $now',    // ช่อง content เก็บรายละเอียด
      });
    } catch (e) {
      // ถ้าสร้างไม่สำเร็จก็ข้ามไป ไม่ให้บล็อคการเปิดแอป
    }
  }
}
