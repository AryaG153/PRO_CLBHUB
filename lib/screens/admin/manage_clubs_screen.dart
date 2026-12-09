import 'package:flutter/material.dart';

import '../../models/club_model.dart';
import '../../services/supabase_service.dart';
import 'manage_memberships_screen.dart';

class ManageClubsScreen extends StatefulWidget {
  const ManageClubsScreen({super.key});

  @override
  State<ManageClubsScreen> createState() => _ManageClubsScreenState();
}

class _ManageClubsScreenState extends State<ManageClubsScreen> {
  final _supabaseService = SupabaseService();
  List<ClubModel> _clubs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadClubs();
  }

  Future<void> _loadClubs() async {
    setState(() => _isLoading = true);
    try {
      final clubs = await _supabaseService.fetchClubs();
      if (mounted) {
        setState(() {
          _clubs = clubs;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showClubDialog([ClubModel? club]) async {
    final nameController = TextEditingController(text: club?.name ?? '');
    final categoryController = TextEditingController(
      text: club?.category ?? 'Technology',
    );
    final presidentController = TextEditingController(
      text: club?.president ?? 'Placeholder: President TBD',
    );
    final activitiesController = TextEditingController(
      text: club?.activities ?? '',
    );
    final descController = TextEditingController(text: club?.description ?? '');

    final isEditing = club != null;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(isEditing ? 'Edit Club' : 'Create New Club'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Club Name'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: categoryController,
                  decoration: const InputDecoration(
                    labelText: 'Category (e.g. Technology, Arts)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: presidentController,
                  decoration: const InputDecoration(
                    labelText: 'Club President / Head',
                    hintText: 'e.g. Placeholder: Student Lead (TBD)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: activitiesController,
                  decoration: const InputDecoration(
                    labelText: 'Activities & Focus Areas',
                    hintText: 'e.g. Hackathons, Workshops, Robotics',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final name = nameController.text.trim();
                if (name.isEmpty) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a valid club name.'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                  return;
                }

                final newClub = ClubModel(
                  id: club?.id ?? '',
                  name: name,
                  category: categoryController.text.trim().isNotEmpty
                      ? categoryController.text.trim()
                      : 'Tech',
                  description: descController.text.trim(),
                  president: presidentController.text.trim().isNotEmpty
                      ? presidentController.text.trim()
                      : 'Placeholder: President (TBD)',
                  activities: activitiesController.text.trim(),
                  icon: (club != null && club.icon.isNotEmpty)
                      ? club.icon
                      : '✨',
                );

                final nav = Navigator.of(dialogContext);

                try {
                  if (isEditing) {
                    await _supabaseService.updateClub(newClub);
                  } else {
                    await _supabaseService.createClub(newClub);
                  }
                  nav.pop();
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        isEditing
                            ? 'Club updated successfully!'
                            : 'Club created successfully!',
                      ),
                      backgroundColor: Colors.green,
                    ),
                  );
                  _loadClubs();
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Failed to save club: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: Text(isEditing ? 'Update' : 'Create'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteClub(String clubId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Club'),
        content: const Text('Are you sure you want to delete this club?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _supabaseService.deleteClub(clubId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Club deleted successfully')),
          );
          _loadClubs();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Clubs'),
        backgroundColor: Colors.indigo.shade900,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        onPressed: () => _showClubDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Add Club'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _clubs.isEmpty
          ? const Center(child: Text('No clubs created yet.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: _clubs.length,
              itemBuilder: (context, index) {
                final club = _clubs[index];
                return Card(
                  elevation: 1.5,
                  margin: const EdgeInsets.only(bottom: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Colors.indigo.shade100,
                              child: const Icon(
                                Icons.groups,
                                color: Colors.indigo,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    club.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    '${club.category} • ${club.memberCount} members',
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '👤 President: ${club.president}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.indigo.shade900,
                          ),
                        ),
                        if (club.activities.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            '🎯 Activities: ${club.activities}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Text(
                          club.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.purple.shade700,
                                side: BorderSide(color: Colors.purple.shade200),
                                visualDensity: VisualDensity.compact,
                              ),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        ManageMembershipsScreen(
                                          initialClubId: club.id,
                                        ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.people, size: 16),
                              label: const Text('View Members'),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    color: Colors.blue,
                                  ),
                                  tooltip: 'Edit Club',
                                  onPressed: () => _showClubDialog(club),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                  ),
                                  tooltip: 'Delete Club',
                                  onPressed: () => _deleteClub(club.id),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
