import '../core/adaptive.dart';
import '../core/platform.dart';
import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/attendance_utils.dart';
import '../core/db.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'cohort_sheet.dart';
import 'courses_screen.dart';
import 'fees_screen.dart';
import 'scan_screen.dart';
import 'settings_screen.dart';
import 'student_form.dart';

class HomeScreen extends StatelessWidget {
  final ValueChanged<int> onNavigate;
  const HomeScreen({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final top = MediaQuery.of(context).padding.top;
    final course = app.currentCourse;

    return ListView(
      padding: EdgeInsets.zero,
      children: <Widget>[
        // ---------- الترويسة ----------
        Container(
          padding: EdgeInsets.fromLTRB(20, top + 22, 20, 30),
          decoration: const BoxDecoration(
            gradient: AppColors.gradient,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      app.instituteName,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ),
                  IconButton(
                    tooltip: 'الإعدادات والنسخ الاحتياطي',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.settings_rounded,
                        color: Colors.white),
                    onPressed: () => _open(context, const SettingsScreen()),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'مساعد مدرس الدورات والدبلومات',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              InkWell(
                borderRadius: BorderRadius.circular(30),
                onTap: () => showCohortSheet(context),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(Icons.layers_outlined,
                          color: Colors.white, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        app.currentCohort?.name ?? 'الدفعة',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.expand_more,
                          color: Colors.white, size: 20),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // ---------- عرض الحاسوب (شبكة عريضة) ----------
              LayoutBuilder(builder: (context, box) {
                final wide = box.maxWidth >= 640;
                if (!wide) return const SizedBox.shrink();
                final cols = box.maxWidth >= 900 ? 4 : 3;
                final w = (box.maxWidth - 12 * (cols - 1)) / cols;
                Widget cell(Widget c) => SizedBox(width: w, child: c);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(spacing: 12, runSpacing: 12, children: <Widget>[
                      cell(StatCard(
                        icon: Icons.groups_rounded,
                        label: 'طلاب الدفعة',
                        value: '${app.students.length}',
                        color: AppColors.primary,
                      )),
                      cell(StatCard(
                        icon: Icons.layers_rounded,
                        label: 'عدد الدفعات',
                        value: '${app.cohorts.length}',
                        color: AppColors.violet,
                      )),
                      cell(StatCard(
                        icon: Icons.menu_book_rounded,
                        label: 'الدورة الحالية',
                        value: course?.name ?? 'لا توجد دورة محددة',
                        valueSize: 15,
                        color: AppColors.cyan,
                      )),
                      cell(_AttendanceStat(
                        key: ValueKey<String>(
                            'w${app.cohortId}|${course?.id}|${app.dataVersion}|${app.students.length}'),
                        courseId: course?.id,
                        students: app.students,
                      )),
                    ]),
                    const SectionTitle('اختصارات سريعة'),
                    Wrap(spacing: 12, runSpacing: 12, children: <Widget>[
                      cell(_QuickAction(
                        icon: Icons.person_add_alt_1,
                        label: 'إضافة طالب',
                        color: AppColors.primary,
                        onTap: () => showStudentForm(context),
                      )),
                      cell(_QuickAction(
                        icon: Icons.event_note_rounded,
                        label: 'المواد / الدورات',
                        color: AppColors.cyan,
                        onTap: () => _open(context, const CoursesScreen()),
                      )),
                      cell(_QuickAction(
                        icon: Icons.fact_check_rounded,
                        label: 'تحضير اليوم',
                        color: AppColors.amber,
                        onTap: () => onNavigate(2),
                      )),
                      cell(_QuickAction(
                        icon: Icons.quiz_rounded,
                        label: 'بنك الأسئلة',
                        color: AppColors.pink,
                        onTap: () => onNavigate(3),
                      )),
                      cell(_QuickAction(
                        icon: Icons.description_rounded,
                        label: 'الاختبارات',
                        color: AppColors.violet,
                        onTap: () => onNavigate(4),
                      )),
                      cell(_QuickAction(
                        icon: Icons.account_balance_wallet_rounded,
                        label: 'الرسوم والمحاسبة',
                        color: AppColors.amber,
                        onTap: () => _open(context, const FeesScreen()),
                      )),
                      if (!isDesktop)
                        cell(_QuickAction(
                          icon: Icons.qr_code_scanner_rounded,
                          label: 'مسح وتصحيح',
                          color: AppColors.green,
                          onTap: () => _open(context, const ScanScreen()),
                        )),
                      cell(_QuickAction(
                        icon: Icons.backup_rounded,
                        label: 'نسخة احتياطية',
                        color: AppColors.green,
                        onTap: () => _open(context, const SettingsScreen()),
                      )),
                    ]),
                  ],
                );
              }),
              // ---------- عرض الجوال ----------
              LayoutBuilder(builder: (context, box) {
                if (box.maxWidth >= 640) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: StatCard(
                      icon: Icons.groups_rounded,
                      label: 'طلاب الدفعة',
                      value: '${app.students.length}',
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatCard(
                      icon: Icons.layers_rounded,
                      label: 'عدد الدفعات',
                      value: '${app.cohorts.length}',
                      color: AppColors.violet,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              StatCard(
                icon: Icons.menu_book_rounded,
                label: 'الدورة الحالية',
                value: course?.name ?? 'لا توجد دورة محددة',
                valueSize: 17,
                color: AppColors.cyan,
              ),
              const SizedBox(height: 10),
              _AttendanceStat(
                key: ValueKey<String>(
                    '${app.cohortId}|${course?.id}|${app.dataVersion}|${app.students.length}'),
                courseId: course?.id,
                students: app.students,
              ),

              // ---------- اختصارات ----------
              const SectionTitle('اختصارات سريعة'),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.person_add_alt_1,
                      label: 'إضافة طالب',
                      color: AppColors.primary,
                      onTap: () => showStudentForm(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.event_note_rounded,
                      label: 'الدورات',
                      color: AppColors.cyan,
                      onTap: () => _open(context, const CoursesScreen()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.backup_rounded,
                      label: 'نسخة احتياطية',
                      color: AppColors.green,
                      onTap: () => _open(context, const SettingsScreen()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.fact_check_rounded,
                      label: 'تحضير اليوم',
                      color: AppColors.amber,
                      onTap: () => onNavigate(2),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.quiz_rounded,
                      label: 'بنك الأسئلة',
                      color: AppColors.pink,
                      onTap: () => onNavigate(3),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.description_rounded,
                      label: 'الاختبارات',
                      color: AppColors.violet,
                      onTap: () => onNavigate(4),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: isDesktop
                        ? const SizedBox()
                        : _QuickAction(
                            icon: Icons.qr_code_scanner_rounded,
                            label: 'مسح وتصحيح',
                            color: AppColors.green,
                            onTap: () => _open(context, const ScanScreen()),
                          ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.account_balance_wallet_rounded,
                      label: 'الرسوم والمحاسبة',
                      color: AppColors.amber,
                      onTap: () => _open(context, const FeesScreen()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(child: SizedBox()),
                ],
              ),

                  ],
                );
              }),

              // ---------- الوحدات القادمة ----------
              const SectionTitle('التقييم وكشوف الدرجات'),
              _ComingSoonGrid(onNavigate: onNavigate),
            ],
          ),
        ),
      ],
    );
  }
}

void _open(BuildContext context, Widget page) {
  Navigator.push<void>(
    context,
    AppRoute<void>(builder: (_) => page),
  );
}

/// بطاقة نسبة حضور الدورة الحالية (متوسط نسب الطلاب).
class _AttendanceStat extends StatelessWidget {
  final int? courseId;
  final List<Student> students;
  const _AttendanceStat({super.key, required this.courseId, required this.students});

  Future<double?> _load() async {
    final id = courseId;
    if (id == null) return null;
    final rows = await AppDb.instance.attendanceAll(id);
    final counts = summarizeAttendance(rows);
    final rates = <double>[
      for (final s in students)
        if (counts[s.id]?.rate != null) counts[s.id]!.rate!,
    ];
    if (rates.isEmpty) return null;
    return rates.reduce((a, b) => a + b) / rates.length;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<double?>(
      future: _load(),
      builder: (context, snap) => StatCard(
        icon: Icons.fact_check_rounded,
        label: 'نسبة الحضور (الدورة الحالية)',
        value: snap.connectionState == ConnectionState.done
            ? fmtRate(snap.data)
            : '…',
        color: AppColors.green,
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Column(
        children: <Widget>[
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _ComingSoonGrid extends StatelessWidget {
  final ValueChanged<int> onNavigate;
  const _ComingSoonGrid({required this.onNavigate});

  static const List<(IconData, String, String)> _items =
      <(IconData, String, String)>[
    (Icons.grade_rounded, 'الدرجات والتقدير', 'رصد المواد من 100'),
    (Icons.table_chart_rounded, 'كشوف الدرجات', 'PDF وExcel'),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 2.3,
      children: <Widget>[
        for (final it in _items)
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => onNavigate(5),
            child: AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: <Widget>[
                  Icon(it.$1, color: cs.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          it.$2,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          it.$3,
                          style: TextStyle(
                              fontSize: 10, color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
