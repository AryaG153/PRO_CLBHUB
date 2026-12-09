import 'package:flutter/material.dart';

import '../../models/club_membership_model.dart';
import '../../models/club_model.dart';
import '../../services/supabase_service.dart';

class ManageMembershipsScreen extends StatefulWidget {
  final String? initialClubId;

  const ManageMembershipsScreen({super.key, this.initialClubId});

  @override
  State<ManageMembershipsScreen> createState() =>
      _ManageMembershipsScreenState();
}

class _ManageMembershipsScreenState extends State<ManageMembershipsScreen> {
  final _supabaseService = SupabaseService();
  List<ClubMembershipModel> _memberships = [];
  List<ClubMembershipModel> _filteredMemberships = [];
  List<ClubModel> _clubs = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String? _selectedClubFilter;

  @override
  void initState() {
    super.initState();
    _selectedClubFilter = widget.initialClubId;
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final clubs = await _supabaseService.fetchClubs();
      final memberships = await _supabaseService.fetchClubMemberships(
        clubId: _selectedClubFilter,
      );

      if (mounted) {
        setState(() {
          _clubs = clubs;
          _memberships = memberships;
          _filterMemberships();
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _filterMemberships() {
    setState(() {
      _filteredMemberships = _memberships.where((m) {
        final query = _searchQuery.toLowerCase();
        final matchesQuery =
            m.studentName.toLowerCase().contains(query) ||
            m.studentEmail.toLowerCase().contains(query) ||
            m.clubName.toLowerCase().contains(query) ||
            m.department.toLowerCase().contains(query);
        return matchesQuery;
      }).toList();
    });
  }

  Future<void> _updateStatus(
    ClubMembershipModel membership,
    String newStatus,
  ) async {
    try {
      await _supabaseService.updateMembershipStatus(
        membership.id,
        newStatus,
        membership.clubId,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status updated to $newStatus'),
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

  Future<void> _removeMembership(ClubMembershipModel membership) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Membership'),
        content: Text(
          'Remove ${membership.studentName} from ${membership.clubName}?',
        ),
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
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _supabaseService.removeMembership(
          membership.id,
          membership.clubId,
        );
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Membership removed')));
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
        title: const Text('Club Memberships Oversight'),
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
                    hintText: 'Search student, email, club...',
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
                    _filterMemberships();
                  },
                ),
                const SizedBox(height: 8),
                if (_clubs.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue: _selectedClubFilter,
                    decoration: InputDecoration(
                      labelText: 'Filter by Specific Club',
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
                        child: Text('All College Clubs'),
                      ),
                      ..._clubs.map((c) {
                        return DropdownMenuItem<String?>(
                          value: c.id,
                          child: Text(c.name, overflow: TextOverflow.ellipsis),
                        );
                      }),
                    ],
                    onChanged: (val) {
                      setState(() {
                        _selectedClubFilter = val;
                      });
                      _loadData();
                    },
                  ),
              ],
            ),
          ),

          // Total Count
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Memberships: ${_filteredMemberships.length}',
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

          // List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredMemberships.isEmpty
                ? const Center(
                    child: Text(
                      'No club memberships found.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _filteredMemberships.length,
                    itemBuilder: (context, index) {
                      final item = _filteredMemberships[index];
                      final isPending = item.status == 'pending';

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
                                    backgroundColor: Colors.indigo.shade100,
                                    child: const Icon(
                                      Icons.person,
                                      color: Colors.indigo,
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
                                    backgroundColor: isPending
                                        ? Colors.orange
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
                                      Icons.groups,
                                      size: 16,
                                      color: Colors.indigo,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'Club: ${item.clubName}',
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
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  if (isPending)
                                    TextButton.icon(
                                      icon: const Icon(
                                        Icons.check,
                                        color: Colors.green,
                                        size: 16,
                                      ),
                                      label: const Text(
                                        'Approve',
                                        style: TextStyle(color: Colors.green),
                                      ),
                                      onPressed: () =>
                                          _updateStatus(item, 'approved'),
                                    ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.red,
                                      size: 20,
                                    ),
                                    tooltip: 'Remove Membership',
                                    onPressed: () => _removeMembership(item),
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
