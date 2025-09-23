import 'package:flutter/material.dart';

class NoteEditor extends StatefulWidget {
  final String initialTitle;
  final String initialContent;
  const NoteEditor({super.key, this.initialTitle = '', this.initialContent = ''});

  @override
  State<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<NoteEditor> {
  late final TextEditingController titleCtrl;
  late final TextEditingController contentCtrl;

  @override
  void initState() {
    super.initState();
    titleCtrl = TextEditingController(text: widget.initialTitle);
    contentCtrl = TextEditingController(text: widget.initialContent);
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    contentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initialTitle.isEmpty ? 'เพิ่มโน้ต' : 'แก้ไขโน้ต'),
      content: SingleChildScrollView(
        child: Column(
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: contentCtrl,
              decoration: const InputDecoration(labelText: 'Content'),
              maxLines: 5,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('ยกเลิก')),
        FilledButton(
          onPressed: () {
            Navigator.pop<Map<String, dynamic>>(context, {
              'title': titleCtrl.text.trim(),
              'content': contentCtrl.text.trim(),
            });
          },
          child: const Text('บันทึก'),
        ),
      ],
    );
  }
}
