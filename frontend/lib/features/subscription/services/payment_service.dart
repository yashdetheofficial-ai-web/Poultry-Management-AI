import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/subscription_provider.dart';

final paymentServiceProvider = Provider((ref) => PaymentService(ref));

class PaymentService {
  final Ref _ref;
  late Razorpay _razorpay;
  final supabase = Supabase.instance.client;
  
  final String baseUrl = dotenv.env['BACKEND_URL'] ?? 'http://10.0.2.2:8000';

  PaymentService(this._ref) {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  void dispose() {
    _razorpay.clear();
  }

  Future<void> startPayment(BuildContext context, {required double amount}) async {
    try {
      final session = supabase.auth.currentSession;
      if (session == null) throw Exception('User not logged in');

      final orderResponse = await http.post(
        Uri.parse('$baseUrl/api/payments/create-order'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${session.accessToken}',
        },
        body: jsonEncode({'amount': amount.toInt()}),
      );

      if (orderResponse.statusCode != 200) {
        throw Exception('Failed to create order: ${orderResponse.body}');
      }

      final orderData = jsonDecode(orderResponse.body)['order'];
      final orderId = orderData['id'];

      final user = session.user;

      var options = {
        'key': dotenv.env['RAZORPAY_KEY_ID'] ?? 'rzp_test_placeholder',
        'amount': orderData['amount'],
        'name': 'Poultry AI',
        'description': 'Pro Plan - Lifetime Access',
        'order_id': orderId,
        'prefill': {
          'contact': '',
          'email': user.email ?? '',
        },
        'theme': {
          'color': '#00F0FF'
        }
      };

      _razorpay.open(options);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Payment initiation failed: $e')),
        );
      }
    }
  }

  Future<void> _handlePaymentSuccess(PaymentSuccessResponse response) async {
    try {
      final session = supabase.auth.currentSession;
      if (session == null) return;

      final verifyResponse = await http.post(
        Uri.parse('$baseUrl/api/payments/verify-payment'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${session.accessToken}',
        },
        body: jsonEncode({
          'order_id': response.orderId,
          'payment_id': response.paymentId,
          'signature': response.signature,
          'amount': 999,
        }),
      );

      if (verifyResponse.statusCode != 200) {
        final errorMsg = jsonDecode(verifyResponse.body)['detail'];
        throw Exception('Server verification failed: $errorMsg');
      }

      // Refresh state from backend
      await _ref.read(subscriptionProvider.notifier).refreshSubscription();

      // Sync with SharedPreferences for Dashboard offline cache
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('is_premium', true);

    } catch (e) {
      debugPrint('Post-payment error: $e');
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    debugPrint('Payment Error: ${response.code} - ${response.message}');
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    debugPrint('External Wallet: ${response.walletName}');
  }
}
