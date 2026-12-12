import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../data/database.dart';
import 'files_tab.dart';
import 'notes_screen.dart';
import 'questions_tab.dart';

class TopicScreen extends StatelessWidget {
  final Topic topic;
  const TopicScreen({super.key, required this.topic});
  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: Text(topic.title),
            backgroundColor: C.navy,
            foregroundColor: Colors.white,
            bottom: const TabBar(
              labelColor: C.gold, unselectedLabelColor: Colors.white70, indicatorColor: C.gold,
              tabs: [Tab(text: 'Notes'), Tab(text: 'Questions'), Tab(text: 'Files')],
            ),
          ),
          body: TabBarView(children: [NotesScreen(topic: topic), QuestionsTab(topic: topic), FilesTab(topic: topic)]),
        ),
      );
}
