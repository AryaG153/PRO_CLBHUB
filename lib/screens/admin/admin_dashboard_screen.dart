import 'package:flutter/material.dart';

import '../../models/profile_model.dart';
import '../../models/activity_log_model.dart';
import '../../services/supabase_service.dart';
import 'user_management_screen.dart';
import 'manage_clubs_screen.dart';
import 'manage_events_screen.dart';
import 'manage_announcements_screen.dart';
import 'manage_memberships_screen.dart';
import 'manage_registrations_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  final ProfileModel adminProfile;

  const AdminDashboardScreen({super.key, required this.adminProfile});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _supabaseService = SupabaseService();

  int _totalStudentUsers = 0;
  int _totalClubs = 0;
  int _totalEvents = 0;
  int _totalMemberships = 0;
  int _totalRegistrations = 0;
  List<ActivityLogModel> _logs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAdminData();
  }

  Future<void> _loadAdminData() async {
    setState(() => _isLoading = true);
    try {
      final profiles = await _supabaseService.fetchAllProfiles();
      final clubs = await _supabaseService.fetchClubs();
      final events = await _supabaseService.fetchEvents();
      final memberships = await _supabaseService.fetchClubMemberships();
      final registrations = await _supabaseService.fetchEventRegistrations();
      final logs = await _supabaseService.fetchActivityLogs();

      if (mounted) {
        setState(() {
          _totalStudentUsers = profiles.where((p) => !p.isAdmin).length;
          _totalClubs = clubs.length;
          _totalEvents = events.length;
          _totalMemberships = memberships.length;
          _totalRegistrations = registrations.length;
          _logs = logs;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final adminName = widget.adminProfile.fullName.isNotEmpty
        ? widget.adminProfile.fullName
        : 'Administrator';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Portal'),
        backgroundColor: Colors.indigo.shade900,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAdminData,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadAdminData,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16.0),
                children: [
                  // Admin Header Banner
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.indigo.shade900,
                          Colors.blueGrey.shade900,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 26,
                          backgroundColor: Colors.white24,
                          child: Icon(
                            Icons.security,
                            color: Colors.amber,
                            size: 30,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                adminName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.adminProfile.email,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Role: Administrator',
                                style: TextStyle(
                                  color: Colors.amber,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Overview Metrics Grid
                  const Text(
                    'System Overview',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricCard(
                          title: 'Students',
                          count: '$_totalStudentUsers',
                          icon: Icons.people,
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildMetricCard(
                          title: 'Clubs',
                          count: '$_totalClubs',
                          icon: Icons.groups,
                          color: Colors.teal,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildMetricCard(
                          title: 'Events',
                          count: '$_totalEvents',
                          icon: Icons.event,
                          color: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricCard(
                          title: 'Memberships',
                          count: '$_totalMemberships',
                          icon: Icons.card_membership,
                          color: Colors.purple,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildMetricCard(
                          title: 'Registrations',
                          count: '$_totalRegistrations',
                          icon: Icons.how_to_reg,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Management Navigation Cards
                  const Text(
                    'Administrative Controls',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),

                  _buildManagementTile(
                    icon: Icons.manage_accounts,
                    title: 'Student Directory',
                    subtitle: 'Review, search, and manage registered student accounts',
                    color: Colors.indigo,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const UserManagementScreen(),
                        ),
                      ).then((_) => _loadAdminData());
                    },
                  ),
                  const SizedBox(height: 10),

                  _buildManagementTile(
                    icon: Icons.group_add,
                    title: 'Manage Clubs',
                    subtitle: 'Create, update details, categories, presidents, or remove clubs',
                    color: Colors.teal,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ManageClubsScreen(),
                        ),
                      ).then((_) => _loadAdminData());
                    },
                  ),
                  const SizedBox(height: 10),

                  _buildManagementTile(
                    icon: Icons.card_membership,
                    title: 'Club Memberships Oversight',
                    subtitle:
                        'View and manage student club enrollments and status',
                    color: Colors.purple,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ManageMembershipsScreen(),
                        ),
                      ).then((_) => _loadAdminData());
                    },
                  ),
                  const SizedBox(height: 10),

                  _buildManagementTile(
                    icon: Icons.event_note,
                    title: 'Manage Events',
                    subtitle: 'Schedule upcoming college events, venues, dates & view details',
                    color: Colors.orange,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ManageEventsScreen(),
                        ),
                      ).then((_) => _loadAdminData());
                    },
                  ),
                  const SizedBox(height: 10),

                  _buildManagementTile(
                    icon: Icons.how_to_reg,
                    title: 'Event Registrations Oversight',
                    subtitle: 'Real-time list of student event participants and attendance',
                    color: Colors.green.shade700,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const ManageRegistrationsScreen(),
                        ),
                      ).then((_) => _loadAdminData());
                    },
                  ),
                  const SizedBox(height: 10),

                  _buildManagementTile(
                    icon: Icons.campaign,
                    title: 'Manage Announcements',
                    subtitle:
                        'Broadcast news feed notices to all student dashboards',
                    color: Colors.deepPurple,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const ManageAnnouncementsScreen(),
                        ),
                      ).then((_) => _loadAdminData());
                    },
                  ),

                  const SizedBox(height: 24),

                  // Activity Logs Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Recent Audit Logs',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh, size: 20),
                        onPressed: _loadAdminData,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  _logs.isEmpty
                      ? Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Text('No recent activity logs.'),
                          ),
                        )
                      : Card(
                          elevation: 1,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _logs.length > 8 ? 8 : _logs.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final log = _logs[index];
                              return ListTile(
                                dense: true,
                                leading: Icon(
                                  log.action.contains('Registration')
                                      ? Icons.person_add
                                      : log.action.contains('Login')
                                      ? Icons.login
                                      : log.action.contains('Club')
                                      ? Icons.groups
                                      : Icons.history,
                                  color: Colors.indigo,
                                  size: 20,
                                ),
                                title: Text(
                                  log.action,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                subtitle: Text(
                                  '${log.details}\n${_formatTime(log.createdAt)}',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 11,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                  const SizedBox(height: 20),
                ],
              ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String count,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            count,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              color: color.withValues(alpha: 0.8),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildManagementTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(icon, color: color),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
