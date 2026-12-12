import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme.dart';
import 'data/database.dart';
import 'screens/shell.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: StudyProApp()));
  // Never block start-up on the reminder; failures are logged inside the service.
  final db = AppDb();
  NotificationService.applySaved(db).whenComplete(db.close);
}

class StudyProApp extends StatelessWidget {
  const StudyProApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'StudyPro',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        home: const Shell(),
      );
}
