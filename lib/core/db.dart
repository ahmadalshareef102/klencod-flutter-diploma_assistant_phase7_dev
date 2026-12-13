import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'exam_models.dart';
import 'models.dart';

/// قاعدة البيانات المحلية (SQLite) — كل البيانات على الجوال فقط.
class AppDb {
  AppDb._();
  static final AppDb instance = AppDb._();

  Database? _db;

  /// ترتيب الجداول يراعي العلاقات (الأب قبل الابن) وتُستخدم للنسخ الاحتياطي.
  static const List<String> tables = <String>[
    'cohorts',
    'students',
    'student_fees',
    'payments',
    'courses',
    'attendance',
    'questions',
    'exams',
    'exam_results',
    'grade_records',
    'settings',
  ];

  Future<Database> get db async => _db ??= await _open();

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, 'diploma_assistant.db'),
      version: 8,
      onConfigure: (d) async {
        await d.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (d, v) async {
        await d.execute('''
          CREATE TABLE cohorts(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            created_at TEXT NOT NULL,
            kind TEXT NOT NULL DEFAULT 'diploma',
            program_ar TEXT NOT NULL DEFAULT '',
            program_en TEXT NOT NULL DEFAULT '',
            department TEXT NOT NULL DEFAULT '',
            sign_title TEXT NOT NULL DEFAULT '',
            trainer TEXT NOT NULL DEFAULT ''
          )''');
        await d.execute('''
          CREATE TABLE students(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            cohort_id INTEGER NOT NULL REFERENCES cohorts(id) ON DELETE CASCADE,
            number INTEGER NOT NULL,
            name TEXT NOT NULL,
            phone TEXT NOT NULL DEFAULT '',
            notes TEXT NOT NULL DEFAULT '',
            photo_path TEXT,
            name_en TEXT NOT NULL DEFAULT '',
            birth_place TEXT NOT NULL DEFAULT '',
            birth_place_en TEXT NOT NULL DEFAULT '',
            birth_date TEXT NOT NULL DEFAULT '',
            nationality TEXT NOT NULL DEFAULT 'يمني',
            gender TEXT NOT NULL DEFAULT 'm'
          )''');
        await d.execute(
            'CREATE INDEX idx_students_cohort ON students(cohort_id)');
        await d.execute('''
          CREATE TABLE courses(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            cohort_id INTEGER NOT NULL REFERENCES cohorts(id) ON DELETE CASCADE,
            idx INTEGER NOT NULL,
            name TEXT NOT NULL,
            start_date TEXT,
            end_date TEXT,
            lectures INTEGER NOT NULL DEFAULT 0,
            hours INTEGER NOT NULL DEFAULT 0
          )''');
        await d.execute(
            'CREATE INDEX idx_courses_cohort ON courses(cohort_id)');
        await d.execute('''
          CREATE TABLE settings(
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )''');
        await _createPhase2(d);
        await _createPhase3(d);
        await _createPhase4(d);
        await _createFees(d);
      },
      onUpgrade: (d, oldV, newV) async {
        if (oldV < 2) {
          await d.execute(
              'ALTER TABLE courses ADD COLUMN hours INTEGER NOT NULL DEFAULT 0');
          for (var i = 0; i < defaultCourseHours.length; i++) {
            await d.update(
              'courses',
              <String, Object?>{'hours': defaultCourseHours[i]},
              where: 'idx = ?',
              whereArgs: <Object?>[i + 1],
            );
          }
          await _createPhase2(d);
        }
        if (oldV < 3) {
          await _createPhase3(d);
        }
        if (oldV < 4) {
          await _createPhase4(d);
        }
        if (oldV < 5) {
          await d.execute('ALTER TABLE students ADD COLUMN photo_path TEXT');
        }
        if (oldV < 6) {
          await d.execute(
              "ALTER TABLE students ADD COLUMN name_en TEXT NOT NULL DEFAULT ''");
          await d.execute(
              "ALTER TABLE students ADD COLUMN birth_place TEXT NOT NULL DEFAULT ''");
          await d.execute(
              "ALTER TABLE students ADD COLUMN birth_place_en TEXT NOT NULL DEFAULT ''");
          await d.execute(
              "ALTER TABLE students ADD COLUMN birth_date TEXT NOT NULL DEFAULT ''");
          await d.execute(
              "ALTER TABLE students ADD COLUMN nationality TEXT NOT NULL DEFAULT 'يمني'");
        }
        if (oldV < 8) {
          await _createFees(d);
        }
        if (oldV < 7) {
          for (final c in <String>[
            'kind',
            'program_ar',
            'program_en',
            'department',
            'sign_title',
            'trainer'
          ]) {
            await d.execute(
                "ALTER TABLE cohorts ADD COLUMN $c TEXT NOT NULL DEFAULT '${c == 'kind' ? 'diploma' : ''}'");
          }
          await d.execute(
              "ALTER TABLE students ADD COLUMN gender TEXT NOT NULL DEFAULT 'm'");
          await d.execute(
              "UPDATE cohorts SET program_ar='دبلوم الحاسوب', program_en='Computer Diploma', department='الحاسوب', sign_title='قسم الحاسوب' WHERE program_ar=''");
        }
      },
    );
  }

  static Future<void> _createPhase2(Database d) async {
    await d.execute('''
      CREATE TABLE attendance(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        course_id INTEGER NOT NULL REFERENCES courses(id) ON DELETE CASCADE,
        student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE CASCADE,
        date TEXT NOT NULL,
        status TEXT NOT NULL,
        UNIQUE(course_id, student_id, date)
      )''');
    await d.execute(
        'CREATE INDEX idx_att_course_date ON attendance(course_id, date)');
    await d.execute('''
      CREATE TABLE questions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        course_id INTEGER NOT NULL REFERENCES courses(id) ON DELETE CASCADE,
        type TEXT NOT NULL,
        text TEXT NOT NULL,
        options TEXT NOT NULL DEFAULT '[]',
        answer TEXT NOT NULL DEFAULT '',
        points REAL NOT NULL DEFAULT 1,
        difficulty INTEGER NOT NULL DEFAULT 2,
        topic TEXT NOT NULL DEFAULT ''
      )''');
    await d.execute(
        'CREATE INDEX idx_questions_course ON questions(course_id)');
  }

  static Future<void> _createPhase3(Database d) async {
    await d.execute('''
      CREATE TABLE exams(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        course_id INTEGER NOT NULL REFERENCES courses(id) ON DELETE CASCADE,
        title TEXT NOT NULL,
        date TEXT NOT NULL,
        duration INTEGER NOT NULL DEFAULT 0,
        total REAL NOT NULL DEFAULT 100,
        code TEXT NOT NULL UNIQUE,
        shuffle_b INTEGER NOT NULL DEFAULT 1,
        items TEXT NOT NULL DEFAULT '[]',
        created_at TEXT NOT NULL
      )''');
    await d.execute('CREATE INDEX idx_exams_course ON exams(course_id)');
    await d.execute('''
      CREATE TABLE exam_results(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        exam_id INTEGER NOT NULL REFERENCES exams(id) ON DELETE CASCADE,
        student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE CASCADE,
        variant TEXT NOT NULL DEFAULT 'A',
        answers TEXT NOT NULL DEFAULT '{}',
        earned TEXT NOT NULL DEFAULT '{}',
        score REAL NOT NULL DEFAULT 0,
        essay_pending INTEGER NOT NULL DEFAULT 0,
        manual INTEGER NOT NULL DEFAULT 0,
        seconds INTEGER NOT NULL DEFAULT 0,
        scanned_at TEXT NOT NULL,
        UNIQUE(exam_id, student_id)
      )''');
    await d.execute(
        'CREATE INDEX idx_results_exam ON exam_results(exam_id)');
  }

  static Future<void> _createFees(Database d) async {
    await d.execute('''
      CREATE TABLE student_fees(
        student_id INTEGER PRIMARY KEY REFERENCES students(id) ON DELETE CASCADE,
        fee REAL,
        discount REAL NOT NULL DEFAULT 0,
        note TEXT NOT NULL DEFAULT ''
      )''');
    await d.execute('''
      CREATE TABLE payments(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE CASCADE,
        receipt_no INTEGER NOT NULL,
        amount REAL NOT NULL,
        currency TEXT NOT NULL DEFAULT '',
        date TEXT NOT NULL,
        method TEXT NOT NULL DEFAULT 'نقداً',
        received_from TEXT NOT NULL DEFAULT '',
        purpose TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL
      )''');
    await d.execute('CREATE INDEX idx_payments_student ON payments(student_id)');
  }

  // ---------------- الرسوم والمدفوعات ----------------

  Future<List<Map<String, Object?>>> feeRows(int cohortId) async {
    final d = await db;
    return d.rawQuery(
      'SELECT s.id AS student_id, f.fee AS fee, COALESCE(f.discount,0) AS discount, '
      'COALESCE(f.note,\'\') AS note, '
      '(SELECT COALESCE(SUM(p.amount),0) FROM payments p WHERE p.student_id = s.id) AS paid '
      'FROM students s LEFT JOIN student_fees f ON f.student_id = s.id '
      'WHERE s.cohort_id = ?',
      <Object?>[cohortId],
    );
  }

  Future<void> saveStudentFee(int studentId, double? fee, double discount,
      String note) async {
    final d = await db;
    await d.insert(
      'student_fees',
      <String, Object?>{
        'student_id': studentId,
        'fee': fee,
        'discount': discount,
        'note': note,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, Object?>>> paymentsOf(int studentId) async {
    final d = await db;
    return d.query('payments',
        where: 'student_id = ?',
        whereArgs: <Object?>[studentId],
        orderBy: 'date DESC, id DESC');
  }

  Future<List<Map<String, Object?>>> paymentsOfCohort(int cohortId) async {
    final d = await db;
    return d.rawQuery(
      'SELECT p.* FROM payments p JOIN students s ON s.id = p.student_id '
      'WHERE s.cohort_id = ? ORDER BY p.date DESC, p.id DESC',
      <Object?>[cohortId],
    );
  }

  Future<int> nextReceiptNo() async {
    final d = await db;
    final r = await d.rawQuery('SELECT COALESCE(MAX(receipt_no),0) AS m FROM payments');
    return ((r.first['m'] as int?) ?? 0) + 1;
  }

  Future<int> addPayment({
    required int studentId,
    required double amount,
    required String currency,
    required String date,
    required String method,
    required String receivedFrom,
    required String purpose,
  }) async {
    final d = await db;
    return d.transaction<int>((txn) async {
      final r = await txn
          .rawQuery('SELECT COALESCE(MAX(receipt_no),0) AS m FROM payments');
      final no = ((r.first['m'] as int?) ?? 0) + 1;
      await txn.insert('payments', <String, Object?>{
        'student_id': studentId,
        'receipt_no': no,
        'amount': amount,
        'currency': currency,
        'date': date,
        'method': method,
        'received_from': receivedFrom,
        'purpose': purpose,
        'created_at': DateTime.now().toIso8601String(),
      });
      return no;
    });
  }

  Future<void> deletePayment(int id) async {
    final d = await db;
    await d.delete('payments', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  static Future<void> _createPhase4(Database d) async {
    await d.execute('''
      CREATE TABLE grade_records(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        course_id INTEGER NOT NULL REFERENCES courses(id) ON DELETE CASCADE,
        student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE CASCADE,
        score REAL NOT NULL,
        updated_at TEXT NOT NULL,
        UNIQUE(course_id, student_id)
      )''');
    await d.execute('CREATE INDEX idx_grades_course ON grade_records(course_id)');
  }

  // ---------------- المرحلة 4: الدرجات ----------------

  Future<List<Map<String, Object?>>> gradeRecords(int cohortId) async {
    final d = await db;
    return d.rawQuery(
      'SELECT g.id, g.course_id, g.student_id, g.score, g.updated_at '
      'FROM grade_records g JOIN courses c ON c.id = g.course_id '
      'WHERE c.cohort_id = ? ORDER BY g.course_id, g.student_id',
      <Object?>[cohortId],
    );
  }

  Future<Map<int, double>> gradesForCourse(int courseId) async {
    final d = await db;
    final rows = await d.query('grade_records',
        columns: <String>['student_id', 'score'],
        where: 'course_id = ?', whereArgs: <Object?>[courseId]);
    return <int, double>{
      for (final r in rows) r['student_id'] as int:
        (r['score'] as num).toDouble(),
    };
  }

  Future<void> saveGrade(int courseId, int studentId, double score) async {
    final d = await db;
    await d.insert('grade_records', <String, Object?>{
      'course_id': courseId,
      'student_id': studentId,
      'score': score,
      'updated_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteGrade(int courseId, int studentId) async {
    final d = await db;
    await d.delete('grade_records',
        where: 'course_id = ? AND student_id = ?',
        whereArgs: <Object?>[courseId, studentId]);
  }

  // ---------------- الدفعات ----------------

  Future<List<Cohort>> cohorts() async {
    final d = await db;
    final rows = await d.query('cohorts', orderBy: 'id ASC');
    return rows.map(Cohort.fromMap).toList();
  }

  /// يضيف دفعة جديدة بحسب قالب البرنامج (مواده وبياناته).
  Future<int> addCohort(String name, [ProgramTemplate? t]) async {
    final tpl = t ?? ProgramTemplate.builtIn.first;
    final d = await db;
    return d.transaction<int>((txn) async {
      final id = await txn.insert('cohorts', <String, Object?>{
        'name': name,
        'created_at': DateTime.now().toIso8601String(),
        'kind': tpl.kind,
        'program_ar': tpl.programAr,
        'program_en': tpl.programEn,
        'department': tpl.department,
        'sign_title': tpl.signTitle,
        'trainer': '',
      });
      final batch = txn.batch();
      for (var i = 0; i < tpl.courses.length; i++) {
        batch.insert('courses', <String, Object?>{
          'cohort_id': id,
          'idx': i + 1,
          'name': tpl.courses[i].name,
          'lectures': 0,
          'hours': tpl.courses[i].hours,
        });
      }
      await batch.commit(noResult: true);
      return id;
    });
  }

  Future<void> updateCohortProgram(int id, Map<String, Object?> v) async {
    final d = await db;
    await d.update('cohorts', v, where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<void> addCourse(int cohortId, String name, int hours) async {
    final d = await db;
    final r = await d.rawQuery(
        'SELECT COALESCE(MAX(idx),0) AS m FROM courses WHERE cohort_id = ?',
        <Object?>[cohortId]);
    final next = ((r.first['m'] as int?) ?? 0) + 1;
    await d.insert('courses', <String, Object?>{
      'cohort_id': cohortId,
      'idx': next,
      'name': name,
      'lectures': 0,
      'hours': hours,
    });
  }

  Future<void> deleteCourse(int id, int cohortId) async {
    final d = await db;
    await d.transaction((txn) async {
      await txn.delete('courses', where: 'id = ?', whereArgs: <Object?>[id]);
      final rows = await txn.query('courses',
          where: 'cohort_id = ?',
          whereArgs: <Object?>[cohortId],
          orderBy: 'idx ASC');
      for (var i = 0; i < rows.length; i++) {
        await txn.update('courses', <String, Object?>{'idx': i + 1},
            where: 'id = ?', whereArgs: <Object?>[rows[i]['id']]);
      }
    });
  }

  Future<void> updateCourseHours(int id, int hours) async {
    final d = await db;
    await d.update('courses', <String, Object?>{'hours': hours},
        where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<void> renameCohort(int id, String name) async {
    final d = await db;
    await d.update('cohorts', <String, Object?>{'name': name},
        where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<void> deleteCohort(int id) async {
    final d = await db;
    await d.delete('cohorts', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  // ---------------- الطلاب ----------------

  Future<List<Student>> students(int cohortId) async {
    final d = await db;
    final rows = await d.query('students',
        where: 'cohort_id = ?',
        whereArgs: <Object?>[cohortId],
        orderBy: 'number ASC, id ASC');
    return rows.map(Student.fromMap).toList();
  }

  /// كل طلاب الدفعات الأخرى مع اسم دفعة كل طالب (لتسجيلهم في دفعة جديدة).
  Future<List<MapEntry<Student, String>>> studentsOfOtherCohorts(
      int exceptCohortId) async {
    final d = await db;
    final rows = await d.rawQuery(
        'SELECT s.*, c.name AS cohort_name FROM students s '
        'JOIN cohorts c ON c.id = s.cohort_id '
        'WHERE s.cohort_id <> ? ORDER BY c.id DESC, s.number ASC',
        <Object?>[exceptCohortId]);
    return rows
        .map((r) => MapEntry(Student.fromMap(r), r['cohort_name'] as String))
        .toList();
  }

  Future<void> insertStudent(Student s) async {
    final d = await db;
    await d.insert('students', s.toMap()..remove('id'));
  }

  Future<void> insertStudents(List<Student> list) async {
    final d = await db;
    final batch = d.batch();
    for (final s in list) {
      batch.insert('students', s.toMap()..remove('id'));
    }
    await batch.commit(noResult: true);
  }

  Future<void> updateStudent(Student s) async {
    final d = await db;
    await d.update('students', s.toMap()..remove('id'),
        where: 'id = ?', whereArgs: <Object?>[s.id]);
  }

  Future<void> deleteStudent(int id) async {
    final d = await db;
    await d.delete('students', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  // ---------------- الدورات ----------------

  Future<List<Course>> courses(int cohortId) async {
    final d = await db;
    final rows = await d.query('courses',
        where: 'cohort_id = ?',
        whereArgs: <Object?>[cohortId],
        orderBy: 'idx ASC');
    return rows.map(Course.fromMap).toList();
  }

  Future<void> updateCourse({
    required int id,
    required String name,
    required String? startDate,
    required String? endDate,
    required int lectures,
  }) async {
    final d = await db;
    await d.update(
        'courses',
        <String, Object?>{
          'name': name,
          'start_date': startDate,
          'end_date': endDate,
          'lectures': lectures,
        },
        where: 'id = ?',
        whereArgs: <Object?>[id]);
  }

  // ---------------- الحضور ----------------

  /// حالات الحضور ليوم محدد: studentId -> status key.
  Future<Map<int, String>> attendanceOn(int courseId, String date) async {
    final d = await db;
    final rows = await d.query('attendance',
        where: 'course_id = ? AND date = ?',
        whereArgs: <Object?>[courseId, date]);
    return <int, String>{
      for (final r in rows) r['student_id'] as int: r['status'] as String,
    };
  }

  /// كل سجلات الحضور لدورة (student_id, date, status).
  Future<List<Map<String, Object?>>> attendanceAll(int courseId) async {
    final d = await db;
    return d.query('attendance',
        columns: <String>['student_id', 'date', 'status'],
        where: 'course_id = ?',
        whereArgs: <Object?>[courseId],
        orderBy: 'date ASC');
  }

  /// status = null يمسح التسجيل.
  Future<void> setAttendance(
      int courseId, int studentId, String date, String? status) async {
    final d = await db;
    if (status == null) {
      await d.delete('attendance',
          where: 'course_id = ? AND student_id = ? AND date = ?',
          whereArgs: <Object?>[courseId, studentId, date]);
    } else {
      await d.insert(
          'attendance',
          <String, Object?>{
            'course_id': courseId,
            'student_id': studentId,
            'date': date,
            'status': status,
          },
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> setAttendanceBulk(
      int courseId, List<int> studentIds, String date, String? status) async {
    final d = await db;
    final batch = d.batch();
    for (final id in studentIds) {
      if (status == null) {
        batch.delete('attendance',
            where: 'course_id = ? AND student_id = ? AND date = ?',
            whereArgs: <Object?>[courseId, id, date]);
      } else {
        batch.insert(
            'attendance',
            <String, Object?>{
              'course_id': courseId,
              'student_id': id,
              'date': date,
              'status': status,
            },
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }
    await batch.commit(noResult: true);
  }

  // ---------------- بنك الأسئلة ----------------

  Future<List<Question>> questions(int courseId) async {
    final d = await db;
    final rows = await d.query('questions',
        where: 'course_id = ?',
        whereArgs: <Object?>[courseId],
        orderBy: 'id DESC');
    return rows.map(Question.fromMap).toList();
  }

  Future<void> saveQuestion(Question q) async {
    final d = await db;
    final m = q.toMap()..remove('id');
    if (q.id == null) {
      await d.insert('questions', m);
    } else {
      await d.update('questions', m,
          where: 'id = ?', whereArgs: <Object?>[q.id]);
    }
  }

  Future<void> insertQuestions(List<Question> list) async {
    final d = await db;
    final batch = d.batch();
    for (final q in list) {
      batch.insert('questions', q.toMap()..remove('id'));
    }
    await batch.commit(noResult: true);
  }

  Future<void> deleteQuestion(int id) async {
    final d = await db;
    await d.delete('questions', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<Map<int, int>> questionCounts(int cohortId) async {
    final d = await db;
    final rows = await d.rawQuery(
        'SELECT q.course_id AS cid, COUNT(*) AS n FROM questions q '
        'JOIN courses c ON c.id = q.course_id WHERE c.cohort_id = ? '
        'GROUP BY q.course_id',
        <Object?>[cohortId]);
    return <int, int>{
      for (final r in rows) r['cid'] as int: (r['n'] as num).toInt(),
    };
  }

  // ---------------- الاختبارات ----------------

  /// اختبارات الدفعة (عبر دوراتها)، الأحدث أولاً.
  Future<List<Exam>> exams(int cohortId) async {
    final d = await db;
    final rows = await d.rawQuery(
        'SELECT e.* FROM exams e JOIN courses c ON c.id = e.course_id '
        'WHERE c.cohort_id = ? ORDER BY e.id DESC',
        <Object?>[cohortId]);
    return rows.map(Exam.fromMap).toList();
  }

  Future<Exam?> examById(int id) async {
    final d = await db;
    final rows = await d.query('exams',
        where: 'id = ?', whereArgs: <Object?>[id], limit: 1);
    return rows.isEmpty ? null : Exam.fromMap(rows.first);
  }

  Future<Exam?> examByCode(String code) async {
    final d = await db;
    final rows = await d.query('exams',
        where: 'code = ?', whereArgs: <Object?>[code], limit: 1);
    return rows.isEmpty ? null : Exam.fromMap(rows.first);
  }

  Future<bool> examCodeExists(String code) async =>
      (await examByCode(code)) != null;

  Future<int> insertExam(Exam e) async {
    final d = await db;
    return d.insert('exams', e.toMap()..remove('id'));
  }

  Future<void> deleteExam(int id) async {
    final d = await db;
    await d.delete('exams', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<int?> cohortIdOfCourse(int courseId) async {
    final d = await db;
    final rows = await d.query('courses',
        columns: <String>['cohort_id'],
        where: 'id = ?',
        whereArgs: <Object?>[courseId],
        limit: 1);
    return rows.isEmpty ? null : rows.first['cohort_id'] as int;
  }

  Future<List<ExamResult>> examResults(int examId) async {
    final d = await db;
    final rows = await d.query('exam_results',
        where: 'exam_id = ?', whereArgs: <Object?>[examId]);
    return rows.map(ExamResult.fromMap).toList();
  }

  Future<ExamResult?> examResult(int examId, int studentId) async {
    final d = await db;
    final rows = await d.query('exam_results',
        where: 'exam_id = ? AND student_id = ?',
        whereArgs: <Object?>[examId, studentId],
        limit: 1);
    return rows.isEmpty ? null : ExamResult.fromMap(rows.first);
  }

  /// يحفظ النتيجة ويستبدل أي نتيجة سابقة لنفس الطالب في نفس الاختبار.
  Future<void> saveExamResult(ExamResult r) async {
    final d = await db;
    await d.insert('exam_results', r.toMap()..remove('id'),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteExamResult(int examId, int studentId) async {
    final d = await db;
    await d.delete('exam_results',
        where: 'exam_id = ? AND student_id = ?',
        whereArgs: <Object?>[examId, studentId]);
  }

  /// عدد النتائج المسجّلة لكل اختبار في الدفعة: examId -> count.
  Future<Map<int, int>> resultCounts(int cohortId) async {
    final d = await db;
    final rows = await d.rawQuery(
        'SELECT r.exam_id AS eid, COUNT(*) AS n FROM exam_results r '
        'JOIN exams e ON e.id = r.exam_id '
        'JOIN courses c ON c.id = e.course_id WHERE c.cohort_id = ? '
        'GROUP BY r.exam_id',
        <Object?>[cohortId]);
    return <int, int>{
      for (final r in rows) r['eid'] as int: (r['n'] as num).toInt(),
    };
  }

  // ---------------- الإعدادات ----------------

  Future<Map<String, String>> allSettings() async {
    final d = await db;
    final rows = await d.query('settings');
    return <String, String>{
      for (final r in rows) r['key'] as String: r['value'] as String,
    };
  }

  Future<void> setSetting(String key, String value) async {
    final d = await db;
    await d.insert('settings', <String, Object?>{'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ---------------- النسخ الاحتياطي ----------------

  Future<Map<String, Object?>> exportAll() async {
    final d = await db;
    final out = <String, Object?>{};
    for (final t in tables) {
      out[t] = await d.query(t);
    }
    return <String, Object?>{
      'app': 'diploma_assistant',
      'schema': 4,
      'exported_at': DateTime.now().toIso8601String(),
      'tables': out,
    };
  }

  /// يستبدل كل البيانات الحالية بمحتوى النسخة الاحتياطية.
  Future<void> importAll(Map<String, dynamic> data) async {
    if (data['app'] != 'diploma_assistant') {
      throw const FormatException('ملف النسخة الاحتياطية غير صالح');
    }
    final t = data['tables'];
    if (t is! Map) {
      throw const FormatException('ملف النسخة الاحتياطية تالف');
    }
    final d = await db;
    await d.transaction((txn) async {
      for (final name in tables.reversed) {
        await txn.delete(name);
      }
      for (final name in tables) {
        final rows = t[name];
        if (rows is! List) continue;
        for (final r in rows) {
          await txn.insert(
            name,
            Map<String, Object?>.from(r as Map),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }
}
