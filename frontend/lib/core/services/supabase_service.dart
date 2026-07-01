import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

class SupabaseService {
  final SupabaseClient _client;

  SupabaseService(this._client);

  // Example Auth Method
  Future<AuthResponse> signUpWithEmail(String email, String password, Map<String, dynamic> data) async {
    return await _client.auth.signUp(
      email: email,
      password: password,
      data: data,
    );
  }

  // Example Sign In
  Future<AuthResponse> signInWithEmail(String email, String password) async {
    return await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  // Sign In with Google
  Future<bool> signInWithGoogle() async {
    final redirectUrl = kIsWeb ? Uri.base.origin : 'io.supabase.poultryai://login-callback/';
    return await _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: redirectUrl,
    );
  }

  // Sign out
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  // Send Email OTP
  Future<void> sendEmailOTP(String email) async {
    final redirectUrl = kIsWeb ? 'http://localhost:8080' : 'io.supabase.poultryai://login-callback/';
    await _client.auth.signInWithOtp(
      email: email,
      emailRedirectTo: redirectUrl,
    );
  }

  // Verify Email OTP
  Future<AuthResponse> verifyEmailOTP(String email, String token) async {
    return await _client.auth.verifyOTP(
      type: OtpType.email,
      email: email,
      token: token,
    );
  }

  // Check if user is logged in
  User? get currentUser => _client.auth.currentUser;
}

final supabaseServiceProvider = Provider<SupabaseService>((ref) {
  return SupabaseService(ref.read(supabaseClientProvider));
});
