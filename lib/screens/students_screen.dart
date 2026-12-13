import 'dart:io';

import 'package:flutter/material.dart';

import '../core/adaptive.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../core/widgets.dart';
import 'cohort_sheet.dart';
import 'enroll_sheet.dart';
import 'student_form.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  String _query = '';

  Future<void> _delete(Student s) async {
    final app = AppScope.read(context);
    final ok = await confirmDialog(
      context,
      title: 'حذف الطالب',
      message: 'هل تريد حذف «${s.name}»؟',
      confirmText: 'حذف',
      danger: true,
    );
    if (!ok) return;
    await app.deleteStudent(s.id!);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final q = toWesternDigits(_query.trim());
    final list = app.students.where((s) {
      if (q.isEmpty) return true;
      return s.name.contains(q) || s.phone.contains(q) || '${s.number}' == q;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('الطلاب'),
        actions: <Widget>[
          IconButton(
            tooltip: 'إضافة طلاب من دفعة سابقة',
            icon: const Icon(Icons.how_to_reg_outlined),
            onPressed: () => showEnrollSheet(context),
          ),
          IconButton(
            tooltip: 'استيراد قائمة أسماء',
            icon: const Icon(Icons.group_add_outlined),
            onPressed: () => showBulkImport(context),
          ),
          const CohortChip(),
          const SizedBox(width: 12),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showStudentForm(context),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('إضافة طالب'),
      ),
      body: app.students.isEmpty
          ? EmptyState(
              icon: Icons.groups_rounded,
              title: 'لا يوجد طلاب بعد',
              message: 'أضف طلاب هذه الدفعة واحداً واحداً، أو الصق قائمة الأسماء دفعة واحدة.',
              actionLabel: 'إضافة طلاب من دفعة سابقة',
              onAction: () => showEnrollSheet(context),
            )
          : Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: fieldDecoration('بحث بالاسم أو الرقم أو الهاتف',
                        icon: Icons.search),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      'عدد الطلاب: ${app.students.length}',
                      style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ),
                ),
                Expanded(
                  child: list.isEmpty
                      ? const Center(child: Text('لا توجد نتائج مطابقة'))
                      : AdaptiveListView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                          itemCount: list.length,
                          spacing: 10,
                          itemBuilder: (_, i) => _StudentTile(
                            student: list[i],
                            onEdit: () =>
                                showStudentForm(context, student: list[i]),
                            onDelete: () => _delete(list[i]),
                          ),
                        ),
                ),
              ],
            ),
    );
  }
}

class _StudentTile extends StatelessWidget {
  final Student student;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _StudentTile({
    required this.student,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AppCard(
      onTap: onEdit,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 25,
            backgroundColor: cs.primaryContainer,
            backgroundImage: student.photoPath != null &&
                    File(student.photoPath!).existsSync()
                ? FileImage(File(student.photoPath!))
                : null,
            child: student.photoPath == null ||
                    !File(student.photoPath!).existsSync()
                ? Text('${student.number}',
                    style: TextStyle(color: cs.onPrimaryContainer,
                        fontWeight: FontWeight.w700))
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  student.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700),
                ),
                if (student.phone.isNotEmpty)
                  Text(
                    student.phone,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
            itemBuilder: (_) => const <PopupMenuEntry<String>>[
              PopupMenuItem<String>(value: 'edit', child: Text('تعديل')),
              PopupMenuItem<String>(value: 'delete', child: Text('حذف')),
            ],
          ),
        ],
      ),
    );
  }
}
