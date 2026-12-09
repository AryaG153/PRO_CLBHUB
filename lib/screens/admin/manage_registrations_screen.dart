import 'package:flutter/material.dart';

import '../../models/event_registration_model.dart';
import '../../models/event_model.dart';
import '../../services/supabase_service.dart';

class ManageRegistrationsScreen extends StatefulWidget {
  final String? initialEventId;

  const ManageRegistrationsScreen({super.key, this.initialEventId});

  @override
  State<ManageRegistrationsScreen> createState() =>
      _ManageRegistrationsScreenState();
}

class _ManageRegistrationsScreenState extends State<ManageRegistrationsScreen> {
  final _supabaseService = SupabaseService();
  List<EventRegistrationModel> _registrations = [];
  List<EventRegistrationModel> _filteredRegistrations = [];
  List<EventModel> _events = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String? _selectedEventFilter;

  @override
  void initState() {
    super.initState();
    _selectedEventFilter = widget.initialEventId;
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final events = await _supabaseService.fetchEvents();
      final registrations = await _supabaseService.fetchEventRegistrations(
        eventId: _selectedEventFilter,
      );

      if (mounted) {
        setState(() {
          _events = events;
          _registrations = registrations;
          _filterRegistrations();
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _filterRegistrations() {
    setState(() {
      _filteredRegistrations = _registrations.where((r) {
        final query = _searchQuery.toLowerCase();
        return r.studentName.toLowerCase().contains(query) ||
            r.studentEmail.toLowerCase().contains(query) ||
            r.eventTitle.toLowerCase().contains(query) ||
            r.department.toLowerCase().contains(query);
      }).toList();
    });
  }

  Future<void> _updateStatus(
    EventRegistrationModel registration,
    String newStatus,
  ) async {
    try {
      await _supabaseService.updateRegistrationStatus(
        registration.id,
        newStatus,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Registration marked as $newStatus'),
            backgroundColor: Colors.green,
          ),
        );
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _deleteRegistration(EventRegistrationModel registration) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel Registration'),
        content: Text(
          'Cancel registration for ${registration.studentName} from ${registration.eventTitle}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Back'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm Cancel'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _supabaseService.deleteRegistration(registration.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Registration cancelled')),
          );
          _loadData();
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
        title: const Text('Event Registrations Oversight'),
        backgroundColor: Colors.indigo.shade900,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Filter Bar
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.indigo.shade50,
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Search student, email, event...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (val) {
                    _searchQuery = val;
                    _filterRegistrations();
                  },
                ),
                const SizedBox(height: 8),
                if (_events.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue: _selectedEventFilter,
                    decoration: InputDecoration(
                      labelText: 'Filter by Specific Event',
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All Scheduled Events'),
                      ),
                      ..._events.map((e) {
                        return DropdownMenuItem<String?>(
                          value: e.id,
                          child: Text(e.title, overflow: TextOverflow.ellipsis),
                        );
                      }),
                    ],
                    onChanged: (val) {
                      setState(() {
                        _selectedEventFilter = val;
                      });
                      _loadData();
                    },
                  ),
              ],
            ),
          ),

          // Total Count Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Registrations: ${_filteredRegistrations.length}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh, size: 20),
                  onPressed: _loadData,
                ),
              ],
            ),
          ),

          // Registrations List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredRegistrations.isEmpty
                ? const Center(
                    child: Text(
                      'No event registrations found.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _filteredRegistrations.length,
                    itemBuilder: (context, index) {
                      final item = _filteredRegistrations[index];

                      return Card(
                        elevation: 1.5,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: Colors.orange.shade100,
                                    child: const Icon(
                                      Icons.person,
                                      color: Colors.orange,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.studentName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                        Text(
                                          '${item.studentEmail} • ${item.department} (${item.graduationYear})',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Chip(
                                    label: Text(
                                      item.status.toUpperCase(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    backgroundColor: item.status == 'cancelled'
                                        ? Colors.red
                                        : Colors.green.shade700,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.event,
                                      size: 16,
                                      color: Colors.orange,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'Event: ${item.eventTitle}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Registered: ${item.registeredAt.day}/${item.registeredAt.month}/${item.registeredAt.year}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      if (item.status != 'attended')
                                        TextButton.icon(
                                          icon: const Icon(
                                            Icons.check_circle_outline,
                                            size: 16,
                                            color: Colors.teal,
                                          ),
                                          label: const Text(
                                            'Mark Attended',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.teal,
                                            ),
                                          ),
                                          onPressed: () =>
                                              _updateStatus(item, 'attended'),
                                        ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          color: Colors.red,
                                          size: 20,
                                        ),
                                        tooltip: 'Cancel Registration',
                                        onPressed: () =>
                                            _deleteRegistration(item),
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
          ),
        ],
      ),
    );
  }
}
