import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_state.dart';
import '../core/db.dart';
import '../core/models.dart';
import '../core/question_import.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

Future<int?> showQuestionImport(BuildContext context, int courseId) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ImportSheet(courseId: courseId),
  );
}

class _ImportSheet extends StatefulWidget {
  final int courseId;
  const _ImportSheet({required this.courseId});

  @override
  State<_ImportSheet> createState() => _ImportSheetState();
}

class _ImportSheetState extends State<_ImportSheet> {
  final TextEditingController _c = TextEditingController();
  QuestionParseResult _res =
      const QuestionParseResult(<Question>[], <String>[]);
  bool _saving = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _parse() {
    setState(() => _res = parseQuestions(_c.text, widget.courseId));
  }

  Future<void> _paste() async {
    final d = await Clipboard.getData(Clipboard.kTextPlain);
    final t = d?.text;
    if (t == null || t.trim().isEmpty) {
      if (mounted) showSnack(context, 'الحافظة فارغة');
      return;
    }
    _c.text = t;
    _parse();
  }

  Future<void> _import() async {
    final app = AppScope.read(context);
    if (_res.questions.isEmpty) return;
    setState(() => _saving = true);
    try {
      await AppDb.instance.insertQuestions(_res.questions);
      app.bump();
      if (mounted) Navigator.pop(context, _res.questions.length);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, 'تعذّر الاستيراد: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final hasText = _c.text.trim().isNotEmpty;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Text('استيراد أسئلة بالجملة',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
              'ابدأ كل سؤال بـ «س:» ثم الخيارات (أ) ب) ج) د)) ثم «الإجابة:». افصل بين الأسئلة بسطر فارغ أو ---. '
              'الدرجة والصعوبة والموضوع والنوع اختيارية.',
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: () {
                    _c.text = questionImportExample;
                    _parse();
                  },
                  icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
                  label: const Text('مثال'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _paste,
                  icon: const Icon(Icons.content_paste_rounded, size: 18),
                  label: const Text('لصق'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _c,
              minLines: 8,
              maxLines: 12,
              onChanged: (_) => _parse(),
              decoration: fieldDecoration('نص الأسئلة'),
            ),
            const SizedBox(height: 10),
            if (hasText)
              Wrap(
                spacing: 8,
                children: <Widget>[
                  Pill('صالح ${_res.questions.length}', color: AppColors.green),
                  if (_res.errors.isNotEmpty)
                    Pill('أخطاء ${_res.errors.length}', color: AppColors.red),
                ],
              ),
            for (final e in _res.errors)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('• $e',
                    style: const TextStyle(fontSize: 12, color: AppColors.red)),
              ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style:
                  FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: (_saving || _res.questions.isEmpty) ? null : _import,
              icon: const Icon(Icons.download_done_rounded),
              label: Text(_res.questions.isEmpty
                  ? 'استيراد'
                  : 'استيراد ${_res.questions.length} سؤال'),
            ),
            if (_res.errors.isNotEmpty && _res.questions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('الأسئلة التي بها أخطاء لن تُستورد.',
                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
              ),
          ],
        ),
      ),
    );
  }
}
