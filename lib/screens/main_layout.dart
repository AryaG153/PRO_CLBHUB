import 'package:flutter/material.dart';

import '../models/profile_model.dart';
import '../services/auth_service.dart';
import 'home_tab.dart';
import 'clubs_tab.dart';
import 'calendar_tab.dart';
import 'profile_tab.dart';
import 'admin/admin_dashboard_screen.dart';

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _currentIndex = 0;
  ProfileModel? _userProfile;
  final _authService = AuthService();
  bool _isLoadingProfile = true;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    final profile = await _authService.getCurrentProfile();
    if (mounted) {
      setState(() {
        _userProfile = profile;
        _isLoadingProfile = false;
      });
    }
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = [
      HomeTab(userProfile: _userProfile, onNavigateToTab: _onTabTapped),
      const ClubsTab(),
      const CalendarTab(),
      ProfileTab(initialProfile: _userProfile, onProfileUpdated: _fetchProfile),
    ];

    final titleList = [
      'ClubHub Dashboard',
      'FCRIT Clubs',
      'Event Calendar',
      'Student Profile',
    ];

    const navyColor = Color(0xFF0F172A);

    return Scaffold(
      appBar: AppBar(
        title: Text(titleList[_currentIndex]),
        backgroundColor: navyColor,
        foregroundColor: Colors.white,
        actions: [
          if (_userProfile?.isAdmin == true)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings_outlined),
              tooltip: 'Admin Panel',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        AdminDashboardScreen(adminProfile: _userProfile!),
                  ),
                );
              },
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () => _fetchProfile(),
          ),
        ],
      ),
      body: _isLoadingProfile
          ? const Center(child: CircularProgressIndicator(color: navyColor))
          : IndexedStack(index: _currentIndex, children: tabs),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: navyColor,
        unselectedItemColor: const Color(0xFF94A3B8),
        selectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 11.5,
        ),
        items: const [
          BottomNavigationBarView(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarView(
            icon: Icon(Icons.groups_outlined),
            activeIcon: Icon(Icons.groups),
            label: 'Clubs',
          ),
          BottomNavigationBarView(
            icon: Icon(Icons.calendar_month_outlined),
            activeIcon: Icon(Icons.calendar_month),
            label: 'Calendar',
          ),
          BottomNavigationBarView(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class BottomNavigationBarView extends BottomNavigationBarItem {
  const BottomNavigationBarView({
    required super.icon,
    super.activeIcon,
    required super.label,
  });
}
