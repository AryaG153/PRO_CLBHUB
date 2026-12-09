import 'package:flutter/material.dart';

import 'main_layout.dart';

/// Legacy DashboardScreen alias pointing to the production MainLayout
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const MainLayout();
  }
}
