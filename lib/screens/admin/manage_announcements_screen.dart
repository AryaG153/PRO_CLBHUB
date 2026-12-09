import 'package:flutter/material.dart';

import '../../models/announcement_model.dart';
import '../../services/supabase_service.dart';

class ManageAnnouncementsScreen extends StatefulWidget {
  const ManageAnnouncementsScreen({super.key});

  @override
  State<ManageAnnouncementsScreen> createState() =>
      _ManageAnnouncementsScreenState();
}

class _ManageAnnouncementsScreenState extends State<ManageAnnouncementsScreen> {
  final _supabaseService = SupabaseService();
  List<AnnouncementModel> _announcements = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAnnouncements();
  }

  Future<void> _loadAnnouncements() async {
    setState(() => _isLoading = true);
    try {
      final items = await _supabaseService.fetchAnnouncements();
      if (mounted) {
        setState(() {
          _announcements = items;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showCreateDialog() async {
    final titleController = TextEditingController();
    final authorController = TextEditingController(text: 'ClubHub Admin');
    final categoryController = TextEditingController(text: 'General');
    final contentController = TextEditingController();
    bool isPublished = true;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (builderContext, setDialogState) {
            return AlertDialog(
              title: const Text('Broadcast Announcement'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(labelText: 'Title'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: authorController,
                      decoration: const InputDecoration(
                        labelText: 'Author / Club Name',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: categoryController,
                      decoration: const InputDecoration(labelText: 'Category'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: contentController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Announcement Content',
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Publish Immediately',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      value: isPublished,
                      onChanged: (val) {
                        setDialogState(() => isPublished = val);
                      },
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
                    backgroundColor: const Color(0xFF0F172A),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final title = titleController.text.trim();
                    final content = contentController.text.trim();

                    if (title.isEmpty) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Please enter an announcement title.'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }

                    if (content.isEmpty) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Please enter the announcement content.',
                          ),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }

                    final item = AnnouncementModel(
                      id: '',
                      title: title,
                      description: content,
                      source: authorController.text.trim().isNotEmpty
                          ? authorController.text.trim()
                          : 'ClubHub Admin',
                      category: categoryController.text.trim().isNotEmpty
                          ? categoryController.text.trim()
                          : 'General',
                      isPublished: isPublished,
                      createdAt: DateTime.now(),
                    );

                    final nav = Navigator.of(dialogContext);

                    try {
                      await _supabaseService.createAnnouncement(item);
                      nav.pop();
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Announcement published successfully!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                      _loadAnnouncements();
                    } catch (e) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text('Failed to publish announcement: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  child: const Text('Post News'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _deleteAnnouncement(String id) async {
    try {
      await _supabaseService.deleteAnnouncement(id);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Announcement deleted.')));
        _loadAnnouncements();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Announcements'),
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        onPressed: _showCreateDialog,
        icon: const Icon(Icons.campaign),
        label: const Text('Post News'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _announcements.isEmpty
          ? const Center(child: Text('No announcements posted yet.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: _announcements.length,
              itemBuilder: (context, index) {
                final item = _announcements[index];
                return Card(
                  elevation: 1.5,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFF0D9488)
                          .withValues(alpha: 0.15),
                      child: const Icon(
                        Icons.campaign,
                        color: Color(0xFF0D9488),
                      ),
                    ),
                    title: Text(
                      item.title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text('${item.author} • ${item.content}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _deleteAnnouncement(item.id),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
