import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studypro/data/database.dart';

AppDb memDb() => AppDb(NativeDatabase.memory(setup: (raw) => raw.execute('PRAGMA foreign_keys = ON')));
DateTime today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

void main() {
  late AppDb db;
  setUp(() => db = memDb());
  tearDown(() => db.close());

  Future<int> topic(String title) async {
    final c = await db.addCategory('Cat', '');
    await db.addTopic(c, title, '');
    return (await db.select(db.topics).get()).firstWhere((t) => t.title == title).id;
  }

  test('topics get increasing sort order and can be reordered', () async {
    final c = await db.addCategory('DBMS', '');
    for (final t in ['A', 'B', 'C']) {
      await db.addTopic(c, t, '');
    }
    var list = await db.watchTopics(c).first;
    expect(list.map((t) => t.title), ['A', 'B', 'C']);
    await db.reorder([list[2], list[0], list[1]]);
    list = await db.watchTopics(c).first;
    expect(list.map((t) => t.title), ['C', 'A', 'B']);
  });

  test('deleting a category cascades to topics, notes, questions', () async {
    final c = await db.addCategory('Net', '');
    await db.addTopic(c, 'OSI', '');
    final t = (await db.select(db.topics).get()).single;
    await db.addNote(t.id, 'n1');
    await db.addQuestion(QuestionsCompanion.insert(topicId: t.id, title: 'Q?'));
    await db.deleteCategory(c);
    expect(await db.select(db.topics).get(), isEmpty);
    expect(await db.select(db.notes).get(), isEmpty);
    expect(await db.select(db.questions).get(), isEmpty);
  });

  test('completing a topic schedules revisions at 1,3,7,15 days', () async {
    final id = await topic('ER Model');
    await db.setStatus(id, 2);
    final rows = await db.select(db.revisionSchedule).get();
    expect(rows.map((r) => r.intervalDays).toList()..sort(), [1, 3, 7, 15]);
    for (final r in rows) {
      expect(r.dueDate, today().add(Duration(days: r.intervalDays)));
    }
  });

  test('custom intervals are used and invalid entries ignored', () async {
    await db.setSetting('intervals', '2, x, 0, 5');
    final id = await topic('Keys');
    await db.scheduleRevisions(id);
    final rows = await db.select(db.revisionSchedule).get();
    expect(rows.map((r) => r.intervalDays).toList()..sort(), [2, 5]);
  });

  test('rescheduling keeps already-done revisions', () async {
    final id = await topic('Normalization');
    await db.scheduleRevisions(id);
    final first = (await db.select(db.revisionSchedule).get()).first;
    await db.completeRevision(first.id);
    await db.scheduleRevisions(id);
    final rows = await db.select(db.revisionSchedule).get();
    expect(rows.where((r) => r.done).length, 1);
    expect(rows.where((r) => !r.done).length, 4);
  });

  test('attach is idempotent and deleting the file cascades', () async {
    final id = await topic('Schema');
    final f = await db.addLibraryFile('a.pdf', '/x/a.pdf', 'pdf', 10);
    await db.attach(id, f.id);
    await db.attach(id, f.id);
    expect((await db.watchAttached(id).first).length, 1);
    await db.deleteLibraryFile(f.id);
    expect(await db.watchAttached(id).first, isEmpty);
  });

  test('deleting a topic keeps its study sessions (topic becomes null)', () async {
    final id = await topic('ACID');
    await db.addSession(id, DateTime.now(), 1500);
    await db.deleteTopic(id);
    final s = await db.select(db.studySessions).get();
    expect(s.length, 1);
    expect(s.single.topicId, isNull);
  });

  test('quiz results and sessionsSince', () async {
    final id = await topic('VLAN');
    await db.addQuestion(QuestionsCompanion.insert(topicId: id, title: 'Q'));
    final q = (await db.select(db.questions).get()).single;
    await db.addQuizResult(q.id, false);
    await db.addQuizResult(q.id, true);
    final res = await db.allResults();
    expect(res.map((r) => r.correct), [false, true]);

    await db.addSession(id, DateTime.now().subtract(const Duration(days: 10)), 600);
    await db.addSession(id, DateTime.now(), 900);
    final recent = await db.sessionsSince(today().subtract(const Duration(days: 6)));
    expect(recent.single.durationSec, 900);
  });

  test('settings round-trip and planner items', () async {
    expect(await db.getSetting('goalMin', '120'), '120');
    await db.setSetting('goalMin', '90');
    await db.setSetting('goalMin', '45');
    expect(await db.getSetting('goalMin', '120'), '45');
    await db.addPlan('Revise DBMS', today());
    final p = (await db.watchPlan().first).single;
    await db.setPlanDone(p.id, true);
    expect((await db.watchPlan().first).single.done, isTrue);
  });

  test('category stats count done topics', () async {
    final c = await db.addCategory('X', '');
    await db.addTopic(c, 'a', '');
    await db.addTopic(c, 'b', '');
    final a = (await db.select(db.topics).get()).first;
    await db.setStatus(a.id, 2);
    final s = (await db.watchCatStats().first).single;
    expect((s.total, s.done), (2, 1));
    expect(s.progress, 0.5);
  });
}
