import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get description => text().withDefault(const Constant(''))();
  IntColumn get iconCode => integer().withDefault(const Constant(0xe3c9))(); // Icons.folder
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Topics extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId => integer().references(Categories, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  TextColumn get description => text().withDefault(const Constant(''))();
  IntColumn get status => integer().withDefault(const Constant(0))(); // 0 new, 1 learning, 2 done
  BoolColumn get isFavourite => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class Notes extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get topicId => integer().references(Topics, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  TextColumn get html => text().withDefault(const Constant(''))();
  TextColumn get json => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class LibraryFiles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get path => text()();
  TextColumn get type => text()(); // pdf, png, jpg, jpeg, webp, svg
  IntColumn get sizeBytes => integer().withDefault(const Constant(0))();
  TextColumn get category => text().withDefault(const Constant(''))();
  TextColumn get examName => text().withDefault(const Constant(''))();
  IntColumn get examYear => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Attachments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get topicId => integer().references(Topics, #id, onDelete: KeyAction.cascade)();
  IntColumn get fileId => integer().references(LibraryFiles, #id, onDelete: KeyAction.cascade)();
  @override
  List<Set<Column>> get uniqueKeys => [{topicId, fileId}];
}

class Questions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get topicId => integer().references(Topics, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  TextColumn get answer => text().withDefault(const Constant(''))();
  TextColumn get explanation => text().withDefault(const Constant(''))();
  TextColumn get source => text().withDefault(const Constant(''))();
  IntColumn get examYear => integer().nullable()();
  IntColumn get importance => integer().withDefault(const Constant(1))(); // 0 low, 1 medium, 2 high
  BoolColumn get isBookmarked => boolean().withDefault(const Constant(false))();
  BoolColumn get isPyq => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('StudySession')
class StudySessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get topicId => integer().nullable().references(Topics, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get startedAt => dateTime()();
  IntColumn get durationSec => integer()();
}

@DataClassName('Revision')
class RevisionSchedule extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get topicId => integer().references(Topics, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get dueDate => dateTime()();
  IntColumn get intervalDays => integer()();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
}

@DataClassName('QuizResult')
class QuizResults extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get questionId => integer().references(Questions, #id, onDelete: KeyAction.cascade)();
  BoolColumn get correct => boolean()();
  DateTimeColumn get answeredAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('AppSetting')
class AppSettings extends Table {
  TextColumn get keyName => text()();
  TextColumn get val => text()();
  @override
  Set<Column> get primaryKey => {keyName};
}

@DataClassName('PlanItem')
class PlanItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  DateTimeColumn get planDate => dateTime()();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
}

class CatStat {
  final int id, total, done, iconCode;
  final String name, description;
  CatStat(this.id, this.name, this.description, this.iconCode, this.total, this.done);
  double get progress => total == 0 ? 0 : done / total;
}

@DriftDatabase(tables: [Categories, Topics, Notes, LibraryFiles, Attachments, Questions, StudySessions, RevisionSchedule, QuizResults, AppSettings, PlanItems])
class AppDb extends _$AppDb {
  /// Pass an in-memory executor in tests; production uses the on-device SQLite file.
  AppDb([QueryExecutor? executor]) : super(executor ??
            driftDatabase(
              name: 'studypro',
              // Foreign keys must be switched on when the connection is opened:
              // SQLite ignores this PRAGMA once a transaction is running, which
              // would silently disable ON DELETE CASCADE / SET NULL.
              native: DriftNativeOptions(setup: (raw) => raw.execute('PRAGMA foreign_keys = ON')),
            ));
  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _createIndexes();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) await m.createTable(notes);
          if (from < 3) {
            await m.createTable(libraryFiles);
            await m.createTable(attachments);
            await m.createTable(questions);
          }
          if (from < 4) {
            await m.createTable(studySessions);
            await m.createTable(revisionSchedule);
            await m.createTable(quizResults);
            await m.createTable(appSettings);
            await m.createTable(planItems);
          }
          if (from < 5) await _createIndexes();
        },
        beforeOpen: (d) async => customStatement('PRAGMA foreign_keys = ON'),
      );

  /// Indexes on every foreign key / filter column used by the app (v5, performance pass).
  Future<void> _createIndexes() async {
    const stmts = [
      'CREATE INDEX IF NOT EXISTS idx_topics_cat ON topics(category_id, sort_order)',
      'CREATE INDEX IF NOT EXISTS idx_notes_topic ON notes(topic_id)',
      'CREATE INDEX IF NOT EXISTS idx_questions_topic ON questions(topic_id)',
      'CREATE INDEX IF NOT EXISTS idx_attachments_topic ON attachments(topic_id)',
      'CREATE INDEX IF NOT EXISTS idx_revision_due ON revision_schedule(done, due_date)',
      'CREATE INDEX IF NOT EXISTS idx_sessions_start ON study_sessions(started_at)',
      'CREATE INDEX IF NOT EXISTS idx_quiz_question ON quiz_results(question_id)',
      'CREATE INDEX IF NOT EXISTS idx_plan_date ON plan_items(plan_date)',
    ];
    for (final s in stmts) {
      await customStatement(s);
    }
  }

  Stream<List<CatStat>> watchCatStats() => customSelect(
        'SELECT c.id, c.name, c.description, c.icon_code, '
        '(SELECT COUNT(*) FROM topics t WHERE t.category_id=c.id) AS total, '
        '(SELECT COUNT(*) FROM topics t WHERE t.category_id=c.id AND t.status=2) AS done '
        'FROM categories c ORDER BY c.id',
        readsFrom: {categories, topics},
      ).watch().map((rows) => rows
          .map((r) => CatStat(r.read<int>('id'), r.read<String>('name'), r.read<String>('description'),
              r.read<int>('icon_code'), r.read<int>('total'), r.read<int>('done')))
          .toList());

  Future<int> addCategory(String name, String desc) =>
      into(categories).insert(CategoriesCompanion.insert(name: name, description: Value(desc)));
  Future<void> editCategory(int id, String name, String desc) =>
      (update(categories)..where((c) => c.id.equals(id))).write(CategoriesCompanion(name: Value(name), description: Value(desc)));
  /// Deletes topics and everything that hangs off them. Done explicitly (inside one transaction)
  /// so the result never depends on SQLite's foreign_keys pragma being active.
  Future<void> _purgeTopics(List<int> ids) async {
    if (ids.isEmpty) return;
    await transaction(() async {
      final qids = (await (select(questions)..where((q) => q.topicId.isIn(ids))).get()).map((q) => q.id).toList();
      if (qids.isNotEmpty) await (delete(quizResults)..where((r) => r.questionId.isIn(qids))).go();
      await (delete(questions)..where((q) => q.topicId.isIn(ids))).go();
      await (delete(notes)..where((n) => n.topicId.isIn(ids))).go();
      await (delete(attachments)..where((a) => a.topicId.isIn(ids))).go();
      await (delete(revisionSchedule)..where((r) => r.topicId.isIn(ids))).go();
      await (update(studySessions)..where((s) => s.topicId.isIn(ids))).write(const StudySessionsCompanion(topicId: Value(null)));
      await (delete(topics)..where((t) => t.id.isIn(ids))).go();
    });
  }

  Future<void> deleteCategory(int id) async {
    final ids = (await (select(topics)..where((t) => t.categoryId.equals(id))).get()).map((t) => t.id).toList();
    await transaction(() async {
      await _purgeTopics(ids);
      await (delete(categories)..where((c) => c.id.equals(id))).go();
    });
  }

  Stream<List<Topic>> watchTopics(int catId) =>
      (select(topics)..where((t) => t.categoryId.equals(catId))..orderBy([(t) => OrderingTerm.asc(t.sortOrder), (t) => OrderingTerm.asc(t.id)])).watch();

  Future<void> addTopic(int catId, String title, String desc) async {
    final n = await (selectOnly(topics)..addColumns([topics.id.count()])..where(topics.categoryId.equals(catId)))
        .map((r) => r.read(topics.id.count()) ?? 0).getSingle();
    await into(topics).insert(TopicsCompanion.insert(categoryId: catId, title: title, description: Value(desc), sortOrder: Value(n)));
  }

  Future<void> editTopic(int id, String title, String desc) => (update(topics)..where((t) => t.id.equals(id)))
      .write(TopicsCompanion(title: Value(title), description: Value(desc), updatedAt: Value(DateTime.now())));
  Future<void> setStatus(int id, int s) async {
    await (update(topics)..where((t) => t.id.equals(id))).write(TopicsCompanion(status: Value(s), updatedAt: Value(DateTime.now())));
    if (s == 2) await scheduleRevisions(id);
  }
  Future<void> setFav(int id, bool f) => (update(topics)..where((t) => t.id.equals(id))).write(TopicsCompanion(isFavourite: Value(f)));
  Future<void> deleteTopic(int id) => _purgeTopics([id]);

  Future<void> reorder(List<Topic> ordered) => batch((b) {
        for (var i = 0; i < ordered.length; i++) {
          b.update(topics, TopicsCompanion(sortOrder: Value(i)), where: (t) => t.id.equals(ordered[i].id));
        }
      });

  Stream<List<Note>> watchNotes(int topicId) =>
      (select(notes)..where((n) => n.topicId.equals(topicId))..orderBy([(n) => OrderingTerm.desc(n.updatedAt)])).watch();
  Future<Note> addNote(int topicId, String title) =>
      into(notes).insertReturning(NotesCompanion.insert(topicId: topicId, title: title));
  Future<void> saveNote(int id, String html, String json) => (update(notes)..where((n) => n.id.equals(id)))
      .write(NotesCompanion(html: Value(html), json: Value(json), updatedAt: Value(DateTime.now())));
  Future<void> renameNote(int id, String title) =>
      (update(notes)..where((n) => n.id.equals(id))).write(NotesCompanion(title: Value(title)));
  Future<void> deleteNote(int id) => (delete(notes)..where((n) => n.id.equals(id))).go();

  // Library
  Stream<List<LibraryFile>> watchLibrary() => (select(libraryFiles)..orderBy([(f) => OrderingTerm.desc(f.createdAt)])).watch();
  Future<LibraryFile> addLibraryFile(String name, String path, String type, int size) =>
      into(libraryFiles).insertReturning(LibraryFilesCompanion.insert(name: name, path: path, type: type, sizeBytes: Value(size)));
  Future<void> updateLibraryMeta(int id, String name, String cat, String exam, int? year) =>
      (update(libraryFiles)..where((f) => f.id.equals(id))).write(
          LibraryFilesCompanion(name: Value(name), category: Value(cat), examName: Value(exam), examYear: Value(year)));
  Future<void> deleteLibraryFile(int id) => transaction(() async {
        await (delete(attachments)..where((a) => a.fileId.equals(id))).go();
        await (delete(libraryFiles)..where((f) => f.id.equals(id))).go();
      });

  // Attachments
  Stream<List<(int, LibraryFile)>> watchAttached(int topicId) {
    final q = select(attachments).join([innerJoin(libraryFiles, libraryFiles.id.equalsExp(attachments.fileId))])
      ..where(attachments.topicId.equals(topicId));
    return q.watch().map((rows) => rows.map((r) => (r.readTable(attachments).id, r.readTable(libraryFiles))).toList());
  }
  Future<void> attach(int topicId, int fileId) =>
      into(attachments).insert(AttachmentsCompanion.insert(topicId: topicId, fileId: fileId), mode: InsertMode.insertOrIgnore);
  Future<void> detach(int attachmentId) => (delete(attachments)..where((a) => a.id.equals(attachmentId))).go();

  // Questions
  Stream<List<Question>> watchQuestions(int topicId) =>
      (select(questions)..where((q) => q.topicId.equals(topicId))..orderBy([(q) => OrderingTerm.desc(q.id)])).watch();
  Future<void> addQuestion(QuestionsCompanion q) => into(questions).insert(q);
  Future<void> updateQuestion(int id, QuestionsCompanion q) => (update(questions)..where((x) => x.id.equals(id))).write(q);
  Future<void> setBookmark(int id, bool b) => updateQuestion(id, QuestionsCompanion(isBookmarked: Value(b)));
  Future<void> deleteQuestion(int id) => transaction(() async {
        await (delete(quizResults)..where((r) => r.questionId.equals(id))).go();
        await (delete(questions)..where((q) => q.id.equals(id))).go();
      });

  // Settings
  Future<String> getSetting(String k, String def) async =>
      (await (select(appSettings)..where((s) => s.keyName.equals(k))).getSingleOrNull())?.val ?? def;
  Future<void> setSetting(String k, String v) => into(appSettings).insertOnConflictUpdate(AppSettingsCompanion.insert(keyName: k, val: v));

  // Revision scheduler (intervals come from settings, default 1,3,7,15 days)
  Future<void> scheduleRevisions(int topicId) async {
    final days = (await getSetting('intervals', '1,3,7,15')).split(',').map((e) => int.tryParse(e.trim())).whereType<int>().where((x) => x > 0).toList();
    await (delete(revisionSchedule)..where((r) => r.topicId.equals(topicId) & r.done.equals(false))).go();
    final n = DateTime.now(), base = DateTime(n.year, n.month, n.day);
    for (final x in days) {
      await into(revisionSchedule).insert(RevisionScheduleCompanion.insert(topicId: topicId, dueDate: base.add(Duration(days: x)), intervalDays: x));
    }
  }
  Stream<List<(Revision, String)>> watchRevisions() {
    final q = select(revisionSchedule).join([innerJoin(topics, topics.id.equalsExp(revisionSchedule.topicId))])
      ..where(revisionSchedule.done.equals(false))
      ..orderBy([OrderingTerm.asc(revisionSchedule.dueDate)]);
    return q.watch().map((r) => r.map((x) => (x.readTable(revisionSchedule), x.readTable(topics).title)).toList());
  }
  Future<void> completeRevision(int id) =>
      (update(revisionSchedule)..where((r) => r.id.equals(id))).write(const RevisionScheduleCompanion(done: Value(true)));

  // Study sessions / quiz
  Future<void> addSession(int? topicId, DateTime start, int sec) =>
      into(studySessions).insert(StudySessionsCompanion.insert(startedAt: start, durationSec: sec, topicId: Value(topicId)));
  Future<List<StudySession>> sessionsSince(DateTime d) => (select(studySessions)..where((s) => s.startedAt.isBiggerOrEqualValue(d))).get();
  Future<void> addQuizResult(int qid, bool ok) => into(quizResults).insert(QuizResultsCompanion.insert(questionId: qid, correct: ok));
  Future<List<QuizResult>> allResults() => (select(quizResults)..orderBy([(r) => OrderingTerm.asc(r.answeredAt)])).get();

  // Planner
  Stream<List<PlanItem>> watchPlan() => (select(planItems)..orderBy([(p) => OrderingTerm.asc(p.planDate), (p) => OrderingTerm.asc(p.id)])).watch();
  Future<void> addPlan(String title, DateTime day) => into(planItems).insert(PlanItemsCompanion.insert(title: title, planDate: day));
  Future<void> setPlanDone(int id, bool v) => (update(planItems)..where((p) => p.id.equals(id))).write(PlanItemsCompanion(done: Value(v)));
  Future<void> deletePlan(int id) => (delete(planItems)..where((p) => p.id.equals(id))).go();

  // After a restore on another device the stored absolute paths must point at this device's folder.
  Future<void> fixLibraryPaths(String dir) async {
    for (final f in await select(libraryFiles).get()) {
      await (update(libraryFiles)..where((x) => x.id.equals(f.id))).write(LibraryFilesCompanion(path: Value('$dir/${f.path.split('/').last}')));
    }
  }
}
