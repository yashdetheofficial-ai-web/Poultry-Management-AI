import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:poultry_ai/features/business_planner/widgets/glass_card.dart';
import 'package:poultry_ai/features/business_planner/screens/advisor_chat_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';


class PlannerDashboardScreen extends StatelessWidget {
  final Map<String, dynamic> planData;

  const PlannerDashboardScreen({super.key, required this.planData});

  void _openUrl(String? url) async {
    if (url != null && url.isNotEmpty) {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  void _shareUrl(String? url, String type) {
    if (url != null && url.isNotEmpty) {
      // ignore: deprecated_member_use
      Share.share('Check out my Poultry Business $type: $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    final aiReport = planData['ai_report'] ?? {};
    final fin = planData['calculations']?['financials'] ?? {};
    final costs = planData['calculations']?['costs'] ?? {};
    final infra = planData['calculations']?['infrastructure'] ?? {};
    final materials = planData['calculations']?['materials'] as List<dynamic>? ?? [];
    final equipment = planData['calculations']?['equipment'] as List<dynamic>? ?? [];
    final roadmap = planData['calculations']?['roadmap'] as List<dynamic>? ?? [];
    final exportUrls = planData['export_urls'] ?? {};
    
    return Scaffold(
      backgroundColor: const Color(0xFF0E1215),
      appBar: AppBar(
        backgroundColor: const Color(0xFF161B21),
        title: const Text('Business Plan Dashboard', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.chat, color: Color(0xFF00E5A8)),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => AdvisorChatScreen(planId: null)), // Assuming ephemeral for now
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Comprehensive AI Report Section
            const Text('AI Business Analysis', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _buildAISection('Executive Summary', aiReport['executive_summary'], Icons.lightbulb_outline, const Color(0xFF00E5A8)),
            const SizedBox(height: 12),
            _buildAISection('Market Analysis', aiReport['market_analysis'], Icons.analytics_outlined, const Color(0xFF4A90E2)),
            const SizedBox(height: 12),
            _buildAISection('Risk Analysis', aiReport['risk_analysis'], Icons.warning_amber_rounded, const Color(0xFFF5A623)),
            const SizedBox(height: 12),
            _buildAISection('Recommendations', aiReport['recommendations'], Icons.check_circle_outline, const Color(0xFF1D6F42)),
            const SizedBox(height: 12),
            _buildAISection('Growth Strategy', aiReport['growth_strategy'], Icons.trending_up, const Color(0xFF9B51E0)),
            
            const SizedBox(height: 24),
            const Text('Financial Projections', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            
            // Financial KPI Widgets
            Row(
              children: [
                Expanded(child: _buildKPI('Total Investment', '₹ ${costs['total_investment']?.toStringAsFixed(0) ?? '0'}')),
                const SizedBox(width: 16),
                Expanded(child: _buildKPI('Expected Profit', '₹ ${fin['expected_profit']?.toStringAsFixed(0) ?? '0'}', isPositive: true)),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildKPI('ROI', '${fin['roi_percentage']?.toStringAsFixed(1) ?? '0'}%')),
                const SizedBox(width: 16),
                Expanded(child: _buildKPI('Break Even', '${fin['break_even_months']?.toStringAsFixed(1) ?? '0'} Mo')),
              ],
            ),
            const SizedBox(height: 24),
            
            // Charts
            GlassCard(
              height: 250,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Investment Breakdown', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Expanded(
                    child: PieChart(
                      PieChartData(
                        sections: [
                          PieChartSectionData(color: const Color(0xFF00E5A8), value: costs['construction_cost'] ?? 0, title: 'Const', radius: 40),
                          PieChartSectionData(color: const Color(0xFF4A90E2), value: costs['equipment_cost'] ?? 0, title: 'Equip', radius: 40),
                          PieChartSectionData(color: const Color(0xFFF5A623), value: costs['operational_cost'] ?? 0, title: 'Ops', radius: 40),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            // Infrastructure & Utilities
            const Text('Infrastructure & Utilities', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildKPI('Water Req.', '${infra['water_storage_capacity']?.toStringAsFixed(0) ?? '0'} Ltrs')),
                const SizedBox(width: 16),
                Expanded(child: _buildKPI('Electricity Cost', '₹ ${costs['electricity_cost']?.toStringAsFixed(0) ?? '0'}')),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildKPI('Shed Area', '${infra['required_shed_area']?.toStringAsFixed(0) ?? '0'} SqFt')),
                const SizedBox(width: 16),
                Expanded(child: _buildKPI('Water Cost', '₹ ${costs['water_cost']?.toStringAsFixed(0) ?? '0'}')),
              ],
            ),
            const SizedBox(height: 24),
            
            // Materials & Equipment
            const Text('Materials & Equipment', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _buildListSection('Construction Materials', materials, Icons.construction),
            const SizedBox(height: 16),
            _buildListSection('Poultry Equipment', equipment, Icons.inventory_2),
            const SizedBox(height: 24),
            
            // Project Roadmap
            const Text('Project Roadmap', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _buildListSection('Implementation Phases', roadmap, Icons.timeline),
            const SizedBox(height: 24),
            
            // Export Options
            const Text('Export & Share', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD0021B), padding: const EdgeInsets.symmetric(vertical: 12)),
                    icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
                    label: const Text('View PDF', style: TextStyle(color: Colors.white)),
                    onPressed: () => _openUrl(exportUrls['pdf']),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1D6F42), padding: const EdgeInsets.symmetric(vertical: 12)),
                    icon: const Icon(Icons.table_chart, color: Colors.white),
                    label: const Text('View Excel', style: TextStyle(color: Colors.white)),
                    onPressed: () => _openUrl(exportUrls['excel']),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFFD0021B)), padding: const EdgeInsets.symmetric(vertical: 12)),
                    icon: const Icon(Icons.share, color: Color(0xFFD0021B)),
                    label: const Text('Share PDF', style: TextStyle(color: Color(0xFFD0021B))),
                    onPressed: () => _shareUrl(exportUrls['pdf'], 'PDF Report'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF1D6F42)), padding: const EdgeInsets.symmetric(vertical: 12)),
                    icon: const Icon(Icons.share, color: Color(0xFF1D6F42)),
                    label: const Text('Share Excel', style: TextStyle(color: Color(0xFF1D6F42))),
                    onPressed: () => _shareUrl(exportUrls['excel'], 'Excel Data'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildKPI(String title, String value, {bool isPositive = false}) {
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(color: isPositive ? const Color(0xFF00E5A8) : Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildAISection(String title, dynamic content, IconData icon, Color iconColor) {
    if (content == null || content.toString().isEmpty || content.toString() == 'N/A') {
      return const SizedBox.shrink(); // Don't show empty sections
    }
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 24),
              const SizedBox(width: 12),
              Text(title, style: TextStyle(color: iconColor, fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            content.toString(),
            style: const TextStyle(color: Colors.white70, height: 1.6, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildListSection(String title, List<dynamic> items, IconData icon) {
    if (items.isEmpty) return const SizedBox.shrink();
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 16),
          ...items.map((item) {
            if (item is Map && item.containsKey('phase')) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_circle, color: Color(0xFF00E5A8), size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${item['phase']} (${item['duration']})', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                          if (item['description'] != null) ...[
                            const SizedBox(height: 6),
                            Text('${item['description']}', style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.5)),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            } else if (item is Map) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text('${item['item']} (${item['quantity']} ${item['unit'] ?? ''})', style: const TextStyle(color: Colors.white70))),
                    Text('₹ ${item['total_cost'] ?? item['unit_cost'] ?? 0}', style: const TextStyle(color: Color(0xFF00E5A8), fontWeight: FontWeight.bold)),
                  ],
                ),
              );
            }
            return const SizedBox.shrink();
          }),
        ],
      ),
    );
  }
}
