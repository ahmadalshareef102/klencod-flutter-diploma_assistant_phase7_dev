import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../core/export_utils.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../core/widgets.dart';
import '../core/notify.dart' show defaultPayMessage;
import 'cohort_sheet.dart';
import 'courses_screen.dart' show fmtHpd;

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _editInstitute(BuildContext context) async {
    final app = AppScope.read(context);
    final name = await askText(
      context,
      title: 'اسم المعهد',
      label: 'اسم المعهد (يظهر في الترويسات)',
      initial: app.instituteName,
    );
    if (name == null) return;
    await app.setInstituteName(name);
  }


  Future<void> _editDocumentSetting(BuildContext context, String key, String title, String label, String fallback) async {
    final app = AppScope.read(context);
    final value = await askText(context, title: title, label: label, initial: app.settings[key] ?? fallback);
    if (value == null) return;
    await app.setSettingValue(key, value.trim());
  }

  Future<void> _pickInstituteLogo(BuildContext context) async {
    final app = AppScope.read(context);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image, allowMultiple: false);
      final source = result?.files.single.path;
      if (source == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final ext = p.extension(source).isEmpty ? '.png' : p.extension(source);
      final target = File(p.join(dir.path, 'institute_logo$ext'));
      await File(source).copy(target.path);
      await app.setSettingValue('institute_logo_path', target.path);
      if (context.mounted) showSnack(context, 'تم حفظ شعار المعهد');
    } catch (e) {
      if (context.mounted) showSnack(context, 'تعذّر حفظ الشعار: $e');
    }
  }

  Future<void> _removeInstituteLogo(BuildContext context) async {
    final app = AppScope.read(context);
    final path = app.instituteLogoPath;
    if (path != null) {
      try { final file = File(path); if (await file.exists()) await file.delete(); } catch (_) {}
    }
    await app.setSettingValue('institute_logo_path', '');
  }

  Future<void> _export(BuildContext context) async {
    final app = AppScope.read(context);
    try {
      final json = await app.exportBackup();
      final dir = await getTemporaryDirectory();
      final file = File(p.join(dir.path, 'diploma_backup_${fileStamp()}.json'));
      await file.writeAsString(json);
      await shareFilePath(file.path, text: 'نسخة احتياطية - مساعد المدرب');
    } catch (e) {
      if (context.mounted) showSnack(context, 'تعذّر إنشاء النسخة: $e');
    }
  }

  Future<void> _import(BuildContext context) async {
    final app = AppScope.read(context);
    try {
      final res = await FilePicker.platform.pickFiles(type: FileType.any);
      final path = res?.files.single.path;
      if (path == null) return;
      if (!context.mounted) return;
      final ok = await confirmDialog(
        context,
        title: 'استعادة نسخة احتياطية',
        message: 'ستُستبدل كل البيانات الحالية ببيانات الملف المختار. هل تريد المتابعة؟',
        confirmText: 'استعادة',
        danger: true,
      );
      if (!ok) return;
      final text = await File(path).readAsString();
      await app.importBackup(text);
      if (context.mounted) showSnack(context, 'تمت استعادة النسخة الاحتياطية');
    } on FormatException catch (e) {
      if (context.mounted) showSnack(context, e.message);
    } catch (e) {
      if (context.mounted) showSnack(context, 'تعذّرت الاستعادة: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: <Widget>[
          const SectionTitle('عام'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.apartment_rounded,
                      color: AppColors.primary),
                  title: const Text('اسم المعهد'),
                  subtitle: Text(app.instituteName),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => _editInstitute(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: app.instituteLogoPath != null &&
                          app.instituteLogoPath!.isNotEmpty &&
                          File(app.instituteLogoPath!).existsSync()
                      ? Image.file(File(app.instituteLogoPath!), width: 42, height: 42, fit: BoxFit.contain)
                      : const Icon(Icons.image_outlined, color: AppColors.primary),
                  title: const Text('شعار المعهد'),
                  subtitle: Text(app.instituteLogoPath == null || app.instituteLogoPath!.isEmpty
                      ? 'لم تتم إضافة شعار بعد' : 'تم حفظ الشعار على الجهاز'),
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) => v == 'remove'
                        ? _removeInstituteLogo(context)
                        : _pickInstituteLogo(context),
                    itemBuilder: (_) => <PopupMenuEntry<String>>[
                      const PopupMenuItem(value: 'change', child: Text('إضافة / تغيير الشعار')),
                      if (app.instituteLogoPath != null && app.instituteLogoPath!.isNotEmpty)
                        const PopupMenuItem(value: 'remove', child: Text('حذف الشعار')),
                    ],
                  ),
                  onTap: () => _pickInstituteLogo(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading:
                      const Icon(Icons.layers_outlined, color: AppColors.violet),
                  title: const Text('الدفعات'),
                  subtitle: Text(app.currentCohort?.name ?? ''),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => showCohortSheet(context),
                ),
              ],
            ),
          ),
          const SectionTitle('بيانات المستندات والشهادات'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              ListTile(leading: const Icon(Icons.workspace_premium_outlined), title: const Text('اسم الدبلوم'), subtitle: Text(app.settings['diploma_name'] ?? 'Computer Diploma - Application Programs'), onTap: () => _editDocumentSetting(context, 'diploma_name', 'اسم الدبلوم', 'اسم الدبلوم في الشهادة', 'Computer Diploma - Application Programs')),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.translate), title: const Text('اسم الدبلوم بالعربية'), subtitle: Text(app.settings['diploma_name_ar'] ?? 'دبلوم حاسوب - برامج تطبيقية'), onTap: () => _editDocumentSetting(context, 'diploma_name_ar', 'اسم الدبلوم بالعربية', 'يظهر في سطر «قد أكمل بنجاح» بالشهادة', 'دبلوم حاسوب - برامج تطبيقية')),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.language), title: const Text('اسم المعهد بالإنجليزية'), subtitle: Text(app.settings['institute_en'] ?? 'Smart Skills Institute For Trining and Qualification'), onTap: () => _editDocumentSetting(context, 'institute_en', 'اسم المعهد بالإنجليزية', 'يظهر في ترويسة الشهادة', 'Smart Skills Institute For Trining and Qualification')),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.verified_outlined), title: const Text('سطر الترخيص'), subtitle: Text(app.settings['license_text'] ?? 'مرخص من وزارة التربية والتعليم والبحث العلمي برقم ( غ غ .. 47 - 22 - 0 )'), onTap: () => _editDocumentSetting(context, 'license_text', 'سطر الترخيص', 'يظهر أسفل الشهادة', 'مرخص من وزارة التربية والتعليم والبحث العلمي برقم ( غ غ .. 47 - 22 - 0 )')),
              ListTile(leading: const Icon(Icons.schedule_outlined), title: const Text('ساعات الدراسة اليومية'), subtitle: Text('${fmtHpd(app.hoursPerDay)} يومياً — الجمعة عطلة (يُحسب منها عدد المحاضرات وتاريخ النهاية)'), onTap: () async { final v = await askText(context, title: 'ساعات الدراسة اليومية', label: 'عدد الساعات في اليوم', initial: app.hoursPerDay.toString().replaceAll(RegExp(r'\.0$'), '')); if (v == null) return; final n = double.tryParse(toWesternDigits(v.trim())); if (n == null || n <= 0 || n > 12) { if (context.mounted) showSnack(context, 'أدخل رقماً صحيحاً (مثل 2 أو 1.5)'); return; } await app.setHoursPerDay(n); }),
              ListTile(leading: const Icon(Icons.message_outlined), title: const Text('قالب رسالة الدفع للطالب'), subtitle: Text(app.settings['pay_message'] ?? defaultPayMessage, maxLines: 3, overflow: TextOverflow.ellipsis), onTap: () => _editDocumentSetting(context, 'pay_message', 'قالب رسالة الدفع', 'المتغيرات: {الاسم} {المبلغ} {العملة} {البيان} {السند} {التاريخ} {المدفوع} {المستحق} {المتبقي} {الحالة} {المعهد} — واكتب \\n لسطر جديد', defaultPayMessage)),
              ListTile(leading: const Icon(Icons.payments_outlined), title: const Text('عملة الرسوم'), subtitle: Text(app.settings['currency'] ?? 'ريال يمني'), onTap: () => _editDocumentSetting(context, 'currency', 'عملة الرسوم', 'مثال: ريال يمني', 'ريال يمني')),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.badge_outlined), title: const Text('اسم المسجل'), subtitle: Text(app.settings['registrar_name'] ?? 'أ/ متعبة محمد فارع'), onTap: () => _editDocumentSetting(context, 'registrar_name', 'اسم المسجل', 'الاسم الذي يظهر في الشهادة والكشف', 'أ/ متعبة محمد فارع')),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.computer_outlined), title: const Text('اسم المدرب'), subtitle: Text(app.settings['trainer_name'] ?? 'م/ أسامة محمد رامي'), onTap: () => _editDocumentSetting(context, 'trainer_name', 'اسم المدرب', 'الاسم الذي يظهر في الشهادة والكشف', 'م/ أسامة محمد رامي')),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.apartment_outlined), title: const Text('اسم مدير المعهد'), subtitle: Text(app.settings['director_name'] ?? 'أ/ نبيل عبدالرزاق القنبولي'), onTap: () => _editDocumentSetting(context, 'director_name', 'اسم مدير المعهد', 'الاسم الذي يظهر في الشهادة والكشف', 'أ/ نبيل عبدالرزاق القنبولي')),
              const Divider(height: 1),
              ListTile(leading: const Icon(Icons.confirmation_number_outlined), title: const Text('بادئة أرقام الشهادات'), subtitle: Text(app.settings['certificate_prefix'] ?? 'تُنشأ تلقائياً من الدفعة ورقم الطالب'), onTap: () => _editDocumentSetting(context, 'certificate_prefix', 'بادئة أرقام الشهادات', 'بادئة رقم الشهادة', '')),
            ]),
          ),
          const SectionTitle('المظهر'),
          AppCard(
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const <ButtonSegment<ThemeMode>>[
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.system,
                    icon: Icon(Icons.brightness_auto_outlined),
                    label: Text('تلقائي'),
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode_outlined),
                    label: Text('فاتح'),
                  ),
                  ButtonSegment<ThemeMode>(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode_outlined),
                    label: Text('داكن'),
                  ),
                ],
                selected: <ThemeMode>{app.themeMode},
                onSelectionChanged: (s) => app.setThemeMode(s.first),
              ),
            ),
          ),
          const SectionTitle('النسخ الاحتياطي'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.upload_file_outlined,
                      color: AppColors.green),
                  title: const Text('تصدير نسخة احتياطية'),
                  subtitle: const Text('ملف JSON يحوي كل بياناتك، أرسله لنفسك أو احفظه'),
                  onTap: () => _export(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.download_outlined,
                      color: AppColors.amber),
                  title: const Text('استعادة نسخة احتياطية'),
                  subtitle: const Text('يستبدل البيانات الحالية بمحتوى الملف'),
                  onTap: () => _import(context),
                ),
              ],
            ),
          ),
          const SectionTitle('المبرمج'),
          AppCard(
            child: Column(
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset('assets/dev/dev_logo.jpg',
                      height: 150, fit: BoxFit.contain),
                ),
                const SizedBox(height: 8),
                const Text('أحمد داود طه شريف',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                ListTile(
                  leading: const Icon(Icons.email_outlined),
                  title: const Text('ahmadalshareef102@gmail.com',
                      textDirection: TextDirection.ltr),
                  subtitle: const Text('اضغط للنسخ'),
                  onTap: () async {
                    await Clipboard.setData(const ClipboardData(
                        text: 'ahmadalshareef102@gmail.com'));
                    if (context.mounted) showSnack(context, 'تم نسخ البريد');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.phone_outlined),
                  title: const Text('771274134',
                      textDirection: TextDirection.ltr),
                  subtitle: const Text('اضغط للنسخ'),
                  onTap: () async {
                    await Clipboard.setData(
                        const ClipboardData(text: '771274134'));
                    if (context.mounted) showSnack(context, 'تم نسخ الرقم');
                  },
                ),
              ],
            ),
          ),
          const SectionTitle('حول التطبيق'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text('مساعد مدرس الدورات والدبلومات',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  'الإصدار 1.0.0 — المرحلة الأولى: الطلاب والدفعات والدورات.\nالبيانات محفوظة على جوالك فقط ولا تحتاج إنترنت.',
                  style: TextStyle(color: cs.onSurfaceVariant, height: 1.6),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
