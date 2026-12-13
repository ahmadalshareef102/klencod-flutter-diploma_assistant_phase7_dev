import 'package:flutter/material.dart';

import '../core/adaptive.dart';

import 'attendance_screen.dart';
import 'exams_screen.dart';
import 'home_screen.dart';
import 'grades_screen.dart';
import 'questions_screen.dart';
import 'fees_screen.dart';
import 'settings_screen.dart';
import 'students_screen.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;
  final List<int> _history = <int>[];

  void _go(int i) {
    if (i == _index) return;
    setState(() {
      _history.add(_index);
      _index = i;
    });
  }

  /// زر الرجوع: يعود للتبويب السابق ثم للرئيسية، ولا يخرج من التطبيق إلا من الرئيسية.
  void _back() {
    setState(() {
      if (_history.isNotEmpty) {
        _index = _history.removeLast();
      } else {
        _index = 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _back();
      },
      child: _scaffold(context),
    );
  }

  static const List<(IconData, IconData, String)> _items =
      <(IconData, IconData, String)>[
    (Icons.home_outlined, Icons.home_rounded, 'الرئيسية'),
    (Icons.groups_outlined, Icons.groups_rounded, 'الطلاب'),
    (Icons.fact_check_outlined, Icons.fact_check_rounded, 'الحضور'),
    (Icons.quiz_outlined, Icons.quiz_rounded, 'الأسئلة'),
    (Icons.description_outlined, Icons.description_rounded, 'الاختبارات'),
    (Icons.assessment_outlined, Icons.assessment_rounded, 'الدرجات'),
  ];

  Widget _pages() => IndexedStack(
        index: _index,
        children: <Widget>[
          HomeScreen(onNavigate: _go),
          const StudentsScreen(),
          const AttendanceScreen(),
          const QuestionsScreen(),
          const ExamsScreen(),
          const GradesScreen(),
        ],
      );

  void _push(Widget w) => Navigator.push<void>(
      context, AppRoute<void>(builder: (_) => w));

  Widget _scaffold(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width >= 900) {
      // عرض الحاسوب: قائمة جانبية بدل الشريط السفلي، ومحتوى بعرض مريح في الوسط.
      return Scaffold(
        body: Row(
          children: <Widget>[
            NavigationRail(
              extended: true,
              minExtendedWidth: 210,
              selectedIndex: _index,
              onDestinationSelected: _go,
              leading: const Padding(
                padding: EdgeInsets.fromLTRB(12, 20, 12, 12),
                child: Text('مساعد المدرب',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              trailing: Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        TextButton.icon(
                          onPressed: () => _push(const FeesScreen()),
                          icon: const Icon(Icons.account_balance_wallet_rounded),
                          label: const Text('الرسوم والمحاسبة'),
                        ),
                        TextButton.icon(
                          onPressed: () => _push(const SettingsScreen()),
                          icon: const Icon(Icons.settings_rounded),
                          label: const Text('الإعدادات'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              destinations: <NavigationRailDestination>[
                for (final it in _items)
                  NavigationRailDestination(
                    icon: Icon(it.$1),
                    selectedIcon: Icon(it.$2),
                    label: Text(it.$3),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: _pages(),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Scaffold(
      body: _pages(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _go,
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded),
            label: 'الطلاب',
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check_rounded),
            label: 'الحضور',
          ),
          NavigationDestination(
            icon: Icon(Icons.quiz_outlined),
            selectedIcon: Icon(Icons.quiz_rounded),
            label: 'الأسئلة',
          ),
          NavigationDestination(
            icon: Icon(Icons.description_outlined),
            selectedIcon: Icon(Icons.description_rounded),
            label: 'الاختبارات',
          ),
          NavigationDestination(
            icon: Icon(Icons.assessment_outlined),
            selectedIcon: Icon(Icons.assessment_rounded),
            label: 'الدرجات',
          ),
        ],
      ),
    );
  }
}
