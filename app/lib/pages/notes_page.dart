import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:pocketbase/pocketbase.dart';
import '../pb_client.dart';
import '../widgets/note_editor_sheet.dart';

class NotesPage extends StatefulWidget {
  final VoidCallback? onToggleTheme;
  final bool isDark;
  const NotesPage({super.key, this.onToggleTheme, this.isDark = false});

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  bool _loading = false;
  List<RecordModel> _items = [];
  String _query = '';
  String _sort = '-created';
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;
  UnsubscribeFunc? _unsub;
  Map<String, dynamic>? _lastDeleted; // สำหรับ undo

  @override
  void initState() {
    super.initState();
    _load();
    _setupRealtime();
    _searchCtrl.addListener(_onSearchChanged);
  }

  Future<void> _setupRealtime() async {
    _unsub = await pb.collection('notes').subscribe('*', (e) {
      _load(silent: true);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _unsub?.call();
    super.dispose();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), () {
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
    _lastDeleted = {
      'title': item.data['title'],
      'content': item.data['content'],
    };
    try {
      await pb.collection('notes').delete(item.id);
      await _load(silent: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('ลบแล้ว'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              final body = _lastDeleted ?? {};
              try {
                await pb.collection('notes').create(body: body);
                await _load(silent: true);
              } catch (_) {}
            },
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ลบไม่สำเร็จ: $e')),
      );
    }
  }

  // ====== UI helpers ======
  int _columnsFor(double w) {
    if (w < 640) return 1;
    if (w < 1024) return 2;
    return 3;
  }

  Color _tintFrom(String seed, BuildContext context) {
    final h = seed.hashCode;
    final hue = (h % 360).toDouble();
    final sat = 0.55;
    final light = Theme.of(context).brightness == Brightness.dark ? 0.25 : 0.85;
    // สร้างสีจาก HSL
    return HSLColor.fromAHSL(1, hue, sat, light).toColor();
  }

  String _timeAgo(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    DateTime t;
    try {
      t = DateTime.parse(iso).toLocal();
    } catch (_) {
      return '';
    }
    final d = DateTime.now().difference(t);
    if (d.inSeconds < 60) return 'เมื่อสักครู่';
    if (d.inMinutes < 60) return '${d.inMinutes} นาทีที่แล้ว';
    if (d.inHours < 24) return '${d.inHours} ชม.ที่แล้ว';
    if (d.inDays < 7) return '${d.inDays} วันที่แล้ว';
    return '${t.day}/${t.month}/${t.year}';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('PocketBase Notes'),
        actions: [
          IconButton(
            tooltip: widget.isDark ? 'Light mode' : 'Dark mode',
            onPressed: widget.onToggleTheme,
            icon: Icon(widget.isDark ? Icons.light_mode : Icons.dark_mode),
          ),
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
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [cs.primary.withOpacity(0.18), Colors.transparent],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),

      body: Column(
        children: [
          // Hero header + Search pill
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  cs.primary.withOpacity(0.10),
                  cs.secondary.withOpacity(0.06),
                  Colors.transparent
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('โน้ตทั้งหมด',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: cs.onSurface,
                    )),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: 'ค้นหาชื่อหรือเนื้อหา…',
                    prefixIcon: const Icon(Icons.search),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    filled: true,
                    fillColor: cs.surfaceVariant.withOpacity(0.6),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(26),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: () => _load(),
                    child: LayoutBuilder(
                      builder: (context, cons) {
                        if (_items.isEmpty) {
                          return const Center(
                            child: Text('ยังไม่มีโน้ต ลองกด “เพิ่มโน้ต” ด้านล่างขวา'),
                          );
                        }
                        final cols = _columnsFor(cons.maxWidth);
                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 110),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: cols == 1 ? 3.0 : 1.6,
                          ),
                          itemCount: _items.length,
                          itemBuilder: (_, i) {
                            final r = _items[i];
                            final title = (r.data['title'] ?? '').toString();
                            final content = (r.data['content'] ?? '').toString();
                            final accent = _tintFrom(title.isEmpty ? '$i' : title, context);

                            return Dismissible(
                              key: ValueKey(r.id),
                              background: Container(
                                decoration: BoxDecoration(
                                  color: Colors.red.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.symmetric(horizontal: 20),
                                child: const Icon(Icons.delete_outline),
                              ),
                              secondaryBackground: Container(
                                decoration: BoxDecoration(
                                  color: Colors.red.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.symmetric(horizontal: 20),
                                child: const Icon(Icons.delete_outline),
                              ),
                              confirmDismiss: (_) async {
                                // ยืนยันด้วย dialog เล็ก ๆ
                                return await showDialog<bool>(
                                  context: context,
                                  builder: (_) => AlertDialog(
                                    title: const Text('ลบโน้ต'),
                                    content: Text('ยืนยันลบ “${title.isEmpty ? '(no title)' : title}” ?'),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context, false),
                                        child: const Text('ยกเลิก'),
                                      ),
                                      FilledButton(
                                        onPressed: () => Navigator.pop(context, true),
                                        child: const Text('ลบ'),
                                      ),
                                    ],
                                  ),
                                );
                              },
                              onDismissed: (_) => _delete(r),
                              child: Material(
                                color: Theme.of(context).cardColor,
                                borderRadius: BorderRadius.circular(18),
                                elevation: 1,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(18),
                                  onTap: () => _edit(r),
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: cs.outlineVariant, width: 1),
                                      gradient: LinearGradient(
                                        colors: [
                                          accent.withOpacity(0.18),
                                          Colors.transparent,
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          crossAxisAlignment: CrossAxisAlignment.center,
                                          children: [
                                            CircleAvatar(
                                              radius: 16,
                                              backgroundColor: accent.withOpacity(0.7),
                                              child: Text(
                                                (title.isNotEmpty ? title[0] : 'N').toUpperCase(),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                title.isEmpty ? '(no title)' : title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: 'แก้ไข',
                                              onPressed: () => _edit(r),
                                              icon: const Icon(Icons.edit_outlined, size: 18),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Expanded(
                                          child: Text(
                                            content,
                                            maxLines: 6,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(height: 1.3),
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Icon(Icons.schedule, size: 16, color: cs.outline),
                                            const SizedBox(width: 6),
                                            Text(
                                              'สร้าง ${_timeAgo(r.created)}',
                                              style: TextStyle(fontSize: 12, color: cs.outline),
                                            ),
                                            const Spacer(),
                                            TextButton.icon(
                                              onPressed: () => _delete(r),
                                              icon: const Icon(Icons.delete_outline, size: 16),
                                              label: const Text('ลบ'),
                                              style: TextButton.styleFrom(
                                                foregroundColor: Colors.redAccent,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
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
