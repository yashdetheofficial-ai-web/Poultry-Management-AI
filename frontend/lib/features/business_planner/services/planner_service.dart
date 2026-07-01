import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class PlannerService {
  String get _baseUrl {
    final envUrl = dotenv.env['API_BASE_URL'];
    if (envUrl != null && envUrl.isNotEmpty) {
      return '$envUrl/api/planner';
    }
    
    if (kIsWeb) {
      return 'http://127.0.0.1:8000/api/planner';
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/planner';
    } else {
      return 'http://127.0.0.1:8000/api/planner';
    }
  }

  Future<Map<String, dynamic>> generatePlan(Map<String, dynamic> inputData) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/generate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(inputData),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to generate plan: ${response.body}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  Future<String> chatAdvisor(String userId, String message, List<Map<String, String>> history, {String? planId}) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'plan_id': planId,
          'message': message,
          'history': history,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['response'] ?? 'No response';
      } else {
        throw Exception('Failed to get chat response: ${response.body}');
      }
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }
}
