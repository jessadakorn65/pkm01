import 'dart:async';
import 'package:flutter/material.dart';
import 'package:pocketbase/pocketbase.dart';
import '../pb_client.dart';
import '../widgets/note_editor_sheet.dart';

class NotesPage extends StatefulWidget {
  const NotesPage({super.key});
  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  bool _loading = false;
  List<RecordModel> _items = [];
  String _query = '';
  String _sort = '-created'; // ใหม่ล่าสุดก่อน
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;
  UnsubscribeFunc? _unsub; // Future<void> Function()

  @override
  void initState() {
    super.initState();
    _load();
    _setupRealtime(); // subscribe realtime (await อยู่ใน method)
    _searchCtrl.addListener(_onSearchChanged);
  }

  Future<void> _setupRealtime() async {
    // ❗ สำคัญ: ต้อง await เพื่อให้ชนิดตรงกับ UnsubscribeFunc
    _unsub = await pb.collection('notes').subscribe('*', (e) {
      _load(silent: true); // callback ไม่ต้อง async
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _unsub?.call(); // ไม่ต้อง await
    super.dispose();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      setState(() => _query = _searchCtrl.text.trim());
      _load();
    });
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final list = await pb.collection('notes').getFullList(sort: _sort);
      var data = list;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        data = list.where((r) {
          final t = (r.data['title'] ?? '').toString().toLowerCase();
          final c = (r.data['content'] ?? '').toString().toLowerCase();
          return t.contains(q) || c.contains(q);
        }).toList();
      }
      if (!mounted) return;
      setState(() => _items = data);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('โหลดข้อมูลไม่สำเร็จ: $e')),
      );
    } finally {
      if (!silent && mounted) setState(() => _loading = false);
    }
  }

  Future<void> _create() async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const NoteEditorSheet(),
    );
    if (result == null) return;
    try {
      await pb.collection('notes').create(body: result);
      await _load(silent: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('สร้างโน้ตสำเร็จ')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('สร้างไม่สำเร็จ: $e')),
      );
    }
  }

  Future<void> _edit(RecordModel item) async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => NoteEditorSheet(
        initialTitle: item.data['title'] ?? '',
        initialContent: item.data['content'] ?? '',
      ),
    );
    if (result == null) return;
    try {
      await pb.collection('notes').update(item.id, body: result);
      await _load(silent: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('อัปเดตแล้ว')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('อัปเดตไม่สำเร็จ: $e')),
      );
    }
  }

  Future<void> _delete(RecordModel item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('ลบโน้ต'),
        content: Text('ยืนยันลบ “${item.data['title'] ?? ''}” ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('ยกเลิก')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('ลบ')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await pb.collection('notes').delete(item.id);
      await _load(silent: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ลบแล้ว')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ลบไม่สำเร็จ: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('PocketBase Notes'),
        actions: [
          PopupMenuButton<String>(
            initialValue: _sort,
            onSelected: (v) {
              setState(() => _sort = v);
              _load();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: '-created', child: Text('ใหม่ล่าสุด')),
              PopupMenuItem(value: 'created', child: Text('เก่าสุด')),
              PopupMenuItem(value: '-updated', child: Text('อัปเดตล่าสุด')),
            ],
            icon: const Icon(Icons.sort),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'ค้นหาโน้ต...',
                filled: true,
                fillColor: cs.surfaceVariant, // ปลอดภัยทุกเวอร์ชัน
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: () => _load(),
                    child: _items.isEmpty
                        ? const Center(child: Text('ยังไม่มีโน้ต ลองกด “เพิ่มโน้ต” ด้านล่างขวา'))
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
                            itemCount: _items.length,
                            itemBuilder: (_, i) {
                              final r = _items[i];
                              final title = (r.data['title'] ?? '').toString();
                              final content = (r.data['content'] ?? '').toString();
                              return Card(
                                elevation: 1,
                                margin: const EdgeInsets.symmetric(vertical: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: ListTile(
                                  title: Text(
                                    title.isEmpty ? '(no title)' : title,
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      content,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  onTap: () => _edit(r),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => _delete(r),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        icon: const Icon(Icons.add),
        label: const Text('เพิ่มโน้ต'),
      ),
    );
  }
}
