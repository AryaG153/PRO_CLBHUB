import 'package:flutter/material.dart';

import '../../models/event_model.dart';
import '../../models/club_model.dart';
import '../../services/supabase_service.dart';
import 'manage_registrations_screen.dart';

class ManageEventsScreen extends StatefulWidget {
  const ManageEventsScreen({super.key});

  @override
  State<ManageEventsScreen> createState() => _ManageEventsScreenState();
}

class _ManageEventsScreenState extends State<ManageEventsScreen> {
  final _supabaseService = SupabaseService();
  List<EventModel> _events = [];
  List<ClubModel> _clubs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEventsAndClubs();
  }

  Future<void> _loadEventsAndClubs() async {
    setState(() => _isLoading = true);
    try {
      final events = await _supabaseService.fetchEvents();
      final clubs = await _supabaseService.fetchClubs();

      if (mounted) {
        setState(() {
          _events = events;
          _clubs = clubs;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showEventDialog([EventModel? event]) async {
    final titleController = TextEditingController(text: event?.title ?? '');
    final descController = TextEditingController(
      text: event?.description ?? '',
    );
    final locationController = TextEditingController(
      text: event?.venue ?? 'Main Auditorium',
    );
    final organizerController = TextEditingController(
      text: event?.organizer ?? 'College Event',
    );
    final capacityController = TextEditingController(
      text: event != null ? event.capacity.toString() : '100',
    );

    DateTime selectedDateTime =
        event?.startsAt ?? DateTime.now().add(const Duration(days: 1));
    String? selectedClubId =
        event?.clubId ?? (_clubs.isNotEmpty ? _clubs.first.id : null);
    bool isPublished = event?.isPublished ?? true;

    final isEditing = event != null;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (builderContext, setDialogState) {
            return AlertDialog(
              title: Text(isEditing ? 'Edit Event' : 'Schedule New Event'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Event Title',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: locationController,
                      decoration: const InputDecoration(
                        labelText: 'Location / Venue (venue)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: organizerController,
                      decoration: const InputDecoration(
                        labelText: 'Organizer / Department',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: capacityController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Capacity (Seats)',
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Date Time Picker Tile
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Event Date & Time (starts_at)',
                        style: TextStyle(fontSize: 14),
                      ),
                      subtitle: Text(
                        '${selectedDateTime.day}/${selectedDateTime.month}/${selectedDateTime.year} at ${selectedDateTime.hour}:${selectedDateTime.minute.toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.indigo,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.calendar_today,
                        color: Colors.indigo,
                      ),
                      onTap: () async {
                        final pickedDate = await showDatePicker(
                          context: builderContext,
                          initialDate: selectedDateTime,
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2030),
                        );
                        if (pickedDate != null && builderContext.mounted) {
                          final pickedTime = await showTimePicker(
                            context: builderContext,
                            initialTime: TimeOfDay.fromDateTime(
                              selectedDateTime,
                            ),
                          );
                          if (pickedTime != null) {
                            setDialogState(() {
                              selectedDateTime = DateTime(
                                pickedDate.year,
                                pickedDate.month,
                                pickedDate.day,
                                pickedTime.hour,
                                pickedTime.minute,
                              );
                            });
                          }
                        }
                      },
                    ),
                    const SizedBox(height: 12),

                    // Club Selector (Required by Supabase foreign key constraint)
                    if (_clubs.isNotEmpty)
                      DropdownButtonFormField<String>(
                        key: ValueKey(selectedClubId),
                        initialValue: selectedClubId,
                        decoration: const InputDecoration(
                          labelText: 'Host Club (Required)',
                        ),
                        items: _clubs.map((club) {
                          return DropdownMenuItem(
                            value: club.id,
                            child: Text(club.name),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setDialogState(() => selectedClubId = val);
                        },
                      ),
                    const SizedBox(height: 8),

                    // Published switch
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
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final title = titleController.text.trim();
                    if (title.isEmpty) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Please enter an event title.'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }

                    if (_clubs.isEmpty) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Please create or seed at least one club before scheduling an event.',
                          ),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }

                    if (selectedClubId == null || selectedClubId!.isEmpty) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Please select a valid host club for this event.',
                          ),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }

                    final capacityVal =
                        int.tryParse(capacityController.text.trim()) ?? 100;

                    final newEvent = EventModel(
                      id: event?.id ?? '',
                      title: title,
                      description: descController.text.trim(),
                      venue: locationController.text.trim().isNotEmpty
                          ? locationController.text.trim()
                          : 'Main Auditorium',
                      startsAt: selectedDateTime,
                      clubId: selectedClubId,
                      organizer: organizerController.text.trim().isNotEmpty
                          ? organizerController.text.trim()
                          : 'College Event',
                      capacity: capacityVal,
                      isPublished: isPublished,
                    );

                    final nav = Navigator.of(dialogContext);

                    try {
                      if (isEditing) {
                        await _supabaseService.updateEvent(newEvent);
                      } else {
                        await _supabaseService.createEvent(newEvent);
                      }
                      nav.pop();
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            isEditing
                                ? 'Event updated successfully!'
                                : 'Event scheduled successfully!',
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                      _loadEventsAndClubs();
                    } catch (e) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text('Failed to schedule event: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  child: Text(isEditing ? 'Update' : 'Schedule'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _deleteEvent(String eventId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Event'),
        content: const Text('Are you sure you want to delete this event?'),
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
        await _supabaseService.deleteEvent(eventId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Event deleted successfully')),
          );
          _loadEventsAndClubs();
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
        title: const Text('Manage Events'),
        backgroundColor: Colors.indigo.shade900,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        onPressed: () => _showEventDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Schedule Event'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _events.isEmpty
          ? const Center(child: Text('No events scheduled yet.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: _events.length,
              itemBuilder: (context, index) {
                final event = _events[index];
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
                              backgroundColor: Colors.orange.shade100,
                              child: const Icon(
                                Icons.event,
                                color: Colors.orange,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    event.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '📅 ${event.dateTime.day}/${event.dateTime.month}/${event.dateTime.year} at ${event.dateTime.hour}:${event.dateTime.minute.toString().padLeft(2, '0')}',
                                    style: TextStyle(
                                      color: Colors.grey.shade700,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    '📍 ${event.location}',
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
                        if (event.description.isNotEmpty)
                          Text(
                            event.description,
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
                                foregroundColor: Colors.green.shade800,
                                side: BorderSide(color: Colors.green.shade300),
                                visualDensity: VisualDensity.compact,
                              ),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        ManageRegistrationsScreen(
                                          initialEventId: event.id,
                                        ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.people, size: 16),
                              label: const Text('View Registrations'),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    color: Colors.blue,
                                  ),
                                  tooltip: 'Edit Event',
                                  onPressed: () => _showEventDialog(event),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                  ),
                                  tooltip: 'Delete Event',
                                  onPressed: () => _deleteEvent(event.id),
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
