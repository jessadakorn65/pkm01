import 'package:pocketbase/pocketbase.dart';

// ถ้ารันบนเว็บ/อีมูเลเตอร์ในเครื่องเดียวกัน:
final pb = PocketBase('http://127.0.0.1:8090');

// ถ้ารันบน Android emulator ใช้:
// final pb = PocketBase('http://10.0.2.2:8090');
