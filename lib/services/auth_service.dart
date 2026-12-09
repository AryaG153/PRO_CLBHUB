import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile_model.dart';
import 'supabase_service.dart';

class AuthService {
  final SupabaseClient _client = Supabase.instance.client;
  final SupabaseService _supabaseService = SupabaseService();

  User? get currentUser => _client.auth.currentUser;
  Session? get currentSession => _client.auth.currentSession;
  Stream<AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  /// Map username or email identifier to email address
  String resolveEmail(String identifier) {
    final trimmed = identifier.trim();
    if (trimmed.toLowerCase() == 'admin') {
      return 'admin@clubhub.com';
    }
    if (!trimmed.contains('@')) {
      return '$trimmed@clubhub.com';
    }
    return trimmed;
  }

  /// Sign up user with Email, Password, Name, Department, and Graduation Year.
  /// Public signups are strictly assigned the 'student' role for security.
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    required String department,
    required String graduationYear,
  }) async {
    final normalizedEmail = resolveEmail(email);

    final response = await _client.auth.signUp(
      email: normalizedEmail,
      password: password,
      data: {
        'full_name': fullName,
        'department': department,
        'graduation_year': graduationYear,
        'role': 'student',
      },
    );

    final user = response.user;
    if (user != null) {
      // Force 'student' role for all public registrations
      const assignedRole = 'student';

      final profile = ProfileModel(
        id: user.id,
        email: normalizedEmail,
        fullName: fullName,
        department: department,
        graduationYear: graduationYear,
        role: assignedRole,
      );

      try {
        await _client.from('profiles').upsert(profile.toJson());
      } catch (_) {}

      await _supabaseService.logActivity(
        action: 'User Registration',
        details: 'Registered $fullName ($normalizedEmail) as student',
        userId: user.id,
      );
    }

    return response;
  }

  /// Sign in user with identifier (email or username like 'admin') and password
  Future<AuthResponse> signIn({
    required String identifier,
    required String password,
  }) async {
    final email = resolveEmail(identifier);

    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );

    if (response.user != null) {
      await _supabaseService.logActivity(
        action: 'User Login',
        details: 'User ${response.user!.email} logged in',
        userId: response.user!.id,
      );
    }

    return response;
  }

  /// Request password reset email for recovery
  Future<void> resetPassword(String identifier) async {
    final email = resolveEmail(identifier);
    await _client.auth.resetPasswordForEmail(email);
  }

  /// Sign out current user cleanly
  Future<void> signOut() async {
    final user = currentUser;
    if (user != null) {
      try {
        await _supabaseService.logActivity(
          action: 'User Logout',
          details: 'User ${user.email} logged out',
          userId: user.id,
        );
      } catch (_) {
        // Ignore logging errors on logout
      }
    }
    await _client.auth.signOut();
  }

  /// Get currently logged in profile
  Future<ProfileModel?> getCurrentProfile() async {
    final user = currentUser;
    if (user == null) return null;
    return await _supabaseService.fetchProfile(user.id);
  }
}
