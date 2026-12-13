import 'package:flutter_test/flutter_test.dart';

import 'package:diploma_assistant/core/attendance_utils.dart';
import 'package:diploma_assistant/core/exam_logic.dart';
import 'package:diploma_assistant/core/exam_models.dart';
import 'package:diploma_assistant/core/models.dart';
import 'package:diploma_assistant/core/question_import.dart';
import 'package:diploma_assistant/core/utils.dart';

void main() {
  test('الدورات الست بالترتيب وساعاتها 100', () {
    expect(defaultCourseNames.length, 6);
    expect(defaultCourseNames.first, 'مقدمة في الحاسوب مع الويندوز');
    expect(defaultCourseNames.last, 'الإنترنت');
    expect(defaultCourseHours.length, 6);
    expect(defaultCourseHours.reduce((a, b) => a + b), 100);
  });

  test('حالة الدورة حسب التاريخ', () {
    const c = Course(
      id: 1,
      cohortId: 1,
      idx: 1,
      name: 'x',
      startDate: '2026-01-01',
      endDate: '2026-01-10',
    );
    expect(c.statusAt(DateTime(2025, 12, 31)), CourseStatus.upcoming);
    expect(c.statusAt(DateTime(2026, 1, 5)), CourseStatus.running);
    expect(c.statusAt(DateTime(2026, 1, 11)), CourseStatus.finished);
    const u = Course(id: 2, cohortId: 1, idx: 2, name: 'y');
    expect(u.statusAt(DateTime(2026, 1, 5)), CourseStatus.unscheduled);
  });

  test('تحويل الأرقام العربية', () {
    expect(toWesternDigits('٠١٢٣٤٥٦٧٨٩'), '0123456789');
    expect(toWesternDigits('77٧١٢'), '77712');
  });

  test('نسبة الحضور: بعذر لا يُحتسب غياباً', () {
    final c = AttCounts()
      ..add(AttStatus.present)
      ..add(AttStatus.late)
      ..add(AttStatus.absent)
      ..add(AttStatus.excused);
    expect(c.rate, closeTo(66.67, 0.01));
    expect(AttCounts().rate, isNull);
  });

  test('تلخيص سجلات الحضور حسب الطالب', () {
    final m = summarizeAttendance(<Map<String, Object?>>[
      <String, Object?>{'student_id': 1, 'date': '2026-01-01', 'status': 'present'},
      <String, Object?>{'student_id': 1, 'date': '2026-01-02', 'status': 'absent'},
      <String, Object?>{'student_id': 2, 'date': '2026-01-01', 'status': 'present'},
    ]);
    expect(m[1]!.rate, 50);
    expect(m[2]!.rate, 100);
  });

  test('استيراد الأسئلة بالجملة (المثال المضمّن)', () {
    final r = parseQuestions(questionImportExample, 7);
    expect(r.errors, isEmpty);
    expect(r.questions.length, 4);
    expect(r.questions[0].type, QType.mcq);
    expect(r.questions[0].options.length, 4);
    expect(r.questions[0].answer, '1');
    expect(r.questions[0].points, 2);
    expect(r.questions[0].difficulty, 1);
    expect(r.questions[1].type, QType.tf);
    expect(r.questions[1].answer, 'true');
    expect(r.questions[2].type, QType.fill);
    expect(r.questions[2].answer, 'docx');
    expect(r.questions[3].type, QType.essay);
    expect(r.questions[3].points, 5);
    expect(r.questions.every((q) => q.courseId == 7), isTrue);
  });

  test('أخطاء الاستيراد لا توقف باقي الأسئلة', () {
    final r = parseQuestions(
      'س: سؤال بلا إجابة\nأ) one\nب) two\n\nس: سليم\nالإجابة: خطأ',
      1,
    );
    expect(r.questions.length, 1);
    expect(r.errors.length, 1);
    expect(r.questions.first.type, QType.tf);
  });

  Exam sampleExam() => Exam(
        courseId: 1,
        title: 't',
        date: '2026-12-11',
        duration: 0,
        total: 10,
        code: 'AB12CD',
        shuffleB: true,
        createdAt: '',
        items: const <Question>[
          Question(id: 1, courseId: 1, type: QType.mcq, text: 'a', options: <String>['x', 'y', 'z'], answer: '2', points: 4),
          Question(id: 2, courseId: 1, type: QType.tf, text: 'b', answer: 'true', points: 2),
          Question(id: 3, courseId: 1, type: QType.fill, text: 'c', answer: 'docx|Docx', points: 2),
          Question(id: 4, courseId: 1, type: QType.essay, text: 'd', points: 2),
        ],
      );

  test('التصحيح الآلي', () {
    final g = gradeSubmission(sampleExam(), <String, String>{'1': '2', '2': 'f', '3': 'DOCX', '4': 'نص'});
    expect(g.score, 6);
    expect(g.essayPending, isTrue);
    expect(g.wrong, 1);
  });

  test('توزيع الدرجات يطابق المجموع', () {
    final q = scalePoints(sampleExam().items, 20);
    expect(q.fold<double>(0, (a, b) => a + b.points), closeTo(20, 0.001));
  });

  test('فك رمز QR من ملف HTML', () {
    final f = ScanAssembler().feed('DX1.AB12CD.abcd.1/1.z.q1ZKVrJSUHJ0MjRydlHSUVAqA3GdQKw8EOvG4htrb7beWK8AJMAMkEwiUKZayRAkbwTiG4FYJSCWMYiVkp9coVQL5BUDeZYGtQA');
    expect(f.status, ScanStatus.complete);
    expect(f.submission!.name, 'أحمد محمد');
    expect(f.submission!.answers['3'], 'docx');
    expect(f.submission!.variant, 'B');
  });

  test('رمز تالف', () {
    expect(ScanAssembler().feed('hello').status, ScanStatus.invalid);
  });
}
