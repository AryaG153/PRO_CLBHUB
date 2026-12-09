import 'package:flutter/material.dart';

import 'calendar_tab.dart';

class EventsScreen extends StatelessWidget {
  const EventsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('College Events'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: const CalendarTab(),
    );
  }
}
