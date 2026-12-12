import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'database.dart';

final dbProvider = Provider<AppDb>((ref) {
  final db = AppDb();
  ref.onDispose(db.close);
  return db;
});
final catStatsProvider = StreamProvider<List<CatStat>>((ref) => ref.watch(dbProvider).watchCatStats());
final topicsProvider = StreamProvider.family<List<Topic>, int>((ref, id) => ref.watch(dbProvider).watchTopics(id));
final notesProvider = StreamProvider.family<List<Note>, int>((ref, id) => ref.watch(dbProvider).watchNotes(id));
final libraryProvider = StreamProvider<List<LibraryFile>>((ref) => ref.watch(dbProvider).watchLibrary());
final attachedProvider = StreamProvider.family<List<(int, LibraryFile)>, int>((ref, id) => ref.watch(dbProvider).watchAttached(id));
final questionsProvider = StreamProvider.family<List<Question>, int>((ref, id) => ref.watch(dbProvider).watchQuestions(id));
final revisionsProvider = StreamProvider<List<(Revision, String)>>((ref) => ref.watch(dbProvider).watchRevisions());
final planProvider = StreamProvider<List<PlanItem>>((ref) => ref.watch(dbProvider).watchPlan());
