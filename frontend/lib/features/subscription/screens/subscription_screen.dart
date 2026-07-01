import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/constants/colors.dart';
import '../providers/subscription_provider.dart';
import '../services/payment_service.dart';

class SubscriptionScreen extends ConsumerWidget {
  const SubscriptionScreen({super.key});

  Future<void> _downloadInvoice(String paymentId, BuildContext context) async {
    try {
      final session = supabase.auth.currentSession;
      if (session == null) throw Exception('Not logged in');

      final baseUrl = dotenv.env['BACKEND_URL'] ?? 'http://10.0.2.2:8000';
      final url = Uri.parse('$baseUrl/api/payments/download-invoice?payment_id=$paymentId');
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Downloading invoice...')));
      }

      final response = await http.get(
        url,
        headers: {'Authorization': 'Bearer ${session.accessToken}'},
      );

      if (response.statusCode != 200) {
        throw Exception('Server returned ${response.statusCode}');
      }

      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/invoice_$paymentId.pdf');
      await file.writeAsBytes(response.bodyBytes);

      await Share.shareXFiles([XFile(file.path)], text: 'Your Poultry AI Pro Invoice');

    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to download invoice: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subscriptionState = ref.watch(subscriptionProvider);
    final historyState = ref.watch(billingHistoryProvider);

    return Scaffold(
      backgroundColor: AppColors.background.withValues(alpha: 0.9),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24.0),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
            ),
            child: subscriptionState.when(
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
              error: (err, stack) => Text('Error: $err', style: const TextStyle(color: Colors.red)),
              data: (subscription) {
                final isActive = subscription?.isActive ?? false;

                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.credit_card, color: AppColors.primary, size: 28),
                          const SizedBox(width: 12),
                          Text(
                            'Subscription',
                            style: GoogleFonts.inter(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      
                      // Plan Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF3B82F6), Color(0xFF00F0FF)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'POULTRY AI PREMIUM',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.2,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              isActive ? 'PRO PLAN - ACTIVE' : 'PRO PLAN - UPGRADE',
                              style: GoogleFonts.inter(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              isActive ? 'Renewal Date: Lifetime Access' : '₹999 Lifetime Access',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 24),
                      
                      Text(
                        isActive ? 'Premium Features Active:' : 'Premium Features Included:',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildFeatureItem('Unlimited Veterinary Consultations'),
                      _buildFeatureItem('Live Regional Broiler/Egg Rates'),
                      _buildFeatureItem('Export batch logs directly as PDF'),
                      _buildFeatureItem('Access to AI Business Planner'),
                      
                      const SizedBox(height: 24),
                      
                      if (isActive) ...[
                        Text(
                          'Billing History:',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 12),
                        historyState.when(
                          loading: () => const CircularProgressIndicator(),
                          error: (e, s) => Text('Error loading history: $e', style: const TextStyle(color: Colors.red)),
                          data: (history) {
                            if (history.isEmpty) {
                              return const Text('No billing history found.', style: TextStyle(color: Colors.white70));
                            }
                            return Column(
                              children: history.map((item) {
                                final amount = item['amount'];
                                final paymentId = item['payment_id'];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12.0),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('One-Time Purchase', style: GoogleFonts.inter(color: Colors.grey, fontSize: 14)),
                                          Text(
                                            item['created_at'].toString().split('T')[0],
                                            style: GoogleFonts.inter(color: Colors.white54, fontSize: 12),
                                          ),
                                        ],
                                      ),
                                      Row(
                                        children: [
                                          Text('₹$amount - Paid', style: GoogleFonts.inter(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 14)),
                                          IconButton(
                                            icon: const Icon(Icons.download, color: AppColors.primary, size: 20),
                                            onPressed: () => _downloadInvoice(paymentId, context),
                                          ),
                                        ],
                                      )
                                    ],
                                  ),
                                );
                              }).toList(),
                            );
                          },
                        ),
                      ],
  
                      const SizedBox(height: 32),
                      
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text(
                              'Close',
                              style: GoogleFonts.inter(color: Colors.grey, fontSize: 16),
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              if (!isActive) {
                                // Trigger Payment
                                ref.read(paymentServiceProvider).startPayment(context, amount: 999.00);
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('You are already on the Pro Plan')),
                                );
                              }
                            },
                            child: Text(
                              isActive ? 'Manage Plan' : 'Upgrade Now',
                              style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          const Icon(Icons.check, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(color: Colors.grey.shade300, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
