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
    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets),
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Form(
          key: _formKey,
          child: Wrap(
            children: [
              Row(
                children: [
                  Text(
                    widget.initialTitle.isEmpty ? 'เพิ่มโน้ต' : 'แก้ไขโน้ต',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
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
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'กรอกชื่อโน้ต' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: contentCtrl,
                decoration: const InputDecoration(
                  labelText: 'Content',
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
            ],
          ),
        ),
      ),
    );
  }
}
