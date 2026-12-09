import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:arya_club/models/profile_model.dart';
import 'package:arya_club/models/club_model.dart';
import 'package:arya_club/models/event_model.dart';
import 'package:arya_club/models/announcement_model.dart';
import 'package:arya_club/models/club_membership_model.dart';
import 'package:arya_club/models/event_registration_model.dart';
import 'package:arya_club/services/supabase_service.dart';
import 'package:arya_club/screens/login_screen.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://ehntqiebgnregercxbne.supabase.co',
      publishableKey: 'sb_publishable_VmhROsHKltuiVFROLSW_4Q_SAEI8T-Q',
    );
  });

  group('ClubHub App Smoke & Unit Tests', () {
    testWidgets('LoginScreen renders core UI elements correctly', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

      expect(find.text('Welcome to ClubHub!'), findsOneWidget);
      expect(find.byType(TextField), findsNWidgets(2));
      expect(
        find.widgetWithText(ElevatedButton, 'Login to Portal'),
        findsOneWidget,
      );
      expect(find.text('Register Now'), findsOneWidget);
      expect(find.text('Forgot Password?'), findsOneWidget);
    });

    test('ProfileModel JSON parsing and student role check', () {
      final json = {
        'id': 'user-123',
        'email': 'student@college.edu',
        'full_name': 'Jane Doe',
        'department': 'Computer Science',
        'graduation_year': '2026',
        'role': 'student',
      };

      final profile = ProfileModel.fromJson(json);
      expect(profile.id, 'user-123');
      expect(profile.fullName, 'Jane Doe');
      expect(profile.isAdmin, false);
      expect(profile.role, 'student');
    });

    test('ProfileModel JSON parsing and admin role check', () {
      final json = {
        'id': 'admin-456',
        'email': 'admin@fcrit.ac.in',
        'full_name': 'Admin Head',
        'department': 'Administration',
        'graduation_year': '2020',
        'role': 'admin',
      };

      final profile = ProfileModel.fromJson(json);
      expect(profile.id, 'admin-456');
      expect(profile.fullName, 'Admin Head');
      expect(profile.isAdmin, true);
    });

    test(
      'ProfileModel fallback full name does not downgrade admin to student',
      () {
        final adminJson = {
          'id': 'admin-789',
          'email': 'admin@clubhub.com',
          'full_name': '',
          'role': 'admin',
        };

        final profile = ProfileModel.fromJson(adminJson);
        expect(profile.isAdmin, true);
        expect(profile.fullName, 'System Admin');
      },
    );

    test(
      'ClubModel JSON parsing, president, activities, and membership status',
      () {
        final json = {
          'id': 'club-1',
          'name': 'Agnels Robotics Club (ARC)',
          'category': 'Tech',
          'description': 'Tech enthusiasts',
          'president': 'Placeholder: Prof. S. Sharma',
          'activities': 'Robo-wars, Drone Building',
          'icon': 'precision_manufacturing',
          'featured': true,
          'is_active': true,
          'needs_admin_review': false,
        };

        final club = ClubModel.fromJson(
          json,
          isJoined: true,
          membershipStatus: 'active',
          calculatedMemberCount: 25,
        );
        expect(club.name, 'Agnels Robotics Club (ARC)');
        expect(club.president, 'Placeholder: Prof. S. Sharma');
        expect(club.activities, 'Robo-wars, Drone Building');
        expect(club.isJoined, true);
        expect(club.memberCount, 25);
        expect(club.membershipStatus, 'active');
        expect(club.icon, 'precision_manufacturing');
      },
    );

    test('ClubModel defaults icon to sparkles if null or empty', () {
      final json = {
        'id': 'club-2',
        'name': 'Drama Club',
        'category': 'Cultural',
        'description': 'Theatrics and Street Plays',
      };

      final club = ClubModel.fromJson(json);
      expect(club.icon, '✨');
      expect(club.toJson()['icon'], '✨');
    });

    test(
      'EventModel JSON parsing with starts_at, venue, capacity, is_published',
      () {
        final json = {
          'id': 'event-1',
          'title': 'ETAMAX 2026',
          'description': 'Technical festival',
          'starts_at': '2026-08-19T09:30:00.000Z',
          'venue': 'Main Auditorium & Engineering Complex',
          'organizer': 'FCRIT Student Council',
          'capacity': 300,
          'is_published': true,
          'is_active': true,
          'featured': true,
        };

        final event = EventModel.fromJson(json, isRegistered: true);
        expect(event.title, 'ETAMAX 2026');
        expect(event.venue, 'Main Auditorium & Engineering Complex');
        expect(event.location, 'Main Auditorium & Engineering Complex');
        expect(event.capacity, 300);
        expect(event.isPublished, true);
        expect(event.organizer, 'FCRIT Student Council');
        expect(event.startsAt.year, 2026);
        expect(event.dateTime.year, 2026);
        expect(event.isRegistered, true);
      },
    );

    test('ClubMembershipModel parsing with profile_id column', () {
      final json = {
        'id': 'membership-001',
        'club_id': 'club-1',
        'profile_id': 'user-123',
        'status': 'active',
        'joined_at': '2026-10-27T10:00:00.000Z',
        'profiles': {
          'full_name': 'Jane Student',
          'email': 'jane@fcrit.ac.in',
          'department': 'IT',
          'graduation_year': '2026',
        },
        'clubs': {'name': 'Algozenith FCRIT'},
      };

      final membership = ClubMembershipModel.fromJson(json);
      expect(membership.profileId, 'user-123');
      expect(membership.userId, 'user-123');
      expect(membership.studentName, 'Jane Student');
      expect(membership.clubName, 'Algozenith FCRIT');
      expect(membership.department, 'IT');
      expect(membership.status, 'active');
    });

    test('EventRegistrationModel parsing with venue and starts_at', () {
      final json = {
        'id': 'reg-001',
        'event_id': 'event-1',
        'profile_id': 'user-123',
        'status': 'confirmed',
        'registered_at': '2026-10-27T12:00:00.000Z',
        'profiles': {
          'full_name': 'Alex Johnson',
          'email': 'alex@fcrit.ac.in',
          'department': 'Mechanical',
          'graduation_year': '2026',
        },
        'events': {
          'title': 'FACES 2026',
          'venue': 'Ground',
          'starts_at': '2026-11-01T09:00:00.000Z',
        },
      };

      final reg = EventRegistrationModel.fromJson(json);
      expect(reg.studentName, 'Alex Johnson');
      expect(reg.eventTitle, 'FACES 2026');
      expect(reg.eventLocation, 'Ground');
      expect(reg.status, 'confirmed');
      expect(reg.department, 'Mechanical');
    });

    test(
      'AnnouncementModel JSON parsing with description, source, is_published',
      () {
        final json = {
          'id': 'ann-1',
          'title': 'Campus Notice',
          'description': 'Holiday tomorrow for campus festival',
          'source': 'Principal Office',
          'category': 'Notice',
          'is_published': true,
          'published_at': '2026-10-27T08:00:00.000Z',
        };

        final ann = AnnouncementModel.fromJson(json);
        expect(ann.title, 'Campus Notice');
        expect(ann.description, 'Holiday tomorrow for campus festival');
        expect(ann.content, 'Holiday tomorrow for campus festival');
        expect(ann.source, 'Principal Office');
        expect(ann.author, 'Principal Office');
        expect(ann.category, 'Notice');
        expect(ann.isPublished, true);
      },
    );

    test('SupabaseService seeds exactly 22 initial FCRIT clubs', () {
      final defaultClubs = SupabaseService.defaultFcritClubs;
      expect(defaultClubs.length, 22);

      final techClubs = defaultClubs
          .where((c) => c['category'] == 'Tech')
          .toList();
      final culturalClubs = defaultClubs
          .where((c) => c['category'] == 'Cultural')
          .toList();

      expect(techClubs.length, 13);
      expect(culturalClubs.length, 9);
      expect(defaultClubs.every((c) => c['is_active'] == true), true);
      expect(defaultClubs.every((c) => (c['icon'] as String).isNotEmpty), true);
    });
  });
}
