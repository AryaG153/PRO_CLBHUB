import 'package:flutter/material.dart';

import 'clubs_tab.dart';

class ClubsScreen extends StatelessWidget {
  const ClubsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore College Clubs'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: const ClubsTab(),
    );
  }
}
