import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/subscription_model.dart';

final supabase = Supabase.instance.client;

class SubscriptionNotifier extends AsyncNotifier<SubscriptionModel?> {
  @override
  Future<SubscriptionModel?> build() async {
    return await _fetchSubscription();
  }

  Future<SubscriptionModel?> _fetchSubscription() async {
    final session = supabase.auth.currentSession;
    if (session == null) {
      return null;
    }

    try {
      final baseUrl = dotenv.env['BACKEND_URL'] ?? 'http://10.0.2.2:8000';
      final response = await http.get(
        Uri.parse('$baseUrl/api/payments/subscription-status'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${session.accessToken}',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['subscription'] != null) {
          return SubscriptionModel.fromJson(data['subscription']);
        }
      }
    } catch (e) {
      debugPrint("Backend fetch failed, falling back to Supabase: $e");
    }

    // Fallback to Supabase
    final fallback = await supabase
        .from('subscriptions')
        .select()
        .eq('user_id', session.user.id)
        .eq('status', 'active')
        .maybeSingle();
        
    if (fallback != null) {
      return SubscriptionModel.fromJson(fallback);
    }
    
    return null;
  }

  Future<void> refreshSubscription() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      return await _fetchSubscription();
    });
  }
}

final subscriptionProvider = AsyncNotifierProvider<SubscriptionNotifier, SubscriptionModel?>(() {
  return SubscriptionNotifier();
});

final billingHistoryProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final session = supabase.auth.currentSession;
  if (session == null) return [];

  final baseUrl = dotenv.env['BACKEND_URL'] ?? 'http://10.0.2.2:8000';
  final response = await http.get(
    Uri.parse('$baseUrl/api/payments/billing-history'),
    headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ${session.accessToken}',
    },
  );

  if (response.statusCode == 200) {
    final data = jsonDecode(response.body);
    if (data['history'] != null) {
      return List<Map<String, dynamic>>.from(data['history']);
    }
  }
  return [];
});
