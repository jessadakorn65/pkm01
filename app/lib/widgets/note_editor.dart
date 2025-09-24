import 'package:flutter/material.dart';

class NoteEditorSheet extends StatefulWidget {
  final String initialTitle;
  final String initialContent;
  const NoteEditorSheet({
    super.key,
    this.initialTitle = '',
    this.initialContent = '',
  });

  @override
  State<NoteEditorSheet> createState() => _NoteEditorSheetState();
}

class _NoteEditorSheetState extends State<NoteEditorSheet> {
  late final TextEditingController titleCtrl;
  late final TextEditingController contentCtrl;
  final _formKey = GlobalKey<FormState>();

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
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets),
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Material(
            color: Theme.of(context).cardColor,
            child: SafeArea(
              child: Form(
                key: _formKey,
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    Row(
                      children: [
                        Text(
                          widget.initialTitle.isEmpty ? 'เพิ่มโน้ต' : 'แก้ไขโน้ต',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Title',
                        prefixIcon: Icon(Icons.title),
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'กรอกชื่อโน้ต' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: contentCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Content',
                        prefixIcon: Icon(Icons.notes_outlined),
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 6,
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'กรอกรายละเอียด' : null,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.save),
                        label: const Text('บันทึก'),
                        onPressed: () {
                          if (!_formKey.currentState!.validate()) return;
                          Navigator.pop<Map<String, dynamic>>(context, {
                            'title': titleCtrl.text.trim(),
                            'content': contentCtrl.text.trim(),
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        'บันทึกแล้วสามารถแก้ไข/ลบได้จากการ์ด',
                        style: TextStyle(color: cs.outline),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
